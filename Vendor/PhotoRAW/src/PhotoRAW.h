#pragma once
#include <stddef.h>
#ifdef __cplusplus
extern "C" {
#endif
// 已編輯的照片沿用建立時的顯影方式，外觀不隨版本改變；新照片使用 CURRENT。
// LEGACY：沒有相機 mapping 的機型維持 LibRaw 固定顯影。
// BASELINE：補上各機型的基準曝光、以通用 mapping 顯示原片，並套用 DNG 標示的有效畫面。
// MIDDLE：線性影像對齊中灰。CURRENT：系統解碼另以 photo_raw_recover_highlights 補回飽和的通道；本函式庫的解碼與 MIDDLE 相同。
enum { PHOTO_RAW_RENDERING_LEGACY = 0, PHOTO_RAW_RENDERING_BASELINE = 1, PHOTO_RAW_RENDERING_MIDDLE = 2, PHOTO_RAW_RENDERING_CURRENT = 3 };
typedef struct PhotoRAWPixels {
    float *linear_rgba;
    unsigned char *display_rgb;
    int width, height;
    int mapping_applied;
} PhotoRAWPixels;
typedef struct PhotoRAWMetadata {
    unsigned width, height, orientation;
    double iso, exposure, aperture, focal_length, focal_length_35mm;
    char make[64], model[64], lens_make[128], lens[128], lens_serial[128];
    char captured_at[32];
} PhotoRAWMetadata;
typedef struct PhotoRAWInfo {
    unsigned width, height;
    int supported, dng, mosaic;
} PhotoRAWInfo;
// 辨認實際感光資料及解碼器能力；不以副檔名或內嵌預覽推斷支援。
int photo_raw_probe(const unsigned char *data, size_t length, PhotoRAWInfo *result);
// 只識別 RAW 與讀取 EXIF，不解馬賽克、不依賴顯影支援。
int photo_raw_metadata(const unsigned char *data, size_t length, PhotoRAWMetadata *result);
// 依照完整解碼的方向與像素比例回報輸出尺寸，不解馬賽克。
int photo_raw_dimensions(const unsigned char *data, size_t length, int rendering, unsigned *width, unsigned *height);
// Linear RGB is Float32 storage of LibRaw's clipped RGB16 output, not HDR;
// CURRENT multiplies it by the camera's baseline exposure, so values may exceed 1.
// Calls are serialized inside the library, including all LibRaw destruction.
// -2 表示已辨認的 RAW 壓縮方式缺少解碼器；其他錯誤回傳 -1。
int photo_raw_decode(const unsigned char *data, size_t length, int half_size, int rendering,
                     const char *mapping_directory, PhotoRAWPixels *result);
// 其他解碼器的線性 sRGB RGBA（直接改寫）：單一通道飽和而變色的亮部，依附近同色的像素補回。data 只用來讀取相機的色彩矩陣與白平衡；
// gain 是已經乘上的曝光倍率，row_bytes 是每列的位元組數。回傳 1 表示有修改，0 表示不需要或不適用，-1 表示無法讀取。
int photo_raw_recover_highlights(const unsigned char *data, size_t length, float *rgba, int width, int height, size_t row_bytes, double gain);
void photo_raw_free(PhotoRAWPixels *result);
const char *photo_raw_error(void);
#ifdef __cplusplus
}
#endif
