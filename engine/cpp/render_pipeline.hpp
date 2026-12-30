#pragma once
#include "Contract.generated.hpp"
#include "film_internal.hpp"
#include "film_toner.hpp"
#include "geometry.hpp"
#include "repair_patches.hpp"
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
    const contract::RenderJob &job, const nlohmann::json &neutral, const nlohmann::json &catalog,
    const nlohmann::json &monochromes, photocore::film_cpu::Database &database, const ComputeImage &gpu = {},
    const std::vector<RepairPatch> &patches = {}, const photocore::Image *subjectMask = nullptr, const photocore::Image *depthMap = nullptr,
    const LiquifyMesh *preparedLiquify = nullptr) {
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
    auto process = [&](const Image &original, const Json &adjustment, const film_cpu::Profile *profile, const std::string &style, bool useGPU) {
      const CropGeometry geometry(original.width, original.height, job.recipe.adjustment);
      auto auxiliaryGeometry=[&](const Image &image) {
        auto fitted=film_cpu::sample_coefficients(image,original.width,original.height);
        if(!liquify.identity)fitted=apply_liquify(std::move(fitted),liquify);
        if(geometry.is_identity(fitted))return fitted;
        return geometry.apply(fitted);
      };
      // 需要幾何或修復時直接由唯讀來源產生新影像，不先複製整張原片。
      Image input = [&] {
        if(!liquify.identity) {
          auto warped=apply_liquify(apply_repair_patches(original,patches),liquify);
          if(geometry.is_identity(warped))return warped;
          return geometry.apply(warped);
        }
        if(!patches.empty() || !geometry.is_identity(original))return apply_repaired_geometry(original, patches, geometry);
        return original;
      }();
      auto effects = adjustment.at("filmEffects");
      effects["_origin_x"] = geometry.left; effects["_origin_y"] = geometry.bottom;
      const double strength = film_cpu::number(adjustment, "intensity", 50, 0, 100) / 100;
      const bool adjustsSkin = strength > 0 && (film_cpu::number(adjustment,"skinWhitening",0,0,100)*strength>.5 || film_cpu::number(adjustment,"skinSmoothing",0,0,100)*strength>.5 || std::abs(film_cpu::number(adjustment,"skinWarmth",0,-100,100))*strength>.1);
      const bool mono = monochromes.value(style, false);
      const bool adjustsSkinWB = subjectMask && strength > 0 && !mono && style != "original";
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
      if (useGPU) {
        Json nodes = Json::array(); size_t current = 0;std::vector<Image> auxiliary;
        auto stage = [&](const char *name, const Json &settings, size_t index) {
          nodes.push_back({{"source", index}, {"operation", {{"schema", 1}, {"stage", name},
            {"effects", settings}, {"strength", strength}, {"monochrome", mono},
            {"stock", profile ? profile->id : "original"}, {"style", style}, {"hdr", !job.policy || job.policy->hdr}, {"adjustment", adjustment}, {"preview", job.preview}, {"live", live},
            {"highlightProtection", exposure.protect_highlights}, {"modernExposure", exposure.protect_peak},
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
        if (!digital) current = stage("chemistry", effects, current);
        if (profile) {
          size_t base = current;
          current = stage("spectral", effects, current);
          current = stage("character", effects, current);
          if (mono) base = stage("monochrome", effects, base);
          current = combine(base, current);
          if (mono) current = stage("monochrome", effects, current);
        }
        if (digital && style != "autoDetection") {
          if (mono) current = stage("monochromeFilter", effects, current);
          size_t base = current;
          current = stage("digitalLook", effects, current);
          current = stage("digitalPrint", effects, current);
          if (mono) base = stage("monochrome", effects, base);
          current = combine(base, current);
        }
        if (!profile && (!digital || style == "autoDetection")) current = combine(current, stage("digitalPrint", effects, current));
        if (!calibration.is_null() && calibration.value("stage", std::string("input")) == "output") current = stage("calibration", effects, current);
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
      if(adjustsSkin || adjustsSkinWB)skinMask=film_cpu::mask_plane(film_cpu::skin_mask(input,subjectPlane?&*subjectPlane:nullptr));
      if(!blurPlane)subjectPlane.reset();
      if(adjustsSkinWB)input=film_cpu::skin_white_balance(std::move(input),*skinMask,strength);
      if(!adjustsSkin)skinMask.reset();
      input = film_cpu::white_balance(std::move(input), adjustment, strength, database);
      input = film_cpu::denoise(std::move(input),film_cpu::number(adjustment,"denoise",0,0,100)/100*strength);
      Exposure digitalExposure;
      double ev = slider_to_ev(film_cpu::number(adjustment, "exposure", 0, -100, 100) * strength);
      digitalExposure.zones = {ev, ev, ev};
      input = film_cpu::expose_rows(std::move(input), digitalExposure);
      digitalExposure.zones = {slider_to_ev(film_cpu::number(adjustment, "highlightExposure", 0, -100, 100) * strength),
        slider_to_ev(film_cpu::number(adjustment, "midtoneExposure", 0, -100, 100) * strength), slider_to_ev(film_cpu::number(adjustment, "shadowExposure", 0, -100, 100) * strength)};
      input = film_cpu::expose_rows(std::move(input), digitalExposure);
      input = film_cpu::expose_rows(std::move(input), exposure);
      input = film_cpu::light_scatter(std::move(input), e, strength, profile);
      input = film_cpu::emulsion(std::move(input), e, adjustment, strength, mono, job.preview, live, profile);
      input = film_cpu::develop(std::move(input), e, strength);
      if (!digital) input = film_cpu::chemistry(std::move(input), e, strength, mono);
      // 以下階段的結果只與同一像素混合，逐像素完成即可就地寫回，不另存第二張影像。
      if (profile) {
        const auto character = film_cpu::character_stage(e, *profile);
        input = film_cpu::spectral(std::move(input), e, strength, *profile, database, [&](const Pixel *base, Pixel *developed, size_t count) {
          character(developed, count);
          for (size_t i = 0; i < count; ++i) {
            const auto mixed = blend(mono ? gray(base[i]) : base[i], developed[i], strength);
            developed[i] = mono ? gray(mixed) : mixed;
          }
        });
      }
      const auto print = film_cpu::print_stage(e, database);
      if (digital && style != "autoDetection") {
        if (mono) input = film_cpu::monochrome_filter(std::move(input), e, strength);
        input = film_cpu::digital_look(std::move(input), database.digital.at(style), [&](const Pixel *base, Pixel *filtered, size_t count) {
          print(filtered, count);
          for (size_t i = 0; i < count; ++i) filtered[i] = blend(mono ? gray(base[i]) : base[i], filtered[i], strength);
        });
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
      if(skinMask)input=film_cpu::skin_enhance(std::move(input),*skinMask,adjustment,strength,database);
      skinMask.reset();
      input = film_cpu::plan_tone(std::move(input), adjustment, strength, mono, database);
      input = film_cpu::local_tone(std::move(input), adjustment, strength, false);
      input = film_cpu::lab_adjustment(std::move(input), adjustment);
      input = film_cpu::tone_zones(std::move(input), adjustment, strength, mono, style, database);
      auto hdr = adjustment; hdr["contrast"] = 0; hdr["brightness"] = 50;
      input = film_cpu::local_tone(std::move(input), hdr, strength, !job.policy || job.policy->hdr);
      input = film_cpu::lens_shading(std::move(input), adjustment, strength, database);
      if(blurPlane)input=film_cpu::background_blur(std::move(input),*subjectPlane,*blurPlane,blurAmount,focusedDepth);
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
      const double intensity = film_cpu::number(adjustment, "intensity", 50, 0, 100);
      const double baseline = stock ? catalog.at(job.recipe.style).at("intensity").get<double>() : 50;
      if (stock && intensity < baseline) {
        auto original = process(source, neutral, nullptr, "original", useGPU);
        if (intensity == 0) return original;
        adjustment["intensity"] = baseline;
        const auto styled = process(input, adjustment, stock, job.recipe.style, useGPU);
        film_cpu::update_pixels(original, [&](Pixel &p, size_t i) { p = blend(p, styled.pixels[i], intensity / baseline); });
        return original;
      }
      return process(job.recipe.style == "original" ? source : input, adjustment, stock, job.recipe.style, useGPU);
    };
    return decorate(finish(bool(gpu)),job.recipe.adjustment,&database);
}
}
