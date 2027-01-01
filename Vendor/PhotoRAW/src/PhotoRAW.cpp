#include "PhotoRAW.h"
#include "RasterOutput.hpp"
#include "OptimizedMapping.hpp"
#include "HighlightRecovery.hpp"
#include <map>
#include <mutex>
#include <algorithm>
#include <cmath>
#include <cstring>
#include <ctime>
#include <fstream>
#include <sstream>

namespace {
std::mutex decoderMutex;
thread_local std::string lastError;
struct Mapping {
    ColorMapping reference;
    OptimizedMapping optimized;
    explicit Mapping(const std::filesystem::path& p): reference(p), optimized(reference) {}
};
std::map<std::filesystem::path, std::unique_ptr<Mapping>> mappings;
void checked(int error) { if(error) throw std::runtime_error(libraw_strerror(error)); }
// 電影機與空拍機的 DNG 會刻意壓低記錄值，並以 BaselineExposure 註明該補回幾級；
// 不補就會整片過暗。小於一級屬於廠商微調，維持既有亮度，負值也不處理，以免高光變灰。
double developed_gain(const LibRaw& raw, int rendering, bool mapped) {
    if (rendering == PHOTO_RAW_RENDERING_LEGACY) return 1;
    const double ev = raw.imgdata.idata.dng_version && !mapped
        ? raw.imgdata.color.dng_levels.baseline_exposure : 0;
    return std::isfinite(ev) && ev >= 1 && ev <= 6 ? std::exp2(ev) : 1;
}
// 各廠把感光元件的飽和點放在不同亮度；系統顯影會補回這個固定差距，LibRaw 不會。
// 依序採用：量測過的機型、DNG 標示的 BaselineExposure、同品牌的代表值、零。
double camera_exposure(const LibRaw& raw, const std::filesystem::path& directory) {
    std::ifstream table(directory / "exposure.tsv");
    if (!table) throw std::runtime_error("Cannot read camera exposure table");
    const std::string make = raw.imgdata.idata.make, model = raw.imgdata.idata.model;
    double brand = 0;
    std::string line;
    while (std::getline(table, line)) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        if (line.empty() || line[0] == '#') continue;
        std::istringstream fields(line);
        std::string a, b; double ev = 0;
        if (!std::getline(fields, a, '\t') || !std::getline(fields, b, '\t') || !(fields >> ev) || !std::isfinite(ev) || std::abs(ev) > 2)
            throw std::runtime_error("Invalid camera exposure row");
        if (a != make) continue;
        if (b == model) return ev;
        if (b == "*") brand = ev;
    }
    const double tag = raw.imgdata.idata.dng_version ? raw.imgdata.color.dng_levels.baseline_exposure : -999;
    if (std::isfinite(tag) && std::abs(tag) <= 6) return tag;
    // 12 位元時代的 Canon 與 Nikon 沒有這段高光餘裕，不能套用現代機身的代表值。
    if ((make == "Canon" || make == "Nikon") && raw.imgdata.color.maximum <= 4095) return 0;
    return brand;
}
// DNG 的 DefaultCrop 若切掉明顯的邊（例如電影機的遮光區），照標示裁切；
// 只差幾個像素時保留完整畫面。結果以輸出方向表示。
// LibRaw 顯影半尺寸時會改寫寬高，因此由呼叫端傳入解碼前的感光範圍。
struct Area { int width, height; bool half; };
photoraw::Crop marked_crop(const LibRaw& raw, const Area& area) {
    const auto& s = raw.imgdata.sizes;
    const auto& c = s.raw_inset_crops[0];
    if (!raw.imgdata.idata.dng_version || !c.cwidth || !c.cheight || c.cleft == 0xffff || c.ctop == 0xffff) return {};
    const int x = int(c.cleft) - s.left_margin, y = int(c.ctop) - s.top_margin;
    const int width = c.cwidth, height = c.cheight;
    if (x < 0 || y < 0 || x + width > area.width || y + height > area.height) return {};
    if (width * 25 > area.width * 24 && height * 25 > area.height * 24) return {};
    const int scale = area.half ? 2 : 1, w = (area.width + scale - 1) / scale, h = (area.height + scale - 1) / scale;
    photoraw::Crop result{x / scale, y / scale, width / scale, height / scale};
    if (result.width < 16 || result.height < 16) return {};
    if (s.flip & 1) result.x = w - result.x - result.width;
    if (s.flip & 2) result.y = h - result.y - result.height;
    if (s.flip & 4) { std::swap(result.x, result.y); std::swap(result.width, result.height); }
    return result;
}
// 相機把 18% 灰記錄在比 0.18 低約 0.9 級的位置，留給高光；原片由相機曲線提亮回來。
// 線性影像不套這條曲線，因此在這裡對齊中灰，底片與其他風格才會從正確的曝光開始。
// 兩個數值是原片與線性影像在中灰的差距：一般相機 57 張的中位數 0.90（八成落在 0.87～0.93），
// 大幅補回曝光的影片與空拍 DNG 為 0.44～0.55。系統解碼器量到的結果相同。
constexpr double middleExposure = .9, footageMiddleExposure = .48;
void multiply(photoraw::Raster& linear, double ev) {
    if (ev == 0) return;
    const float gain = float(std::exp2(ev));
    auto* values = reinterpret_cast<float*>(linear.data());
    photoraw::parallel(size_t(linear.width) * linear.height, 4, [&](size_t begin, size_t end) {
        for (size_t i = begin; i < end; ++i) for (int c = 0; c < 3; ++c) values[i * 4 + c] *= gain;
    });
}
// 中間調照倍率加亮，超過轉折點後平滑收到 1；三個通道用同一比例，色相不變。
void apply_gain(photoraw::Raster& linear, double gain) {
    constexpr float knee = .5f;
    const float g = float(gain), peak = (g - knee) / (1 - knee), inverse = 1 / (peak * peak);
    auto* source = reinterpret_cast<float*>(linear.data());
    photoraw::parallel(size_t(linear.width) * linear.height, 4, [&](size_t begin, size_t end) {
        for (size_t i = begin; i < end; ++i) {
            float* pixel = source + i * 4;
            const float top = std::max({pixel[0], pixel[1], pixel[2]}) * g;
            float scale = g;
            if (top > knee) {
                const float t = (top - knee) / (1 - knee);
                scale = g * (knee + (1 - knee) * t * (1 + t * inverse) / (1 + t)) / top;
            }
            for (int c = 0; c < 3; ++c) pixel[c] = std::clamp(pixel[c] * scale, 0.f, 1.f);
        }
    });
}
}
extern "C" const char* photo_raw_error() { return lastError.c_str(); }
extern "C" int photo_raw_probe(const unsigned char* bytes, size_t length, PhotoRAWInfo* out) {
    if (!out) return -1;
    *out = {};
    try {
        if (!bytes || !length) throw std::runtime_error("Invalid RAW input");
        std::lock_guard<std::mutex> lock(decoderMutex);
        auto raw = std::make_unique<photoraw::CpuRaw>();
        checked(raw->open_buffer(const_cast<unsigned char*>(bytes), length));
        libraw_decoder_info_t decoder{};
        checked(raw->get_decoder_info(&decoder));
        out->supported = !(decoder.decoder_flags & LIBRAW_DECODER_UNSUPPORTED_FORMAT);
        out->dng = raw->imgdata.idata.dng_version != 0;
        out->mosaic = raw->imgdata.idata.filters != 0;
        out->width = raw->imgdata.sizes.width;
        out->height = raw->imgdata.sizes.height;
        if (raw->imgdata.sizes.flip & 4) std::swap(out->width, out->height);
        if (!out->width || !out->height) throw std::runtime_error("Invalid RAW dimensions");
        lastError.clear(); return 0;
    } catch (const std::exception& e) { lastError = e.what(); *out = {}; return -1; }
    catch (...) { lastError = "Unknown RAW probe error"; *out = {}; return -1; }
}
extern "C" int photo_raw_dimensions(const unsigned char* bytes, size_t length, int rendering, unsigned* width, unsigned* height) {
    if (!width || !height) return -1;
    *width = *height = 0;
    try {
        if (!bytes || !length) throw std::runtime_error("Invalid RAW input");
        std::lock_guard<std::mutex> lock(decoderMutex);
        auto raw = std::make_unique<photoraw::CpuRaw>();
        raw->imgdata.params.half_size = 0;
        raw->imgdata.params.user_flip = -1;
        checked(raw->open_buffer(const_cast<unsigned char*>(bytes), length));
        const Area area{raw->imgdata.sizes.width, raw->imgdata.sizes.height, false};
        checked(raw->adjust_sizes_info_only());
        *width = raw->imgdata.sizes.iwidth;
        *height = raw->imgdata.sizes.iheight;
        if (rendering != PHOTO_RAW_RENDERING_LEGACY)
            if (const auto crop = marked_crop(*raw, area); crop.width) { *width = crop.width; *height = crop.height; }
        if (!*width || !*height) throw std::runtime_error("Invalid RAW dimensions");
        lastError.clear(); return 0;
    } catch (const std::exception& e) { lastError = e.what(); *width = *height = 0; return -1; }
    catch (...) { lastError = "Unknown RAW dimensions error"; *width = *height = 0; return -1; }
}
extern "C" int photo_raw_metadata(const unsigned char* bytes, size_t length, PhotoRAWMetadata* out) {
    if(!out) return -1;
    *out = {};
    try {
        if(!bytes || !length) throw std::runtime_error("Invalid RAW input");
        std::lock_guard<std::mutex> lock(decoderMutex);
        auto raw = std::make_unique<photoraw::CpuRaw>();
        checked(raw->open_buffer(const_cast<unsigned char*>(bytes),length));
        const auto& data = raw->imgdata;
        out->width = data.sizes.width; out->height = data.sizes.height;
        // LibRaw 的三個翻轉位元對應 EXIF 1～8，輸出尺寸採顯示方向。
        constexpr unsigned orientations[]{1,2,4,3,5,8,6,7};
        out->orientation = data.sizes.flip >= 0 && data.sizes.flip < 8 ? orientations[data.sizes.flip] : 1;
        if(out->orientation >= 5) std::swap(out->width,out->height);
        out->iso = data.other.iso_speed; out->exposure = data.other.shutter;
        out->aperture = data.other.aperture; out->focal_length = data.other.focal_len;
        out->focal_length_35mm = data.lens.FocalLengthIn35mmFormat;
        auto copy = [](auto& destination,const auto& source){std::strncpy(destination,source,sizeof(destination)-1);};
        copy(out->make,data.idata.make); copy(out->model,data.idata.model);
        copy(out->lens_make,data.lens.LensMake); copy(out->lens,data.lens.Lens); copy(out->lens_serial,data.lens.LensSerial);
        if(data.other.timestamp > 0) {
            // EXIF 字串由 LibRaw 以本地時間解析；CIFF 在未定義 LOCALTIME 的
            // 共用建置中直接保留相機時鐘的秒數，須用 UTC 拆回原始年月日時。
            const bool ciff = length >= 14 && std::memcmp(bytes + 6, "HEAPCCDR", 8) == 0;
            const auto* captured = ciff ? std::gmtime(&data.other.timestamp) : std::localtime(&data.other.timestamp);
            if(captured) std::strftime(out->captured_at,sizeof(out->captured_at),"%Y:%m:%d %H:%M:%S",captured);
        }
        lastError.clear(); return 0;
    } catch(const std::exception& e) {lastError=e.what();*out={};return -1;}
    catch(...) {lastError="Unknown RAW metadata error";*out={};return -1;}
}
extern "C" int photo_raw_recover_highlights(const unsigned char* bytes, size_t length, float* rgba, int width, int height, size_t rowBytes, double gain) {
    try {
        if (!bytes || !length || !rgba || width < 64 || height < 64 || rowBytes < size_t(width) * 16 || rowBytes % sizeof(float) || !(gain > 0) || !std::isfinite(gain))
            throw std::runtime_error("Invalid highlight input");
        std::array<std::array<double, 3>, 3> matrix{};
        std::array<double, 3> balance{};
        {
            std::lock_guard<std::mutex> lock(decoderMutex);
            auto raw = std::make_unique<photoraw::CpuRaw>();
            checked(raw->open_buffer(const_cast<unsigned char*>(bytes), length));
            const auto& color = raw->imgdata.color;
            if (raw->imgdata.idata.colors != 3 || !(color.cam_mul[1] > 0)) { lastError.clear(); return 0; }
            double determinant = 0;
            for (int i = 0; i < 3; ++i) {
                balance[i] = color.cam_mul[i] / color.cam_mul[1];
                for (int j = 0; j < 3; ++j) matrix[i][j] = color.rgb_cam[i][j];
            }
            for (int i = 0; i < 3; ++i) determinant += matrix[0][i] * (matrix[1][(i + 1) % 3] * matrix[2][(i + 2) % 3] - matrix[1][(i + 2) % 3] * matrix[2][(i + 1) % 3]);
            if (!(std::abs(determinant) > 1e-3) || !std::isfinite(determinant)) { lastError.clear(); return 0; }
            for (double v : balance) if (!(v > .1 && v < 20)) { lastError.clear(); return 0; }
        }
        const bool changed = photoraw::HighlightRecovery(rgba, size_t(width), size_t(height), rowBytes / sizeof(float), matrix, balance, gain).apply();
        lastError.clear(); return changed ? 1 : 0;
    } catch (const std::exception& e) { lastError = e.what(); return -1; }
    catch (...) { lastError = "Unknown highlight error"; return -1; }
}
extern "C" void photo_raw_free(PhotoRAWPixels* out) {
    if(!out) return;
    std::free(out->linear_rgba); std::free(out->display_rgb); *out = {};
}
extern "C" int photo_raw_decode(const unsigned char* bytes, size_t length, int half, int rendering,
                                const char* directory, PhotoRAWPixels* out) {
    if(!out) return -1;
    *out = {};
    try {
        if(!bytes || !length || !directory || (half != 0 && half != 1) ||
           rendering < PHOTO_RAW_RENDERING_LEGACY || rendering > PHOTO_RAW_RENDERING_CURRENT)
            throw std::runtime_error("Invalid RAW input");
        // The pinned LIBRAW_NOTHREADS build contains shared demosaic state.
        // Serialize every instance rather than relying on Swift caller queues.
        std::lock_guard<std::mutex> lock(decoderMutex);
        // LibRaw's state exceeds the small stack of a GCD/pthread worker.
        // The standalone CLI ran on the larger main-thread stack; app calls
        // must put this state on the heap.
        auto storage = std::make_unique<photoraw::CpuRaw>();
        auto& raw = *storage;
        auto& p = raw.imgdata.params;
        p.output_bps=16; p.output_color=1; p.gamm[0]=1; p.gamm[1]=1;
        p.use_camera_wb=1; p.use_auto_wb=0; p.use_camera_matrix=1;
        p.no_auto_bright=1; p.auto_bright_thr=.01; p.bright=1;
        p.adjust_maximum_thr=0; p.no_auto_scale=0; p.user_qual=3;
        p.half_size=half; p.four_color_rgb=0; p.highlight=0;
        p.exp_correc=0; p.threshold=0; p.med_passes=0; p.fbdd_noiserd=0; p.user_flip=-1;
        checked(raw.open_buffer(const_cast<unsigned char*>(bytes),length));
        libraw_decoder_info_t decoder{};
        checked(raw.get_decoder_info(&decoder));
        if (decoder.decoder_flags & LIBRAW_DECODER_UNSUPPORTED_FORMAT) {
            lastError = "RAW compression requires an additional decoder";
            return -2;
        }
        checked(raw.unpack());
        // 沒有馬賽克的影像不會縮成半尺寸。
        const Area area{raw.imgdata.sizes.width, raw.imgdata.sizes.height, half && raw.imgdata.idata.filters};
        checked(raw.dcraw_process());
        const bool current = rendering != PHOTO_RAW_RENDERING_LEGACY, mono = raw.imgdata.idata.colors == 1;
        if (current) raw.crop = marked_crop(raw, area);
        auto linear = raw.render(true);
        const auto folder = std::filesystem::u8path(directory);
        auto path = ColorMapping::find(folder, raw.imgdata.idata.make, raw.imgdata.idata.model);
        const bool mapped = !path.empty();
        const double gain = developed_gain(raw, rendering, mapped);
        const double exposure = current && gain <= 1 ? camera_exposure(raw, folder) : 0;
        const bool generic = current && !mapped;
        if (gain > 1) apply_gain(linear, gain);
        if (generic) path = folder / "generic.cube";
        Mapping* mapping = nullptr;
        if(!path.empty()) {
            auto& slot = mappings[path];
            if(!slot) slot = std::make_unique<Mapping>(path);
            mapping = slot.get();
        }
        // 通用 mapping 以 +0.40 級的機身為基準，其他機型先補上差距再查表。
        // 已補回大幅曝光的影片 DNG，系統顯影約暗 0.4 級，反差才會與一般相機一致。
        constexpr double genericExposure = .4, footageExposure = -.4;
        photoraw::Raster display;
        if (generic) {
            display = photoraw::Raster(linear.width, linear.height, 3, 8);
            mapping->optimized.applyLinear(reinterpret_cast<const float*>(linear.data()), display.data(),
                                           size_t(linear.width) * linear.height, (gain > 1 ? footageExposure : exposure) - genericExposure, mono);
        } else {
            // Gamma affects final materialization only. Reuse the developed raster
            // for the separately calibrated Original view; never feed its LUT into
            // the linear film input and never decode through an 8-bit PNG.
            p.output_bps=8; p.gamm[0]=1./2.4; p.gamm[1]=12.92;
            display = raw.render();
            if (mapping) mapping->optimized.apply(display.data(), display.data_size,
                mapping->reference.useDngBaseline ? raw.imgdata.color.dng_levels.baseline_exposure : 0, 4);
        }
        if(linear.width != display.width || linear.height != display.height)
            throw std::runtime_error("RAW output dimensions differ");
        multiply(linear, exposure + (rendering < PHOTO_RAW_RENDERING_MIDDLE ? 0 : gain > 1 ? footageMiddleExposure : middleExposure));
        out->width=linear.width; out->height=linear.height; out->mapping_applied=mapping!=nullptr;
        out->linear_rgba=reinterpret_cast<float*>(linear.storage.release());
        out->display_rgb=display.storage.release();
        lastError.clear(); return 0;
    } catch(const std::exception& e) {
        lastError=e.what(); photo_raw_free(out); return -1;
    } catch(...) {
        lastError="Unknown RAW decoding error"; photo_raw_free(out); return -1;
    }
}
