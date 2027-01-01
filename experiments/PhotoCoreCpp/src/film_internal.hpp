#pragma once
#include "film_math.hpp"
#include "nlohmann/json.hpp"
#include <optional>
#include <string>

namespace photocore::film_cpu {
using Json = nlohmann::json;
inline double number(const Json &j, const char *key, double fallback, double low, double high) {
    if (!j.contains(key) || j.at(key).is_null())
        return fallback;
    if (!j.at(key).is_number())
        throw std::invalid_argument(std::string("參數不是數值：") + key);
    double v = j.at(key).get<double>();
    if (!std::isfinite(v))
        throw std::invalid_argument(std::string("參數不是有限數值：") + key);
    return std::clamp(v, low, high);
}
struct Effects {
    Json json;
    double get(const char *key, double fallback = 0, double low = 0, double high = 100) const {
        return number(json, key, fallback, low, high);
    }
    /// 這張照片的編號，見 PhotoFilmEffects.frameSeed；0 為所有照片共用的排列。
    std::uint32_t frame() const { const auto seed = json.find("frame_seed"); return seed == json.end() || !seed->is_number() ? 0 : seed->get<std::uint32_t>(); }
    std::string text(const char *key, const std::string &fallback) const {
        return json.value(key, fallback);
    }
};
inline V vec(const Json &j) {
    if (!j.is_array() || j.size() != 3)
        throw std::invalid_argument("光譜向量長度不符");
    V v(j.at(0).get<double>(), j.at(1).get<double>(), j.at(2).get<double>());
    for (int c = 0; c < 3; ++c)
        if (!std::isfinite(v[c]))
            throw std::invalid_argument("光譜向量含非有限值");
    return v;
}
inline Matrix matrix(const Json &j) {
    if (!j.is_array() || j.size() != 3)
        throw std::invalid_argument("矩陣尺寸不符");
    return {vec(j.at(0)), vec(j.at(1)), vec(j.at(2))};
}
using Curve = std::array<double, 4>;
struct CalibrationData {
    V base, middle;
    Matrix inverse;
    double slope;
};
// 原廠相紙：慢、快兩種乳劑相加的曲線（上限、比例、兩組斜率與中心）、感光層與染料。
struct PrintMaterial {
    std::array<double, 6> curve{};
    std::array<V, 13> sensitivity{}, dyes{};
    // 紅、藍感光層相對綠層的曝光換算（x＋y·tanh 各兩個）；全為 0 表示三層共用綠層的曲線。
    std::array<double, 4> layers{};
};
// 由原廠 MTF 曲線擬合的乳劑清晰度，各值意義見 PhotoFilmSharpness.swift；長度為 µm。
struct Sharpness {
    double edge = 0, edge_reach = 0;
    V share, core, spread;
};
struct Profile {
    bool mono = false, reversal = false;
    // 以彩色負片藥水沖洗的黑白片：影像是染料，顆粒不隨銀密度分配。
    bool chromogenic = false;
    // 加色法：染料表為三種濾色片的比例，透光量相加。
    bool additive = false;
    // 隨機鑲嵌的濾色粒直徑（mm）；0 為沒有鑲嵌。
    double mosaic_grain = 0;
    std::string id, family;
    Curve curve{}, paper{};
    // 由原廠特性曲線圖擬合；沒有資料的片種為全零。
    Curve measured{};
    double shift = 0, middle = 0, chroma = 1;
    // 「效果計算」新版的掃描亮部收肩；1 為原本的曲線，反轉片為 0。見 PhotoFilmScanner.Highlight。
    double scan_shoulder = 0;
    V gain, ev, reference;
    // 感光層的重新分配：0 無、1 LomoChrome Purple、2 紅外假色、3 雙色法、4 反裝底片。
    int mapping = 0;
    std::array<V, 13> sensitivity{}, calibrated{}, negative{}, calibrated_dyes{}, print_sensitivity{}, print_dyes{};
    // 校正後紅感層的提升量，乘在紅感層高出綠感層的部分。
    double red_lift = 0;
    // 紅感層在葉綠上的減量；見 PhotoFilmSensitivityData.leafCut。
    double leaf_cut = 0;
    // 紅、藍感層在膚色上的修正量；見 PhotoFilmSensitivityData.skinLift。
    std::array<double, 2> skin_lift{};
    // 三項原廠資料齊全的正片，片種調色隨感光層校正淡出。
    bool character_fades = false;
    std::array<double, 13> base{};
    // 負片在中灰的真實反差，以及印到各原廠相紙時的中灰基準。
    double negative_gamma = .55;
    double strength_anchor = 50; // 低於此強度時由原片與底片混合；與新選用時的預設強度無關
    std::map<std::string, V> material_references;
    std::optional<Sharpness> sharpness;
    // 紅、綠、藍感光層的顆粒，以綠感層為 1；黑白底片沒有。見 PhotoFilmGrain.swift。
    std::optional<V> layer_grain;
    // 增感／減感 −1、+1、+2、+3 級的曲線變化；不適用的底片為空。見 PhotoFilmPush.swift。
    std::vector<Curve> push;
    // 長時間曝光的補償表：秒數、三層損失（級）、反差倍率；空的沿用共用公式。
    std::vector<std::array<double, 5>> reciprocity;
    // 沖洗溫度：攝氏度、三層損失（級）、三層斜率倍率；只有即影即有。見 PhotoFilmTemperature.swift。
    std::vector<std::array<double, 7>> temperature;
    // 青、洋紅、黃染料每年損失的比例；沒有生色染料的片種沒有。見 PhotoFilmFading.swift。
    std::optional<V> fading;
    // 1 rad 的霧化曝光，以中灰曝光為 1；不適用的片種沒有。見 PhotoFilmExpiry.swift。
    std::optional<V> storage_fog;
    // 拍攝光線與底片設定相差 −131 與 +131 mired 時，三層曝光的變化（級）；不適用的片種沒有。見 PhotoFilmTakingLight.swift。
    std::optional<std::array<V, 2>> taking_light;
    // 修訂後的掃描彩度與三層曝光偏移；沒有修訂的片種為空。見 PhotoFilmColorRevision.swift。
    std::optional<std::pair<double, V>> revision;
    // 修訂後的印相反差與最大密度；只有三款黑白片，其餘為空。
    std::optional<std::pair<double, double>> paper_revision;
    // 「效果計算」新版使用的印相斜率、最大密度、三層曝光偏移與掃描彩度的倍率、三層反差、感光層分配；與 PhotoFilmColorRevision.Tone 同步。
    struct Tone {
        double slope, maximum, cast, chroma;
        std::optional<V> gain;
        // 取代 mapping 的感光層分配，每列合計為 1；只有 LomoChrome Purple。
        std::optional<std::array<V, 3>> layers;
        // 取代三層曝光偏移；沒有時只套用 cast。
        std::optional<V> ev;
    };
    std::optional<Tone> tone;
    // 只有第三版使用的影調；沒有時第三版沿用 tone。
    std::optional<Tone> graduated_tone;
    // 紅外線底片在乳劑捕光之前換算的曝光；見 PhotoFilmInfraredExposure.swift。
    struct Infrared {
        double infrared = 0, metering = 1;
        // 天空指數、暖色增益、葉片增益與上限、綠藍與綠紅比例的範圍。
        std::array<double, 7> estimate{};
        // 每種濾鏡放行的可見光，以及線性 RGB 的權重。
        std::map<std::string, std::pair<double, V>> filters;
    };
    std::optional<Infrared> infrared;
    // 中途曝光：光量、失去感度的曝光量與快慢、擴散光比例與距離（mm）；見 PhotoFilmSecondExposure.swift。
    std::optional<std::array<double, 5>> second_exposure;
    // 成品就是拍攝的那張底片，預先曝光後不重新平衡中灰。見 PhotoFilmStock.isViewedDirectly。
    bool viewed_directly = false;
    // 感紅層最靠近片基，由背面漏進來的光因此偏紅。見 PhotoFilmStock.isRedNearestBase。
    bool red_nearest_base = false;
    // 灰塵擋住光線時成品變黑的正片；見 FilmDust。
    bool dark_dust = false;
    // 能放進放大機的彩色幻燈片，見 PhotoFilmStock.isTransparency。
    bool transparency = false;
    // 放大時相紙看到的染料比例，只有 transparency 的片種有資料。
    std::array<V, 13> enlarging_dyes{};
    // 各感光層自己的特性曲線；空的為三層共用。見 PhotoFilmSpectralProfile.layerCurves。
    std::vector<Curve> layer_curves;
    std::vector<double> character;
    std::map<std::string, CalibrationData> calibrations;
    Json defaults;
};
// 幻燈片以 Ilfochrome 印成相片；其他情況下反轉片直接觀看。與 PhotoFilmEffects.printsTransparency 同步。
inline bool prints_transparency(const Effects &e, const Profile &p) {
    return p.transparency && e.text("paper_profile", "reference") == "ilfochrome";
}
// 依原廠資料表印相、只用於負片的材料：彩色相紙與三種電影拷貝片。
inline bool is_measured_paper(const std::string &id) {
    return id == "professional" || id == "cinema" || id == "cinemaPremier" || id == "cinemaEterna";
}
struct DigitalLook {
    int dimension = 0;
    Json casts, spatial;
    // 修訂後的反差與色偏：彩度、反差、位移、漸入寬度、三色偏移與其漸入寬度；查表前逐像素計算，空的表示沒有。
    std::vector<double> pre;
    std::vector<float> axis;
    std::vector<float> affine;
    std::vector<float> table;
    std::vector<float> monochrome_curve;
    std::vector<float> output_curve;
    std::vector<float> camera;
    // 由相機直出照片量得的風格參數；空的表示沒有。
    std::vector<float> measured;
};
struct ToneMapping {
    Matrix rows;
    V bias;
    std::vector<float> curve;
};
struct Database {
    std::vector<std::array<float,9>> frame_sampling;
    std::vector<unsigned char> frame_phase_indices;
    std::vector<float> white_balance;
    std::vector<float> vignette;
    Matrix white_balance_matrix(double warmth, double tint) const;
    std::map<std::string,std::array<ToneMapping,3>> tone_mappings;
    std::map<std::string, DigitalLook> digital;
    std::map<std::string, Profile> profiles;
    std::map<std::string, std::array<double, 13>> lights, filters;
    std::map<std::string, std::pair<Matrix, Matrix>> light_matrices;
    std::map<std::string, std::vector<double>> scanner_styles;
    std::map<std::string, PrintMaterial> print_materials;
    // Ilfochrome 的自我遮色：青、洋紅、黃密度對黃層曝光的影響（級），總和為 0。
    V paper_mask{};
    std::array<double, 6> monochrome_paper{};
    double rendered_contrast = 1;
    std::array<V, 13> scanner{};
    Matrix scanner_rows;
    int dimension = 0;
    std::vector<float> table;
    explicit Database(const std::string &folder);
    std::array<double, 13> spectrum(V rgb) const;
};
Image develop(Image source, const Effects &e, double strength,
              const std::function<void(const std::string &, const Image &)> &trace = {});
Image chemistry(Image source, const Effects &e, double strength, bool monochrome, const Profile *profile = nullptr);
// 逐像素階段只準備一次設定，之後就地處理任意一列；呼叫端可逐列混合，不必另存整張結果。
// 傳回的函式參照 profile 與 data，兩者須活得比它久。
using RowStage = std::function<void(Pixel *row, std::size_t count)>;
template <class Function> RowStage each_pixel(Function fn) {
    return [fn = std::move(fn)](Pixel *row, std::size_t count) {
        for (std::size_t i = 0; i < count; ++i) row[i] = fn(row[i]);
    };
}
RowStage character_stage(const Effects &effects, const Profile &profile);
RowStage scanner_stage(const Effects &e, const Database &data, bool monochrome);
RowStage print_stage(const Effects &effects, const Database &data, bool monochrome = false);
// 將一列階段結果與該列原像素混合，寫回 result；未提供時直接採用結果。
using RowBlend = std::function<void(const Pixel *source, Pixel *result, std::size_t count)>;
Image spectral(Image source, const Effects &e, double strength, const Profile &profile, const Database &data,
               const RowBlend &blend = {});
Image character(Image source, const Effects &effects, const Profile &profile);
Image scanner(Image source, const Effects &e, const Database &data, bool monochrome);
Image light_scatter(Image source, const Effects &e, double strength, const Profile *profile = nullptr);
Image emulsion(Image source, const Effects &e, const Json &adjustment, double strength,
               bool monochrome, bool preview, bool live = false, const Profile *profile = nullptr);
Image digital_look(Image source, const DigitalLook &look, const RowBlend &blend = {});
Image plan_tone(Image source, const Json &adjustment, double strength, bool monochrome, const Database &data);
Image local_tone(Image source, const Json &adjustment, double strength, bool hdr);
Image lab_adjustment(Image source, const Json &adjustment);
// 四個曝光滑桿；display_referred 表示來源的 1 就是白，shoulder 表示提高曝光時要收住白點。
Image digital_exposure(Image source, const Json &adjustment, double strength, bool display_referred, bool shoulder);
// revised 時只計算暗角；消除暗角須先在原片座標完成。
Image lens_shading(Image source, const Json &adjustment, double strength, const Database &data, bool revised = false);
Image white_balance(Image source, const Json &adjustment, double strength, const Database &data, bool revised = false);
struct NeutralBalance {
    double warmth, tint;
    bool reached; // 調整已到上限、仍無法變成中性灰時為 false
};
NeutralBalance neutral_balance(V sample, double warmth, double tint, double strength, const Database &data, bool revised = false);
Image tone_zones(Image source, const Json &adjustment, double strength, bool monochrome, const std::string &style, const Database &data);
inline V monochrome_weights(const Effects &e,double strength) {
    V filter=w;auto name=e.text("monochrome_filter","none");
    if(name=="yellow")filter={.34,.63,.03};else if(name=="orange")filter={.58,.40,.02};else if(name=="red")filter={.82,.17,.01};else if(name=="green")filter={.12,.84,.04};
    return mix(w,filter,e.get("monochrome_filter_strength")/100*strength);
}
Image monochrome_filter(Image source, const Effects &effects, double strength);
V grade(V rgb, double saturation, double mid_warmth, double high_warmth, const std::vector<double> &style,
        bool monochrome);
} // namespace photocore::film_cpu
