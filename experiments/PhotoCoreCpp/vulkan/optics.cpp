#include "pipeline.hpp"
#include "film_expiry.hpp"
#include "film_light_leak.hpp"
#include "film_infrared.hpp"
#include "film_optics.hpp"

namespace photocore::vk {
using namespace film_cpu;
Surface Pipeline::resample(Surface src, std::size_t width, std::size_t height) {
    auto out = context.create(width, height);
    context.dispatch(26, src, src, src, out, out, {}, table, 0, "bilinear");
    return out;
}
Surface Pipeline::light_scatter(Surface source, const Effects &e, double strength, const Profile *profile) {
    if (const film_cpu::InfraredExposure exposure(e, strength, profile); exposure.active) {
        std::vector<float> values{float(exposure.visible.x), float(exposure.visible.y), float(exposure.visible.z), float(exposure.infrared), float(exposure.amount)};
        for (double value : exposure.estimate) values.push_back(float(value));
        source = unary(97, std::move(source), values, "infrared-exposure");
    }
    const double amount = e.get("emulsion_mtf") / 100 * strength;
    if (amount > 0) {
        double scale = double(std::max(source.width, source.height)) / 3000 * 36 / relative_width(e, profile);
        auto copy = [&] { return unary(15, source, {1,1,1}, "mtf-copy"); };
        auto r = gaussian(copy(), 1.8 * scale, "mtf-red"), g = gaussian(copy(), 1.2 * scale, "mtf-green"), b = gaussian(copy(), .8 * scale, "mtf-blue");
        auto packed = context.create(source.width, source.height);
        context.dispatch(21, r, g, b, packed, packed, {}, table, 0, "mtf-pack");
        r = {}; g = {}; b = {};
        auto out = context.create(source.width, source.height);
        context.dispatch(22, source, packed, source, out, out, {float(amount)}, table, 0, "mtf");
        source = std::move(out);
    }
    const double measured = e.get("film_sharpness") / 100 * strength;
    if (measured > 0 && profile && profile->sharpness) {
        const auto &s = *profile->sharpness;
        const double scale = double(std::max(source.width, source.height)) / visible_width(e) / 1000;
        std::array<std::vector<double>, 7> weights;
        std::size_t narrow = 0, wide = 0;
        for (int c = 0; c < 3; ++c) {
            weights[std::size_t(c)] = gaussian_weights(pixel_width(s.core[c] * scale));
            weights[std::size_t(c + 4)] = gaussian_weights(pixel_width(s.spread[c] * scale));
            narrow = std::max(narrow, weights[std::size_t(c)].size());
            wide = std::max(wide, weights[std::size_t(c + 4)].size());
        }
        weights[3] = gaussian_weights(pixel_width(s.edge_reach * scale));
        narrow = std::max(narrow, weights[3].size());
        std::vector<float> parameters{float(narrow - 1), float(wide - 1), float(s.edge), float(measured), float(s.share[0]), float(s.share[1]), float(s.share[2])};
        auto append = [&](std::size_t first, std::size_t channels, std::size_t count) {
            for (std::size_t i = 0; i < count; ++i)
                for (std::size_t c = first; c < first + channels; ++c) parameters.push_back(i < weights[c].size() ? float(weights[c][i]) : 0.f);
        };
        append(0, 4, narrow); append(4, 3, wide);
        auto core = context.create(source.width, source.height), spread = context.create(source.width, source.height);
        context.dispatch(93, source, source, source, core, spread, parameters, table, 0, "sharpness-rows");
        auto out = context.create(source.width, source.height);
        context.dispatch(94, source, core, spread, out, out, parameters, table, 1, "sharpness-columns");
        source = std::move(out);
    }
    double bloom = std::sqrt(e.get("bloom_amount") / 100) * strength;
    if (bloom > 0) {
        auto energy = unary(23, source, {float(light_threshold(e.get("bloom_threshold", 75)))}, "bloom-extract");
        auto spread = gaussian(unary(15, energy, {1,1,1}, "bloom-copy"),
            std::max(source.width, source.height) * e.get("bloom_radius", .4, .05, 2) / 100 * frame_scale(e), "bloom-gaussian");
        auto out = context.create(source.width, source.height);
        context.dispatch(24, source, energy, spread, out, out, {float(bloom)}, table, 0, "bloom");
        source = std::move(out);
    }
    return source;
}
Surface Pipeline::tone_masks(Surface source) {
    auto masks = unary(25, source, {}, "grain-tone-masks");
    return guided(std::move(masks), .0008);
}
Surface Pipeline::guided(Surface masks, double epsilon) {
    const auto width = masks.width, height = masks.height;
    const double scale = std::min(.5, 256. / std::min(width, height));
    auto reduced = resample(masks, std::max(1L, std::lround(width * scale)), std::max(1L, std::lround(height * scale)));
    int radius = int(std::round(std::clamp(double(std::min(reduced.width, reduced.height)) / 32, 2., 8.)));
    std::vector<float> weights(std::size_t(radius) + 2, 1.f / float(2 * radius + 1)); weights[0] = float(radius);
    auto box = [&](Surface src) {
        auto scratch = context.create(src.width, src.height);
        context.dispatch(3, src, src, src, scratch, scratch, weights, table, 0, "guided-box-x");
        context.dispatch(3, scratch, scratch, scratch, src, src, weights, table, 1, "guided-box-y");
        return src;
    };
    auto squared = unary(27, reduced, {}, "guided-square");
    auto mean = box(std::move(reduced)), correlation = box(std::move(squared));
    auto slope = context.create(mean.width, mean.height), intercept = context.create(mean.width, mean.height);
    context.dispatch(28, mean, correlation, mean, slope, intercept, {float(epsilon)}, table, 0, "guided-coefficients");
    mean = {}; correlation = {};
    slope = box(std::move(slope)); intercept = box(std::move(intercept));
    auto out = context.create(width, height);
    context.dispatch(29, masks, slope, intercept, out, out, {float(slope.width), float(slope.height)}, table, 0, "guided-reconstruct");
    return out;
}
Surface Pipeline::emulsion(Surface source, const Effects &e, const Json &adjustment, double strength, bool mono, bool preview, bool live, const Profile *profile) {
    const film_cpu::StorageFog fog(e, strength, profile);
    if (fog.active) source = unary(96, std::move(source), {1, 1, 1, float(fog.light.x), float(fog.light.y), float(fog.light.z)}, "storage-fog");
    if (const film_cpu::LightLeak leak(e, strength, profile, source.width, source.height); leak.active) {
        std::vector<float> params{float(leak.light.x), float(leak.light.y), float(leak.light.z), float(leak.x), float(leak.y), float(leak.inward_x),
                                  float(leak.inward_y), float(leak.scale), float(leak.size), float(leak.reach), float(leak.divergence)};
        for (const auto &g : leak.gaps) params.insert(params.end(), {float(g.offset), float(g.width), float(g.level), float(g.lean)});
        source = unary(111, std::move(source), params, "light-leak");
    }
    source = capture_grain(std::move(source), e, adjustment, strength, mono, preview, live, profile);
    if (fog.balances()) source = unary(96, std::move(source), {float(fog.gain.x), float(fog.gain.y), float(fog.gain.z), float(fog.offset.x), float(fog.offset.y), float(fog.offset.z)}, "storage-fog-balance");
    if (profile && profile->second_exposure && strength > 0) {
        const auto [light, threshold, power, scatter, reach] = *profile->second_exposure;
        const auto around = gaussian(source, double(std::max(source.width, source.height)) * reach / visible_width(e), "second-exposure-scatter");
        auto out = context.create(source.width, source.height);
        context.dispatch(110, source, around, source, out, out, {float(light * std::min(1., strength)), float(threshold), float(power), float(scatter)}, table, 0, "second-exposure");
        source = std::move(out);
    }
    return source;
}
Surface Pipeline::capture_grain(Surface source, const Effects &e, const Json &adjustment, double strength, bool mono, bool preview, bool live, const Profile *profile) {
    EmulsionSettings s(source.width, source.height, e, adjustment, strength, mono, preview, live, profile);
    if (!s.active) return source;
    auto captured = context.create(s.width, s.height);
    std::vector<float> params{float(s.size),float(s.clumping),float(s.chroma),float(s.spread),float(s.pitch),float(s.scale),float(s.layering),float(s.separation),float(e.frame() & 0xffffU),float(e.frame() >> 16)};
    context.dispatch(30, source, source, source, captured, captured, params, table, 0, "emulsion-capture");
    Surface bounced;
    if (s.halo > 0) {
        bounced = context.create(s.width, s.height);
        context.dispatch(31, source, captured, source, bounced, bounced,
            {float(s.scale),float(s.halo),float(s.threshold),float(s.base),s.single ? 1.f : 0.f}, table, 0, "emulsion-return");
        if (s.ring > 0) {
            // 前三項相加後可能暫時為負，全部合計才以零為下限。
            auto weighted = [&](const Surface &x, const Surface &y, const Surface &z, double u, double v, double w, double lowest) {
                auto out = context.create(s.width, s.height);
                context.dispatch(90, x, y, z, out, out, {float(u), float(v), float(w), float(lowest)}, table, 0, "emulsion-halo-ring");
                return out;
            };
            // 修訂後的光環可能很寬；半徑超過 48 像素時先減半再模糊，單次計算才不會過久。
            auto part = [&](std::size_t i) {
                double sigma = halation_components[i].sigma * s.thickness;
                Surface in = bounced;
                for (; s.reduces && sigma > 48 && std::min(in.width, in.height) > 64; sigma /= 2) in = resize(std::move(in), .5, true);
                in = gaussian(std::move(in), sigma, "emulsion-halo-part");
                return in.width == s.width && in.height == s.height ? in : resample(std::move(in), s.width, s.height);
            };
            const auto &k = halation_components;
            auto ring = weighted(part(0), part(1), part(2), k[0].weight, k[1].weight, k[2].weight, -1e30);
            ring = weighted(ring, part(3), ring, 1, k[3].weight, 0, 0);
            bounced = s.ring < 1 ? weighted(gaussian(std::move(bounced), s.sigma, "emulsion-halo"), ring, ring, 1 - s.ring, s.ring, 0, 0) : ring;
        } else bounced = gaussian(std::move(bounced), s.sigma, "emulsion-halo");
    }
    auto full = [&](Surface in) {
        if (s.scale < 1) {
            in = resize(std::move(in), s.scale, true);
            if (in.width != source.width || in.height != source.height) {
                auto out = context.create(source.width, source.height);
                context.dispatch(35, in, in, in, out, out, {}, table, 0, "emulsion-crop");
                in = std::move(out);
            }
            return in;
        }
        return resample(std::move(in), source.width, source.height);
    };
    captured = full(std::move(captured));
    bounced = s.halo > 0 ? full(std::move(bounced)) : unary(15, source, {0,0,0}, "emulsion-no-halo");
    auto masks = tone_masks(source), withAmount = context.create(source.width, source.height);
    context.dispatch(32, bounced, masks, bounced, withAmount, withAmount,
        {float(s.amounts.x),float(s.amounts.y),float(s.amounts.z)}, table, 0, "emulsion-amount");
    masks = {}; bounced = {};
    auto out = context.create(source.width, source.height);
    if (s.halo > 0 && s.even > 0)
        context.dispatch(91, source, captured, withAmount, out, out, {float(s.absorption()), float(s.even), float(s.separation), float(s.gains.x), float(s.gains.y), float(s.gains.z)}, table, 0, "emulsion-composite-ring");
    else context.dispatch(33, source, captured, withAmount, out, out, {float(s.absorption()), float(s.separation), float(s.gains.x), float(s.gains.y), float(s.gains.z)}, table, 0, "emulsion-composite");
    return out;
}
} // namespace photocore::vk
