# Changelog

[繁體中文](CHANGELOG.md) · [English](CHANGELOG.en.md) · [日本語](CHANGELOG.ja.md) · [한국어](CHANGELOG.ko.md)

<!-- 由 scripts/release_notes.py 產生；請修改 history.json。 -->

## 1.27.0102 build 0211

Compared with: **1.27.0101 build 2157**。

- **Fixed**：Fix vivid highlights changing color in RAW photos on macOS: brightly lit objects such as fluorescent yellow-green clothing no longer turn orange at their brightest once a look is applied. The green sensor channel was clipping first; it is now rebuilt from nearby pixels of the same color. The software RAW decoder was not affected.
- **Fixed**：Fix Gold 200 tinting whites such as windows and bright skies blue when Style Strength is below 100. Midtones are practically unchanged.
- **Added**：Add Update calculation: photos you have already edited keep their look. To apply the fixes above, press Update calculation at the top of the adjustment panel; every setting keeps its value and you can undo it. To update several photos at once, select them and right-click.
- **Added**：Add Double exposure: choose a second photo on the Develop tab of a film look. The light from both photos is added before the film is exposed and developed together, with controls for share, size, position and mirroring.
- **Improved**：Each photo now has its own grain, dust and scratch pattern instead of sharing one. This applies to newly chosen looks only.
- **Improved**：Please note: adjustments made in this version cannot be read by older versions of the app.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.27.0101-build-2157...v1.27.0102-build-0211) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0102-build-0211/desktop/RESTORATION.md)

## 1.27.0101 build 2157

Compared with: **1.27.0101 build 0955**。

- **Added**：Add Dust & scratches: dust, fine hairs and film-transport scratches on the film surface, with sizes and counts based on measurements of 35 mm film. They come out white with negatives and black with slides, stay in place when you crop, and can be rearranged. Find it on the Develop tab of a film look; off by default.
- **Added**：The Film scan source is now called Develop & scan, with three steps a photo lab applies while scanning: Auto dodge and burn holds back bright skies and lifts shadows, Auto gray balance corrects only clear color casts, and Scan sharpening makes edges crisper while smoothing color grain. All are off by default.
- **Added**：Add 2 aged looks: 1970s Color Print, a color snapshot kept in an album for about fifty years that has turned reddish and yellow, and Faded Eastmancolor, a movie release print faded for about thirty years with little but magenta left. Fading rates follow data published by Kodak; yellow and magenta in Faded Eastmancolor have no published figures and are estimated from real prints.
- **Added**：Dye fading gains Storage humidity and Display light: dry storage turns prints reddish, damp storage yellows them, and long exposure to light shifts them toward cyan-green. The maximum is extended from 40 to 60 years.
- **Added**：Date stamps can use the date taken or today, with a new camera-back format, 'YY MM DD. Frames add a 35 mm film border with true-to-scale sprocket holes. Saved photos keep their current date setting.
- **Improved**：Cross Process is recalibrated against side-by-side shots of the same scenes: higher contrast and color, green shadows and midtones, yellow highlights, and whites that no longer look gray and reddish. Only newly chosen looks change; saved photos do not.
- **Fixed**：Fix the preview keeping its old colors when switching the scan source on expired film. Also fix dead ranges in the highlight, midtone and shadow Grain sliders and in Highlight compensation, and some sliders staying disabled until the preview finished.
- **Improved**：Please note: adjustments made in this version cannot be read by older versions of the app.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.27.0101-build-0955...v1.27.0101-build-2157) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-2157/desktop/RESTORATION.md)

## 1.27.0101 build 0955

Compared with: **1.26.1231 build 1707**。

- **Improved**：Exposure, brightness, contrast, HDR, vibrance and skin smoothing are recalculated: brightening no longer blows out or shifts colors, HDR lifts only the shadows, and smoothing keeps facial features and skin texture. Only newly chosen looks change; saved photos do not.
- **Improved**：Skin tones on film looks are corrected: they were too yellow and lacked color, and now follow measured skin reflectance, checked on portraits of Asian people. Classic Chrome and Classic Neg. are matched to in-camera JPEGs and look closer to Fujifilm’s own rendering. Clouds and white walls on Gold 200 are no longer too yellow.
- **Added**：Add 4 looks: Kodachrome 1940s (rebuilt from statistics of 170 original transparencies at the Library of Congress), Paget Plate, Solarization and Fujifilm Bleach Bypass. Redscale is recalibrated against real photos, with bright yellow highlights.
- **Added**：Add Shooting exposure, which simulates negative film that was over- or underexposed and then corrected in printing. Overexposure opens the shadows, underexposure makes them muddy, grain changes too, and how much a film can take depends on the film. Also add Light leak with adjustable strength, position and spread. Both are off by default.
- **Improved**：The repair brush keeps more detail, so large areas and long thin strokes no longer turn blurry. Long strokes across a whole photo take longer than before, about 7 to 13 seconds. Also fix gray discs appearing over repaired areas when viewing the original of a RAW photo; photos repaired earlier need to be repaired again for this to go away.
- **Improved**：Straightening, Liquify and adding a frame no longer soften the photo. Natural Color now automatically corrects photos that are too dark or have a color cast, and leaves normal photos almost untouched.
- **Improved**：JPEG export at quality 90 to 99 keeps full color resolution, so red text and fine colored edges are cleaner. File size may go up or down depending on quality and photo.
- **Fixed**：The white balance eyedropper now corrects against the result after the film look, so the picked point comes out closer to neutral gray. Applying copied adjustments keeps the target photo’s crop; choose Apply adjustments and crop to carry it over. The histogram is no longer flattened by spikes of pure black or white.
- **Fixed**：Fix models failing to install when the model folder is on an exFAT or FAT32 external drive. Errors such as low disk space now explain the cause and what to do, in English, Japanese and Korean as well. Background blur no longer leaves a dark halo around hair.
- **Improved**：Please note: adjustments made in this version cannot be read by older versions of the app.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1231-build-1707...v1.27.0101-build-0955) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-0955/desktop/RESTORATION.md)

## 1.26.1231 build 1707

Compared with: **1.26.1230 build 1827**。

- **Fixed**：Fix RAW photos turning about one stop too dark with every look: midtones now match the original. Photos you have already edited keep their appearance; newly opened or reset photos use the corrected brightness.
- **Added**：Add 22 film looks. Ten are on the menu: Kodak HIE infrared, Polaroid 600, Polaroid 667, Agfa Ultra 50, Kodalith Ortho, Kodak Commercial Film, LomoChrome Turquoise, LomoChrome Metropolis, HARMAN Switch Azure 125 and Palladium Print. The other 12 are close to existing films and are kept under Show all films. Most follow manufacturer data sheets; LomoChrome and Switch Azure use published sample photos, and Palladium Print uses a research paper and museum originals.
- **Improved**：The film menu is trimmed to 38 looks that are easy to tell apart; 44 similar ones are folded into a representative film. Every recipe is kept, photos that already use them are unaffected, and Show all films brings them back.
- **Improved**：Color negative looks are closer to prints on photographic paper: clouds and skies no longer turn gray, color is recalibrated for VISION3, Portra, Gold 200 and others, and SX-70 and three black-and-white films are no longer flat. Only newly chosen films change; saved photos do not.
- **Improved**：Every adjustment slider was checked, and those that did little or were calculated incorrectly are fixed, including white balance, noise reduction, development time and temperature, print contrast and halation. Sliders that do not apply to the current film are disabled. Saved photos keep the previous calculation.
- **Added**：Add Taking light, which simulates the color cast of daylight film under tungsten light or tungsten film in daylight. Add Ilfochrome, Kodak 2393 and Fujifilm 3513DI print materials. All are off by default.
- **Fixed**：Fix copy and paste carrying repair strokes to another photo, pasted adjustments sometimes using an old record from a different film, and batch export missing the remembered frame and date. Reset to Defaults can now be undone.
- **Fixed**：Fix exported photos sometimes missing the lens name, ISO or camera model, and the EXIF panel showing shutter speeds such as 0.6 seconds incorrectly. Brightening shadows in JPEG, PNG and HEIC photos no longer produces purple and green bands.
- **Improved**：The film’s Chemicals, Develop and Scan tabs now have section headings. Please note: adjustments made in this version cannot be read by older versions of the app.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1230-build-1827...v1.26.1231-build-1707) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1231-build-1707/desktop/RESTORATION.md)

## 1.26.1230 build 1827

Compared with: **1.26.1230 build 0845**。

- **Added**：Add 10 film looks: Autochrome, Dufaycolor, Agfacolor, Agfa Vista 200, Technical Pan, Polaroid Spectra, Polaroid 669, Fujifilm Instax, Cyanotype and Albumen Print. Vista 200, Technical Pan and the instant films follow manufacturer data; the others are rebuilt from papers and measured spectra, with design values where nothing was published, such as Autochrome contrast and Agfacolor interlayer inhibition.
- **Added**：Add Expired film and Dye fading. The first uses NASA measurements to simulate the fog film gathers over years of storage; the second uses measured rates to simulate how color photos shift as they age. Both are off by default and disabled for films without suitable data.
- **Added**：Add Pre-flash: a weak, even extra exposure over the whole film that softens contrast and lifts shadows, with adjustable warm or cool light. Off by default.
- **Added**：Add Base tint for black-and-white looks: 16 silent-era colors from prints made on pre-tinted film, rebuilt from data Kodak published in 1929. It can be combined with photo toning and is off by default.
- **Improved**：Long exposures can now use each film’s published compensation table for speed loss and color shift. Virtual exposure duration now moves in shutter-speed steps of about 1/3 stop.
- **Fixed**：Selecting the current film again no longer adds an empty undo step or clears the redo history.
- **Fixed**：Fix the “stops” unit always appearing in Chinese in the English, Japanese and Korean interface, and disable sliders that have no effect on the current film.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1230-build-0845...v1.26.1230-build-1827) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-1827/desktop/RESTORATION.md)

## 1.26.1230 build 0845

Compared with: **1.26.1228 build 2019**。

- **Added**：Add 23 film looks: Kodachrome 64, Velvia 100, Astia 100F, Ektachrome 7239, Pro 400H, Superia 400/1600, Reala 100, ETERNA Vivid 160, VERITA 200D, Agfa Ultra 100, Phoenix 200, Tri-X 400, T-MAX 100/400, ACROS 100, Double-X, Agfa Scala 200x, Aerochrome, three-strip and two-color Technicolor, Redscale and wet plate. Most are built from manufacturer data sheets; Technicolor, Redscale and wet plate have no measured data and follow published process descriptions.
- **Improved**：Film simulation now follows manufacturers' published characteristic curves, spectral sensitivities, dyes, resolving power and granularity, bringing reds, skin and foliage closer to that data. Newly selected films use it automatically, adjustable with Layer sensitivity correction, Film sharpness and Film grain character; saved photos keep their look.
- **Added**：Add Push/pull processing (−1 to +3 stops) and three photo materials based on manufacturer data: Kodak Endura color paper, ILFORD Multigrade fiber paper and Kodak 2383 print film. All are off by default.
- **Improved**：Nikon High Efficiency (HE/HE*) NEF files now decode directly, without Adobe DNG Converter. The built-in LibRaw decoder adds color support for 23 camera models and fixes the magenta cast on Canon EOS R6 Mark III and EOS C50, monochrome cameras that could not be opened, overly dark DNG files from some cinema cameras, and black DNG borders.
- **Improved**：Brightness and color from the built-in LibRaw decoder are now closer to the macOS system rendering. Photos you have already edited keep their original rendering; newly opened or reset photos use the new one. Note: adjustments saved to RAW photos with this version cannot be read by older versions of the app.
- **Fixed**：Fix the Provia Film look crushing shadows to black and producing color fringes beside saturated edges. Saved photos that use this look will appear brighter.
- **Fixed**：Fix a semi-transparent dark line at the edge of cropped photos, bright or dark lines along film borders, leftover color specks in shadows after lowering saturation, and abrupt steps in highly saturated yellows and cyans.
- **Improved · macOS**：Film exports are about one third faster again, and RAW files open about 0.3 seconds sooner. Measured with a 24-megapixel NEF on an M4: an Ektar 100 export drops from about 1.06 to 0.71 seconds, and first opening from about 0.98 to 0.66 seconds.
- **Fixed · Windows**：Fix thin color-tinted lines that local development added along light–dark edges, and small-radius bloom and halation that were too weak.
- **Fixed**：A damaged AI model file now prompts you to download it again instead of stopping the image engine.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1228-build-2019...v1.26.1230-build-0845) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-0845/desktop/RESTORATION.md)

## 1.26.1228 build 2019

Compared with: **1.26.1227 build 1704**。

- **Fixed · macOS**：Fix the main program being marked as requiring macOS 27.0; it now matches the documented macOS 14. Packaging checks this automatically from now on.
- **Improved · macOS**：Exports are much faster and use less memory. Measured with a 24-megapixel NEF on an M4: film exports drop from about 5.5 to 1.3 seconds and peak memory falls by about 28–41%. Original differs only by rounding in a few pixel values (at most 1/65535); film and digital looks differ imperceptibly, by less than 0.02 of 255 levels on average.
- **Improved · macOS**：Previews respond faster while you adjust sliders. With the same photo and Ektar 100, each update while dragging drops from about 350 to 80 ms, and from about 660 to 170 ms after release.
- **Added**：Add print toning for black-and-white styles: sulfide turns sepia, selenium leans purple-brown with deeper blacks, gold leans blue-black and iron blue turns blue, with an adjustable amount. It is off by default and affects black-and-white styles only. The hues approximate manufacturers’ descriptions and are not measured values.
- **Added**：Add three film-texture controls, all 0 by default so existing recipes are unaffected: Emulsion layering gives coarser grain in shadows and finer grain in highlights, Interimage effect increases color separation and edge contrast, and Halation ring forms a ring around strong highlights.
- **Improved**：The built-in LibRaw decoder now demosaics on multiple threads, so RAW files open and export faster with identical decoded output.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1227-build-1704...v1.26.1228-build-2019) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1228-build-2019/desktop/RESTORATION.md)

## 1.26.1227 build 1704

Compared with: **1.26.1004 build 1004**。

- **Improved · macOS**：Lower peak memory for exports and previews: exports decode only the RAW rendition they need and release the source image earlier. Peak memory for 24-megapixel NEF exports drops by about 24–47% with unchanged output; some film exports take about 1–4% longer.
- **Improved · Windows**：Speed up film and digital-look processing when Vulkan is unavailable, and reduce temporary memory used for image processing. Recipes, controls and output are unchanged.
- **Improved · Windows**：Use less memory when exporting large photos: skip an extra image copy when a RAW file already has its camera rendition, and release the source before encoding.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1004-build-1004...v1.26.1227-build-1704) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1227-build-1704/desktop/RESTORATION.md)

## 1.26.1004 build 1004

Compared with: **1.26.1004 build 0036**。

- **Added**：Add a liquify brush to the left of the repair brush, with local push and restore modes, radius and strength controls. Strokes support undo/redo, persist when reopening photos and apply to full-resolution exports without downloading a model.
- **Added**：Hold Shift and scroll to resize liquify and repair brushes: up increases and down decreases the size, with synchronized sliders and cursors. Existing limits are preserved, and resizing does not add an edit to history.
- **Improved**：Unify photo-toolbar dropdown heights, spacing, arrows and focus styling for all four languages. Correct the dark-theme backgrounds of the liquify and repair toolbars.
- **Improved**：Optimize liquify validation, serialization, history and native sampling at function level. Reuse undeformed source pixels and immutable meshes to reduce repeated decoding, allocations and local-stroke scratch storage while preserving brush behavior and floating-point color precision.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1004-build-0036...v1.26.1004-build-1004) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1004-build-1004/desktop/RESTORATION.md)

## 1.26.1004 build 0036

Compared with: **1.26.1003 build 1503**。

- **Improved**：Skin smoothing now uses multiple luminance scales to reduce local unevenness while retaining fine texture, undertones and facial shading. Mid-to-high slider settings are stronger, and the blend strength no longer reaches its cap early.
- **Improved**：Skin brightening now uses a lightness curve that preserves individual undertones instead of uniformly reducing saturation and contrast. Stronger slider response retains protection for highlights, black, HDR and alpha.
- **Fixed**：Improve underexposed skin detection and remove residual skin effects outside the person mask and in fully transparent areas. Protect strongly red details and reapply confidence exclusions after mask refinement.
- **Fixed**：Align edge-preserving channel-wise denoising across platforms, fixing weak midrange response and color contamination from transparent pixels. Effect blending preserves source coverage so semi-transparent images do not become more opaque.
- **Fixed**：Use a shared monotonic luminance curve for tonal-zone fade, preventing adjacent tones from reversing under strong shadow fade while retaining existing zone controls and workflow.
- **Fixed**：HDR log-luminance reconstruction preserves black and near-black gradations, avoiding lifted blacks or clipped shadows from numerical stabilization. Custom black-level controls and floating-point highlights remain available.
- **Improved**：Align guided-filter sampling coordinates and upsampling to reduce differences between previews, exports and tiled rendering. Keep small coefficient images on the GPU within existing cache limits to avoid CPU readback and re-upload.
- **Improved**：Make the photo export reveal smoother with display-synchronized frames, a shorter minimum reveal of 6.2 seconds instead of 7, continuous motion between sparse progress reports, and a gradual finish. Preserve the existing dialog, workflow and preview memory limit.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1003-build-1503...v1.26.1004-build-0036) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1004-build-0036/desktop/RESTORATION.md)

## 1.26.1003 build 1503

Compared with: **1.26.1003 build 1300**。

- **Improved**：Optimize recipe editing, validation and custom-film defaults by reducing repeated JSON decoding, copying and allocations, preserving features, layout and workflow.
- **Improved**：Validate mask assets and compare existing imports with a streaming buffer capped at 64 KiB, retaining full content, dimensions and SHA-256 checks.
- **Improved**：Score each model-pairing candidate once and build natural-sort keys once per photo, retaining pairing decisions, tie handling, ordering and thumbnail identities.
- **Improved**：Optimize CPU Gaussian sampling while preserving floating-point precision, weights and accumulation order. All 114 bit-exact cases pass on both macOS and Windows; 10 exports per Windows CPU/Vulkan backend match build 1300 byte for byte.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1003-build-1300...v1.26.1003-build-1503) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1003-build-1503/desktop/RESTORATION.md)

## 1.26.1003 build 1300

Compared with: **1.26.1003 build 1109**。

- **Fixed**：Fix external-volume JPEG export failures and restore single-image and MCP development dialogs, batch counts and stage progress while protecting source photos.
- **Fixed**：Fix 12 additional Swift migration gaps in preset reselection, reset history, preview retry, repair cancellation, portrait crop labels, prompt language, the 8-bit PNG default, custom-film save/copy/delete/export, and RAW-switch rollback.
- **Fixed**：Retain the previous 13 fixes, including seven-stage AI progress and cancellation, mask validity, MCP export settings, multi-photo reset, duplicate selection and native drag-and-drop.
- **Fixed · Windows**：Hide MLX from Windows download and local-model selectors and default to GGUF. Reject unsupported MLX downloads; retain existing files with a compatibility explanation. Match named mmproj files in shared directories and reject ambiguous pairs.
- **Improved**：Reduce allocations in state snapshots and edit history by sharing immutable image and repair data and releasing evicted references, preserving image processing and interface layout.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1003-build-1109...v1.26.1003-build-1300) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1003-build-1300/desktop/RESTORATION.md)

## 1.26.1003 build 1109

Compared with: **1.26.1003 build 1026**。

- **Fixed**：Fixed the silent wait when migrating from FilmYourPhoto. A startup dialog shows settings, legacy records, folder scanning and photo-adjustment stages, with actual item counts and a progress bar when totals are known. It closes automatically when ready, preserving original photos and legacy data.
- **Fixed**：Fixed duplicate Cancel and Cancel download buttons in update downloads, and duplicate Cancel and Close actions in information dialogs. Shared dialogs no longer add a fallback Cancel when a dismiss action is already provided.
- **Fixed**：Completed four-language titles, descriptions, buttons, and progress messages for shared dialogs. Closing a window is distinguished from the Off setting; filenames, model names, and user input remain unchanged.
- **Fixed**：Blank names cannot be submitted by the confirmation button or Enter. Dialog key events no longer reach background crop, repair, and original-comparison controls, and focus returns to the original control when it remains available.
- **Improved**：Prompt editing now uses a native modal dialog to keep focus out of the background. UI state refreshes preserve the draft, and cancelling returns focus to the original edit control.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1003-build-1026...v1.26.1003-build-1109) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1003-build-1109/desktop/RESTORATION.md)

## 1.26.1003 build 1026

Compared with: **1.26.1003 build 0924**。

- **Added**：When the current photo requires a separately installed Adobe DNG Converter, a confirmation dialog now appears automatically. Confirming opens Adobe’s official download page in the system default browser, replacing the previous footer-only prompt.
- **Improved**：Cancelling preserves the current view and does not repeatedly prompt when retrying the same photo. The footer can reopen the dialog. Prompts wait for other dialogs, ignore stale photos and unrelated errors, and include all four interface languages.
- **Fixed**：The update download dialog now includes a progress bar synchronized with percentage and size from 0%, staying full during package verification. Cancellation clears temporary files, and stale download events cannot affect a newer dialog.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1003-build-0924...v1.26.1003-build-1026) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1003-build-1026/desktop/RESTORATION.md)

## 1.26.1003 build 0924

Compared with: **1.26.1003 build 0018**。

- **Fixed**：Added a shared decoding fallback for Nikon HE/HE* NEF and GoPro GPR on Mac and Windows. When the system or LibRaw lacks a decoder, an installed Adobe DNG Converter creates a lossless RAW cache.
- **Added**：When the additional decoder is missing, the photo footer offers Adobe’s official download page and a check-again action. Users complete Adobe’s installation themselves. FilmDevelop does not bundle the converter or automatically open an installation dialog during preview.
- **Fixed**：GPR is now recognized by photo import and both RAW engines. Files without a usable embedded thumbnail can use the supplemental decoder, and checking again after installation restores failed list thumbnails.
- **Improved**：Supplemental decoding preserves original photos, edit identities and capture EXIF. The cache validates content, has a size limit, supports cancellation and is removed on exit. Shared LibRaw still develops the full sensor data; camera JPEGs are not used as editing sources.
- **Improved**：Validated 141 preview/export operations across 47 RAW files on Mac, 60 operations across 20 files on Windows, and 42 Windows System-mode operations. EXIF, dimensions and pixel differences are documented; unknown formats, JPEG XL/Enhanced DNG and pixel identity remain limited.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1003-build-0018...v1.26.1003-build-0924) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1003-build-0924/desktop/RESTORATION.md)

## 1.26.1003 build 0018

Compared with: **1.26.1002 build 2330**。

- **Fixed**：The update-complete dialog now lists actual additions, fixes and improvements, with a comparison version, in the selected interface language.
- **Fixed**：When skipping versions, changes are grouped by release. If another dialog is open, the update summary is delivered again after it closes.
- **Improved · Windows**：The Windows portable ZIP omits C++ debug data while retaining the existing image algorithms, lookup tables, models and Microsoft runtime.
- **Added**：Added a version-by-version changelog. README summaries, in-app notes and GitHub releases share one four-language source, including the changes from build 1323 to build 2330.
- **Improved**：The full release workflow clears the project dist directory once before building Mac and Windows in sequence, and validates release notes and the artifact list.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1002-build-2330...v1.26.1003-build-0018) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1003-build-0018/desktop/RESTORATION.md)

## 1.26.1002 build 2330

Compared with: **1.26.1002 build 1323**。

- **Fixed**：Aligned framing across list thumbnails, editing thumbnails and full previews to prevent a sudden zoom during photo transitions.
- **Improved**：Reused bounded caches and C++ worker threads. Mac software RAW editing previews use half-size decoding, while full-resolution previews and exports retain full decoding.
- **Improved**：Shared emulsion-crystal calculations with boundary recalculation, retaining four samples, three layers and FP32. The measured emulsion stage is about 30–35% faster; this is not an end-to-end preview speedup.
- **Added · Windows**：Windows now ships as a portable ZIP: extract all files and run. It includes 12 original Microsoft VC++ x64 runtime DLLs; WebView2 is still required.
- **Added · Windows**：The Windows portable app can update in place, verifying ZIP and per-file SHA-256, preserving additional files and rolling back on startup failure. Existing setup users must manually download the ZIP for the first transition.
- **Fixed**：Fixed Swift Sendable warnings and build-system compatibility, and extended Windows CPU/Vulkan image and update validation.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1002-build-1323...v1.26.1002-build-2330) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1002-build-2330/desktop/RESTORATION.md)

## 1.26.1002 build 1323

Compared with: **1.26.0930 build 1745**。

- **Added**：Introduced a shared Go/Wails desktop and Windows x64 Beta; Mac retains the Swift/C++ image engine.
- **Fixed · macOS**：Restored direct updates from the Swift Mac app. The FilmYourPhoto bridge migrates the installation identity on first launch; subsequent updates use the standard FilmDevelop package.
- **Added**：Migrated Swift photo edits, ratings, categories and custom films, with migration records and database export/import/relocation while preserving existing newer data.
- **Added**：Added crop reset and Write EXIF enabled by default, matching Swift export names, with conventional context menus, colored dialog actions, compact lists and custom-film selection fixes.
- **Improved**：RAW and compute acceleration default to System and persist preferences; Windows probes Vulkan GPUs with CPU fallback. Reduced duplicate package resources and audited private paths.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.0930-build-1745...v1.26.1002-build-1323) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1002-build-1323/desktop/RESTORATION.md)

[Swift · Changelog (繁體中文)](CHANGELOG.swift.md)
