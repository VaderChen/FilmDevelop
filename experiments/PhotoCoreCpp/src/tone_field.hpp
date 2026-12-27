#pragma once
#include "film_math.hpp"

namespace photocore::film_cpu {
// 每欄／每列的線性取樣位置只算一次；權重沿用原生取樣器的 8-bit 精度。
struct AxisTap { std::size_t first, second; double fraction; };
inline std::vector<AxisTap> axis_taps(std::size_t extent, std::size_t count) {
    std::vector<AxisTap> taps(count);
    for (std::size_t i = 0; i < count; ++i) {
        const double position = (i + .5) * extent / count - .5;
        const long k = long(std::floor(position));
        taps[i] = {std::size_t(std::clamp(k, 0L, long(extent) - 1)), std::size_t(std::clamp(k + 1, 0L, long(extent) - 1)),
                   std::floor((position - k) * 256 + .5) / 256};
    }
    return taps;
}
// 將影像視為目標尺寸逐點取樣；數值與先放大成整張影像相同，但不必保存放大結果。
class Resampled {
    const Image &source_;
    std::vector<AxisTap> columns_, rows_;
public:
    Resampled(const Image &source, std::size_t width, std::size_t height)
        : source_(source), columns_(axis_taps(source.width, width)), rows_(axis_taps(source.height, height)) {}
    Pixel operator()(std::size_t x, std::size_t y) const {
        const auto &row = rows_[y], &column = columns_[x];
        const Pixel *upper = source_.pixels.data() + row.first * source_.width, *lower = source_.pixels.data() + row.second * source_.width;
        const auto &a = upper[column.first], &b = upper[column.second], &c = lower[column.first], &d = lower[column.second];
        const double fx = column.fraction, fy = row.fraction;
        return pixel(mix(mix(rgb(a), rgb(b), fx), mix(rgb(c), rgb(d), fx), fy),
                     float((a.a + (b.a - a.a) * fx) * (1 - fy) + (c.a + (d.a - c.a) * fx) * fy));
    }
};
// 自引導濾波。斜率與截距只存在縮小影像上，全解析度的係數逐像素內插，不必另存整張影像。
// 每一步仍先轉為單精度再往下算，捨入位置與保存中間影像時相同。
template <std::size_t N> class GuidedField {
public:
    using Value = std::array<float, N>;
    // signal(i) 傳回來源第 i 個像素的訊號；只會讀取縮小影像所需的取樣點。
    template <class Signal> GuidedField(std::size_t width, std::size_t height, double epsilon, const Signal &signal) {
        const double scale = std::min(.5, 256. / std::min(width, height));
        width_ = std::size_t(std::max(1L, std::lround(width * scale)));
        height_ = std::size_t(std::max(1L, std::lround(height * scale)));
        const int radius = int(std::round(std::clamp(double(std::min(width_, height_)) / 32, 2., 8.)));
        std::vector<Value> mean(width_ * height_), square(width_ * height_);
        const auto columns = axis_taps(width, width_), rows = axis_taps(height, height_);
        parallel_rows(height_, width_ * 4, [&](std::size_t y) {
            const auto &row = rows[y];
            for (std::size_t x = 0; x < width_; ++x) {
                const auto &column = columns[x];
                const Value a = signal(row.first * width + column.first), b = signal(row.first * width + column.second),
                            c = signal(row.second * width + column.first), d = signal(row.second * width + column.second);
                const std::size_t i = y * width_ + x;
                for (std::size_t n = 0; n < N; ++n) {
                    const float value = interpolate(a[n], b[n], c[n], d[n], column.fraction, row.fraction);
                    mean[i][n] = value;
                    square[i][n] = float(double(value) * value);
                }
            }
        });
        box(mean, radius);
        box(square, radius);
        for (std::size_t i = 0; i < mean.size(); ++i) for (std::size_t n = 0; n < N; ++n) {
            const double m = mean[i][n], variance = std::max(square[i][n] - m * m, 0.), slope = variance / (variance + epsilon);
            mean[i][n] = float(slope);
            square[i][n] = float(m * (1 - slope));
        }
        box(mean, radius);
        box(square, radius);
        coefficients_.resize(mean.size());
        for (std::size_t i = 0; i < mean.size(); ++i) coefficients_[i] = {mean[i], square[i]};
        columns_ = axis_taps(width_, width);
        rows_ = axis_taps(height_, height);
    }
    // 逐列讀取濾波結果。水平內插在相鄰影像列之間重複使用，因此每個執行緒各用一個讀取器。
    class Reader {
        const GuidedField &field_;
        struct Line { std::size_t row = std::size_t(-1); std::vector<double> slope, intercept; };
        std::array<Line, 2> lines_;
        const Line &line(std::size_t row) {
            auto &line = lines_[row % 2];
            if (line.row == row) return line;
            const std::size_t width = field_.columns_.size();
            line.row = row;
            line.slope.resize(width * N);
            line.intercept.resize(width * N);
            const Coefficients *values = field_.coefficients_.data() + row * field_.width_;
            for (std::size_t x = 0; x < width; ++x) {
                const auto &column = field_.columns_[x];
                const auto &a = values[column.first], &b = values[column.second];
                for (std::size_t n = 0; n < N; ++n) {
                    line.slope[x * N + n] = a.slope[n] + (double(b.slope[n]) - a.slope[n]) * column.fraction;
                    line.intercept[x * N + n] = a.intercept[n] + (double(b.intercept[n]) - a.intercept[n]) * column.fraction;
                }
            }
            return line;
        }
    public:
        explicit Reader(const GuidedField &field) : field_(field) {}
        // values 傳入該列的訊號，並就地換成濾波結果。
        void read(std::size_t y, Value *values) {
            const auto &row = field_.rows_[y];
            const Line &upper = line(row.first), &lower = line(row.second);
            const double *slopeA = upper.slope.data(), *slopeB = lower.slope.data(),
                         *interceptA = upper.intercept.data(), *interceptB = lower.intercept.data(), fy = row.fraction;
            float *out = values->data();
            for (std::size_t i = 0, count = upper.slope.size(); i < count; ++i) {
                const float slope = float(slopeA[i] + (slopeB[i] - slopeA[i]) * fy), intercept = float(interceptA[i] + (interceptB[i] - interceptA[i]) * fy);
                out[i] = float(double(out[i]) * slope + intercept);
            }
        }
    };
private:
    struct Coefficients { Value slope, intercept; };
    std::size_t width_, height_;
    std::vector<Coefficients> coefficients_;
    std::vector<AxisTap> columns_, rows_;

    static float interpolate(double a, double b, double c, double d, double fx, double fy) {
        const double upper = a + (b - a) * fx, lower = c + (d - c) * fx;
        return float(upper + (lower - upper) * fy);
    }
    // 整列一起累加；每個輸出的加總順序與逐點走訪視窗相同。
    void box(std::vector<Value> &values, int radius) const {
        std::vector<Value> scratch(values.size());
        const std::size_t count = width_ * N;
        auto average = [&](Value *out, const auto &row) {
            std::vector<double> sum(count);
            for (int i = -radius; i <= radius; ++i) {
                const float *in = row(i);
                for (std::size_t k = 0; k < count; ++k) sum[k] += in[k];
            }
            float *output = out->data();
            for (std::size_t k = 0; k < count; ++k) output[k] = float(sum[k] / (2 * radius + 1));
        };
        parallel_rows(height_, width_, [&](std::size_t y) {
            const Value *line = values.data() + y * width_;
            std::vector<Value> padded(width_ + 2 * std::size_t(radius));
            for (std::size_t x = 0; x < padded.size(); ++x)
                padded[x] = line[std::clamp(long(x) - radius, 0L, long(width_) - 1)];
            average(scratch.data() + y * width_, [&](int offset) { return padded[std::size_t(radius + offset)].data(); });
        });
        parallel_rows(height_, width_, [&](std::size_t y) {
            average(values.data() + y * width_, [&](int offset) {
                return scratch[std::size_t(std::clamp(long(y) + offset, 0L, long(height_) - 1)) * width_].data();
            });
        });
    }
};
// 暗部／中調／亮部權重。建構時只留下縮小的導向係數，讀取時由來源像素即時求得權重。
class ToneMasks {
    using Field = GuidedField<3>;
    Field field_;
    static Field::Value raw(Pixel p) {
        if (!(p.a > 0)) return {0, 0, 0};
        const double z = std::log2(std::max(dot(straight(p), w), 1e-6) / .18), n = z / (z < 0 ? .65 : 1.35);
        const V v(1 - smooth(-1.55, 0, z), std::exp2(-.5 * n * n), smooth(.55, 2.55, z));
        const V normalized = v / std::max(v.x + v.y + v.z, .0001);
        return {float(normalized.x), float(normalized.y), float(normalized.z)};
    }
public:
    explicit ToneMasks(const Image &source)
        : field_(source.width, source.height, .0008, [&](std::size_t i) { return raw(source.pixels[i]); }) {}
    // 逐列讀取權重；source 必須是建構時該列的像素。
    class Reader {
        typename Field::Reader field_;
        std::vector<Field::Value> row_;
    public:
        explicit Reader(const ToneMasks &masks) : field_(masks.field_) {}
        const Field::Value *read(std::size_t y, const Pixel *source, std::size_t width) {
            row_.resize(width);
            for (std::size_t x = 0; x < width; ++x) row_[x] = raw(source[x]);
            field_.read(y, row_.data());
            return row_.data();
        }
    };
};
} // namespace photocore::film_cpu
