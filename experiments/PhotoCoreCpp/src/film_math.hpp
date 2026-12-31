#pragma once
#include "photocore/core.hpp"
#include "parallel_rows.hpp"
#include <algorithm>
#include <array>
#include <cmath>
#include <functional>
#include <stdexcept>
#include <vector>

namespace photocore::film_cpu {
struct V {
    double x = 0, y = 0, z = 0;
    V() = default;
    V(double a) : x(a), y(a), z(a) {}
    V(double a, double b, double c) : x(a), y(b), z(c) {}
    double &operator[](int i) {
        return i == 0 ? x : (i == 1 ? y : z);
    }
    double operator[](int i) const {
        return i == 0 ? x : (i == 1 ? y : z);
    }
};
inline V operator+(V a, V b) {
    return {a.x + b.x, a.y + b.y, a.z + b.z};
}
inline V operator-(V a, V b) {
    return {a.x - b.x, a.y - b.y, a.z - b.z};
}
inline V operator-(V a) {
    return {-a.x, -a.y, -a.z};
}
inline V operator*(V a, V b) {
    return {a.x * b.x, a.y * b.y, a.z * b.z};
}
inline V operator/(V a, V b) {
    return {a.x / b.x, a.y / b.y, a.z / b.z};
}
inline V &operator+=(V &a, V b) {
    a = a + b;
    return a;
}
inline V &operator-=(V &a, V b) {
    a = a - b;
    return a;
}
inline V &operator*=(V &a, V b) {
    a = a * b;
    return a;
}
inline V &operator/=(V &a, V b) {
    a = a / b;
    return a;
}
inline double dot(V a, V b) {
    return a.x * b.x + a.y * b.y + a.z * b.z;
}
inline V cross(V a, V b) {
    return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x};
}
inline V map(V a, double (*f)(double)) {
    return {f(a.x), f(a.y), f(a.z)};
}
inline V max(V a, V b) {
    return {std::max(a.x, b.x), std::max(a.y, b.y), std::max(a.z, b.z)};
}
inline V min(V a, V b) {
    return {std::min(a.x, b.x), std::min(a.y, b.y), std::min(a.z, b.z)};
}
inline V clamp(V a, V lo, V hi) {
    return min(max(a, lo), hi);
}
inline V exp(V a) {
    return map(a, std::exp);
}
inline V log(V a) {
    return map(a, std::log);
}
inline V log2(V a) {
    return map(a, std::log2);
}
inline V log10(V a) {
    return map(a, std::log10);
}
inline V pow(V a, double p) {
    return {std::pow(a.x, p), std::pow(a.y, p), std::pow(a.z, p)};
}
inline V mix(V a, V b, double t) {
    return a + (b - a) * t;
}
inline double smooth(double a, double b, double x) {
    const double t = std::clamp((x - a) / (b - a), 0., 1.);
    return t * t * (3 - 2 * t);
}
inline V rgb(Pixel p) {
    return {p.r, p.g, p.b};
}
inline V straight(Pixel p) {
    return p.a > 0 ? rgb(p) / p.a : V(0);
}
inline Pixel pixel(V v, float a = 1) {
    return {float(v.x), float(v.y), float(v.z), a};
}
constexpr std::array<double, 3> luminance{.21263900587151027, .7151686787677559, .07219231536073371};
const V w{.2126, .7152, .0722}, exact_w{luminance[0], luminance[1], luminance[2]};
using Matrix = std::array<V, 3>;
inline V multiply(const Matrix &m, V v) {
    return {dot(m[0], v), dot(m[1], v), dot(m[2], v)};
}
template <class Function> Image transform(const Image &in, const Function &fn) {
    Image out(in.width, in.height);
    parallel_rows(in.height, in.width, [&](std::size_t y) {
        for (std::size_t x = 0; x < in.width; ++x)
            out.pixels[y * in.width + x] = fn(in.pixels[y * in.width + x], x, y);
    });
    return out;
}
// 僅限每個輸出依賴自己的輸入像素；鄰域濾波仍使用獨立來源。
template <class Function> Image transform_owned(Image in, const Function &fn) {
    parallel_rows(in.height, in.width, [&](std::size_t y) {
        for (std::size_t x = 0; x < in.width; ++x)
            in.pixels[y * in.width + x] = fn(in.pixels[y * in.width + x], x, y);
    });
    return in;
}
// 就地更新各自獨立的像素；函式取得像素與索引，不可讀取同一影像的其他像素。
template <class Function> void update_pixels(Image &image, const Function &fn) {
    parallel_rows(image.height, image.width, [&](std::size_t y) {
        for (std::size_t i = y * image.width, end = i + image.width; i < end; ++i)
            fn(image.pixels[i], i);
    });
}
// 分帶處理獨立影像列。同一帶由同一執行緒依序完成，可共用列暫存；
// 各步驟分別走完一列，相鄰像素的運算仍能重疊執行，又不必保存整張中間影像。
template <class Function> void parallel_bands(std::size_t height, std::size_t width, const Function &fn) {
    constexpr std::size_t band = 16;
    parallel_rows((height + band - 1) / band, width * band, [&](std::size_t index) { fn(index * band, std::min(height, (index + 1) * band)); });
}
inline Image expose_rows(Image image, const Exposure &settings) {
    parallel_rows(image.height, image.width, [&](std::size_t y) {
        apply_exposure(image.pixels.data() + y * image.width, image.width, settings);
    });
    return image;
}
// 高斯權重是像素寬度內的積分，會額外加寬；傳回積分後變異數恰為 sigma² 的寬度（像素）。與 PhotoFilmSharpness.pixelWidth 同步。
inline double pixel_width(double sigma) {
    const auto variance = [](double width) {
        const double scale = width * std::sqrt(2.);
        double sum = 0;
        for (int k = 1; k <= std::max(1, int(std::ceil(4 * width))); ++k)
            sum += k * k * (std::erf((k + .5) / scale) - std::erf((k - .5) / scale));
        return sum;
    };
    double low = 0, high = sigma + .3;
    for (int i = 0; i < 30; ++i) {
        const double middle = (low + high) / 2;
        (variance(middle) < sigma * sigma ? low : high) = middle;
    }
    return high;
}
// 對稱核心由中心往外的權重，CPU 與 Vulkan 共用。每個權重是高斯在該像素寬度內的面積，與 Core Image 相同。只取像素中心會讓小半徑的擴散偏弱：
// 半徑 0.5 像素時中心權重為 0.79，面積積分則為 0.68。
inline std::vector<double> gaussian_weights(double sigma) {
    if (!std::isfinite(sigma) || sigma > 10000)
        throw std::invalid_argument("模糊半徑不合法");
    const int radius = std::max(1, int(std::ceil(4 * sigma)));
    std::vector<double> weights(std::size_t(radius) + 1);
    const auto below = [&](double x) { return std::erf(x / (sigma * std::sqrt(2.))); };
    double total = 0;
    for (int i = 0; i <= radius; ++i) {
        weights[std::size_t(i)] = below(i + .5) - below(i - .5);
        total += weights[std::size_t(i)] * (i ? 2 : 1);
    }
    for (auto &v : weights)
        v /= total;
    return weights;
}
Image gaussian(Image in, double sigma, bool clamp_edges = true);
// 單一通道的 Gaussian，數值與 gaussian 的同一通道逐位元一致。read(y, 輸出) 提供一列來源，write(y, 結果) 收下一列結果。
// 所有列都讀完才開始寫回，來源與結果可以是同一張影像；scratch 只有一個通道平面，可供多個通道重複使用。
using ReadRow = std::function<void(std::size_t, float *)>;
using WriteRow = std::function<void(std::size_t, const float *)>;
// 對稱核心一次累加一小段連續取樣；每個輸出的加總順序與逐點計算相同，只讓編譯器能同時處理數個輸出。
// RGB 先轉倍精度再相加，alpha 先以單精度相加；兩者保留原有的捨入位置。
template <bool Alpha = false, class Row> void convolve_line(float *out, std::size_t count, const std::vector<double> &weights, const Row &row) {
    constexpr std::size_t lanes = 16;
    const float *center = row(0);
    for (std::size_t x = 0; x < count; x += lanes) {
        const std::size_t n = std::min(lanes, count - x);
        std::array<double, lanes> sum{};
        auto accumulate = [&](std::size_t width) {
            for (std::size_t k = 0; k < width; ++k) sum[k] = center[x + k] * weights[0];
            for (std::size_t i = 1; i < weights.size(); ++i) {
                const float *a = row(-long(i)) + x, *b = row(long(i)) + x;
                const double weight = weights[i];
                for (std::size_t k = 0; k < width; ++k) {
                    if constexpr (Alpha) sum[k] += double(a[k] + b[k]) * weight;
                    else sum[k] += (double(a[k]) + double(b[k])) * weight;
                }
            }
        };
        if (n == lanes) accumulate(lanes);
        else accumulate(n);
        for (std::size_t k = 0; k < n; ++k) out[x + k] = float(sum[k]);
    }
}
void gaussian_channel(std::vector<float> &scratch, std::size_t width, std::size_t height, double sigma,
                      const ReadRow &read, const WriteRow &write, bool clamp_edges = true, bool alpha = false);
// 模糊後的 alpha。完全不透明的影像各處相同，只計算並保存一個值。
class BlurredAlpha {
    std::vector<float> plane_;
public:
    BlurredAlpha() = default;
    BlurredAlpha(std::vector<float> &scratch, const Image &image, double sigma);
    float operator[](std::size_t i) const { return plane_.size() == 1 ? plane_[0] : plane_[i]; }
};
// RGB 逐通道濾波並就地混合；mix(原值, 模糊值) 傳回該通道的新值。
template <class Function> void gaussian_mix(Image &image, double sigma, bool clamp_edges, const Function &mix_channel) {
    std::vector<float> scratch;
    for (float Pixel::*channel : {&Pixel::r, &Pixel::g, &Pixel::b})
        gaussian_channel(scratch, image.width, image.height, sigma, [&](std::size_t y, float *out) {
            const Pixel *row = image.pixels.data() + y * image.width;
            for (std::size_t x = 0; x < image.width; ++x) out[x] = row[x].*channel;
        }, [&](std::size_t y, const float *blurred) {
            Pixel *row = image.pixels.data() + y * image.width;
            for (std::size_t x = 0; x < image.width; ++x) row[x].*channel = float(mix_channel(double(row[x].*channel), double(blurred[x])));
        }, clamp_edges);
}
Image resize_lanczos(const Image &in, double scale, bool clamp_edges = false);
// 把縮小結果限制在原圖鄰近像素的範圍內。RAW 的亮部可達白點的數倍，Lanczos 會在亮點旁留下黑邊。
Image limit_to_source(Image reduced, const Image &source);
// 分段取得 Lanczos 縮圖的影像列，數值與 resize_lanczos 相同；scale 必須小於 1，in 須活得比本物件久。
class LanczosRows {
    struct TapSet {
        long start;
        std::vector<double> weights;
        double total = 0;
    };
    Image reduced_{1, 1}; // 縮小超過一半時，先逐次減半的結果
    const Image *source_;
    bool clamp_edges_;
    std::size_t width_, height_, skipped_;
    std::vector<TapSet> columns_, rows_;
public:
    LanczosRows(const Image &in, double scale, bool clamp_edges);
    LanczosRows(const LanczosRows &) = delete;
    LanczosRows &operator=(const LanczosRows &) = delete;
    std::size_t width() const { return width_; }
    std::size_t height() const { return height_; }
    // 寫出 [begin, end) 列，每列 width() 個像素。
    void read(std::size_t begin, std::size_t end, Pixel *output) const;
};
V bilinear(const Image &in, double x, double y);
V fit_chroma(V rgb, double y);
V lab_luminance(V rgb, double y, double scale);
} // namespace photocore::film_cpu
