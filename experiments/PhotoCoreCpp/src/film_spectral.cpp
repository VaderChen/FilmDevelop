#include "film_fading.hpp"
#include "film_interimage.hpp"
#include "film_mosaic.hpp"
#include "film_sensitivity.hpp"
#include "film_unmix.hpp"
#include <optional>

namespace photocore::film_cpu {
namespace {
// 相紙的黑點與中灰偏移每張影像只算一次。
struct PaperTone {
    double black, anchor, bias;
    explicit PaperTone(const Curve &paper) : black(std::pow(10., -paper[1])), anchor((.18 - black) / (1 - black)) {
        bias = std::log(anchor / (1 - anchor));
    }
};
V render_intent(V input, const Curve &paper, const PaperTone &intent, double chroma, bool mono, double shoulder) {
    const double black = intent.black, bias = intent.bias;
    V x = clamp(input, 1e-12, 1 - 1e-7);
    V z = paper[0] * (log(x / (1 - x)) - std::log(.18 / .82)) + bias;
    V tone = black + (1 - black) / (1 + exp(-clamp(z, -80, 80)));
    for (int c = 0; c < 3; ++c) {
        if (shoulder > 0 && z[c] > bias) {
            const double u = intent.anchor * (std::exp(std::min(z[c] - bias, 20.)) - 1);
            const double rise = u > 1 ? std::pow(1 + std::pow(u, -shoulder), -1 / shoulder)
                                      : u * std::pow(1 + std::pow(u, shoulder), -1 / shoulder);
            tone[c] = black + (1 - black) * (intent.anchor + (1 - intent.anchor) * rise);
        }
        if (input[c] <= 0)
            tone[c] = black;
        if (input[c] >= 1)
            tone[c] = 1;
    }
    const double silver = paper[3] * dot(-log10(max(tone, 1e-12)), w);
    tone *= std::pow(10., -silver);
    const double y = dot(tone, w);
    if (mono)
        return V(y);
    // 此處 ceiling 固定 1，輸入為負片掃描器的 SDR sigmoid。
    V delta = (tone - y) * (chroma / (1 + 2 * paper[3]));
    double scale = 1;
    for (int c = 0; c < 3; ++c) {
        if (delta[c] < 0)
            scale = std::min(scale, y / -delta[c]);
        if (delta[c] > 0)
            scale = std::min(scale, (1 - y) / delta[c]);
    }
    return V(y) + delta * std::max(0., scale);
}
} // namespace
Image spectral(Image source, const Effects &incoming, double strength, const Profile &p, const Database &db,
               const RowBlend &blend) {
    Effects e = incoming;
    // 相片來源先光學印相，再由外層正像掃描器處理；與 deferScannerRendering:true 相同。
    if (e.text("scanner_source", "film") == "paper" && e.text("scanner_profile", "off") != "off" &&
        (!p.reversal || prints_transparency(e, p)))
        e.json["scanner_profile"] = "off";
    if (e.json.value("modernFilmExposureEnabled", false) ||
        e.json.value("modern_film_exposure_enabled", false))
        throw std::invalid_argument("自適應底片曝光尚未移植，不能略過");
    Exposure exposure;
    exposure.global_ev = e.get("print_exposure", 0, -16, 16);
    exposure.zones = {e.get("print_exposure_highlights", exposure.global_ev, -16, 16),
                      e.get("print_exposure_midtones", exposure.global_ev, -16, 16),
                      e.get("print_exposure_shadows", exposure.global_ev, -16, 16)};
    exposure.protect_highlights = e.json.value("highlightProtectionEnabled", true);
    const bool scanning = e.text("scanner_profile", "off") != "off";
    const std::string printIlluminant = print_light(e, p.mono);
    const auto &printLight = db.lights.at(printIlluminant);
    const auto &viewLight = db.lights.at(e.text("view_illuminant", "reference"));
    const auto &scanLight = db.lights.at(e.text("scanner_illuminant", "reference"));
    const auto &filter = db.filters.at(e.text("monochrome_filter", "none"));
    const double filterAmount = p.mono ? e.get("monochrome_filter_strength", 100) / 100 * filter_strength(e, strength) : 0;
    const double coupler = e.get("coupler_amount") / 100, silver = extra_silver(e);
    const bool current = revised(e);
    const double correction = e.get("scan_density_correction", 100) / 100,
                 flare = scan_flare(e);
    const FilmCurve film = film_curve(e, p);
    const PrintPaper printing = print_paper(e, p, db);
    const FilmDensities densities = film_densities(film, p, db, e.text("scanner_illuminant", "reference"),
                                                   printIlluminant, printing, current ? silver : 0);
    // 修訂後的反差在相紙的斜率或掃描曲線內完成，輸出不再套用次方；直接觀看的幻燈片除外。
    const bool develops = current && (scanning || !p.reversal || printing.active);
    const double grading = print_grade(e, p.mono), contrast = develops ? 1 : grading, scanContrast = develops ? grading : 1,
                 anchor = scanning ? silver_anchor(e, p, db, scanLight, densities, film.curve[3]) : 0;
    const CalibrationData &cal = densities.scan;
    const Fading fading(e, p, db, densities.middle);
    const double signature = p.reversal ? 1.35 : (p.family == "cinema" ? .65 : 1);
    const double layerAmount = p.mono ? 0 : e.get("layer_response") / 100;
    const std::array<Curve, 3> curves = layer_curves(film, p, signature, layerAmount, current);
    const PaperCurve papers = paper_curve(e, p, db, printing, densities.print_gamma);
    const Curve &paper = papers.first;
    const std::string paperProfile = e.text("paper_profile", "reference");
    const V loss = layer_loss(e, p, film.gain), layerShift = layer_ev(e, p);
    const double chroma = scan_chroma(e, p), shoulder = scan_shoulder(e, p);
    const double radius = std::max(source.width, source.height) * e.get("coupler_radius", .1, 0, 1) / 100 * frame_scale(e);
    const LayerDevelopment development(e, p);
    // 曝光與感光層的顯影差異只作用於一列暫存，原像素留到混合完成才覆寫。
    auto exposed_row = [&](std::size_t y) {
        const auto row = source.pixels.begin() + std::ptrdiff_t(y * source.width);
        std::vector<Pixel> line(row, row + std::ptrdiff_t(source.width));
        apply_exposure(line.data(), line.size(), exposure);
        if (development.active()) for (auto &px : line) px = development(px);
        return line;
    };
    // 耦合抑制只讀取鄰域的 RGB 與覆蓋率；不透明影像的覆蓋率不必逐像素保存。
    std::vector<std::array<float, 3>> guide;
    BlurredAlpha guideAlpha;
    if (coupler > 0 && radius > 0) {
        guide.resize(source.pixels.size());
        std::vector<float> scratch;
        for (std::size_t c = 0; c < 3; ++c)
            gaussian_channel(scratch, source.width, source.height, radius, [&](std::size_t y, float *out) {
                const auto line = exposed_row(y);
                for (std::size_t x = 0; x < source.width; ++x) out[x] = float(rgb(line[x])[int(c)]);
            }, [&](std::size_t y, const float *blurred) {
                auto *row = guide.data() + y * source.width;
                for (std::size_t x = 0; x < source.width; ++x) row[x][c] = blurred[x];
            });
        guideAlpha = BlurredAlpha(scratch, source, radius);
    }
    std::array<V, 13> sensitivity, dyes;
    V norm;
    for (std::size_t k = 0; k < 13; ++k) {
        sensitivity[k] = layer_sensitivity(e, p, k) * filter_transmission(filter[k], filterAmount, current);
        norm += sensitivity[k];
        dyes[k] = film_dyes(e, p, k);
    }
    // 感光元件與光源的乘積、白點都與像素無關，只算一次。
    const auto scanSensor = sensor_weights(db, scanLight), viewSensor = sensor_weights(db, viewLight);
    std::array<V, 13> printSensor;
    V white;
    for (std::size_t k = 0; k < 13; ++k) {
        printSensor[k] = printing.sensitivity(p)[k] * printLight[k];
        white += scanSensor[k];
    }
    const double baseDensity = density(film.shift, film.curve);
    V layerDensity;
    for (int c = 0; c < 3; ++c)
        layerDensity[c] = density(film.shift, curves[std::size_t(c)]);
    auto valid_color = [](const Pixel &px, double alpha) {
        V color = rgb(px) / alpha;
        for (int c = 0; c < 3; ++c)
            if (!std::isfinite(color[c]))
                color[c] = 0;
        return clamp(color, 0, 65536);
    };
    const double lift = red_lift(e, p), leaf = leaf_cut(e, p);
    const auto skin = skin_lift(e, p);
    const auto *layers = revised_layers(e, p);
    auto layer_exposure = [&](const V &color) {
        const auto bands = db.spectrum(color);
        V h;
        for (std::size_t k = 0; k < 13; ++k) {
            h += sensitivity[k] * bands[k];
        }
        h = h / norm;
        h.x = refine_red(h, lift, leaf);
        if (skin[0] != 0 || skin[1] != 0) {
            const double amount = skin_gate(color);
            h.x *= 1 + skin[0] * amount;
            h.z *= 1 + skin[1] * amount;
        }
        return layers ? V(dot((*layers)[0], h), dot((*layers)[1], h), dot((*layers)[2], h)) : map_layers(p.mapping, h, color);
    };
    auto develop = [&](const V &ev) {
        V d;
        for (int c = 0; c < 3; ++c)
            d[c] =
                std::clamp(density(ev[c] + film.shift, curves[std::size_t(c)]) + baseDensity - layerDensity[c],
                           0., film.curve[3]);
        return d;
    };
    auto film_exposure = [&](const V &h) { return log2(max(h, 1e-7) / .18) * film.gain + layerShift - loss; };
    const V interimage = interimage_strength(e, p, film.curve);
    const Mosaic mosaic(e, p, source.width, source.height);
    const bool interacting = interimage.x > 0;
    // 各層的釋放量為密度比例；先求整張，擴散後才套用，與 GPU 的兩段處理相同。
    std::vector<std::array<float, 3>> released;
    BlurredAlpha releasedAlpha;
    if (interacting && radius > 0) {
        released.resize(source.pixels.size());
        parallel_rows(source.height, source.width, [&](std::size_t y) {
            const auto line = exposed_row(y);
            auto *row = released.data() + y * source.width;
            for (std::size_t x = 0; x < source.width; ++x) {
                const double alpha = std::isfinite(line[x].a) ? std::clamp(double(line[x].a), 0., 1.) : 0;
                const V amount = alpha > 0 ? develop(film_exposure(layer_exposure(valid_color(line[x], alpha)))) / film.curve[3] * alpha : V();
                for (int c = 0; c < 3; ++c) row[x][std::size_t(c)] = float(amount[c]);
            }
        });
        std::vector<float> scratch;
        for (std::size_t c = 0; c < 3; ++c)
            gaussian_channel(scratch, source.width, source.height, radius, [&](std::size_t y, float *out) {
                const auto *row = released.data() + y * source.width;
                for (std::size_t x = 0; x < source.width; ++x) out[x] = row[x][c];
            }, [&](std::size_t y, const float *blurred) {
                auto *row = released.data() + y * source.width;
                for (std::size_t x = 0; x < source.width; ++x) row[x][c] = blurred[x];
            });
        releasedAlpha = BlurredAlpha(scratch, source, radius);
    }
    const std::vector<double> neutralGrade{1, 1, 0, 0};
    const PaperTone paperTone(paper);
    // 幻燈片印成相片：正片的透光光譜直接曝光在相紙上。
    const bool enlarging = p.reversal && printing.active;
    if (enlarging)
        dyes = p.enlarging_dyes;
    const V paperMask = db.paper_mask * (db.rendered_contrast / paper[1]);
    auto develop_pixel = [&](Pixel px, std::size_t x, std::size_t y) {
        const double alpha = std::isfinite(px.a) ? std::clamp(double(px.a), 0., 1.) : 0;
        if (alpha <= 0)
            return Pixel{0, 0, 0, 0};
        const V color = valid_color(px, alpha), h = layer_exposure(color), ev = film_exposure(h);
        V d = develop(ev);
        if (interacting) {
            V arrived = d / film.curve[3];
            if (!released.empty()) {
                const auto &blurred = released[y * source.width + x];
                const double coverage = releasedAlpha[y * source.width + x];
                arrived = coverage > 0 ? V(blurred[0], blurred[1], blurred[2]) / coverage : V();
            }
            V shift;
            for (int c = 0; c < 3; ++c)
                shift[c] = interimage[c] * dot(interimage_matrix[std::size_t(c)], develop(film_exposure(V(h[c]))) / film.curve[3] - arrived);
            d = develop(ev + shift);
        }
        if (coupler > 0) {
            if (!guide.empty()) {
                const auto &blurred = guide[y * source.width + x];
                px = {blurred[0], blurred[1], blurred[2], guideAlpha[y * source.width + x]};
            }
            V neighboring = max(straight(px), 0);
            V activation = d * clamp((neighboring + .02) / (color + .02), .25, 4),
              inhibitor = activation / (1 + activation);
            V crossColor{dot(inhibitor, V(.1, .55, .35)), dot(inhibitor, V(.4, .1, .5)),
                         dot(inhibitor, V(.55, .35, .1))};
            d *= 1 - .35 * coupler * crossColor;
        }
        V positive;
        if (scanning) {
            const V material = p.reversal ? film.curve[3] - d : d;
            const V dyed = material * fading.remaining;
            const double retained = silver * dot(material, w);
            Bands exponent;
            for (std::size_t k = 0; k < 13; ++k)
                exponent[k] = -2.302585092994046 * ((p.reversal ? 0 : p.base[k]) +
                                                   (p.mono ? material.x : dot(dyes[k], dyed)) + retained);
            Bands transmitted = transmittance(exponent);
            if (p.additive) {
                const V open = mosaic.light(exp(material * -2.302585092994046), x, y) * std::exp(-2.302585092994046 * retained);
                for (std::size_t k = 0; k < 13; ++k)
                    transmitted[k] = dot(dyes[k], open);
            }
            V measured;
            for (std::size_t k = 0; k < 13; ++k)
                measured += scanSensor[k] * transmitted[k];
            if (p.reversal) {
                const V t = (measured / white + flare) / (1 + flare);
                positive = p.mono ? V(t.x) : max(multiply(db.scanner_rows, t), 0);
                positive = .18 * max(positive, 1e-12) / .18;
                // 保留銀與反差都會使白色偏離白點；兩者都是中性時不經過這裡。
                if (anchor != 0 || scanContrast != 1)
                    positive = contrast_shoulder(.18 * pow(positive / .18 * std::exp2(anchor), scanContrast), scanContrast * (1 + silver));
            } else {
                V t = (measured / cal.base + flare) / (1 + flare);
                V logD = -log10(max(t, 1e-12)) - cal.middle - fading.shift;
                V separated = multiply(cal.inverse, logD);
                if (!p.mono && correction > 0)
                    separated = unmix(logD + cal.middle, p, db, scanLight, cal, densities.middle, film.curve[3]);
                V stops = mix(logD, separated, correction) / cal.slope;
                // 與 Cineon 轉換相同：在線性曝光中扣除片基，中灰維持不變。
                if (densities.black > 0)
                    stops = log2(max((exp(stops * .693147180559945) - densities.black) / (1 - densities.black), 1e-12));
                if (current) stops = (stops + anchor) * scanContrast;
                positive = 1 / (1 + exp(-clamp(-1.516347489 + stops * .693147181, -40, 40)));
                positive = render_intent(positive, paper, paperTone, chroma, p.mono, shoulder);
            }
            positive = grade(positive, 1, 0, 0, neutralGrade, p.mono);
        } else {
            V lost; // 褪去的染料量減去泛黃；銀不褪色，加上銀之後再扣除
            if (p.reversal) {
                d = max(film.curve[3] - d, 0);
                lost = d * (V(1) - fading.remaining);
                d += silver * dot(d, w);
            } else {
                const double retained = silver * dot(d, w);
                Bands exponent;
                for (std::size_t k = 0; k < 13; ++k)
                    exponent[k] = -2.302585092994046 * (p.base[k] + (p.mono ? d.x : dot(p.negative[k], d)) + retained);
                const Bands transmitted = transmittance(exponent);
                V printH;
                for (std::size_t k = 0; k < 13; ++k)
                    printH += printSensor[k] * transmitted[k];
                V printEV = log2(max(printH / densities.reference, 1e-12));
                // 沖印以片基為黑點，中灰維持不變。
                if (densities.print_black.x > 0) {
                    const V exposure = exp(printEV * (-.693147180559945 / densities.print_gamma));
                    printEV = -densities.print_gamma *
                              log2(max((exposure - densities.print_black) / (V(1) - densities.print_black), 1e-4));
                }
                printEV = papers.exposure(printEV);
                d = paper[1] / (1 + exp(-(printEV * paper[0] + paper[2])));
                // 原廠相紙由快、慢兩種乳劑相加而成。
                if (papers.tail.z > 0)
                    d += papers.tail.z * (paper[1] / (1 + exp(-(printEV * papers.tail.x + papers.tail.y))) - d);
                lost = d * (V(1) - fading.remaining) - fading.shift;
                // 見光褪色：染料依自己吸收的光分解，亮部損失的比例較大。
                if (fading.displayed.y < 1)
                    lost = d - log10(V(1) + (exp(d * 2.302585092994046) - V(1)) * fading.displayed) * fading.remaining - fading.shift;
                d += paper[3] * dot(d, w);
            }
            d = d - lost;
            if (enlarging) {
                Bands exponent;
                for (std::size_t k = 0; k < 13; ++k)
                    exponent[k] = -2.302585092994046 * dot(dyes[k], d);
                Bands transmitted = transmittance(exponent);
                if (p.additive) {
                    const V open = mosaic.light(exp(d * -2.302585092994046), x, y);
                    for (std::size_t k = 0; k < 13; ++k)
                        transmitted[k] = dot(dyes[k], open);
                }
                V projected;
                for (std::size_t k = 0; k < 13; ++k)
                    projected += printSensor[k] * transmitted[k];
                const V printEV = log2(max(projected / densities.reference, 1e-12));
                d = paper[1] / (1 + exp(-(printEV * paper[0] + paper[2])));
                d += papers.tail.z * (paper[1] / (1 + exp(-(printEV * papers.tail.x + papers.tail.y))) - d);
                // 自我遮色只改變黃染料，灰階的偏移為零。
                const double masked = printEV.z + dot(paperMask, d);
                const double first = 1 / (1 + std::exp(-(masked * paper[0] + paper[2])));
                d.z = paper[1] * (first + papers.tail.z * (1 / (1 + std::exp(-(masked * papers.tail.x + papers.tail.y))) - first));
            }
            if (p.mono)
                positive = V(std::exp(-2.302585092994046 * d.x));
            else {
                Bands exponent;
                for (std::size_t k = 0; k < 13; ++k)
                    exponent[k] = -2.302585092994046 * dot(p.reversal && !enlarging ? dyes[k] : printing.dyes(p)[k], d);
                Bands transmitted = transmittance(exponent);
                if (p.additive && !enlarging) {
                    const V open = mosaic.light(exp(d * -2.302585092994046), x, y);
                    for (std::size_t k = 0; k < 13; ++k)
                        transmitted[k] = dot(dyes[k], open);
                }
                V signal;
                for (std::size_t k = 0; k < 13; ++k)
                    signal += viewSensor[k] * transmitted[k];
                positive = max(multiply(db.scanner_rows, signal), 0);
            }
        }
        // 一次方仍保留原有的除乘捨入，只略過 pow。
        positive = max(positive, 0) / .18;
        positive = .18 * (contrast == 1 ? positive : pow(positive, contrast));
        return pixel(positive * alpha, float(alpha));
    };
    // 負片掃描／正片略過光學負片印相，完成後另做光源補償。
    const bool compensating = (scanning || p.reversal) && !enlarging && printIlluminant != "reference";
    const auto &inverse = db.light_matrices.at(printIlluminant).second;
    auto compensate = [&](Pixel px) {
        if (px.a <= 0)
            return Pixel{0, 0, 0, 0};
        V color = multiply(inverse, straight(px));
        if (p.mono)
            color = V(dot(color, w));
        return pixel(color * px.a, px.a);
    };
    const bool paperSurface = !scanning && (!p.reversal || enlarging) &&
        (e.get("paper_scatter") > 0 || e.get("paper_white", 100, 80, 100) != 100 || paperProfile == "warmFiber");
    const V paperWhite = V(1, paperProfile == "warmFiber" ? .975 : 1, paperProfile == "warmFiber" ? .91 : 1) *
                    e.get("paper_white", 100, 80, 100) / 100;
    // 顯影後的逐像素處理與混合都以一列完成，再寫回原位置。
    auto complete = [&](std::size_t y, std::vector<Pixel> &result) {
        Pixel *row = source.pixels.data() + y * source.width;
        if (compensating) for (auto &px : result) px = compensate(px);
        if (paperSurface) for (auto &px : result) px = pixel(rgb(px) * paperWhite, px.a);
        if (blend) blend(row, result.data(), result.size());
        std::copy(result.begin(), result.end(), row);
    };
    auto developed_row = [&](std::size_t y) {
        auto line = exposed_row(y);
        for (std::size_t x = 0; x < line.size(); ++x) line[x] = develop_pixel(line[x], x, y);
        return line;
    };
    const double scatter = paperSurface ? std::max(source.width, source.height) / 3000. * 2.5 * e.get("paper_scatter") / 100 : 0;
    if (scatter > 0) {
        // 紙面散射需要鄰近的顯影結果，只有此時才另存一張影像。
        Image output(source.width, source.height);
        parallel_rows(source.height, source.width, [&](std::size_t y) {
            const auto line = developed_row(y);
            std::copy(line.begin(), line.end(), output.pixels.begin() + std::ptrdiff_t(y * source.width));
        });
        guide = {};
        released = {};
        output = gaussian(std::move(output), scatter);
        parallel_rows(source.height, source.width, [&](std::size_t y) {
            const auto row = output.pixels.begin() + std::ptrdiff_t(y * source.width);
            std::vector<Pixel> line(row, row + std::ptrdiff_t(source.width));
            complete(y, line);
        });
        return source;
    }
    parallel_rows(source.height, source.width, [&](std::size_t y) {
        auto line = developed_row(y);
        complete(y, line);
    });
    return source;
}
} // namespace photocore::film_cpu
