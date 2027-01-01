#pragma once
#include "Contract.generated.hpp"
#include "film_internal.hpp"
#include "film_revision.hpp"
#include "auto_correction.hpp"
#include "film_dust.hpp"
#include "lab_scan.hpp"
#include "scan_sharpness.hpp"
#include "film_toner.hpp"
#include "geometry.hpp"
#include "double_exposure.hpp"
#include "repair_patches.hpp"
#include "repair_tone.hpp"
#include "liquify.hpp"
#include "skin_math.hpp"
#include "depth.hpp"
#include "decorations.hpp"
#include <functional>

namespace filmdevelop {
// 平台解析器提供線性影像與相機原片；共用管線維持 Swift 的階段及混合順序。
// GPU 失敗的整張重算由宿主管理，不會以半完成的中間影像接續 CPU。
using ComputeImage = std::function<photocore::Image(const photocore::Image &, const nlohmann::json &, const std::vector<photocore::Image> &)>;
inline photocore::Image render_style(const photocore::Image &input, const photocore::Image &source,
    const contract::RenderJob &job, const nlohmann::json &neutral,
    const nlohmann::json &monochromes, photocore::film_cpu::Database &database, const ComputeImage &gpu = {},
    const std::vector<RepairPatch> &patches = {}, const photocore::Image *subjectMask = nullptr, const photocore::Image *depthMap = nullptr,
    const LiquifyMesh *preparedLiquify = nullptr, bool sceneReferred = false, const SecondExposure *second = nullptr) {
    using namespace photocore;
    using Json = nlohmann::json;
    std::optional<LiquifyMesh> ownedLiquify;
    if(!preparedLiquify) {
      const Json empty;
      ownedLiquify.emplace(job.recipe.liquify ? *job.recipe.liquify : empty);
      preparedLiquify=&*ownedLiquify;
    }
    const LiquifyMesh &liquify=*preparedLiquify;
    auto blend = [](Pixel p, Pixel q, double amount) {
      if (amount <= 0) return p;
      if (amount >= 1) return q;
      const double remaining = 1 - amount;
      return Pixel{float(p.r * remaining + q.r * amount), float(p.g * remaining + q.g * amount),
                   float(p.b * remaining + q.b * amount), float(p.a * remaining + q.a * amount)};
    };
    auto gray = [](Pixel p) {
      float y = p.r * .2125f + p.g * .7154f + p.b * .0721f; p.r = p.g = p.b = y;
      return p;
    };
    // 只有拖曳會要求 1024；放開後的一般與原尺寸預覽仍使用完整顆粒取樣。
    const bool live = job.preview && job.previewMaxPixel <= 1024 && !(job.policy && job.policy->fullResolution);
    std::optional<film_cpu::AutoCorrection> automatic;
    // 修補貼片保存線性像素；RAW 的原片使用相機顯影，貼片須換算成相同的顏色。
    std::optional<std::vector<RepairPatch>> displayPatches;
    auto process = [&](const Image &original, const Json &adjustment, const film_cpu::Profile *profile, const std::string &style, bool useGPU) {
      if(sceneReferred && style=="original" && !patches.empty() && !displayPatches)displayPatches=adapted_patches(patches,input,source);
      const auto &repairs=sceneReferred && style=="original" && displayPatches?*displayPatches:patches;
      const CropGeometry geometry(original.width, original.height, job.recipe.adjustment);
      auto auxiliaryGeometry=[&](const Image &image) {
        auto fitted=film_cpu::sample_coefficients(image,original.width,original.height);
        if(!liquify.identity)fitted=apply_liquify(std::move(fitted),liquify);
        if(geometry.is_identity(fitted))return fitted;
        return geometry.apply(fitted);
      };
      auto effects = adjustment.at("filmEffects");
      const bool current = film_cpu::revised(film_cpu::Effects{effects}), refined = film_cpu::refined(film_cpu::Effects{effects});
      // 內建解析的 RAW 保留超過白點的亮部；原片使用的是已完成顯示映射的影像。
      const bool displayReferred = !sceneReferred || style == "original", exposureShoulder = displayReferred && !profile;
      const double strength = film_cpu::number(adjustment, "intensity", 50, 0, 100) / 100;
      // 風格強度只控制風格；曝光、白平衡、降噪、暗角與膚色等修正在修訂後不再跟著打折。
      const double correction = current ? 1 : strength;
      // 裁切等於只放大底片的一部分；顆粒與光學的尺寸依剩下的底片計算。
      if (current && (geometry.columns != original.width || geometry.rows != original.height))
        effects["frame_fraction"] = double(std::max(geometry.columns, geometry.rows)) / double(std::max(original.width, original.height));
      const double devignette = film_cpu::number(adjustment, "devignette", 0, 0, 100);
      // 需要幾何或修復時直接由唯讀來源產生新影像，不先複製整張原片。
      Image input = [&] {
        // 第二次曝光落在整格底片上，之後才有鏡頭補償、變形與裁切；修復只屬於原本的照片。
        if(second) {
          auto exposed=expose_twice(apply_repair_patches(original,repairs),*second,!displayReferred);
          if(current && devignette/100*correction>.005)exposed=film_cpu::lens_shading(std::move(exposed),{{"devignette",devignette}},correction,database);
          if(!liquify.identity)exposed=apply_liquify(std::move(exposed),liquify,refined);
          if(geometry.is_identity(exposed))return exposed;
          return geometry.apply(exposed,refined);
        }
        // 鏡頭的暗角以原片中心為準；修訂後在裁切、變形與底片階調之前補回。
        if(current && devignette/100*correction>.005) {
          auto repaired=film_cpu::lens_shading(apply_repair_patches(original,repairs),{{"devignette",devignette}},correction,database);
          if(!liquify.identity)repaired=apply_liquify(std::move(repaired),liquify,refined);
          if(geometry.is_identity(repaired))return repaired;
          return geometry.apply(repaired,refined);
        }
        if(!liquify.identity) {
          auto warped=apply_liquify(apply_repair_patches(original,repairs),liquify,refined);
          if(geometry.is_identity(warped))return warped;
          return geometry.apply(warped,refined);
        }
        if(!repairs.empty() || !geometry.is_identity(original))return apply_repaired_geometry(original, repairs, geometry, refined);
        return original;
      }();
      if (automatic) input = automatic->protect_clipped(std::move(input), strength);
      effects["_origin_x"] = geometry.left; effects["_origin_y"] = geometry.bottom;
      effects["_frame_width"] = original.width; effects["_frame_height"] = original.height;
      const bool adjustsSkin = correction > 0 && (film_cpu::number(adjustment,"skinWhitening",0,0,100)*correction>.5 || film_cpu::number(adjustment,"skinSmoothing",0,0,100)*correction>.5 || std::abs(film_cpu::number(adjustment,"skinWarmth",0,-100,100))*correction>.1);
      const bool mono = monochromes.value(style, false);
      // 新版不再自動把皮膚拉向固定比例；理由見 PhotoStyleProcessor.swift。
      const bool adjustsSkinWB = !refined && subjectMask && strength > 0 && !mono && style != "original";
      const double blurAmount=film_cpu::number(adjustment,"backgroundBlur",0,0,100)/100;
      // 遮罩與深度只在有階段使用時才轉換到成品尺寸。
      const bool blursBackground = subjectMask && blurAmount>.005;
      std::optional<Image> subject,blurMask;bool focusedDepth=false;
      if(subjectMask && (blursBackground || adjustsSkin || adjustsSkinWB))subject=auxiliaryGeometry(*subjectMask);
      if(blursBackground)blurMask=depth_blur_mask(*subject,depthMap?std::optional<Image>(auxiliaryGeometry(*depthMap)):std::nullopt,blurAmount,&focusedDepth);
      const bool digital = style != "original" && !profile;
      Exposure exposure;
      exposure.global_ev = film_cpu::number(effects, "print_exposure", 0, -16, 16);
      exposure.zones = {film_cpu::number(effects, "print_exposure_highlights", exposure.global_ev, -16, 16),
                        film_cpu::number(effects, "print_exposure_midtones", exposure.global_ev, -16, 16),
                        film_cpu::number(effects, "print_exposure_shadows", exposure.global_ev, -16, 16)};
      exposure.protect_highlights = !job.policy || job.policy->highlightProtection;
      exposure.protect_peak = job.policy && job.policy->modernExposure;
      const auto calibration = adjustment.value("colorCalibration", Json());
      auto calibrateInput = [&](Image image, const char *stage) {
        if (calibration.is_null() || calibration.value("stage", std::string("input")) != stage) return image;
        Calibration c; c.rows = calibration.at("rows").get<decltype(c.rows)>();
        validate(c);
        film_cpu::update_pixels(image, [&](Pixel &p, size_t) { p = calibrate(p, c); });
        return image;
      };
      auto printEffects = effects;
      effects["print_exposure"] = 0;
      for (auto key : {"print_exposure_highlights", "print_exposure_midtones", "print_exposure_shadows"}) effects[key] = 0;
      if (!digital && effects.value("scanner_profile", std::string("off")) == "off") effects["scanner_profile"] = "neutral";
      auto scanning = effects;
      if (profile && (effects.value("scanner_source", std::string("film")) == "film" ||
                      (profile->reversal && !(profile->transparency && effects.value("paper_profile", std::string("reference")) == "ilfochrome")))) scanning["scan_flare"] = 0;
      // 這款風格自帶濃重的混色；濾鏡先把影像轉成灰階會使混色失效，修訂後改在兩種完成的影調之間依濃度過渡。
      const double filterMix = film_cpu::number(effects, "monochrome_filter_strength", 0, 0, 100) / 100 * film_cpu::filter_strength(film_cpu::Effects{effects}, strength);
      const bool mixesFilter = current && style == "japaneseBWStrong" && filterMix > 0 && filterMix < 1 &&
        effects.value("monochrome_filter", std::string("none")) != "none";
      auto fullFilter = effects;
      if (mixesFilter) fullFilter["monochrome_filter_strength"] = 100;
      if (useGPU) {
        const bool revised = current;  // 以下的 current 是節點編號
        Json nodes = Json::array(); size_t current = 0;std::vector<Image> auxiliary;
        auto stage = [&](const std::string &name, const Json &settings, size_t index) {
          const bool corrects = name == "whiteBalance" || name == "denoise" || name == "digitalExposure" || name == "tone" || name == "lensShading" || name == "skinEnhancement" || name == "monochromeFilter";
          nodes.push_back({{"source", index}, {"operation", {{"schema", 1}, {"stage", name},
            {"effects", settings}, {"strength", corrects ? correction : strength}, {"monochrome", mono},
            {"stock", profile ? profile->id : "original"}, {"style", style}, {"hdr", !job.policy || job.policy->hdr}, {"adjustment", adjustment}, {"preview", job.preview}, {"live", live},
            {"highlightProtection", exposure.protect_highlights}, {"modernExposure", exposure.protect_peak},
            {"displayReferred", displayReferred}, {"exposureShoulder", exposureShoulder},
            {"originX", geometry.left}, {"originY", geometry.bottom}}}});
          return nodes.size();
        };
        auto combine = [&](size_t base, size_t foreground) {
          nodes.push_back({{"source", base}, {"secondary", foreground},
            {"operation", {{"schema", 1}, {"stage", "blend"}, {"strength", strength}}}});
          return nodes.size();
        };
        if (!calibration.is_null() && calibration.value("stage", std::string("input")) == "input") current = stage("calibration", effects, current);
        auto external = [&](const Image &image) {auxiliary.push_back(image);size_t index=stage("external",effects,0);nodes.back()["operation"]["input"]=auxiliary.size()-1;return index;};
        const size_t subjectIndex = subject ? external(*subject) : 0;
        const size_t depthIndex = blurMask ? external(*blurMask) : 0;
        const size_t skinMask = adjustsSkin || adjustsSkinWB ? stage("skinMask", effects, current) : 0;
        if(skinMask && subjectIndex)nodes.back()["secondary"]=subjectIndex;
        if(adjustsSkinWB){current=stage("skinWhiteBalance",effects,current);nodes.back()["secondary"]=skinMask;}
        current = stage("whiteBalance", effects, current);
        current = stage("denoise", effects, current);
        current = stage("digitalExposure", effects, current);
        current = stage("printExposure", printEffects, current);
        for (auto name : {"lightScatter", "emulsion", "development"}) current = stage(name, effects, current);
        if (!digital || revised) current = stage("chemistry", effects, current);
        if (profile) {
          size_t base = current;
          current = stage("spectral", effects, current);
          current = stage("character", effects, current);
          if (mono && revised && effects.value("monochrome_filter", std::string("none")) != "none") base = stage("monochromeFilter", effects, base);
          if (mono) base = stage("monochrome", effects, base);
          current = combine(base, current);
          if (mono) current = stage("monochrome", effects, current);
        }
        if (digital && style != "autoDetection") {
          const size_t unfiltered = current;
          if (mono) current = stage("monochromeFilter", effects, current);
          size_t base = current;
          if (mixesFilter) {
            size_t filtered = stage("monochromeFilter", fullFilter, unfiltered);
            nodes.back()["operation"]["strength"] = 1;
            filtered = stage("digitalLook", effects, filtered);
            current = combine(stage("digitalLook", effects, unfiltered), filtered);
            nodes.back()["operation"]["strength"] = filterMix;
          } else current = stage("digitalLook", effects, current);
          current = stage("digitalPrint", effects, current);
          if (mono) base = stage("monochrome", effects, base);
          current = combine(base, current);
        }
        if (!profile && (!digital || style == "autoDetection")) current = combine(current, stage("digitalPrint", effects, current));
        if (!calibration.is_null() && calibration.value("stage", std::string("input")) == "output") current = stage("calibration", effects, current);
        if (film_cpu::FilmDust::enabled(film_cpu::Effects{effects}, strength, profile)) current = stage("filmDust", effects, current);
        if (profile && film_cpu::LabScan::active(film_cpu::Effects{effects}, strength, profile)) current = stage("labScan", effects, current);
        if (profile && film_cpu::ScanSharpness::active(film_cpu::Effects{effects}, strength, profile, 1, 1)) current = stage("scanSharpness", effects, current);
        if (adjustsSkin) { current=stage("skinEnhancement",effects,current);nodes.back()["secondary"]=skinMask; }
        for (auto name : {"planTone", "tone", "labColor", "toneZones", "hdr", "lensShading"}) current = stage(name, effects, current);
        if(blurMask){current=stage("backgroundBlur",effects,current);nodes.back()["secondary"]=subjectIndex;nodes.back()["tertiary"]=depthIndex;nodes.back()["operation"]["focusedDepth"]=focusedDepth;}
        if (mono) current = stage("monochrome", effects, current);
        const bool toned = mono && film_cpu::print_toner(film_cpu::Effects{effects}, strength).has_value();
        const bool tinted = mono && film_cpu::base_tint(film_cpu::Effects{effects}, strength).has_value();
        if (digital && toned) current = stage("printToner", effects, current);
        if (digital && tinted) current = stage("baseTint", effects, current);
        if (digital) return gpu(input, {{"schema", 2}, {"nodes", nodes}}, auxiliary);
        size_t base = current;
        current = stage("scanner", scanning, current);
        if (mono) current = stage("monochrome", scanning, current);
        current = combine(base, current);
        if (toned) current = stage("printToner", effects, current);
        if (tinted) stage("baseTint", effects, current);
        return gpu(input, {{"schema", 2}, {"nodes", nodes}}, auxiliary);
      }
      film_cpu::Effects e{effects};
      // 遮罩會保留到流程後段，改以單通道存放並立即釋放原影像。
      auto compact = [](std::optional<Image> &image) {
        std::optional<film_cpu::MaskPlane> plane;
        if(image)plane=film_cpu::mask_plane(*image);
        image.reset();
        return plane;
      };
      auto subjectPlane = compact(subject); const auto blurPlane = compact(blurMask);
      input = calibrateInput(std::move(input), "input");
      std::optional<film_cpu::MaskPlane> skinMask;
      if(adjustsSkin || adjustsSkinWB)skinMask=film_cpu::mask_plane(film_cpu::skin_mask(input,subjectPlane?&*subjectPlane:nullptr,current,refined));
      if(!blurPlane)subjectPlane.reset();
      if(adjustsSkinWB)input=film_cpu::skin_white_balance(std::move(input),*skinMask,strength);
      if(!adjustsSkin)skinMask.reset();
      input = film_cpu::white_balance(std::move(input), adjustment, correction, database, current);
      input = film_cpu::denoise(std::move(input),film_cpu::number(adjustment,"denoise",0,0,100)/100*correction,current,film_cpu::visible_frame(e));
      if (refined) {
        input = film_cpu::digital_exposure(std::move(input), adjustment, correction, displayReferred, exposureShoulder);
      } else {
        Exposure digitalExposure;
        double ev = slider_to_ev(film_cpu::number(adjustment, "exposure", 0, -100, 100) * correction);
        digitalExposure.zones = {ev, ev, ev};
        input = film_cpu::expose_rows(std::move(input), digitalExposure);
        digitalExposure.zones = {slider_to_ev(film_cpu::number(adjustment, "highlightExposure", 0, -100, 100) * correction),
          slider_to_ev(film_cpu::number(adjustment, "midtoneExposure", 0, -100, 100) * correction), slider_to_ev(film_cpu::number(adjustment, "shadowExposure", 0, -100, 100) * correction)};
        input = film_cpu::expose_rows(std::move(input), digitalExposure);
      }
      input = film_cpu::expose_rows(std::move(input), exposure);
      input = film_cpu::light_scatter(std::move(input), e, strength, profile);
      input = film_cpu::emulsion(std::move(input), e, adjustment, strength, mono, job.preview, live, profile);
      input = film_cpu::develop(std::move(input), e, strength);
      // 舊版的藥水只作用在底片與原片；修訂後所有風格都先經過同一段顯影。
      if (!digital || current) input = film_cpu::chemistry(std::move(input), e, strength, mono, profile);
      // 以下階段的結果只與同一像素混合，逐像素完成即可就地寫回，不另存第二張影像。
      if (profile) {
        const auto character = film_cpu::character_stage(e, *profile);
        // 濾鏡裝在鏡頭前，底片以外的那份灰階同樣透過它。
        const bool filtersBase = current && mono && effects.value("monochrome_filter", std::string("none")) != "none";
        const auto weights = filtersBase ? film_cpu::monochrome_weights(e, 1) : film_cpu::V();
        auto unexposed = [&](Pixel p) {
          if (!filtersBase) return mono ? gray(p) : p;
          p.r = p.g = p.b = float(film_cpu::dot(film_cpu::V(p.r, p.g, p.b), weights));
          return p;
        };
        input = film_cpu::spectral(std::move(input), e, strength, *profile, database, [&](const Pixel *base, Pixel *developed, size_t count) {
          character(developed, count);
          for (size_t i = 0; i < count; ++i) {
            const auto mixed = blend(unexposed(base[i]), developed[i], strength);
            developed[i] = mono ? gray(mixed) : mixed;
          }
        });
      }
      const auto print = film_cpu::print_stage(e, database, mono);
      if (digital && style != "autoDetection") {
        const auto &look = film_cpu::digital_style(database, e, style);
        if (mixesFilter) {
          auto plain = film_cpu::digital_look(input, look);
          const auto filtered = film_cpu::digital_look(film_cpu::monochrome_filter(input, film_cpu::Effects{fullFilter}, 1), look);
          film_cpu::parallel_rows(plain.height, plain.width, [&](size_t y) {
            Pixel *row = plain.pixels.data() + y * plain.width;
            for (size_t x = 0; x < plain.width; ++x) row[x] = blend(row[x], filtered.pixels[y * plain.width + x], filterMix);
            print(row, plain.width);
          });
          input = film_cpu::monochrome_filter(std::move(input), e, correction);
          film_cpu::update_pixels(input, [&](Pixel &p, size_t i) { p = blend(gray(p), plain.pixels[i], strength); });
        } else {
          if (mono) input = film_cpu::monochrome_filter(std::move(input), e, correction);
          input = film_cpu::digital_look(std::move(input), look, [&](const Pixel *base, Pixel *filtered, size_t count) {
            print(filtered, count);
            for (size_t i = 0; i < count; ++i) filtered[i] = blend(mono ? gray(base[i]) : base[i], filtered[i], strength);
          });
        }
      }
      // 逐像素階段的結果與原像素混合；只需一列暫存。
      auto mixStage = [&](const film_cpu::RowStage &stage, bool monochrome) {
        film_cpu::parallel_rows(input.height, input.width, [&](size_t y) {
          Pixel *row = input.pixels.data() + y * input.width;
          std::vector<Pixel> result(row, row + input.width);
          stage(result.data(), result.size());
          for (size_t x = 0; x < input.width; ++x) row[x] = blend(row[x], monochrome ? gray(result[x]) : result[x], strength);
        });
      };
      if (!profile && (!digital || style == "autoDetection")) mixStage(print, false);
      input = calibrateInput(std::move(input), "output");
      input = film_cpu::film_dust(std::move(input), e, strength, profile);
      input = film_cpu::lab_scan(std::move(input), e, strength, profile);
      input = film_cpu::scan_sharpness(std::move(input), e, strength, profile);
      if(skinMask)input=film_cpu::skin_enhance(std::move(input),*skinMask,adjustment,correction,database,current,refined);
      skinMask.reset();
      input = film_cpu::plan_tone(std::move(input), adjustment, strength, mono, database);
      input = film_cpu::local_tone(std::move(input), adjustment, correction, false);
      input = film_cpu::lab_adjustment(std::move(input), adjustment);
      input = film_cpu::tone_zones(std::move(input), adjustment, strength, mono, style, database);
      auto hdr = adjustment; hdr["contrast"] = 0; hdr["brightness"] = 50;
      input = film_cpu::local_tone(std::move(input), hdr, strength, !job.policy || job.policy->hdr);
      input = film_cpu::lens_shading(std::move(input), adjustment, correction, database, current);
      if(blurPlane)input=film_cpu::background_blur(std::move(input),*subjectPlane,*blurPlane,blurAmount,focusedDepth,refined);
      if (mono) film_cpu::update_pixels(input, [&](Pixel &p, size_t) { p = gray(p); });
      if (!digital) mixStage(film_cpu::scanner_stage(film_cpu::Effects{scanning}, database, false), mono);
      if (const auto toner = mono ? film_cpu::print_toner(e, strength) : std::nullopt)
        film_cpu::update_pixels(input, [&](Pixel &p, size_t) { p = film_cpu::tone_print(p, *toner); });
      if (const auto tint = mono ? film_cpu::base_tint(e, strength) : std::nullopt)
        film_cpu::update_pixels(input, [&](Pixel &p, size_t) { p = film_cpu::tint_base(p, *tint); });
      return input;
    };
    const auto profile = database.profiles.find(job.recipe.style);
    const auto *stock = profile == database.profiles.end() ? nullptr : &profile->second;
    auto finish = [&](bool useGPU) {
      auto adjustment = job.recipe.adjustment;
      if (job.input.frameSeed && film_cpu::Effects{adjustment.at("filmEffects")}.get("frame_variation", 0, 0, 1) > 0) {
        if (*job.input.frameSeed < 0 || *job.input.frameSeed > 0xffffffffLL) throw std::invalid_argument("照片編號不符");
        adjustment["filmEffects"]["frame_seed"] = std::uint32_t(*job.input.frameSeed);
      }
      const double intensity = film_cpu::number(adjustment, "intensity", 50, 0, 100);
      // 「自然色彩」依原圖自動修正曝光與白平衡，換算成既有的調整。AI 分析過的照片由 AI 決定，不再疊加。
      if (job.recipe.style == "autoDetection" && intensity > 0 && film_cpu::refined(film_cpu::Effects{adjustment.at("filmEffects")}) &&
          adjustment.value("sourceToneZones", Json()).is_null()) {
        automatic = film_cpu::AutoCorrection::measure(second ? expose_twice(source, *second, false) : source);
        automatic->apply(adjustment, intensity / 100);
      }
      const double baseline = stock ? stock->strength_anchor : 50;
      if (stock && intensity < baseline) {
        // 修訂後的風格強度只淡化底片；使用者的曝光、白平衡等修正在原片上同樣完整保留。
        auto unstyled = neutral;
        if (film_cpu::revised(film_cpu::Effects{adjustment.at("filmEffects")})) {
          for (const char *key : {"exposure", "contrast", "brightness", "vibrance", "saturation", "whiteBalanceWarmth", "whiteBalanceTint", "highlightExposure", "midtoneExposure", "shadowExposure",
               "highlightWarmth", "midtoneWarmth", "shadowWarmth", "denoise", "vignette", "devignette", "backgroundBlur", "skinWarmth", "skinWhitening", "skinSmoothing", "hdrAmount", "hdrToneCurve"})
            if (adjustment.contains(key)) unstyled[key] = adjustment.at(key); else unstyled.erase(key);
          for (const char *key : {"print_exposure", "print_exposure_highlights", "print_exposure_midtones", "print_exposure_shadows", "effects_revision"})
            if (adjustment.at("filmEffects").contains(key)) unstyled["filmEffects"][key] = adjustment.at("filmEffects").at(key); else unstyled["filmEffects"].erase(key);
        }
        auto original = process(source, unstyled, nullptr, "original", useGPU);
        if (intensity == 0) return original;
        adjustment["intensity"] = baseline;
        const auto styled = process(input, adjustment, stock, job.recipe.style, useGPU);
        film_cpu::update_pixels(original, [&](Pixel &p, size_t i) { p = blend(p, styled.pixels[i], intensity / baseline); });
        return original;
      }
      return process(job.recipe.style == "original" ? source : input, adjustment, stock, job.recipe.style, useGPU);
    };
    return decorate(finish(bool(gpu)),job.recipe.adjustment,&database,job.input.stampDate);
}
}
