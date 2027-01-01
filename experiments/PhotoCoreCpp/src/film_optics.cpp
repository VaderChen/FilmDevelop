#include "film_expiry.hpp"
#include "film_light_leak.hpp"
#include "film_infrared.hpp"
#include "film_optics.hpp"
#include "tone_field.hpp"
#include <optional>

namespace photocore::film_cpu {
namespace {
Pixel at(const Image &s, long x, long y) {
    return s.pixels[std::clamp(y, 0L, long(s.height) - 1) * s.width +
                    std::clamp(x, 0L, long(s.width) - 1)];
}
Pixel sample(const Image &s, double x, double y) {
    const long ix = long(std::floor(x)), iy = long(std::floor(y));
    double fx = std::floor((x - ix) * 256 + .5) / 256,
           fy = std::floor((y - iy) * 256 + .5) / 256;
    auto a = at(s, ix, iy), b = at(s, ix + 1, iy), c = at(s, ix, iy + 1), d = at(s, ix + 1, iy + 1);
    return pixel(mix(mix(rgb(a), rgb(b), fx), mix(rgb(c), rgb(d), fx), fy),
                 float((a.a + (b.a - a.a) * fx) * (1 - fy) + (c.a + (d.a - c.a) * fx) * fy));
}
uint32_t hash(uint32_t x) {
    x ^= x >> 16; x *= 0x7feb352dU; x ^= x >> 15; x *= 0x846ca68bU; return x ^ (x >> 16);
}
float uniform(uint32_t x) { return (float(hash(x) >> 8) + .5f) / 16777216.f; }
uint32_t cell(int x, int y, uint32_t seed) { return hash(uint32_t(x) * 0x9e3779b9U ^ uint32_t(y) * 0x85ebca6bU ^ seed); }
int poisson(uint32_t seed, float lambda) {
    float p = std::exp(-lambda), sum = p, u = uniform(seed); int k = 0;
    for (int i = 1; i < 20 && u > sum; ++i) { p *= lambda / float(i); sum += p; k = i; }
    return k;
}
// 顆粒的位置、方向、大小與受光只由網格座標決定；同一帶影像列共用，不必逐取樣點重算。
struct Grain { V light; float x, y, cosine, sine, limit, reach; };
constexpr int maximumHits = 9 * 19; // 鄰近九格，poisson 每格最多十九顆
}
namespace {
// 三層各一窄一寬兩個高斯，加上鄰接效應的亮度，共七個通道；一次處理一帶影像列，就地寫回，不必另存整張影像。
void measured_sharpness(Image &image, const Sharpness &s, double scale, double amount) {
    const std::size_t width = image.width, height = image.height, planes = 7;
    std::array<std::vector<double>, planes> weights;
    std::size_t radius = 0;
    for (std::size_t c = 0; c < planes; ++c) {
        weights[c] = gaussian_weights(pixel_width((c < 3 ? s.core[int(c)] : c < 6 ? s.spread[int(c - 3)] : s.edge_reach) * scale));
        radius = std::max(radius, weights[c].size() - 1);
    }
    const std::size_t band = std::max<std::size_t>(64, 2 * radius), rows = band + 2 * radius;
    // 水平模糊後的列以絕對列號對列數取餘數存放；寫回只動到已不再需要讀取的影像列。
    std::vector<float> ring(rows * width * planes);
    auto line = [&](std::size_t y, std::size_t c) { return ring.data() + ((y % rows) * planes + c) * width; };
    std::size_t ready = 0;
    for (std::size_t begin = 0; begin < height; begin += band) {
        const std::size_t end = std::min(height, begin + band), needed = std::min(height, end + radius);
        parallel_rows(needed - ready, width, [&](std::size_t offset) {
            const std::size_t y = ready + offset;
            const Pixel *row = image.pixels.data() + y * width;
            std::array<std::vector<float>, 4> padded;
            for (int c = 0; c < 4; ++c) {
                auto &p = padded[std::size_t(c)];
                p.resize(width + 2 * radius);
                for (std::size_t x = 0; x < width; ++x)
                    p[radius + x] = c == 0 ? row[x].r : c == 1 ? row[x].g : c == 2 ? row[x].b : float(dot(rgb(row[x]), w));
                std::fill_n(p.data(), radius, p[radius]);
                std::fill_n(p.data() + radius + width, radius, p[radius + width - 1]);
            }
            for (std::size_t c = 0; c < planes; ++c)
                convolve_line(line(y, c), width, weights[c], [&](long i) { return padded[c == 6 ? 3 : c % 3].data() + radius + i; });
        });
        ready = needed;
        parallel_rows(end - begin, width, [&](std::size_t offset) {
            const long y = long(begin + offset);
            std::array<std::vector<float>, planes> blurred;
            for (std::size_t c = 0; c < planes; ++c) {
                blurred[c].resize(width);
                convolve_line(blurred[c].data(), width, weights[c], [&](long i) { return line(std::size_t(std::clamp(y + i, 0L, long(height) - 1)), c); });
            }
            Pixel *row = image.pixels.data() + std::size_t(y) * width;
            for (std::size_t x = 0; x < width; ++x) {
                const V optical = V(blurred[3][x], blurred[4][x], blurred[5][x]) * (V(1, 1, 1) - s.share) + V(blurred[0][x], blurred[1][x], blurred[2][x]) * s.share;
                // 亮度與周圍平均的比值取 edge 次方；以比例計算如同作用在密度上，高反差邊緣不會被扣成負值。
                const double ratio = (std::max(dot(optical, w), 0.) + 1e-4) / (std::max(double(blurred[6][x]), 0.) + 1e-4);
                row[x] = pixel(mix(rgb(row[x]), optical * std::pow(std::clamp(ratio, .2, 5.), s.edge), amount), row[x].a);
            }
        });
    }
}
}
Image light_scatter(Image source, const Effects &e, double strength, const Profile *profile) {
    if (const InfraredExposure exposure(e, strength, profile); exposure.active)
        update_pixels(source, [&](Pixel &p, std::size_t) {
            p = pixel(mix(rgb(p), V(exposure.light(straight(p)) * p.a), exposure.amount), p.a);
        });
    const double amount = e.get("emulsion_mtf") / 100 * strength;
    if (amount > 0) {
        double scale = double(std::max(source.width, source.height)) / 3000 * 36 / relative_width(e, profile);
        // 三個色層的半徑不同，混合只涉及自己的通道，逐通道濾波後即可寫回。
        std::vector<float> scratch;
        for (const auto &[channel, sigma] : {std::pair{&Pixel::r, 1.8 * scale}, std::pair{&Pixel::g, 1.2 * scale}, std::pair{&Pixel::b, .8 * scale}})
            gaussian_channel(scratch, source.width, source.height, sigma, [&, channel = channel](std::size_t y, float *out) {
                const Pixel *row = source.pixels.data() + y * source.width;
                for (std::size_t x = 0; x < source.width; ++x) out[x] = row[x].*channel;
            }, [&, channel = channel](std::size_t y, const float *blurred) {
                Pixel *row = source.pixels.data() + y * source.width;
                for (std::size_t x = 0; x < source.width; ++x) {
                    const double value = row[x].*channel;
                    row[x].*channel = float(value + (blurred[x] - value) * amount);
                }
            });
    }
    const double measured = e.get("film_sharpness") / 100 * strength;
    if (measured > 0 && profile && profile->sharpness)
        measured_sharpness(source, *profile->sharpness, double(std::max(source.width, source.height)) / visible_width(e) / 1000, measured);
    const double bloom = std::sqrt(e.get("bloom_amount") / 100) * strength;
    if (bloom > 0) {
        const double threshold = light_threshold(e.get("bloom_threshold", 75));
        // 光暈能量只有亮度，由尚未改動的像素即時求得；暫存只需單一通道。
        auto energy = [&](Pixel p) { return float(std::max(dot(max(straight(p), 0), w) - threshold, 0.) * p.a); };
        std::vector<float> scratch;
        gaussian_channel(scratch, source.width, source.height, std::max(source.width, source.height) * e.get("bloom_radius", .4, .05, 2) / 100 * frame_scale(e),
            [&](std::size_t y, float *out) {
                const Pixel *row = source.pixels.data() + y * source.width;
                for (std::size_t x = 0; x < source.width; ++x) out[x] = energy(row[x]);
            }, [&](std::size_t y, const float *spread) {
                Pixel *row = source.pixels.data() + y * source.width;
                for (std::size_t x = 0; x < source.width; ++x) {
                    const Pixel p = row[x];
                    row[x] = pixel(rgb(p) + std::max(double(spread[x] - energy(p)) - 1e-6, 0.) * bloom * p.a, p.a);
                }
            });
    }
    return source;
}
// 反射光擴散後的分布；光環為 0 時只有一次高斯模糊。
static void spread_halation(Image &reflected, const EmulsionSettings &s) {
    if (!(s.ring > 0)) {
        gaussian_mix(reflected, s.sigma, true, [](double, double blurred) { return blurred; });
        return;
    }
    const std::size_t width = reflected.width;
    // 修訂後的光環可能很寬；半徑超過 48 像素時先減半再模糊，結果的差異遠低於一個色階。
    const bool wide = s.reduces && halation_components.back().sigma * s.thickness > 48;
    if (wide) {
        Image total(width, reflected.height);
        for (std::size_t k = 0; k <= halation_components.size(); ++k) {
            const bool core = k == halation_components.size();
            const double weight = core ? 1 - s.ring : halation_components[k].weight * s.ring;
            if (weight == 0) continue;
            double sigma = core ? s.sigma : halation_components[k].sigma * s.thickness;
            Image part = reflected;
            for (; sigma > 48 && std::min(part.width, part.height) > 64; sigma /= 2) part = resize_lanczos(part, .5, true);
            part = gaussian(std::move(part), sigma);
            const double sx = double(part.width) / double(width), sy = double(part.height) / double(reflected.height);
            if (core) update_pixels(total, [&](Pixel &p, std::size_t) { p = {std::max(p.r, 0.f), std::max(p.g, 0.f), std::max(p.b, 0.f), 0}; });
            parallel_rows(total.height, width, [&](std::size_t y) {
                for (std::size_t x = 0; x < width; ++x) {
                    Pixel &p = total.pixels[y * width + x];
                    const V value = bilinear(part, (double(x) + .5) * sx - .5, (double(y) + .5) * sy - .5) * weight;
                    p.r += float(value.x), p.g += float(value.y), p.b += float(value.z);
                }
            });
        }
        update_pixels(reflected, [&](Pixel &p, std::size_t i) {
            const Pixel q = total.pixels[i];
            p = {std::max(q.r, 0.f), std::max(q.g, 0.f), std::max(q.b, 0.f), p.a};
        });
        return;
    }
    std::vector<float> scratch, plane(reflected.pixels.size()), total(plane.size());
    for (float Pixel::*channel : {&Pixel::r, &Pixel::g, &Pixel::b}) {
        for (std::size_t i = 0; i < plane.size(); ++i) plane[i] = reflected.pixels[i].*channel;
        std::fill(total.begin(), total.end(), 0.f);
        auto add = [&](double weight, double sigma) {
            gaussian_channel(scratch, width, reflected.height, sigma, [&](std::size_t y, float *out) {
                std::copy_n(plane.data() + y * width, width, out);
            }, [&](std::size_t y, const float *blurred) {
                float *row = total.data() + y * width;
                for (std::size_t x = 0; x < width; ++x) row[x] += float(weight * blurred[x]);
            });
        };
        for (const auto &part : halation_components) add(part.weight, part.sigma * s.thickness);
        for (auto &value : total) value = std::max(value, 0.f) * float(s.ring);
        if (s.ring < 1) add(1 - s.ring, s.sigma);
        for (std::size_t i = 0; i < total.size(); ++i) reflected.pixels[i].*channel = total[i];
    }
}
static Image capture_grain(Image source, const Effects &e, const Json &adjustment, double strength, bool mono, bool preview, bool live, const Profile *profile) {
    EmulsionSettings s(source.width, source.height, e, adjustment, strength, mono, preview, live, profile);
    if (!s.active) return source;
    // 沒有背向散射時不配置反射光影像，合成時以零計。
    const bool reflects = s.halo > 0;
    Image captured(s.width, s.height), bounced(reflects ? s.width : 1, reflects ? s.height : 1);
    const float pitch = float(s.pitch), scale = float(s.scale);
    const auto frame = e.frame();
    const bool layered = s.layering > 0;
    std::array<float, 3> spacings;
    for (std::size_t layer = 0; layer < 3; ++layer) spacings[layer] = 3.6f * float(s.size) * float(s.diameter(layer));
    auto sourceAt = [&](float x, float y) { return sample(source, x * scale - .5, source.height - y * scale - .5); };
    auto radiance = [&](float x, float y) { return max(straight(sourceAt(x / pitch, y / pitch)), 0); };
    // 命中數是有限整數；每層的吸收與透射可先算好，數值與逐點呼叫 exp 相同。
    std::array<std::array<V, maximumHits + 1>, 3> absorbed;
    std::array<double, maximumHits + 1> transmitted;
    for (int hits = 0; hits <= maximumHits; ++hits) {
        for (int layer = 0; layer < 3; ++layer) {
            absorbed[std::size_t(layer)][std::size_t(hits)] = V(1) - exp(s.depth(std::size_t(layer)) * -double(hits));
        }
        transmitted[std::size_t(hits)] = std::exp(-.70 * double(hits));
    }
    const V reflection = s.single ? V(std::min(.65 * std::exp(.5 - s.base), 1.)) : min(V(.65,.16,.035) * exp(V(1,1.8,2.5) * (.5 - s.base)), 1);
    const float spread = float(s.spread);
    // 一列網格的顆粒，依格號與格內次序排列。
    auto grain_row = [&](int gy, uint32_t seed, float spacing, int firstCell, int lastCell) {
        std::vector<Grain> grains;
        for (int gx = firstCell; gx <= lastCell; ++gx) {
            auto key = cell(gx, gy, seed);
            float group = uniform(cell(int(std::floor(float(gx) / 5)), int(std::floor(float(gy) / 5)), seed));
            int count = poisson(key, 1.2f + (.9f + .6f * group - 1.2f) * float(s.clumping));
            for (int j = 0; j < count; ++j) {
                auto h = hash(key ^ uint32_t(j + 1) * 0x63d83595U);
                float centerX = (gx + uniform(h)) * spacing, centerY = (gy + uniform(h ^ 0xa511e9b3U)) * spacing;
                float radius = (.25f + .10f * uniform(h ^ 0x3c6ef372U)) * spacing;
                if (spread > .0001f) radius *= std::exp(spread * (2 * uniform(h ^ 0x91e10da5U) - 1)) / std::sqrt(std::sinh(2 * spread) / (2 * spread));
                float angle = 6.2831853f * uniform(h ^ 0xbb67ae85U);
                // 六角形的外接圓半徑就是 radius；略放大只為篩選候選取樣點，是否命中仍由原判斷式決定。
                grains.push_back({(radiance(centerX, centerY) + radiance(centerX + radius * .5f, centerY) + radiance(centerX - radius * .5f, centerY)) / 3,
                    centerX, centerY, std::cos(angle), std::sin(angle), .8660254f * radius, radius * 1.001f + .001f * pitch});
            }
        }
        return grains;
    };
    auto cellOf = [](float position, float spacing) { return int(std::floor(position / spacing)); };
    // 每個像素左右各一個子取樣；水平位置全部影像列共用。
    std::vector<float> columns(2 * s.width);
    for (std::size_t x = 0; x < s.width; ++x) {
        const float px = (float(x) + .5f) * pitch;
        columns[2 * x] = px + -.25f * pitch;
        columns[2 * x + 1] = px + .25f * pitch;
    }
    // 每帶約六格高：相鄰帶只重算邊界格，各執行緒的暫存也維持固定上限。
    const auto bandRows = std::size_t(std::clamp(6 * spacings[1] / pitch, 1.f, 64.f));
    const auto bands = (s.height + bandRows - 1) / bandRows;
    parallel_rows(bands, s.width * bandRows, [&](std::size_t band) {
        const std::size_t begin = band * bandRows, end = std::min(s.height, begin + bandRows);
        std::array<int, 3> lowests;
        std::array<std::vector<std::vector<Grain>>, 3> layers;
        for (uint32_t layer = 0; layer < 3; ++layer) {
            const float spacing = spacings[layer];
            const int lowest = cellOf((float(s.height - (end - 1)) - .5f) * pitch - .25f * pitch, spacing) - 1,
                      highest = cellOf((float(s.height - begin) - .5f) * pitch + .25f * pitch, spacing) + 1;
            const int firstCell = cellOf(columns.front(), spacing) - 1, lastCell = cellOf(columns.back(), spacing) + 1;
            lowests[layer] = lowest;
            layers[layer].reserve(std::size_t(highest - lowest) + 1);
            for (int gy = lowest; gy <= highest; ++gy)
                layers[layer].push_back(grain_row(gy, frame ^ (0x243f6a88U + layer * 0x9e3779b9U), spacing, firstCell, lastCell));
        }
        struct Exposed { Pixel original; V incident, total; double opacity; };
        struct Ray { V remaining; double throughput; };
        struct Footprint { V light; std::size_t hits; };
        std::vector<Exposed> line(s.width);
        std::vector<Ray> rays(columns.size());
        std::vector<Footprint> footprints(columns.size());
        for (std::size_t y = begin; y < end; ++y) {
            for (std::size_t x = 0; x < s.width; ++x) {
                const auto original = sourceAt(float(x) + .5f, float(s.height - y) - .5f);
                line[x] = {original, max(straight(original), 0), V(0), 0};
            }
            const float py = (float(s.height - y) - .5f) * pitch;
            for (const float offset : {-.25f, .25f}) {
                const float qy = py + offset * pitch;
                for (std::size_t x = 0; x < s.width; ++x) rays[2 * x] = rays[2 * x + 1] = {line[x].incident, 1};
                for (std::size_t layer = 0; layer < 3; ++layer) {
                    const auto row = std::size_t(cellOf(qy, spacings[layer]) - 1 - lowests[layer]);
                    // 由顆粒找出它蓋到的取樣點。顆粒半徑小於一格，只需鄰近三列；依列、格、格內次序走訪，
                    // 因此每個取樣點累加受光的順序與逐點搜尋鄰近九格相同。
                    std::fill(footprints.begin(), footprints.end(), Footprint{V(0), 0});
                    for (std::size_t cy = 0; cy < 3; ++cy) for (const auto &grain : layers[layer][row + cy]) {
                        const float dy = qy - grain.y;
                        if (std::abs(dy) > grain.reach) continue;
                        const double step = .5 * pitch;
                        const long first = std::max(0L, long(std::floor((double(grain.x) - grain.reach) / step - .5))),
                                   last = std::min(long(columns.size()) - 1, long(std::ceil((double(grain.x) + grain.reach) / step - .5)));
                        const float sy = grain.sine * dy, cosineY = grain.cosine * dy;
                        for (long i = first; i <= last; ++i) {
                            const float dx = columns[std::size_t(i)] - grain.x, rx = grain.cosine * dx + sy, ry = -grain.sine * dx + cosineY;
                            const float edge = std::max({std::abs(rx), std::abs(.5f * rx + .8660254f * ry), std::abs(-.5f * rx + .8660254f * ry)});
                            if (edge <= grain.limit) { auto &footprint = footprints[std::size_t(i)]; footprint.light += grain.light; ++footprint.hits; }
                        }
                    }
                    // 沒有命中時吸收為零、透射為一，數值不變。
                    for (std::size_t i = 0; i < rays.size(); ++i) if (const auto hits = footprints[i].hits) {
                        rays[i].throughput *= transmitted[hits];
                        rays[i].remaining -= min(rays[i].remaining, footprints[i].light / double(hits)) *
                            (layered ? V(1) - exp(s.depth(layer) * (-double(hits) * s.capture(layer, line[i / 2].incident))) : absorbed[layer][hits]);
                    }
                }
                for (std::size_t i = 0; i < rays.size(); ++i) {
                    auto &exposed = line[i / 2];
                    exposed.total += exposed.incident - rays[i].remaining;
                    exposed.opacity += 1 - rays[i].throughput;
                }
            }
            for (std::size_t x = 0; x < s.width; ++x) {
                const auto &[original, incident, total, opacity] = line[x];
                auto &c = captured.pixels[y * s.width + x];
                if (!(original.a > 0)) { c = {0,0,0,0}; continue; }
                c = pixel((layered ? total * s.gain(incident) : total) * (.25 * original.a), float(opacity * .25 * original.a));
                if (!reflects) continue;
                const double gate = smooth(s.threshold, s.threshold + .25, dot(incident, w));
                bounced.pixels[y * s.width + x] = pixel(max(rgb(original) - rgb(c), 0) * reflection * (s.halo * gate), original.a);
            }
        }
    });
    if (reflects) spread_halation(bounced, s);
    const ToneMasks masks(source);
    const double absorption = s.absorption();
    auto composite = [&](Pixel &p, const std::array<float, 3> &mask, Pixel c, Pixel reflected) {
        const V light = reflects ? rgb(reflected) : V(0), weights = max(V(mask[0], mask[1], mask[2]), 0), color = straight(p);
        const double amount = dot(weights, s.amounts) / std::max(weights.x + weights.y + weights.z, 1e-6);
        const double fraction = p.a > 0 ? std::clamp(double(c.a / p.a), 0., 1.) : 0, peak = std::max({color.x, color.y, color.z});
        const double grain = amount * .35 / std::max(1., peak);
        double coverage = fraction / absorption;
        // 光環的顆粒對比跟影像相同，平均亮度不變；依據見 PhotoFilmHalation.swift。
        if (s.even > 0) coverage += (1 + (coverage - 1) * grain - coverage) * s.even;
        p = pixel((s.separation > 0 ? rgb(p) + (rgb(c) / absorption - rgb(p)) * min(s.gains * grain, 1) : mix(rgb(p), rgb(c) / absorption, grain)) + light * coverage, p.a);
    };
    if (s.scale < 1) {
        const LanczosRows capturedRows(captured, s.scale, true);
        std::optional<LanczosRows> bouncedRows;
        if (reflects) bouncedRows.emplace(bounced, s.scale, true);
        // 保持左下物理原點；奇數尺寸的進位只裁掉上緣與右緣。縮回的影像逐帶取得後直接合成。
        const std::size_t width = capturedRows.width(), skipped = capturedRows.height() - source.height;
        constexpr std::size_t height = 32;
        parallel_rows((source.height + height - 1) / height, source.width * height, [&](std::size_t index) {
            const std::size_t begin = index * height, end = std::min(source.height, begin + height);
            std::vector<Pixel> capturedBand((end - begin) * width), bouncedBand(reflects ? (end - begin) * width : 0);
            capturedRows.read(begin + skipped, end + skipped, capturedBand.data());
            if (reflects) bouncedRows->read(begin + skipped, end + skipped, bouncedBand.data());
            ToneMasks::Reader reader(masks);
            for (std::size_t y = begin; y < end; ++y) {
                Pixel *row = source.pixels.data() + y * source.width;
                const auto *mask = reader.read(y, row, source.width);
                for (std::size_t x = 0, i = (y - begin) * width; x < source.width; ++x, ++i)
                    composite(row[x], mask[x], capturedBand[i], reflects ? bouncedBand[i] : Pixel{});
            }
        });
    } else {
        const Resampled capturedAt(captured, source.width, source.height), bouncedAt(bounced, source.width, source.height);
        parallel_bands(source.height, source.width, [&](std::size_t begin, std::size_t end) {
            ToneMasks::Reader reader(masks);
            for (std::size_t y = begin; y < end; ++y) {
                Pixel *row = source.pixels.data() + y * source.width;
                const auto *mask = reader.read(y, row, source.width);
                for (std::size_t x = 0; x < source.width; ++x) composite(row[x], mask[x], capturedAt(x, y), bouncedAt(x, y));
            }
        });
    }
    return source;
}
Image emulsion(Image source, const Effects &e, const Json &adjustment, double strength, bool mono, bool preview, bool live, const Profile *profile) {
    const StorageFog fog(e, strength, profile);
    if (fog.active) update_pixels(source, [&](Pixel &p, std::size_t) { p = pixel(rgb(p) + fog.light * p.a, p.a); });
    if (const LightLeak leak(e, strength, profile, source.width, source.height); leak.active)
        parallel_rows(source.height, source.width, [&](std::size_t y) {
            Pixel *row = source.pixels.data() + y * source.width;
            for (std::size_t x = 0; x < source.width; ++x)
                row[x] = pixel(rgb(row[x]) + leak.light * (leak.level(x + .5, double(source.height - y) - .5) * row[x].a), row[x].a);
        });
    source = capture_grain(std::move(source), e, adjustment, strength, mono, preview, live, profile);
    if (fog.balances()) update_pixels(source, [&](Pixel &p, std::size_t) { p = pixel(rgb(p) * fog.gain + fog.offset * p.a, p.a); });
    if (profile && profile->second_exposure && strength > 0) {
        // 顯影中途的第二次曝光；公式見 PhotoFilmSecondExposure.swift。
        const auto [light, threshold, power, scatter, reach] = *profile->second_exposure;
        const V w(.2126729, .7151522, .0721750);
        const double sigma = double(std::max(source.width, source.height)) * reach / visible_width(e), amount = light * std::min(1., strength);
        std::vector<float> scratch;
        const BlurredAlpha coverage(scratch, source, sigma);
        // 只模糊亮度；所有列讀完才開始寫回，因此可以直接改寫來源。
        gaussian_channel(scratch, source.width, source.height, sigma, [&](std::size_t y, float *out) {
            const Pixel *row = source.pixels.data() + y * source.width;
            for (std::size_t x = 0; x < source.width; ++x) out[x] = float(dot(rgb(row[x]), w));
        }, [&](std::size_t y, const float *around) {
            Pixel *row = source.pixels.data() + y * source.width;
            for (std::size_t x = 0; x < source.width; ++x) {
                if (!(row[x].a > 0)) { row[x] = {0, 0, 0, 0}; continue; }
                const double own = dot(rgb(row[x]), w) / row[x].a, near = around[x] / std::max(double(coverage[y * source.width + x]), 1e-4),
                             level = std::max(own + (near - own) * scatter, 0.);
                row[x] = pixel(rgb(row[x]) + V(amount * std::exp(-std::pow(level / threshold, power)) * row[x].a), row[x].a);
            }
        });
    }
    return source;
}
} // namespace photocore::film_cpu
