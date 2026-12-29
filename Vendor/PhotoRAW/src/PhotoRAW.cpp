#include "PhotoRAW.h"
#include "RasterOutput.hpp"
#include "OptimizedMapping.hpp"
#include <map>
#include <mutex>
#include <algorithm>
#include <cmath>
#include <cstring>
#include <ctime>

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
double developed_gain(const LibRaw& raw, bool mapped) {
    const double ev = raw.imgdata.idata.dng_version && !mapped
        ? raw.imgdata.color.dng_levels.baseline_exposure : 0;
    return std::isfinite(ev) && ev >= 1 && ev <= 6 ? std::exp2(ev) : 1;
}
// 中間調照倍率加亮，超過轉折點後平滑收到 1；三個通道用同一比例，色相不變。
void apply_gain(photoraw::Raster& linear, photoraw::Raster& display, double gain) {
    constexpr float knee = .5f;
    const float g = float(gain), peak = (g - knee) / (1 - knee), inverse = 1 / (peak * peak);
    auto* source = reinterpret_cast<float*>(linear.data());
    auto* target = display.data();
    photoraw::parallel(size_t(linear.width) * linear.height, 4, [&](size_t begin, size_t end) {
        for (size_t i = begin; i < end; ++i) {
            float* pixel = source + i * 4;
            const float top = std::max({pixel[0], pixel[1], pixel[2]}) * g;
            float scale = g;
            if (top > knee) {
                const float t = (top - knee) / (1 - knee);
                scale = g * (knee + (1 - knee) * t * (1 + t * inverse) / (1 + t)) / top;
            }
            for (int c = 0; c < 3; ++c) {
                const float value = std::clamp(pixel[c] * scale, 0.f, 1.f);
                pixel[c] = value;
                const float encoded = value <= .0031308f ? value * 12.92f : 1.055f * std::pow(value, 1 / 2.4f) - .055f;
                target[i * 3 + c] = static_cast<unsigned char>(encoded * 255 + .5f);
            }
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
extern "C" int photo_raw_dimensions(const unsigned char* bytes, size_t length, unsigned* width, unsigned* height) {
    if (!width || !height) return -1;
    *width = *height = 0;
    try {
        if (!bytes || !length) throw std::runtime_error("Invalid RAW input");
        std::lock_guard<std::mutex> lock(decoderMutex);
        auto raw = std::make_unique<photoraw::CpuRaw>();
        raw->imgdata.params.half_size = 0;
        raw->imgdata.params.user_flip = -1;
        checked(raw->open_buffer(const_cast<unsigned char*>(bytes), length));
        checked(raw->adjust_sizes_info_only());
        *width = raw->imgdata.sizes.iwidth;
        *height = raw->imgdata.sizes.iheight;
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
extern "C" void photo_raw_free(PhotoRAWPixels* out) {
    if(!out) return;
    std::free(out->linear_rgba); std::free(out->display_rgb); *out = {};
}
extern "C" int photo_raw_decode(const unsigned char* bytes, size_t length, int half,
                                const char* directory, PhotoRAWPixels* out) {
    if(!out) return -1;
    *out = {};
    try {
        if(!bytes || !length || !directory || (half != 0 && half != 1))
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
        checked(raw.unpack()); checked(raw.dcraw_process());
        auto linear = raw.render(true);
        // Gamma affects final materialization only. Reuse the developed raster
        // for the separately calibrated Original view; never feed its LUT into
        // the linear film input and never decode through an 8-bit PNG.
        p.output_bps=8; p.gamm[0]=1./2.4; p.gamm[1]=12.92;
        auto display = raw.render();
        const auto path = ColorMapping::find(std::filesystem::u8path(directory),
                                             raw.imgdata.idata.make, raw.imgdata.idata.model);
        if(!path.empty()) {
            auto& mapping = mappings[path];
            if(!mapping) mapping = std::make_unique<Mapping>(path);
            const double ev = mapping->reference.useDngBaseline
                ? raw.imgdata.color.dng_levels.baseline_exposure : 0;
            mapping->optimized.apply(display.data(),display.data_size,ev,4);
        }
        if(linear.width != display.width || linear.height != display.height)
            throw std::runtime_error("RAW output dimensions differ");
        if (const double gain = developed_gain(raw, !path.empty()); gain > 1) apply_gain(linear, display, gain);
        out->width=linear.width; out->height=linear.height; out->mapping_applied=!path.empty();
        out->linear_rgba=reinterpret_cast<float*>(linear.storage.release());
        out->display_rgb=display.storage.release();
        lastError.clear(); return 0;
    } catch(const std::exception& e) {
        lastError=e.what(); photo_raw_free(out); return -1;
    } catch(...) {
        lastError="Unknown RAW decoding error"; photo_raw_free(out); return -1;
    }
}
