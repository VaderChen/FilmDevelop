#include "pipeline.hpp"
#include "film_fading.hpp"
#include "film_interimage.hpp"
#include "film_mosaic.hpp"
#include "film_sensitivity.hpp"
#include "film_unmix.hpp"
#include "film_dust.hpp"
#include "lab_scan.hpp"
#include "scan_sharpness.hpp"
#include <filesystem>
#include <optional>
namespace photocore::vk {
using namespace film_cpu;
namespace {
std::vector<float> floats(std::initializer_list<double> values) {
    std::vector<float> r;
    for (auto v : values)
        r.push_back(float(v));
    return r;
}
void put(std::vector<float> &a, int index, V v) {
    a.at(index) = float(v.x);
    a.at(index + 1) = float(v.y);
    a.at(index + 2) = float(v.z);
}
void put(std::vector<float> &a, int index, const Matrix &m) {
    for (int j = 0; j < 3; ++j)
        put(a, index + j * 3, m[j]);
}
} // namespace
Pipeline::Pipeline(const std::string &data, const std::string &shader, bool validationEnabled)
    : context(shader, validationEnabled), database(data), table(context.upload_floats(database.table)) {}
Surface Pipeline::unary(unsigned op, Surface src, const std::vector<float> &p, const std::string &tag) {
    auto out = context.create(src.width, src.height);
    context.dispatch(op, src, src, src, out, out, p, table, 0, tag);
    return out;
}
Surface Pipeline::gaussian(Surface src, double sigma, const std::string &tag, bool clamp_edges) {
    if (!(sigma > 0))
        return src;
    const auto weights = gaussian_weights(sigma);
    std::vector<float> p{float(weights.size() - 1)};
    for (auto value : weights)
        p.push_back(float(value));
    auto scratch = context.create(src.width, src.height);
    context.dispatch(clamp_edges ? 3 : 45, src, src, src, scratch, scratch, p, table, 0, tag + "-x");
    // Surface 可能被同一張運算圖的多個分支持有；不得覆寫其他分支仍需使用的來源。
    auto output = context.create(src.width, src.height);
    context.dispatch(clamp_edges ? 3 : 45, scratch, scratch, scratch, output, output, p, table, 1, tag + "-y");
    return output;
}
Surface Pipeline::resize(Surface src, double scale, bool clamp_edges) {
    if (scale >= 1)
        return src;
    if (!(scale > 0))
        throw std::invalid_argument("縮放比例不合法");
    const auto targetWidth = std::size_t(std::ceil(src.width * scale));
    const auto targetHeight = std::size_t(std::ceil(src.height * scale));
    // CILanczosScaleTransform 大幅縮小會分段減半，再做最後一次 Lanczos。
    // 保留原始目標範圍，避免奇數尺寸的中途進位改變最終高度／寬度。
    while (scale < .5) {
        src = resize(std::move(src), .5, clamp_edges);
        scale *= 2;
    }
    auto height = src.height;
    constexpr double pi = 3.14159265358979323846;
    auto kernel = [&](double d) {
        d = std::abs(d);
        return d < 1e-12 ? 1.
                         : (d >= 3 ? 0. : std::sin(pi * d) * std::sin(pi * d / 3) / (pi * pi * d * d / 3));
    };
    for (unsigned axis = 0; axis < 2; ++axis) {
        auto out = context.create(axis == 0 ? targetWidth : src.width,
                                  axis == 1 ? targetHeight : src.height);
        const int stride = int(std::ceil(6 / scale)) + 5;
        std::vector<float> params(1 + (axis == 0 ? out.width : out.height) * stride);
        params[0] = float(stride);
        for (std::size_t i = 0; i < (axis == 0 ? out.width : out.height); ++i) {
            double pos = axis == 0 ? (i + .5) / scale - .5
                                   : double(height) - (double(out.height) - i - .5) / scale - .5;
            long start = long(std::ceil(pos - 3 / scale)), end = long(std::floor(pos + 3 / scale));
            int base = 1 + int(i) * stride;
            double total = 0;
            params[base] = float(start);
            params[base + 2] = float(end - start + 1);
            for (long k = start; k <= end; ++k) {
                double weight = kernel((k - pos) * scale);
                params.at(base + 3 + k - start) = float(weight);
                total += weight;
            }
            params[base + 1] = float(total);
        }
        context.dispatch(clamp_edges ? 34 : 4, src, src, src, out, out, params, table, axis, "lanczos");
        src = std::move(out);
    }
    return src;
}
Surface Pipeline::develop(Surface source, const Effects &e, double strength) {
    double amount = development_strength(e) * strength;
    if (amount == 0)
        return source;
    double activity = e.get("developer_activity", 100, 20, 200) / 100 *
                      std::pow(2, (e.get("developer_temperature", 20, 10, 40) - 20) / 10);
    double time = std::min(6., (.4 + 2.6 * e.get("development_time", 50) / 100) * activity), dt = time / 12,
           rate = 1.6 * dt, supplied = 1 - std::exp(-2.5 * e.get("development_agitation", 50) / 100 * dt);
    double longest = double(std::max(source.width, source.height)), scale = std::min(1., 768 / longest);
    auto reduced = resize(source, scale);
    auto active = unary(5, reduced, {}, "development-active");
    reduced = {};
    // 鹽與藥水一開始處處充足，理由見 film_development.cpp。
    auto salt = unary(6, active, {}, "development-initial-salt");
    auto developer = unary(6, active, {}, "development-initial-developer");
    double sigma = longest * scale * e.get("development_diffusion", .15, .02, 1) / 100 * frame_scale(e) * std::sqrt(dt),
           variance = sigma * sigma, half = variance / 2, leading = 1;
    int radius = int(std::min(24., std::max(4., std::ceil(4 * sigma + 4))));
    std::vector<double> weights(radius + 1);
    for (int n = 0; n <= radius; ++n) {
        if (n > 0)
            leading *= half / n;
        double term = leading, sum = term;
        for (int k = 1; k <= 160; ++k) {
            term *= half * half / (double(k) * (k + n));
            sum += term;
            if (term <= sum * 1e-15)
                break;
        }
        weights[n] = std::exp(-variance) * sum;
    }
    double total = weights[0];
    for (int n = 1; n <= radius; ++n)
        total += 2 * weights[n];
    std::vector<float> params{float(radius)};
    for (auto w : weights)
        params.push_back(float(total > 0 ? w / total : w));
    auto nextSalt = context.create(active.width, active.height),
         nextDev = context.create(active.width, active.height),
         scratch = context.create(active.width, active.height);
    for (int i = 0; i < 12; ++i) {
        context.dispatch(7, active, salt, developer, nextSalt, nextDev, floats({rate}), table, 0,
                         "development-reaction");
        std::swap(salt, nextSalt);
        std::swap(developer, nextDev);
        context.dispatch(8, developer, developer, developer, scratch, scratch, params, table, 0,
                         "development-diffusion-x");
        context.dispatch(8, scratch, scratch, scratch, developer, developer, params, table, 1,
                         "development-diffusion-y");
        context.dispatch(9, developer, developer, developer, nextDev, nextDev, floats({supplied}), table, 0,
                         "development-replenish");
        std::swap(developer, nextDev);
    }
    context.dispatch(10, active, salt, active, developer, developer, floats({amount, rate, supplied}), table, 0, "development-growth");
    auto out = context.create(source.width, source.height);
    context.dispatch(95, source, developer, source, out, out,
                     floats({scale, double(developer.width), double(developer.height)}), table, 0, "development-composite");
    return out;
}
Surface Pipeline::chemistry(Surface source, const Effects &e, double strength, bool mono, const Profile *profile) {
    const DeveloperResponse r(e, mono, profile, double(std::max(source.width, source.height)));
    if (strength == 0 || r.neutral)
        return source;
    // 舊版把裁切位移加進顆粒座標，與另外兩個後端不同；修訂後一律從裁切後的角落起算。
    const bool local = r.coordinate_scale < 0;
    auto params =
        floats({r.curve.x, r.curve.y, r.curve.z, strength, r.grain, r.acutance,
                r.coordinate_scale, double(mono), r.layers.x, r.layers.y, r.layers.z,
                local ? r.start_x : e.get("_origin_x",0,-1e9,1e9), local ? r.start_y : e.get("_origin_y",0,-1e9,1e9)});
    Surface mean = source;
    if (r.acutance > 0)
        mean = gaussian(unary(11, source, params, "chemistry-density"),
                        r.radius,
                        "chemistry-gaussian");
    auto out = context.create(source.width, source.height);
    context.dispatch(12, source, mean, source, out, out, params, table, 0, "chemistry");
    return out;
}
Surface Pipeline::lab_scan(Surface source, const Effects &e, double strength, const Profile *profile) {
    if (!LabScan::active(e, strength, profile))
        return source;
    const auto [columns, rows] = AutoCorrection::cells(source.width, source.height);
    auto means = context.create(columns, rows);
    context.dispatch(112, source, source, source, means, means, {}, table, 0, "lab-scan-cells");
    const LabScan scan(AutoCorrection::sample(context.download(means)), e, strength, *profile);
    auto out = context.create(source.width, source.height);
    context.dispatch(113, source, source, source, out, out,
                     floats({scan.gain.x, scan.gain.y, scan.gain.z, scan.rate, double(columns), double(rows)}),
                     context.upload_floats(scan.map), 0, "lab-scan");
    return out;
}
Surface Pipeline::film_dust(Surface source, const Effects &e, double strength, const Profile *profile) {
    const FilmDust marks(e, strength, profile, source.width, source.height);
    if (!marks.active)
        return source;
    auto p = floats({double(FilmDust::tile), double(marks.columns), double(marks.index.size() / marks.columns), double(marks.dark), marks.white});
    p.reserve(p.size() + marks.index.size() + marks.values.size());
    for (const auto start : marks.index)
        p.push_back(start < 0 ? -1.f : float(start / (FilmDust::tile * FilmDust::tile)));
    p.insert(p.end(), marks.values.begin(), marks.values.end());
    return unary(117, source, p, "film-dust");
}
Surface Pipeline::scan_sharpness(Surface source, const Effects &e, double strength, const Profile *profile) {
    const auto setting = ScanSharpness::active(e, strength, profile, source.width, source.height);
    if (!setting)
        return source;
    const auto low = gaussian(unary(114, source, {}, "scan-sharpness-encode"), setting->sigma, "scan-sharpness-low");
    auto field = context.create(source.width, source.height);
    context.dispatch(115, source, low, source, field, field, {}, table, 0, "scan-sharpness-field");
    field = gaussian(std::move(field), setting->sigma, "scan-sharpness-spread");
    auto out = context.create(source.width, source.height);
    context.dispatch(116, source, low, field, out, out, floats({setting->amount}), table, 0, "scan-sharpness");
    return out;
}
Surface Pipeline::exposure(Surface source, const Exposure &s) {
    auto ev = [](double v) { return std::isfinite(v) ? std::clamp(v, -16., 16.) : 0.; };
    double amount = std::isfinite(s.strength) ? std::clamp(s.strength, 0., 1.) : 0.;
    Vec3 zones{ev(s.zones[0]), ev(s.zones[1]), ev(s.zones[2])};
    if (amount <= 0 || zones == Vec3{0, 0, 0})
        return source;
    double global = ev(s.global_ev);
    auto curve = exposure_curve({zones[0] - global, zones[1] - global, zones[2] - global});
    return unary(0, source,
                 floats({curve[0], curve[1], curve[2], global, amount, double(s.protect_highlights),
                         double(s.protect_peak)}),
                 "exposure");
}
Surface Pipeline::raw_mapping(Surface source) {
    return unary(1, source, {}, "raw-highlight-mapping");
}
Surface Pipeline::calibration(Surface source, const Calibration &s) {
    validate(s);
    std::vector<float> p;
    for (auto row : s.rows)
        for (double v : row)
            p.push_back(float(v));
    return unary(2, source, p, "calibration");
}
Surface Pipeline::spectral(Surface source, const Effects &incoming, double strength, const Profile &profile) {
    const auto &p = profile;
    auto &db = database;
    Effects e = incoming;
    if (e.text("scanner_source", "film") == "paper" && e.text("scanner_profile", "off") != "off" &&
        (!p.reversal || film_cpu::prints_transparency(e, p)))
        e.json["scanner_profile"] = "off";
    if (e.json.value("modernFilmExposureEnabled", false) ||
        e.json.value("modern_film_exposure_enabled", false))
        throw std::invalid_argument("自適應底片曝光尚未移植");
    Exposure ex;
    ex.global_ev = e.get("print_exposure", 0, -16, 16);
    ex.zones = {e.get("print_exposure_highlights", ex.global_ev, -16, 16),
                e.get("print_exposure_midtones", ex.global_ev, -16, 16),
                e.get("print_exposure_shadows", ex.global_ev, -16, 16)};
    ex.protect_highlights = e.json.value("highlightProtectionEnabled", true);
    source = exposure(source, ex);
    if (const film_cpu::LayerDevelopment development(e, p); development.active())
        source = unary(118, source, floats({development.layers.x, development.layers.y, development.layers.z}), "layer-development");
    bool scanning = e.text("scanner_profile", "off") != "off";
    const std::string printIlluminant = print_light(e, p.mono);
    auto &printLight = db.lights.at(printIlluminant);
    auto &viewLight = db.lights.at(e.text("view_illuminant", "reference"));
    auto &scanLight = db.lights.at(e.text("scanner_illuminant", "reference"));
    auto &filter = db.filters.at(e.text("monochrome_filter", "none"));
    double filterAmount = p.mono ? e.get("monochrome_filter_strength", 100) / 100 * filter_strength(e, strength) : 0,
           coupler = e.get("coupler_amount") / 100, silver = extra_silver(e), grading = print_grade(e, p.mono);
    const bool current = revised(e);
    const FilmCurve film = film_curve(e, p);
    const PrintPaper printing = print_paper(e, p, db);
    const FilmDensities densities = film_densities(film, p, db, e.text("scanner_illuminant", "reference"),
                                                   printIlluminant, printing, current ? silver : 0);
    // 修訂後的反差在相紙的斜率或掃描曲線內完成；見 film_spectral.cpp。
    const bool develops = current && (scanning || !p.reversal || printing.active);
    const CalibrationData &cal = densities.scan;
    double signature = p.reversal ? 1.35 : (p.family == "cinema" ? .65 : 1),
           layer = p.mono ? 0 : e.get("layer_response") / 100;
    const PaperCurve papers = paper_curve(e, p, db, printing, densities.print_gamma);
    const Curve &paper = papers.first;
    std::string paperProfile = e.text("paper_profile", "reference");
    double radius = std::max(source.width, source.height) * e.get("coupler_radius", .1, 0, 1) / 100 * frame_scale(e);
    // Gaussian 會重用輸入配置，因此先產生獨立副本（乘白色），保留主來源。
    Surface guide = source;
    if (coupler > 0 && radius > 0)
        guide = gaussian(unary(15, source, {1, 1, 1}, "coupler-copy"), radius, "coupler-gaussian");
    std::vector<float> q(374);
    q[0] = float(p.mono);
    q[1] = p.additive ? 2.f : float(p.reversal);
    q[2] = float(scanning);
    const auto *layers = film_cpu::revised_layers(e, p);
    q[3] = layers ? 6.f : float(p.mapping);
    for (int j = 0; layers && j < 3; ++j) put(q, 357 + j * 3, (*layers)[std::size_t(j)]);
    for (int j = 0; j < 4; ++j) {
        q[4 + j] = float(film.curve[j]);
        q[8 + j] = float(paper[j]);
    }
    put(q, 12, film.gain);
    q[15] = float(film.shift);
    put(q, 16, layer_ev(e, p));
    q[19] = float(densities.middle);
    put(q, 20, layer_loss(e, p, film.gain));
    q[23] = float(scan_chroma(e, p));
    q[366] = float(scan_shoulder(e, p));
    const bool enlarging = p.reversal && printing.active;
    V norm;
    for (int k = 0; k < 13; ++k) {
        V sens = layer_sensitivity(e, p, k) * filter_transmission(filter[k], filterAmount, current);
        norm += sens;
        put(q, 24 + k * 3, sens);
        put(q, 63 + k * 3, enlarging ? p.enlarging_dyes[k] : film_dyes(e, p, k));
        q[102 + k] = float(p.base[k]);
        put(q, 115 + k * 3, printing.sensitivity(p)[k] * printLight[k]);
        put(q, 154 + k * 3, printing.dyes(p)[k]);
        put(q, 193 + k * 3, db.scanner[k] * scanLight[k]);
        put(q, 232 + k * 3, db.scanner[k] * viewLight[k]);
    }
    put(q, 271, db.scanner_rows);
    put(q, 280, norm);
    const auto curves = layer_curves(film, p, signature, layer, current);
    for (int j = 0; j < 3; ++j) {
        const Curve &c = curves[std::size_t(j)];
        q[283 + j] = float(density(film.shift, c));
        for (int k = 0; k < 4; ++k)
            q[286 + j * 4 + k] = float(c[k]);
    }
    q[298] = float(density(film.shift, film.curve));
    q[299] = float(coupler);
    q[300] = float(e.get("scan_density_correction", 100) / 100);
    q[301] = float(scan_flare(e));
    q[302] = float(develops ? 1 : grading);
    q[355] = float(develops ? grading : 1);
    q[356] = float(scanning ? silver_anchor(e, p, db, scanLight, densities, film.curve[3]) : 0);
    put(q, 303, cal.base);
    put(q, 306, cal.middle);
    put(q, 309, cal.inverse);
    q[318] = float(cal.slope);
    q[319] = float(db.dimension);
    q[320] = float(silver);
    put(q, 321, densities.reference);
    q[328] = float(densities.black);
    put(q, 329, densities.print_black);
    q[332] = float(densities.print_gamma);
    put(q, 333, papers.tail);
    q[336] = float(red_lift(e, p));
    q[337] = float(leaf_cut(e, p));
    const auto skin = skin_lift(e, p);
    q[367] = float(skin[0]);
    q[368] = float(skin[1]);
    const film_cpu::Mosaic mosaic(e, p, source.width, source.height);
    q[338] = mosaic.scale;
    q[339] = mosaic.amount;
    q[372] = float(mosaic.column0);
    q[373] = float(mosaic.row0);
    const film_cpu::Fading fading(e, p, db, densities.middle);
    put(q, 340, fading.remaining);
    put(q, 343, fading.shift);
    put(q, 369, fading.displayed);
    q[346] = float(enlarging);
    put(q, 347, db.paper_mask * (db.rendered_contrast / paper[1]));
    q[350] = float(papers.scale);
    for (int j = 0; j < 4; ++j)
        q[351 + j] = float(papers.layers[std::size_t(j)]);
    auto out = context.create(source.width, source.height);
    const V interimage = interimage_strength(e, p, film.curve);
    Surface released = source;
    if (interimage.x > 0) {
        q[327] = 1;
        released = context.create(source.width, source.height);
        context.dispatch(13, source, source, source, released, released, q, table, 0, "interimage-release");
        if (radius > 0) released = gaussian(released, radius, "interimage-gaussian");
        q[327] = 0;
        put(q, 324, interimage);
    }
    context.dispatch(13, source, guide, released, out, out, q, table, 0, "spectral");
    released = {};
    source = {};
    guide = {};
    if ((scanning || p.reversal) && !enlarging && printIlluminant != "reference") {
        std::vector<float> matrix(10);
        put(matrix, 0, db.light_matrices.at(printIlluminant).second);
        matrix[9] = float(p.mono);
        out = unary(14, out, matrix, "illuminant");
    }
    if (!scanning && (!p.reversal || enlarging) &&
        (e.get("paper_scatter") > 0 || e.get("paper_white", 100, 80, 100) != 100 ||
         paperProfile == "warmFiber")) {
        out = gaussian(out, std::max(out.width, out.height) / 3000. * 2.5 * e.get("paper_scatter") / 100,
                       "paper-scatter");
        V white = V(1, paperProfile == "warmFiber" ? .975 : 1, paperProfile == "warmFiber" ? .91 : 1) *
                  e.get("paper_white", 100, 80, 100) / 100;
        out = unary(15, out, floats({white.x, white.y, white.z}), "paper-white");
    }
    return out;
}
Image Pipeline::process(Image source, const std::string &path, const std::string &dump) {
    if (source.width == 0 || source.height == 0 || source.width > SIZE_MAX / source.height ||
        source.pixels.size() != source.width * source.height)
        throw std::invalid_argument("來源尺寸不符");
    for (auto px : source.pixels)
        for (float v : {px.r, px.g, px.b, px.a})
            if (!std::isfinite(v))
                throw std::invalid_argument("來源含非有限值");
    auto recipe = prepare_recipe(path, database);
    auto &e = recipe.effects;
    auto &p = *recipe.profile;
    double strength = recipe.strength;
    auto image = context.upload(source);
    source.pixels = {};
    source.pixels.shrink_to_fit();
    auto trace = [&](const std::string &name) {
        if (!dump.empty())
            write_pfm((std::filesystem::u8path(dump) / (name + ".pfm")).u8string(), context.download(image));
    };
    image = develop(std::move(image), e, strength);
    trace("development");
    image = chemistry(std::move(image), e, strength, p.mono, &p);
    trace("chemistry");
    image = spectral(std::move(image), e, strength, p);
    trace("spectral");
    if (const auto character = character_recipe(e, p); !character.empty()) {
        std::vector<float> params;
        for (auto v : character)
            params.push_back(float(v));
        params.push_back(float(p.mono));
        image = unary(16, image, params, "character");
    }
    trace("character");
    Effects scan = e;
    if (scan.text("scanner_profile", "off") == "off")
        scan.json["scanner_profile"] = "neutral";
    if (scan.text("scanner_source", "film") == "film" || (p.reversal && !film_cpu::prints_transparency(e, p)))
        scan.json["scan_flare"] = 0;
    auto &s = database.scanner_styles.at(scan.text("scanner_profile", "off"));
    image =
        unary(17, image,
              floats({scan.get("scan_saturation", 50) / 50,
                      (scan.get("scan_midtone_warmth", 0, -100, 100) + s[4]) / 100,
                      (scan.get("scan_highlight_warmth", 0, -100, 100) + s[5]) / 100,
                      scan_flare(scan), s[0], s[1], s[2], double(p.mono)}),
              "scanner");
    trace("scanner");
    image = unary(18, image, {}, "srgb16");
    auto result = context.download(image);
    for (auto px : result.pixels)
        for (float v : {px.r, px.g, px.b, px.a})
            if (!std::isfinite(v))
                throw std::runtime_error("GPU 成品含非有限值");
    return result;
}
} // namespace photocore::vk
