(function () {
  "use strict";
  // 編輯文字沿用系統右鍵選單；照片等操作由共用操作選單處理。
  document.addEventListener("contextmenu", function (event) {
    if (event.target.closest("input, textarea, [contenteditable=true]")) return;
    event.preventDefault();
  }, { capture: true, passive: false });
  var L = window.PhotoL10n;

  // 發表日期依原始模型公告，來源與格式查核記錄見 docs/AI_MODELS.md。
  var modelRepositorySuggestions = [
    { title: "Qwen3.5 0.8B", released: "2026-03-02", mlx: "mlx-community/Qwen3.5-0.8B-4bit", gguf: "unsloth/Qwen3.5-0.8B-GGUF" },
    { title: "Qwen3.5 2B", released: "2026-03-02", mlx: "mlx-community/Qwen3.5-2B-4bit", gguf: "unsloth/Qwen3.5-2B-GGUF" },
    { title: "Qwen3.5 4B", released: "2026-03-02", mlx: "mlx-community/Qwen3.5-4B-4bit", gguf: "unsloth/Qwen3.5-4B-GGUF" },
    { title: "Qwen3.5 9B", released: "2026-03-02", mlx: "mlx-community/Qwen3.5-9B-4bit", gguf: "unsloth/Qwen3.5-9B-GGUF" },
    { title: "Gemma 4 E2B", released: "2026-04-02", mlx: "mlx-community/gemma-4-e2b-it-4bit", gguf: "unsloth/gemma-4-E2B-it-GGUF" },
    { title: "Gemma 4 E4B", released: "2026-04-02", mlx: "mlx-community/gemma-4-e4b-it-4bit", gguf: "unsloth/gemma-4-E4B-it-GGUF" }
  ];

  var savedAdjustmentPanel = localStorage.getItem("photoStyle.activeAdjustmentPanel") || "film";
  var savedAdjustmentMode = localStorage.getItem("photoStyle.adjustmentMode");
  var state = {
    page: "home",
    repositoryFormat: "mlx",
    repositoryQuery: "",
    sourceFileName: "",
    histogramVisible: false,
    whiteBalancePicking: false,
    repairEditing: false,
    liquifyEditing: false,
    isApplyingLiquify: false,
    isRepairingImage: false,
    sidebarCustomCollapsed: localStorage.getItem("photoStyle.sidebarGroup.custom") === "true",
    sidebarBuiltinCollapsed: localStorage.getItem("photoStyle.sidebarGroup.builtin") === "true",
    sidebarCollapsed: localStorage.getItem("photoStyle.sidebarCollapsed") === "true",
    showHelp: localStorage.getItem("photoStyle.showHelp") !== "false",
    appearance: localStorage.getItem("photoStyle.appearance") || "comfortable",
    language: L.preference(),
    thumbnailSize: normalizedThumbnailSize(localStorage.getItem("photoStyle.thumbnailSize")),
    showAllFilms: false,
    exposureExpansionEnabled: false,
    highlightProtectionEnabled: true,
    modernFilmExposureEnabled: false,
    hdrFeatureEnabled: true,
    lensCorrectionEnabled: true,
    originalResolutionEditing: false,
    rawDecoderBackend: "system",
    computeBackend: "system",
    rawDecoders: window.PhotoNativeBridge ? [] : ["system", "software"],
    computeBackends: window.PhotoNativeBridge ? [] : ["system", "vulkan"],
    mcp: { enabled: true, running: false, status: "啟動中", endpoint: "http://127.0.0.1:8765/mcp", connectionFile: "" },
    selectedCustomFilmID: null,
    selectedStyle: localStorage.getItem("photoStyle.selectedStyle") || "original",
    styles: [],
    adjustments: {},
    cropAspectRatios: [
      { id: "original", title: "關閉" },
      { id: "source", title: "原始比例" },
      { id: "free", title: "自由裁切" },
      { id: "threeTwo", title: "3:2" },
      { id: "oneOne", title: "1:1" },
      { id: "fourThree", title: "4:3" },
      { id: "sixteenNine", title: "16:9" }
    ],
    frameStyles: [],
    dateStyles: [],
    filmIlluminants: [],
    printRecipes: [],
    sourceImage: null,
    cropSourceImage: null,
    outputImage: null,
    loadingPreviewImage: null,
    sourceImageSize: null,
    hasImage: false,
    canSave: false,
    isLoadingImage: false,
    isRenderingPreview: false,
    isSwitchingComputeBackend: false,
    previewPhase: "",
    isComputing: false,
    computationStep: "",
    computationItems: [],
    computationCompletedItems: 0,
    isSavingImage: false,
    savingStep: "",
    cropEditing: false,
    promptDialog: {
      open: false,
      styleID: null
    },
    activeAdjustmentPanel: savedAdjustmentPanel,
    adjustmentMode: savedAdjustmentMode === "film" || savedAdjustmentMode === "digital"
      ? savedAdjustmentMode
      : (["global", "highlight", "midtone", "shadow"].indexOf(savedAdjustmentPanel) >= 0 ? "digital" : "film"),
    subjectMask: {
      available: false,
      detecting: false
    },
    ai: {
      ready: false,
      message: "",
      presets: [],
      modelChoices: [],
      selectedModelID: "",
      modelDirectoryPath: "",
      modelDirectoryScanning: false,
      modelDirectoryMessage: "",
      usingModelDirectory: false,
      download: { active: false, fraction: 0, percent: 0 }
    }
  };

  var app = document.getElementById("app");
  var busyDialog = document.getElementById("busyDialog");
  var pendingComputeBackendSwitch = null;
  var computeBackendSwitchSequence = 0;
  var repairBrush = new window.PhotoRepairBrush({
    root: app, state: function () { return state; }, text: function (s) { return L.text(s); }, escape: escapeHtml,
    busy: function () { return photoIsBusy(state); }, render: render, post: post,
    image: function () { return app.querySelector('.preview-image'); }, cancelGesture: cancelPreviewGesture,
    prepare: function () { flushPhotoEdits(); liquifyBrush.close(); cancelPreviewGesture(); state.cropEditing = false; state.whiteBalancePicking = false; }
  });
  function sourceBrushEditing() { return state.repairEditing || state.liquifyEditing; }
  function sourceBrushImage() {
    return state.liquifyEditing ? (state.liquifySourceImage || state.repairSourceImage || state.cropSourceImage)
      : (state.repairSourceImage || state.cropSourceImage);
  }
  var liquifyBrush = new window.PhotoLiquifyBrush({
    root: app, state: function () { return state; }, text: function (s) { return L.text(s); }, escape: escapeHtml,
    busy: function () { return photoIsBusy(state); }, render: render, post: post,
    image: function () { return app.querySelector('.preview-image'); }, cancelGesture: cancelPreviewGesture,
    toast: function (message) { window.handleNativeToast({message:message}); },
    prepare: function () {
      flushPhotoEdits(); cancelPreviewGesture(); filmHoverPreview.cancel(); clearCropPreviewHandoff();
      state.repairEditing = false; state.cropEditing = false; state.whiteBalancePicking = false;
    }
  });
  window.handleLiquifyResult = function (result) { liquifyBrush.result(result); };
  window.handleRepairPreparation = function (result) { repairBrush.prepared(result); };
  window.handleRepairResult = function (result) { repairBrush.result(result); };
  var filmHoverPreview = new window.PhotoFilmHoverPreview({
    root: app,
    context: function () { return { photoGeneration: state.photoGeneration, previewRevision: state.previewRevision, selectedLook: currentLookID() }; },
    available: function () {
      return state.page === 'home' && state.hasImage && !!state.outputImage && !photoIsBusy(state)
        && !state.isRenderingPreview && !(state.subjectMask && state.subjectMask.detecting)
        && !sourceBrushEditing() && !state.cropEditing && !state.whiteBalancePicking && !state.promptDialog.open
        && !pendingStyleSelection && !pendingLiveAdjustment && !pendingCropValues && !isDraggingAdjustment
        && !(exportDevelopment && exportDevelopment.isVisible());
    },
    post: post,
    captureView: function () { return Object.assign({}, previewTransform); },
    restoreView: function (view) { previewTransform = Object.assign({}, view); },
    changed: function () {
      setPreviewImageSource(false);
      var status = app.querySelector('.preview-status');
      if (status) status.textContent = previewStatusText();
    }
  });
  window.handleFilmHoverPreview = function (payload) { filmHoverPreview.receive(payload); };
  var deferredExportToast = null;
  var exportDevelopment = new window.PhotoExportDevelopment(document.getElementById('exportDevelopment'), function () {
    updateBusyDialog();
    if (!exportDevelopment.isVisible() && deferredExportToast) {
      var message = deferredExportToast;
      deferredExportToast = null;
      window.handleNativeToast(message);
    }
  });
  window.handleExportDevelopment = function (payload) {
    if (payload.phase === 'begin') { deferredExportToast = null; exportDevelopment.start(payload.id, payload.image, payload.timing); }
    else if (payload.phase === 'progress') exportDevelopment.update(payload.id, payload.stage, payload.progress);
    else if (payload.phase === 'complete') exportDevelopment.finish(payload.id, payload.image, payload.durationMs);
    else if (payload.phase === 'cancel') exportDevelopment.cancel(payload.id);
  };
  var busyTitle = document.getElementById("busyTitle");
  var busyStep = document.getElementById("busyStep");
  var busyItems = document.getElementById("busyItems");
  var busyTime = document.getElementById("busyTime");
  var busySeconds = document.getElementById("busySeconds");
  var busyCancel = document.getElementById("busyCancel");
  var toast = document.getElementById("toast");
  var toastTimer = null;
  var computeStartedAt = null;
  var computeTimer = null;
  var previewFit = null;
  var previewResizeObserver = null;
  var observedPreviewFrame = null;
  var previewTransform = { scale: 1, x: 0, y: 0 };
  var previewPointers = new Map();
  var previewGesture = null;
  var lastPreviewTap = { time: 0, x: 0, y: 0 };
  var liveAdjustmentTimer = null;
  var pendingLiveAdjustment = null;
  var isDraggingAdjustment = false;
  var adjustmentInteraction = null;
  var adjustmentInteractionSequence = 0;
  var styleDrag = null;
  var cropGesture = null;
  var cropMouseFallbackController = null;
  var cropEditSnapshot = null;
  var cropPreviewHandoff = null;
  var cropUpdateTimer = null;
  var pendingCropValues = null;
  var pendingCropStyle = null;
  var pendingCropGeneration = 0;
  var photoEditGeneration = 0;
  var isDraggingCrop = false;
  var styleOrderKey = "photoStyle.styleOrder";
  var selectedStyleKey = "photoStyle.selectedStyle";
  var enabledStylesKey = "photoStyle.enabledFilms.v2";
  var adjustmentPanelsByMode = {
    film: [["chemistry", "藥水"], ["film", "沖洗"], ["scanner", "掃描"], ["frameWatermark", "外框"]],
    digital: [["global", "整體"], ["highlight", "亮部"], ["midtone", "中調"], ["shadow", "暗部"], ["frameWatermark", "外框"]]
  };
  var filmDisclosureState = {};
  var previewHoldTimer = null;
  var tooltip = null;
  var tooltipAnchor = null;
  var tooltipDismissTimer = null;
  var helpSequence = 0;
  var isComposingRepositoryQuery = false;
  var isComposingFilmQuery = false;
  var pendingStyleSelection = null;
  var thumbnailObserver = null;
  var thumbnailRequestTimer = null;
  var lastThumbnailRequest = "";
  var thumbnailViewport = readThumbnailViewport();

  var sidebarReorder = new window.PhotoSidebarReorder({
    root: app,
    available: function () { return !photoIsBusy(state); },
    begin: function () { filmHoverPreview.cancel(); hideTooltip(); },
    commit: function (sourceID, targetID, after) {
      var ids = applyStyleOrder(catalogStyles(), readStyleOrder()).map(function (style) { return style.id; });
      var source = state.styles.find(function (style) { return style.id === sourceID; });
      var target = state.styles.find(function (style) { return style.id === targetID; });
      if (!source || !target || sourceID === 'original' || targetID === 'original' || !!source.isCustom !== !!target.isCustom) return;
      ids = ids.filter(function (id) { return id !== sourceID; });
      var index = ids.indexOf(targetID);
      if (index < 0) return;
      ids.splice(index + (after ? 1 : 0), 0, sourceID);
      persistStyleOrder(ids);
      render();
    }
  });

  function readThumbnailViewport() {
    try { return JSON.parse(localStorage.getItem("photoStyle.thumbnailViewport.v1")) || {}; }
    catch (_) { return {}; }
  }

  function rememberThumbnailViewport() {
    var section = app.querySelector(".photo-directory");
    var list = section && section.querySelector(".photo-thumbnail-list");
    if (!list || !list.children.length) return;
    thumbnailViewport = { path: section.dataset.directoryPath, left: list.scrollLeft,
      selectedID: section.dataset.selectedPhoto || "" };
    localStorage.setItem("photoStyle.thumbnailViewport.v1", JSON.stringify(thumbnailViewport));
  }

  // 縮圖列不隨每次狀態更新重建：內容相同時沿用原節點、事件與可視範圍觀察器。
  var heldPhotoDirectory = null;

  function photoDirectoryKey() {
    return [state.photoDirectory, photoDisplayMode, photoIsBusy(state), state.language, normalizedThumbnailSize(state.thumbnailSize)];
  }

  function markPhotoDirectory() {
    var section = app.querySelector(".photo-directory");
    if (section) section._directoryKey = photoDirectoryKey();
  }

  function reusablePhotoDirectory() {
    var section = state.page === "home" && app.querySelector(".photo-directory");
    if (!section || !section._directoryKey) return null;
    var key = photoDirectoryKey();
    return section._directoryKey.every(function (value, index) { return value === key[index]; }) ? section : null;
  }

  function disconnectThumbnailObserver() {
    if (thumbnailObserver) thumbnailObserver.disconnect();
    thumbnailObserver = null;
    if (thumbnailRequestTimer) clearTimeout(thumbnailRequestTimer);
    thumbnailRequestTimer = null;
  }

  function requestVisibleThumbnails() {
    thumbnailRequestTimer = null;
    var list = app.querySelector(".photo-thumbnail-list");
    var ids = [];
    if (list && state.page === "home") {
      var viewport = list.getBoundingClientRect();
      list.querySelectorAll("[data-directory-photo]").forEach(function (node) {
        var rect = node.getBoundingClientRect();
        if (rect.right > viewport.left + 1 && rect.left < viewport.right - 1 && viewport.width > 0) {
          ids.push(node.dataset.directoryPhoto);
        }
      });
    }
    var key = JSON.stringify([(state.photoDirectory || {}).path, ids]);
    if (key !== lastThumbnailRequest) {
      lastThumbnailRequest = key;
      post("requestPhotoThumbnails", { ids: ids });
    }
    updateThumbnailArrows();
  }

  function scheduleThumbnailRequest() {
    if (!thumbnailRequestTimer) thumbnailRequestTimer = setTimeout(requestVisibleThumbnails, 16);
  }

  function updateThumbnailArrows() {
    var list = app.querySelector(".photo-thumbnail-list");
    if (!list) return;
    var previous = app.querySelector('[data-thumbnail-scroll="-1"]');
    var next = app.querySelector('[data-thumbnail-scroll="1"]');
    if (previous) previous.disabled = list.scrollLeft <= 1;
    if (next) next.disabled = list.scrollLeft >= list.scrollWidth - list.clientWidth - 1;
  }

  function observePhotoThumbnails() {
    disconnectThumbnailObserver();
    lastThumbnailRequest = "";
    var section = app.querySelector(".photo-directory");
    var list = section && section.querySelector(".photo-thumbnail-list");
    if (!list) { scheduleThumbnailRequest(); return; }
    var selected = list.querySelector(".selected");
    // Selection changes must not reposition the current directory viewport.
    if (thumbnailViewport.path === section.dataset.directoryPath) {
      list.scrollLeft = Math.max(0, Number(thumbnailViewport.left) || 0);
    } else if (selected) {
      list.scrollLeft = Math.max(0, selected.offsetLeft - list.offsetLeft - (list.clientWidth - selected.offsetWidth) / 2);
    }
    if ("IntersectionObserver" in window) {
      thumbnailObserver = new IntersectionObserver(scheduleThumbnailRequest, { root: list, threshold: 0.01 });
      list.querySelectorAll("[data-directory-photo]").forEach(function (node) { thumbnailObserver.observe(node); });
    }
    focusPendingDirectoryPhoto();
    scheduleThumbnailRequest();
  }

  var pendingDirectoryFocus = null;
  window.handleFocusDirectoryPhoto = function (payload) {
    pendingDirectoryFocus = payload;
    focusPendingDirectoryPhoto();
  };

  function focusPendingDirectoryPhoto() {
    var request = pendingDirectoryFocus, directory = state.photoDirectory || {};
    if (!request) return;
    if (directory.path !== request.path) { pendingDirectoryFocus = null; return; }
    if (directory.isScanning || photoIsBusy(state)) return;
    var item = (directory.items || []).find(function (photo) { return photo.name === request.name; });
    // 複本沒有原照片的分類；必要時解除篩選，讓新照片可見並取得焦點。
    if (item && photoDisplayMode.indexOf('tag:') === 0 &&
        (item.tags || []).indexOf(photoDisplayMode.slice(4)) < 0) {
      photoDisplayMode = 'standard';
      localStorage.setItem('photoStyle.photoDisplayMode', photoDisplayMode);
      window.handlePhotoDirectoryState(directory);
      return;
    }
    var node = item && document.getElementById('photo-choice-' + item.id);
    var list = node && node.closest('.photo-thumbnail-list');
    if (!list || node.disabled) return;
    directorySelection.ids = new Set([item.id]);
    directorySelection.anchor = item.id;
    updateThumbnailSelection();
    list.scrollLeft = Math.max(0, node.offsetLeft - list.offsetLeft - (list.clientWidth - node.offsetWidth) / 2);
    node.focus({ preventScroll: true });
    pendingDirectoryFocus = null;
    rememberThumbnailViewport();
    scheduleThumbnailRequest();
  }


  function post(action, payload) {
    var body = Object.assign({ action: action }, payload || {});
    if (window.PhotoNativeBridge) {
      window.PhotoNativeBridge.post(body);
    } else if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.nativeBridge) {
      window.webkit.messageHandlers.nativeBridge.postMessage(body);
    }
  }

  function escapeHtml(value) {
    return String(value == null ? "" : value)
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;");
  }

  function clamp(value, min, max) {
    return Math.min(Math.max(Number(value) || 0, min), max);
  }

  function normalizedThumbnailSize(value) {
    return ["small", "medium", "large", "xlarge"].indexOf(value) >= 0 ? value : "medium";
  }

  var i18n = {
    traditionalChinese: {
      appName: "照片沖洗",
      brandTagline: "專屬 AI 底片暗房",
      edit: "編輯",
      promptDialogTitle: "編輯 Prompt",
      promptDialogHint: "自訂目標會優先於預設風格參數。可指定區域與數值，例如「三區顆粒皆為 0、中間調曝光 -20、強度 35」。儲存後按 AI 分析套用。",
      promptCustomized: "已自訂",
      grainBaselineHint: "底片顆粒量是各區的基準，與亮部、中調、暗部的顆粒量取較強效果；四者皆設為 0 即可完全關閉。",
      monochromeZoneHint: "黑白風格不使用區域色彩調整。",
      restore: "還原",
      cancel: "取消",
      save: "儲存"
    },
    english: {
      appName: "FilmDevelop",
      brandTagline: "PRIVATE AI FILM LAB",
      edit: "Edit",
      promptDialogTitle: "Edit Prompt",
      promptDialogHint: "Custom instructions override the default parameter guidance. Specify zones and values, e.g. “all zone grain 0, midtone exposure -20, strength 35”. Save, then run AI analysis.",
      promptCustomized: "Custom",
      grainBaselineHint: "Film grain amount sets the baseline for each zone. The stronger film or zone setting applies. Set it and highlight, midtone and shadow grain to 0 to disable all grain.",
      monochromeZoneHint: "Monochrome styles do not use zone color adjustments.",
      restore: "Restore",
      cancel: "Cancel",
      save: "Save"
    },
    japanese: {
      appName: "写真現像",
      brandTagline: "プライベート AI 暗室",
      edit: "編集",
      promptDialogTitle: "Prompt を編集",
      promptDialogHint: "カスタム指示は既定のパラメータより優先されます。例：「全領域の粒子0、中間調の露出-20、強度35」。保存後にAI解析を実行してください。",
      promptCustomized: "カスタム",
      grainBaselineHint: "フィルムの粒子量は各領域の基準値です。ハイライト・中間調・シャドウの粒子量と比較して強い方が適用されます。4つすべてを0にすると無効になります。",
      monochromeZoneHint: "白黒スタイルでは領域ごとの色調整を使用しません。",
      restore: "復元",
      cancel: "キャンセル",
      save: "保存"
    },
    korean: {
      appName: "사진 현상",
      brandTagline: "나만의 AI 필름 암실",
      edit: "편집",
      promptDialogTitle: "Prompt 편집",
      promptDialogHint: "사용자 지시가 기본 매개변수보다 우선합니다. 예: “모든 영역 입자 0, 중간톤 노출 -20, 강도 35”. 저장 후 AI 분석을 실행하세요.",
      promptCustomized: "사용자 지정",
      grainBaselineHint: "필름 입자량은 각 영역의 기준값입니다. 밝은 영역, 중간톤, 어두운 영역의 입자량과 비교해 더 강한 효과가 적용됩니다. 네 값을 모두 0으로 설정하면 꺼집니다.",
      monochromeZoneHint: "흑백 스타일은 영역별 색상 조정을 사용하지 않습니다.",
      restore: "복원",
      cancel: "취소",
      save: "저장"
    }
  };

  function languageKey() { return L.resolve(state.language); }

  function text(key) {
    var table = i18n[languageKey()] || i18n.traditionalChinese;
    return table[key] || i18n.traditionalChinese[key] || key;
  }

  function localizedStylePrompt(style) {
    var key = languageKey();
    if (style && style.prompts && style.prompts[key]) return style.prompts[key];
    if (style && style.prompt) return style.prompt;
    return localizedStyleDefaultPrompt(style);
  }

  function localizedStyleDefaultPrompt(style) {
    var key = languageKey();
    if (style && style.defaultPrompts && style.defaultPrompts[key]) return style.defaultPrompts[key];
    return (style && style.defaultPrompt) || "";
  }

  function isPromptCustomizedForLanguage(style) {
    var key = languageKey();
    if (style && Array.isArray(style.promptCustomizedLanguages)) {
      return style.promptCustomizedLanguages.indexOf(key) >= 0;
    }
    return Boolean(style && style.promptCustomized);
  }

  function signedLabel(value) {
    var rounded = Math.round(Number(value) || 0);
    return rounded > 0 ? "+" + rounded : String(rounded);
  }

  function vignetteBalance(adjustment) {
    return clamp((adjustment.vignette || 0) - (adjustment.devignette || 0), -100, 100);
  }

  function setAppearance(value) {
    state.appearance = value;
    localStorage.setItem("photoStyle.appearance", value);
    document.body.classList.toggle("dark", value === "dark");
    document.body.classList.toggle("bright", value === "bright");
  }

  function currentAdjustment() {
    return state.adjustments[state.selectedStyle] || {
      intensity: 50,
      exposure: 0,
      vibrance: 0,
      saturation: 0,
      whiteBalanceWarmth: 0,
      whiteBalanceTint: 0,
      brightness: 50,
      contrast: 0,
      grain: 0,
      filmColorModel: "spectral",
      printExposure: 0,
      printContrast: 50,
      developmentAmount: 0,
      developmentTime: 50,
      developmentDiffusion: 0.15,
      scannerSource: "film",
      paperProfile: "reference",
      layerResponse: 0,
      couplerAmount: 0,
      couplerRadius: 0.1,
      interimageAmount: 0,
      layerCalibration: 0,
      colorRevision: 0,
      effectsRevision: 0,
      filmSharpness: 0,
      filmGrain: 0,
      pushProcessing: 0,
      shootingExposure: 0,
      reciprocityData: 0,
      dyeFading: 0,
      fadingHumidity: 100,
      displayLight: 0,
      scanDodging: 0,
      scanBalance: 0,
      scanSharpness: 0,
      filmDust: 0,
      filmScratches: 0,
      dustPattern: 1,
      expiredYears: 0,
      flashExposure: 0,
      flashColor: 0,
      takingLight: 0,
      lightLeak: 0,
      lightLeakPosition: 90,
      lightLeakSpread: 50,
      filmWidthMM: 36,
      grainDistribution: 0,
      grainLayering: 0,
      emulsionMTF: 0,
      paperScatter: 0,
      paperWhite: 100,
      paperDensityOffset: 0,
      reciprocityAmount: 0,
      exposureSeconds: 1,
      halationBase: 50,
      halationRing: 0,
      printToner: "none",
      tonerAmount: 100,
      baseTint: "none",
      baseTintAmount: 100,
      silverRetention: 0,
      developerTemperature: 20,
      developerActivity: 100,
      developerContrast: 1,
      developerSpeed: 0,
      developerCompensation: 0,
      developerGrain: 0,
      developerAcutance: 0,
      developerRed: 0,
      developerGreen: 0,
      developerBlue: 0,
      developmentAgitation: 50,
      grainMode: "emulsion",
      grainSize: 1,
      grainClumping: 0,
      grainChroma: 0,
      bloomAmount: 0,
      bloomRadius: 0.4,
      bloomThreshold: 75,
      halationAmount: 0,
      halationRadius: 0.1,
      halationThreshold: 75,
      monochromeFilter: "none",
      monochromeFilterStrength: 0,
      vignette: 0,
      denoise: 0,
      devignette: 0,
      backgroundBlur: 0,
      skinWarmth: 0,
      skinWhitening: 0,
      skinSmoothing: 0,
      hdrAmount: 25,
      cropAspectRatio: "original",
      cropRotation: 0,
      cropScale: 100,
      cropWidth: 100,
      cropHeight: 100,
      cropHorizontalPosition: 0,
      cropVerticalPosition: 0,
      highlightExposure: 0,
      highlightIntensity: 0,
      highlightWarmth: 0,
      highlightGrain: 0,
      midtoneExposure: 0,
      midtoneIntensity: 0,
      midtoneWarmth: 0,
      midtoneGrain: 0,
      shadowExposure: 0,
      shadowIntensity: 0,
      shadowWarmth: 0,
      shadowGrain: 0,
      sourceToneZones: null,
      frameEnabled: false,
      frameStyle: "whitePaperThin",
      dateEnabled: false,
      dateStyle: "numeric"
    };
  }

  // 收藏偏好合併至代表款式；照片與自訂底片的配方 ID 維持原樣。
  function catalogStyleID(id) {
    var style = (state.styles || []).find(function (item) { return item.id === id; });
    return style && style.mergedInto && !state.showAllFilms ? style.mergedInto : id;
  }

  function catalogStyleIDs(ids) {
    return ids.map(catalogStyleID).filter(function (id, index, all) {
      return typeof id === "string" && all.indexOf(id) === index;
    });
  }

  function catalogStyles() {
    return (state.styles || []).filter(function (style) { return !style.isHiddenFromCatalog && (state.showAllFilms || !style.mergedInto); });
  }

  function readStyleOrder() {
    try {
      var stored = JSON.parse(localStorage.getItem(styleOrderKey) || "[]");
      return Array.isArray(stored) ? catalogStyleIDs(stored) : [];
    } catch (_) {
      return [];
    }
  }

  function applyStyleOrder(styles, order) {
    var map = {};
    styles.forEach(function (style) { map[style.id] = style; });
    var used = {};
    var ordered = order
      .filter(function (id) { return map[id]; })
      .map(function (id) {
        used[id] = true;
        return map[id];
      });
    styles.forEach(function (style) {
      if (!used[style.id]) ordered.push(style);
    });
    return ordered;
  }

  function persistStyleOrder(ids) {
    ids = catalogStyleIDs(ids);
    localStorage.setItem(styleOrderKey, JSON.stringify(ids));
    state.styles = applyStyleOrder(state.styles, ids);
  }

  function readEnabledStyleIDs() {
    var ordered = applyStyleOrder(catalogStyles(), readStyleOrder()).filter(function (style) { return style.isOriginal || style.isFilmStock || style.isCustom; });
    var allIDs = ordered.map(function (style) { return style.id; });
    if (allIDs.length === 0) return [];
    var defaults = ordered.filter(function (style) { return !style.mergedInto; }).map(function (style) { return style.id; });

    try {
      var raw = localStorage.getItem(enabledStylesKey);
      var stored = raw == null ? defaults : JSON.parse(raw);
      // Expanded family members have independent opt-in preferences; legacy
      // merged selections never implicitly enable them, unless every film is shown.
      if (Array.isArray(stored)) stored = catalogStyleIDs(stored);
      if (state.showAllFilms && Array.isArray(stored)) {
        var extras = JSON.parse(localStorage.getItem("photoStyle.enabledExpandedFilms.v1") || "[]");
        if (Array.isArray(extras)) stored = stored.concat(extras.filter(function (id) {
          return state.styles.some(function (style) { return style.id === id && style.mergedInto; });
        }));
      }
      var enabled = Array.isArray(stored)
        ? catalogStyleIDs(stored).filter(function (id) { return allIDs.indexOf(id) >= 0; })
        : [];
      if (allIDs.indexOf("original") >= 0 && enabled.indexOf("original") < 0) enabled.unshift("original");
      return enabled.length > 0 ? enabled : [allIDs[0]];
    } catch (_) {
      return defaults;
    }
  }

  function persistEnabledStyleIDs(ids) {
    var allIDs = applyStyleOrder(catalogStyles(), readStyleOrder()).map(function (style) { return style.id; });
    ids = catalogStyleIDs(ids);
    var filtered = ids.filter(function (id, index) {
      return allIDs.indexOf(id) >= 0 && ids.indexOf(id) === index;
    });
    if (allIDs.indexOf("original") >= 0 && filtered.indexOf("original") < 0) filtered.unshift("original");
    if (filtered.length === 0 && allIDs.length > 0) filtered = [allIDs[0]];
    if (state.showAllFilms) {
      localStorage.setItem("photoStyle.enabledExpandedFilms.v1", JSON.stringify(filtered.filter(function (id) {
        return state.styles.some(function (style) { return style.id === id && style.mergedInto; });
      })));
    }
    localStorage.setItem(enabledStylesKey, JSON.stringify(filtered.filter(function (id) {
      return !state.styles.some(function (style) { return style.id === id && style.mergedInto; });
    })));
    return filtered;
  }

  function enabledStyles() {
    var enabled = readEnabledStyleIDs();
    var folded = currentFoldedStyle();
    return applyStyleOrder(catalogStyles(), readStyleOrder()).reduce(function (list, style) {
      return list.concat(folded && folded.mergedInto === style.id ? [style, folded] : [style]);
    }, []).filter(function (style) {
      return style === folded || (style.isOriginal || style.isFilmStock || style.isCustom) && enabled.indexOf(style.id) >= 0;
    }).sort(function (a, b) {
      function group(style) { return style.id === "original" ? 0 : style.isCustom ? 1 : 2; }
      return group(a) - group(b);
    });
  }

  function persistSelectedStyle(styleID) {
    if (!styleID) return;
    localStorage.setItem(selectedStyleKey, styleID);
  }

  function currentLookID() { return state.selectedCustomFilmID || state.selectedStyle; }

  // 照片使用的底片若已併入相近款式，左側清單仍單獨列出，不受代表款是否勾選影響。
  function currentFoldedStyle() {
    var current = state.styles.find(function (style) { return style.id === currentLookID(); });
    return current && current.mergedInto && !state.showAllFilms ? current : null;
  }

  function setCurrentStyle(styleID, notifyNative) {
    filmHoverPreview.cancel();
    if (!styleID) return;
    var style = state.styles.find(function (item) { return item.id === styleID; });
    if (!style) return;
    var enabled = readEnabledStyleIDs();
    if (enabled.indexOf(styleID) < 0) persistEnabledStyleIDs(enabled.concat([styleID]));
    if (currentLookID() === styleID && !notifyNative) return;
    if (notifyNative) pendingStyleSelection = styleID;
    flushPhotoEdits(notifyNative ? "setStyle" : null, { style: styleID });
    discardPendingPhotoEdits();
    state.selectedStyle = style.baseStyle || styleID;
    state.selectedCustomFilmID = style.isCustom ? styleID : null;
    persistSelectedStyle(state.selectedStyle);
  }

  function ensureCurrentStyleEnabled(notifyNative) {
    var enabled = readEnabledStyleIDs();
    if (enabled.length === 0 || currentFoldedStyle()) return;
    if (enabled.indexOf(currentLookID()) < 0) {
      setCurrentStyle(enabled[0], notifyNative);
    }
  }

  function toggleStyleEnabled(styleID) {
    if (styleID === "original") return;
    var enabled = readEnabledStyleIDs();
    var index = enabled.indexOf(styleID);
    if (index >= 0) {
      if (enabled.length <= 1) return;
      enabled.splice(index, 1);
    } else {
      enabled.push(styleID);
    }

    enabled = persistEnabledStyleIDs(enabled);
    if (!currentFoldedStyle() && enabled.indexOf(currentLookID()) < 0) {
      setCurrentStyle(enabled[0], true);
    }
  }

  function render() {
    sidebarReorder.cancel();
    if (cropMouseFallbackController) { cropMouseFallbackController.abort(); cropMouseFallbackController = null; }
    L.setLanguage(state.language);
    document.title = text("appName");
    filmHoverPreview.sync();
    if (state.page === "styles") state.page = "films";
    // Replacing the input during marked-text composition discards the user's IME draft.
    // Native state is still received; compositionend renders the latest state.
    if (isComposingRepositoryQuery || isComposingFilmQuery) return;
    if (previewResizeObserver) previewResizeObserver.disconnect();
    observedPreviewFrame = null;
    hideTooltip();
    helpSequence = 0;
    rememberThumbnailViewport();
    heldPhotoDirectory = reusablePhotoDirectory();
    if (!heldPhotoDirectory) disconnectThumbnailObserver();
    setAppearance(state.appearance);
    var scrollPositions = {};
    app.querySelectorAll("[data-scroll-region]").forEach(function (node) {
      scrollPositions[node.dataset.scrollRegion] = { top: node.scrollTop, left: node.scrollLeft };
    });
    app.querySelectorAll("[data-film-disclosure]").forEach(function (details) {
      filmDisclosureState[details.dataset.filmDisclosure] = details.open;
    });
    var focused = document.activeElement;
    var focusID = focused && focused.id;
    var promptEditor = app.querySelector("#promptEditorText");
    var draft = promptEditor && state.promptDialog.open && promptEditor.dataset.promptStyle === state.promptDialog.styleID
      ? promptEditor.value : null;
    var selection = focused && (focused.id === "modelRepositoryQuery" || focused.id === "filmSearch")
      ? [focused.selectionStart, focused.selectionEnd]
      : (draft !== null && focused === promptEditor ? [promptEditor.selectionStart, promptEditor.selectionEnd] : null);
    var previousPreview = app.querySelector(".preview-image:not(.crop-source-image)");
    var preservePreview = previousPreview && !isCropEditorVisible(currentAdjustment())
      && previousPreview._photoGeneration === state.photoGeneration;
    if (previousPreview && !preservePreview && previousPreview._previewReveal) {
      cancelPreviewReveal(previousPreview);
    }
    cancelPreviewGesture();
    app.innerHTML = [
      renderTabs(),
      state.page === "home" ? renderHome() : "",
      state.page !== "home" ? '<div class="desktop-page" data-scroll-region="page">' : "",
      state.page === "films" ? renderFilmPage() : "",
      state.page === "ai" ? renderAI() : "",
      state.page === "settings" ? renderSettings() : "",
      state.page !== "home" ? "</div>" : "",
      state.promptDialog && state.promptDialog.open ? renderPromptDialog() : ""
    ].join("");
    if (heldPhotoDirectory) app.querySelector("[data-held-directory]").replaceWith(heldPhotoDirectory);
    var nextPreview = app.querySelector(".preview-image:not(.crop-source-image)");
    if (nextPreview) {
      var requestedSource = nextPreview.getAttribute("src");
      if (preservePreview) {
        nextPreview.replaceWith(previousPreview);
        previousPreview._photoGeneration = state.photoGeneration;
        // 狀態更新會重建外框；同張照片的顯影底圖與動畫必須繼續保留。
        if (previousPreview._previewReveal) {
          previousPreview.parentElement.insertBefore(previousPreview._previewReveal.base, previousPreview);
        }
        updatePreviewImage(previousPreview, requestedSource);
      } else {
        nextPreview._photoGeneration = state.photoGeneration;
        nextPreview._requestedPreviewSource = requestedSource;
        nextPreview._isLoadingPreview = state.isLoadingImage || requestedSource === state.loadingPreviewImage;
      }
    }
    prepareNativeTooltips();
    bindEvents();
    filmHoverPreview.sync();
    app.querySelectorAll("[data-scroll-region]").forEach(function (node) {
      if (node.dataset.scrollRegion === "photo-thumbnails") return;
      var position = scrollPositions[node.dataset.scrollRegion] || {};
      node.scrollTop = position.top || 0;
      node.scrollLeft = position.left || 0;
    });
    var replacementEditor = app.querySelector("#promptEditorText");
    if (draft !== null && replacementEditor) replacementEditor.value = draft;
    if (focusID) {
      var replacement = document.getElementById(focusID);
      if (replacement) {
        replacement.focus({ preventScroll: true });
        if (selection && (replacement === replacementEditor || replacement.id === "modelRepositoryQuery" || replacement.id === "filmSearch")) {
          replacement.setSelectionRange(selection[0], selection[1]);
        }
      }
    }
    hideTooltip();
    fitPreviewImage();
    updateCropPreviewHandoff();
    updateBusyDialog();
  }

  function styleTitle(style) { return style.isCustom ? style.title : L.text(style.title); }

  function renderTabs() {
    var tabs = [
      ["home", L.text("工作台"), "home"],
      ["films", L.text("底片庫"), "film"],
      ["ai", L.text("AI 核心"), "cpu"],
      ["settings", L.text("設定"), "settings"]
    ];
    return [
      '<header class="app-header' + (state.page === 'home' && sourceBrushEditing() ? (state.liquifyEditing ? ' repair-header liquify-header' : ' repair-header') : '') + '">',
      '<div class="app-brand" aria-label="' + escapeHtml(text("appName")) + '">',
      '<img class="brand-mark" src="app-icon.png" alt="" width="32" height="32">',
      '<span class="brand-copy"><strong>' + escapeHtml(text("appName")) + '</strong><small>' + escapeHtml(text("brandTagline")) + '</small></span>',
      "</div>",
      state.page === 'home' ? repairBrush.panel() + liquifyBrush.panel() : '',
      L.html('<nav class="tabs" aria-label="主要功能">'),
      tabs.map(function (tab) {
        var active = state.page === tab[0];
        return [
          '<button class="tab ' + (active ? "active" : "") + '" data-page="' + tab[0] + '" type="button"' + (active ? ' aria-current="page"' : "") + ">",
          iconSvg(tab[2]),
          '<span>' + tab[1] + "</span>",
          "</button>"
        ].join("");
      }).join(""),
      "</nav>",
      "</header>"
    ].join("");
  }

  function renderStyleSidebar() {
    return [
      L.html('<aside class="style-sidebar" aria-label="底片收藏">'),
      '<div class="sidebar-heading"><span class="eyebrow">' + escapeHtml(L.text('底片收藏')) + '</span><button class="sidebar-collapse-toggle" type="button" aria-controls="filmSidebarList" aria-expanded="' + !state.sidebarCollapsed + '" aria-label="' + (state.sidebarCollapsed ? L.text('展開底片收藏') : L.text('收合底片收藏')) + '">' + iconSvg('chevronLeft') + '</button></div>',
      '<div id="filmSidebarList" class="sidebar-style-list" data-scroll-region="styles">',
      enabledStyles().map(function (style, index, styles) {
        var active = style.id === currentLookID();
        var colors = style.palette || ["#aaa", "#ddd", "#fff"];
        var kind = style.isFilmStock ? "film" : "style";
        var label = (style.isOriginal ? "" : L.text("底片：")) + styleTitle(style);
        var group = style.isCustom ? 'custom' : style.id === 'original' ? 'original' : 'builtin';
        var previous = index ? (styles[index - 1].isCustom ? 'custom' : styles[index - 1].id === 'original' ? 'original' : 'builtin') : group;
        var collapsed = group === 'custom' ? state.sidebarCustomCollapsed : group === 'builtin' ? state.sidebarBuiltinCollapsed : false;
        var groupTitle = group === 'custom' ? L.text('自訂底片') : L.text('內建底片');
        var divider = group !== 'original' && (!index || group !== previous)
          ? '<button class="sidebar-film-divider" type="button" data-toggle-sidebar-group="' + group + '" aria-expanded="' + !collapsed + '" aria-label="' + escapeHtml(groupTitle) + '" title="' + escapeHtml(groupTitle) + '"><span>' + escapeHtml(groupTitle) + '</span>' + iconSvg('chevronDown') + '</button>' : '';
        if (collapsed) return divider;
        return divider + '<button class="sidebar-style ' + (active ? "active" : "") + '" data-select-style="' + escapeHtml(style.id) + '" data-sort-group="' + group + '" data-style-kind="' + kind + '" type="button" aria-label="' + escapeHtml(label) + '" aria-pressed="' + active + '">' +
          '<span class="sidebar-swatch" style="background:linear-gradient(140deg,' + colors.map(escapeHtml).join(",") + ')">' + iconSvg(style.isOriginal ? "photos" : style.isFilmStock ? "film" : "styles") + '</span>' +
          '<span><strong>' + escapeHtml(styleTitle(style)) + '</strong></span></button>';
      }).join(""),
      '</div>',
      '</aside>'
    ].join("");
  }

  function renderHome() {
    var adjustment = currentAdjustment();
    var cropEditorVisible = !sourceBrushEditing() && !state.isLoadingImage && !!state.outputImage && isCropEditorVisible(adjustment);
    var previewSource = sourceBrushEditing() ? sourceBrushImage() : (state.isLoadingImage ? state.loadingPreviewImage : (filmHoverPreview.imageSource() || state.outputImage || state.loadingPreviewImage));
    var busy = state.isLoadingImage || state.isComputing || state.isSavingImage;
    return [
      '<div class="home-workspace' + (state.liquifyEditing ? ' liquify-active' : state.repairEditing ? ' repair-active' : '') + (state.sidebarCollapsed ? ' sidebar-collapsed' : '') + '">',
      renderStyleSidebar(),
      '<div class="preview-pane">',
      '<div class="preview-head"><div class="preview-file"><p class="eyebrow">' + escapeHtml(L.text('照片工作台')) + '</p><h1 class="section-title" title="' + escapeHtml(state.sourceFileName) + '">' + escapeHtml(state.sourceFileName || L.text("照片預覽")) + '</h1></div>',
      '<div class="preview-head-actions">',
      L.html('<button class="photo-directory-button" data-action="browsePhotoDirectory" type="button" title="選取照片目錄（⇧⌘O）"') + (photoIsBusy(state) ? ' disabled' : '') + '>' + iconSvg("folderOpen") + L.html('<span>選取目錄</span></button>'),
      L.html('<div class="edit-history-actions" role="group" aria-label="編輯歷程">') + ['undoEdit', 'redoEdit'].map(function (action, index) {
        var available = index ? state.canRedo : state.canUndo;
        var label = index ? L.text('下一步') : L.text('上一步');
        return '<button class="photo-directory-button edit-history-button" data-action="' + action + '" type="button" aria-label="' + label + '" title="' + label + '"' + (!available || photoIsBusy(state) ? ' disabled' : '') + '>' + iconSvg(index ? 'redo' : 'undo') + '</button>';
      }).join('') + '</div>',
      liquifyBrush.toolbar() + repairBrush.toolbar() + renderCropQuickControl(adjustment) + L.html('<button type="button" class="photo-directory-button white-balance-picker" data-white-balance-picker aria-label="白平衡滴管" title="白平衡滴管：點選照片中的灰色或白色區域" aria-pressed="') + state.whiteBalancePicking + '"' + (!state.hasImage || photoIsBusy(state) || state.isRenderingPreview || state.cropEditing || sourceBrushEditing() ? ' disabled' : '') + '>' + iconSvg('eyedropper') + '</button></div></div>',
      L.html('<div class="preview-frame" tabindex="0" aria-label="照片預覽區">'),
      previewSource
        ? (cropEditorVisible ? renderCropEditor() : [
          state.outputImage && state.loadingPreviewImage && !state.isLoadingImage ? '<img class="preview-loading-image" src="' + state.loadingPreviewImage + '" alt="" aria-hidden="true" draggable="false">' : "",
          '<img class="preview-image" src="' + previewSource + L.html('" alt="照片預覽" draggable="false">'),
          !sourceBrushEditing() && state.sourceImage && !state.isLoadingImage && state.outputImage ? previewCompareButton() : ""
        ].join(""))
        : (!state.hasImage && !state.isLoadingImage && !state.isRenderingPreview ? '<div class="empty-preview">' + iconSvg("photos") + '<strong>' + renderHelp(L.text("選取目錄後，從下方縮圖開啟照片；也可以直接拖入照片。支援 JPEG、PNG、HEIC 與 RAW。"), L.text("給照片一點底片的溫度")) + '</strong>' +
          '<button class="empty-open" data-action="browsePhotoDirectory" type="button" ' + (busy ? "disabled" : "") + L.html('>選取目錄 <kbd>⇧⌘O</kbd></button></div>') : ""),
      repairBrush.overlay() + liquifyBrush.overlay(),
      L.html('<aside class="preview-histogram" aria-label="RGB 三原色直方圖"') + (state.histogramVisible && !cropEditorVisible ? '' : ' hidden') + L.html('><div class="histogram-heading"><button type="button" data-close-histogram aria-label="關閉直方圖">×</button></div><canvas width="256" height="100" role="img" aria-label="目前預覽的紅、綠、藍亮度分布"></canvas><div class="histogram-scale"><span>0</span><span>255</span></div></aside>'),
      '</div>',
      '<footer class="canvas-footer"><span class="preview-status">' + escapeHtml(previewStatusText()) + '</span>',
      L.html('<div class="preview-feedback" data-preview-feedback role="status" aria-live="polite" hidden><span class="preview-spinner" aria-hidden="true"></span><strong data-preview-feedback-title></strong><button data-action="cancelSubjectMaskDetection" type="button" hidden>取消偵測</button><button data-action="setupRAWDecoder" type="button" hidden>安裝 RAW 解碼器</button><button data-action="retryPreview" type="button" hidden>重新載入預覽</button></div>'),
      state.hasImage ? '<span class="canvas-hint">' + renderHelp(L.text("滾輪可放大縮小，放大後按住滑鼠左鍵拖曳移動；按「符合視窗」還原。按住空白鍵或右下角的比較按鈕可看原圖。"), L.text("原圖比較")) + L.html('</span><div class="canvas-actions"><button class="canvas-export" data-action="saveImage" type="button" title="匯出照片（⌘S）"') + (!state.canSave || photoIsBusy(state) ? ' disabled' : '') + '>' + iconSvg("exportImage") + L.html('匯出</button><div class="zoom-controls"><button data-zoom="zoomOut" aria-label="縮小" title="縮小（⌘−）">−</button><button data-zoom="zoomFit" title="符合視窗（⌘0）">符合視窗</button><button data-zoom="zoomIn" aria-label="放大" title="放大（⌘+）">＋</button></div></div>') : '<span class="canvas-hint">' + renderHelp(L.text("影像處理皆在這部 Mac 上完成。"), L.text("本機處理")) + '</span>',
      '</footer>', heldPhotoDirectory ? '<div data-held-directory></div>' : renderPhotoDirectory(), '</div>',
      L.html('<aside class="adjustment-pane" aria-label="影像調整" data-scroll-region="adjustments"') + (sourceBrushEditing() ? ' inert' : '') + '>',
      L.html('<div class="inspector-heading"><span class="eyebrow">沖洗</span><div class="inspector-heading-row"><h2>影像調整</h2>'),
      L.html('<div class="inspector-actions"><button class="preview-ai-button adjustment-reset-button" data-action="resetAdjustments" type="button" title="回到原片，並將影像、裁切、外框與日期調整恢復預設。"') + (!state.hasImage || photoIsBusy(state) ? ' disabled' : '') + L.html('>恢復預設值</button>'),
      L.html('<button id="previewRecompute" class="preview-ai-button" data-action="applyStyle" type="button" title="AI 輔助計算（⌘Return）" aria-keyshortcuts="Meta+Enter" ') +
        (state.selectedStyle === "original" || !state.hasImage || !state.ai.ready || state.ai.busy || photoIsBusy(state) ? "disabled" : "") + '>' + iconSvg("sparkles") + L.html('<span>AI 輔助計算</span></button></div></div></div>'),
      renderCalculationNotice(),
      renderAdjustmentPanel(),
      '</aside></div>'
    ].join("");
  }

  // 已編輯的照片停在當時的計算；更新時數值不變，只換成最新的計算。
  function renderCalculationNotice() {
    if (!state.hasImage || !state.calculationOutdated) return '';
    return '<div class="calculation-notice">' +
      renderHelp(L.text("更新後各項數值不變，但會採用修正過的 RAW 亮部顏色與底片白色；越早編輯的照片變化越大，可以按「上一步」還原。選取多張照片時會一起更新。"), L.text("這張照片使用較早的計算")) +
      '<button class="preview-ai-button" data-action="updateCalculation" type="button"' + (photoIsBusy(state) ? ' disabled' : '') + '>' + escapeHtml(L.text("更新計算")) + '</button></div>';
  }

  function renderPhotoThumbnail(item) {
    if (item.thumbnail) return '<img src="' + escapeHtml(item.thumbnail) + '" alt="" draggable="false">';
    var label = item.isLoading ? L.text('正在載入縮圖') : (item.failed ? L.text('無法產生縮圖') : L.text('捲動至此處載入縮圖'));
    return '<span class="photo-thumbnail-placeholder" role="img" aria-label="' + label + '">' +
      (item.isLoading ? '<span class="photo-directory-spinner" aria-hidden="true"></span>' : iconSvg('photos')) + '</span>';
  }

  var photoDisplayMode = localStorage.getItem('photoStyle.photoDisplayMode') || 'standard';

  function photoDirectoryCategories() {
    var directory = state.photoDirectory || {};
    return Array.from(new Set((directory.categories || []).concat(
      (directory.items || []).reduce(function (tags, item) { return tags.concat(item.tags || []); }, []))))
      .filter(function (tag) { return typeof tag === 'string'; }).sort(function (a, b) { return a.localeCompare(b); });
  }

  function visibleDirectoryPhotos() {
    var items = ((state.photoDirectory || {}).items || []).slice();
    if (photoDisplayMode === 'rating') {
      // Stable ties keep the directory's standard ordering.
      items.sort(function (a, b) { return (Number(b.rating) || 0) - (Number(a.rating) || 0); });
    } else if (photoDisplayMode === 'time') {
      // The directory arrives in natural filename order, which also breaks time/rating ties.
      items.sort(function (a, b) {
        var left = typeof a.modifiedAt === 'number' && Number.isFinite(a.modifiedAt) ? a.modifiedAt : Infinity;
        var right = typeof b.modifiedAt === 'number' && Number.isFinite(b.modifiedAt) ? b.modifiedAt : Infinity;
        return left === right ? 0 : (left < right ? -1 : 1);
      });
    } else if (photoDisplayMode.indexOf('tag:') === 0) {
      var tag = photoDisplayMode.slice(4);
      items = items.filter(function (item) { return (item.tags || []).indexOf(tag) >= 0; });
    }
    return items;
  }

  function renderPhotoDisplayOptions() {
    var categories = photoDirectoryCategories();
    // Keep a remembered category visible even when this directory has no matches.
    if (photoDisplayMode.indexOf('tag:') === 0 && categories.indexOf(photoDisplayMode.slice(4)) < 0) categories.push(photoDisplayMode.slice(4));
    return option('standard', L.text('標準排序'), photoDisplayMode) +
      option('time', L.text('按照時間'), photoDisplayMode) +
      option('rating', L.text('按照分級'), photoDisplayMode) + categories.map(function (tag) {
        return '<option value="' + escapeHtml('tag:' + tag) + '"' + (photoDisplayMode === 'tag:' + tag ? ' selected' : '') + '>' + escapeHtml(tag) + '</option>';
      }).join('');
  }

  var directorySelection = { path: null, ids: new Set(), anchor: null, active: null };

  function syncDirectorySelection() {
    var directory = state.photoDirectory || {}, items = visibleDirectoryPhotos();
    var active = (items.find(function (item) { return item.selected; }) || {}).id || null;
    if (directorySelection.path !== directory.path) {
      directorySelection = { path: directory.path, ids: new Set(), anchor: active, active: active };
      if (active) directorySelection.ids.add(active);
    } else {
      var valid = new Set(items.map(function (item) { return item.id; }));
      directorySelection.ids.forEach(function (id) { if (!valid.has(id)) directorySelection.ids.delete(id); });
      if (!valid.has(directorySelection.anchor)) directorySelection.anchor = active;
      if (active !== directorySelection.active && active && !directorySelection.ids.has(active)) {
        directorySelection.ids = new Set([active]);
        directorySelection.anchor = active;
      }
      directorySelection.active = active;
    }
  }

  function selectionModifier(event) {
    return /Mac/.test(navigator.platform || "") ? event.metaKey : event.ctrlKey;
  }

  function selectThumbnail(id, event) {
    syncDirectorySelection();
    var selection = directorySelection;
    var ids = visibleDirectoryPhotos().map(function (item) { return item.id; });
    if (event.shiftKey && ids.indexOf(selection.anchor) >= 0) {
      var from = ids.indexOf(selection.anchor), to = ids.indexOf(id);
      if (!selectionModifier(event)) selection.ids.clear();
      ids.slice(Math.min(from, to), Math.max(from, to) + 1).forEach(function (value) { selection.ids.add(value); });
    } else if (selectionModifier(event)) {
      if (selection.ids.has(id)) selection.ids.delete(id); else selection.ids.add(id);
      selection.anchor = id;
    } else {
      selection.ids = new Set([id]);
      selection.anchor = id;
    }
    updateThumbnailSelection();
  }

  function updateThumbnailSelection() {
    app.querySelectorAll('[data-directory-photo]').forEach(function (button) {
      var selected = directorySelection.ids.has(button.dataset.directoryPhoto);
      button.classList.toggle('selected', selected);
      button.setAttribute('aria-pressed', String(selected));
    });
  }

  function renderPhotoOrganization(item) {
    var rating = Math.max(0, Math.min(5, Math.floor(Number(item.rating) || 0)));
    var tags = Array.isArray(item.tags) ? item.tags.filter(function (tag) { return typeof tag === 'string'; }) : [];
    var stars = '★'.repeat(rating) + '☆'.repeat(5 - rating);
    var label = (rating ? stars : L.text('未分級')) + (tags.length ? ' · ' + tags.join('、') : '');
    return '<span class="photo-thumbnail-metadata" data-tooltip="' + escapeHtml(label) + '" aria-label="' + escapeHtml(label) + '">' +
      '<span class="photo-thumbnail-rating' + (rating ? ' rated' : '') + '" aria-hidden="true">' + stars + '</span>' +
      '<span class="photo-thumbnail-tags">' + escapeHtml(tags.join(' · ')) + '</span></span>';
  }

  function renderPhotoDirectory() {
    var catalog = (state.photoDirectory || {}).categories;
    if (Array.isArray(catalog) && !(state.photoDirectory || {}).isScanning &&
        photoDisplayMode.indexOf('tag:') === 0 && catalog.indexOf(photoDisplayMode.slice(4)) < 0) {
      photoDisplayMode = 'standard';
      localStorage.setItem('photoStyle.photoDisplayMode', photoDisplayMode);
    }
    syncDirectorySelection();
    var directory = state.photoDirectory || {};
    if (!directory.path && !directory.isScanning && !L.text(directory.message)) return "";
    var items = visibleDirectoryPhotos();
    var selectedIndex = items.findIndex(function (item) { return item.selected; });
    var selected = selectedIndex >= 0 ? items[selectedIndex] : null;
    var countLabel = selectedIndex >= 0
      ? L.text('第 ' + (selectedIndex + 1) + ' 張／共 ' + items.length + ' 張')
      : L.text('共 ' + items.length + ' 張');
    var busy = photoIsBusy(state);
    var loading = !!(directory.isScanning || directory.isLoadingThumbnails);
    var spinner = '<span class="photo-directory-spinner" aria-hidden="true"></span>';
    return '<section class="photo-directory" data-directory-path="' + escapeHtml(directory.path || '') + '" data-selected-photo="' + escapeHtml(selected ? selected.id : '') + '" data-thumbnail-size="' + normalizedThumbnailSize(state.thumbnailSize) + L.html('" aria-label="目錄照片縮圖">') +
      '<div class="photo-directory-heading"><div class="photo-directory-summary"><strong tabindex="0" data-tooltip="' + escapeHtml(directory.path || '') + '">' + escapeHtml(directory.name || L.text('照片目錄')) + '</strong><span class="photo-directory-status" role="status">' + (loading ? spinner : '') +
      (directory.isScanning ? L.text('正在掃描目錄…') : (escapeHtml(countLabel) + (directory.isLoadingThumbnails ? L.text(' · 正在載入縮圖…') : ''))) + '</span></div>' +
      L.html('<div class="photo-directory-controls"><label class="photo-display-mode" for="photoDisplayMode"><span>顯示方式</span><select id="photoDisplayMode" class="compact-select" aria-label="顯示方式">') +
      renderPhotoDisplayOptions() + L.html('</select></label><label class="photo-thumbnail-size" for="photoThumbnailSize"><span>縮圖</span><select id="photoThumbnailSize" class="compact-select" aria-label="縮圖大小">') +
      option('small', L.text('小'), state.thumbnailSize) + option('medium', L.text('中'), state.thumbnailSize) + option('large', L.text('大'), state.thumbnailSize) + option('xlarge', L.text('超大'), state.thumbnailSize) + '</select></label></div></div>' +
      (items.length ? L.html('<div class="photo-thumbnail-browser"><button class="photo-thumbnail-arrow" type="button" data-thumbnail-scroll="-1" aria-label="向左移動一張縮圖">‹</button>') +
        '<div class="photo-thumbnail-list" data-scroll-region="photo-thumbnails" aria-busy="' + loading + '">' + items.map(function (item, index) {
        return '<button class="photo-thumbnail' + (item.edited ? ' edited' : '') + (directorySelection.ids.has(item.id) ? ' selected' : '') + '" id="photo-choice-' + escapeHtml(item.id) + '" data-directory-photo="' + escapeHtml(item.id) + '" type="button" aria-pressed="' + directorySelection.ids.has(item.id) + '"' + (busy || directory.isScanning ? ' disabled' : '') + '>' +
          renderPhotoThumbnail(item) + '<span class="photo-thumbnail-caption"><span class="photo-thumbnail-name">' + escapeHtml(item.name) + '</span><span class="photo-thumbnail-index">#' + String(index + 1).padStart(4, '0') + '</span></span>' + renderPhotoOrganization(item) + '</button>';
      }).join('') + L.html('</div><button class="photo-thumbnail-arrow" type="button" data-thumbnail-scroll="1" aria-label="向右移動一張縮圖">›</button></div>') : '<p class="photo-directory-empty">' + escapeHtml(L.text(directory.message) || (directory.isScanning ? L.text('正在尋找照片…') : L.text(photoDisplayMode.indexOf('tag:') === 0 ? '此分類沒有照片。' : '這個目錄沒有可開啟的照片。'))) + '</p>') + '</section>';
  }

  // Thumbnail progress must not recreate the main photo, editors or scroll strip.
  window.handlePhotoDirectoryState = function (directory) {
    state.photoDirectory = directory || {};
    if (state.page !== "home") return;
    var oldSection = app.querySelector(".photo-directory");
    var container = document.createElement("div");
    container.innerHTML = renderPhotoDirectory();
    var newSection = container.firstElementChild;
    if (!newSection) {
      if (oldSection) {
        if (tooltipAnchor && oldSection.contains(tooltipAnchor)) hideTooltip();
        oldSection.remove();
      }
      return;
    }
    var oldButtons = oldSection ? oldSection.querySelectorAll("[data-directory-photo]") : [];
    var newButtons = newSection.querySelectorAll("[data-directory-photo]");
    var sameItems = oldSection && oldSection.dataset.directoryPath === newSection.dataset.directoryPath &&
      oldButtons.length === newButtons.length && Array.from(oldButtons).every(function (node, index) {
        return node.dataset.directoryPhoto === newButtons[index].dataset.directoryPhoto;
      });
    if (sameItems) {
      oldSection.dataset.selectedPhoto = newSection.dataset.selectedPhoto;
      var displaySelect = oldSection.querySelector('#photoDisplayMode');
      var replacementSelect = newSection.querySelector('#photoDisplayMode');
      if (displaySelect && displaySelect.innerHTML !== replacementSelect.innerHTML) displaySelect.innerHTML = replacementSelect.innerHTML;
      if (displaySelect) displaySelect.value = photoDisplayMode;
      var oldStatus = oldSection.querySelector(".photo-directory-status");
      var newStatus = newSection.querySelector(".photo-directory-status");
      if (oldStatus.innerHTML !== newStatus.innerHTML) oldStatus.innerHTML = newStatus.innerHTML;
      var list = oldSection.querySelector(".photo-thumbnail-list");
      if (list) list.setAttribute("aria-busy", String(!!directory.isLoadingThumbnails));
      oldButtons.forEach(function (node, index) {
        var replacement = newButtons[index];
        node.className = replacement.className;
        node.disabled = replacement.disabled;
        node.setAttribute("aria-pressed", replacement.getAttribute("aria-pressed"));
        if (node.firstElementChild.outerHTML !== replacement.firstElementChild.outerHTML) {
          node.firstElementChild.replaceWith(replacement.firstElementChild);
        }
        var oldMetadata = node.querySelector('.photo-thumbnail-metadata');
        var newMetadata = replacement.querySelector('.photo-thumbnail-metadata');
        if (oldMetadata && newMetadata && oldMetadata.outerHTML !== newMetadata.outerHTML) {
          if (tooltipAnchor && oldMetadata.contains(tooltipAnchor)) hideTooltip();
          oldMetadata.replaceWith(newMetadata);
        }
      });
      var empty = oldSection.querySelector(".photo-directory-empty");
      if (empty) empty.textContent = newSection.querySelector(".photo-directory-empty").textContent;
    } else {
      if (tooltipAnchor && oldSection && oldSection.contains(tooltipAnchor)) hideTooltip();
      rememberThumbnailViewport();
      disconnectThumbnailObserver();
      if (oldSection) oldSection.replaceWith(newSection);
      else { var footer = app.querySelector(".canvas-footer"); if (footer) footer.after(newSection); }
      bindPhotoDirectoryEvents();
      fitPreviewImage();
    }
    markPhotoDirectory();
    updateThumbnailArrows();
  };

  function previewStatusText() {
    var reviewedLook = filmHoverPreview.look();
    if (reviewedLook) {
      var reviewedFilm = state.styles.find(function (film) { return film.id === reviewedLook; });
      return L.text('預覽：') + (reviewedFilm ? styleTitle(reviewedFilm) : L.text('底片'));
    }
    if (state.isComputing) return L.text("AI 分析中");
    if (state.isSavingImage) return L.text("正在輸出");
    if (state.cropEditing && (currentAdjustment().cropAspectRatio || "original") !== "original") return L.text("裁切調整中");
    return state.hasImage ? L.text("即時預覽") : L.text("等待照片");
  }

  function renderCropQuickControl(adjustment) {
    var value = state.cropEditing ? (adjustment.cropAspectRatio || "original") : "original";
    var editing = state.cropEditing && value !== "original";
    return [
      '<div class="crop-quick-group">',
      L.html('<label class="crop-quick-control" for="previewCropAspectRatio"><span>裁切</span>'),
      '<select id="previewCropAspectRatio" class="compact-select" data-select="cropAspectRatio" ' + (!state.hasImage || sourceBrushEditing() ? "disabled" : "") + '>',
      (state.cropAspectRatios || []).map(function (option) {
        return '<option value="' + option.id + '" ' + (option.id === value ? "selected" : "") + '>' + escapeHtml(L.text(option.title)) + "</option>";
      }).join(""),
      L.html('<hr><option value="reset">還原</option>'),
      "</select></label>",
      editing ? L.html('<button class="crop-edit-toggle" data-crop-cancel type="button">取消</button>') : "",
      (adjustment.cropAspectRatio || "original") !== "original"
        ? '<button class="crop-edit-toggle" data-' + (editing ? "crop-done" : "crop-edit") + ' type="button">' + (editing ? L.text("完成") : L.text("調整")) + "</button>"
        : "",
      "</div>"
    ].join("");
  }

  function isCropEditorVisible(adjustment) {
    return Boolean(
      state.cropEditing
      && state.cropSourceImage
      && (adjustment.cropAspectRatio || "original") !== "original"
    );
  }

  function renderCropEditor() {
    return [
      '<img class="preview-image crop-source-image" src="' + state.cropSourceImage + L.html('" alt="裁切來源照片" draggable="false">'),
      L.html('<div id="cropFrameBox" class="crop-frame-box" data-crop-box tabindex="-1" aria-label="調整裁切框">'),
      '<div class="crop-image-clip"><img class="crop-window-image" src="' + state.cropSourceImage + '" draggable="false" alt=""></div>',
      '<div class="crop-rule-grid" aria-hidden="true"><i></i><i></i><i></i><i></i></div>',
      L.html('<div class="crop-move-surface" data-crop-move role="button" aria-label="拖曳移動裁切範圍"></div>'),
      ["nw", "ne", "sw", "se"].map(function (corner) {
        return '<button class="crop-rotate-zone crop-rotate-' + corner + '" data-crop-rotate="' + corner + L.html('" type="button" aria-label="拖曳旋轉照片"></button>');
      }).join(""),
      ["nw", "ne", "sw", "se"].map(function (corner) {
        return '<button class="crop-handle crop-handle-' + corner + '" data-crop-handle="' + corner + L.html('" type="button" aria-label="調整裁切框"></button>');
      }).join(""),
      "</div>",
      '<div class="crop-editor-hint">' + renderHelp(L.text('框內拖曳移動，角點拉伸裁切；角點外側按住左鍵旋轉。Shift 可對齊 1°，點角度可重設旋轉。'), L.text('裁切操作')) + L.html('<button type="button" data-crop-rotation-reset aria-label="重設旋轉">') + (currentAdjustment().cropRotation || 0).toFixed(1) + '°</button></div>'
    ].join("");
  }

  function iconSvg(icon) {
    var paths = {
      photos: '<rect x="3" y="6" width="15" height="13" rx="2"/><path d="M7 6V5a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2h-1"/><path d="m6 16 3-3 2.2 2.2L14 12l3 4"/>',
      sparkles: '<path d="M12 3 9.7 8.7 4 11l5.7 2.3L12 19l2.3-5.7L20 11l-5.7-2.3L12 3Z"/><path d="M5 3v4"/><path d="M3 5h4"/><path d="M19 17v4"/><path d="M17 19h4"/>',
      save: '<path d="M19 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11l5 5v11a2 2 0 0 1-2 2Z"/><path d="M17 21v-8H7v8"/><path d="M7 3v5h8"/>',
      eye: '<path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12Z"/><circle cx="12" cy="12" r="3"/>',
      undo: '<path d="M9 5L4 10l5 5M4 10h10a6 6 0 0 1 6 6v3"/>',
      redo: '<path d="M15 5l5 5-5 5m5-5H10a6 6 0 0 0-6 6v3"/>',
      folderOpen: '<path d="M6 14l1.5-4.5A2 2 0 0 1 9.4 8H21a1 1 0 0 1 1 1.3l-2.1 7.4A2 2 0 0 1 18 18H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4.9a2 2 0 0 1 1.4.6L12 5h5a2 2 0 0 1 2 2v1"/>',
      download: '<path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><path d="M7 10l5 5 5-5"/><path d="M12 15V3"/>',
      exportImage: '<path d="M8 9H5a2 2 0 0 0-2 2v8a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-8a2 2 0 0 0-2-2h-3"/><path d="M12 15V2m-4 4 4-4 4 4"/>',
      checkCircle: '<path d="M22 11.1V12a10 10 0 1 1-5.9-9.1"/><path d="m9 11 3 3L22 4"/>',
      eyedropper: '<path d="m15 4 5 5M13 6l5 5M14 7 4 17v3h3L17 10M15 6l3-3a2 2 0 0 1 3 3l-3 3"/>',
      saveFilm: '<path d="M19 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h12l4 4v12a2 2 0 0 1-2 2ZM7 3v6h10V3M7 21v-8h10v8"/>',
      trash: '<path d="M3 6h18"/><path d="M8 6V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"/><path d="M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6"/><path d="M10 11v6"/><path d="M14 11v6"/>',
      externalLink: '<path d="M15 3h6v6"/><path d="M10 14 21 3"/><path d="M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"/>',
      x: '<path d="M18 6 6 18"/><path d="m6 6 12 12"/>',
      chevronLeft: '<path d="m15 6-6 6 6 6"/>',
      chevronUp: '<path d="m18 15-6-6-6 6"/>',
      chevronDown: '<path d="m6 9 6 6 6-6"/>',
      home: '<path d="m3 11 9-8 9 8"/><path d="M5 10v10h14V10"/><path d="M9 20v-6h6v6"/>',
      styles: '<circle cx="8" cy="8" r="4"/><circle cx="16" cy="8" r="4"/><circle cx="8" cy="16" r="4"/><circle cx="16" cy="16" r="4"/>',
      film: '<rect x="3" y="3" width="18" height="18" rx="3"/><path d="M7 3v18M17 3v18M3 8h4m-4 8h4m10-8h4m-4 8h4M7 12h10"/>',
      cpu: '<rect x="7" y="7" width="10" height="10" rx="2"/><path d="M9 1v3M15 1v3M9 20v3M15 20v3M20 9h3M20 14h3M1 9h3M1 14h3"/><path d="M10 10h4v4h-4z"/>',
      settings: '<circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.7 1.7 0 0 0 .34 1.88l.06.06-2.83 2.83-.06-.06A1.7 1.7 0 0 0 15 19.4a1.7 1.7 0 0 0-1 .6 1.7 1.7 0 0 0-.4 1.1V21h-4v-.1A1.7 1.7 0 0 0 8.6 19a1.7 1.7 0 0 0-1.88.34l-.06.06-2.83-2.83.06-.06A1.7 1.7 0 0 0 4.6 15a1.7 1.7 0 0 0-.6-1 1.7 1.7 0 0 0-1.1-.4H3v-4h.1A1.7 1.7 0 0 0 5 8.6a1.7 1.7 0 0 0-.34-1.88l-.06-.06 2.83-2.83.06.06A1.7 1.7 0 0 0 9 4.6a1.7 1.7 0 0 0 1-.6 1.7 1.7 0 0 0 .4-1.1V3h4v.1A1.7 1.7 0 0 0 15.4 5a1.7 1.7 0 0 0 1.88-.34l.06-.06 2.83 2.83-.06.06A1.7 1.7 0 0 0 19.4 9c.1.4.3.7.6 1 .3.3.7.4 1.1.4h.1v4h-.1a1.7 1.7 0 0 0-1.7.6Z"/>'
    };
    return '<svg viewBox="0 0 24 24" aria-hidden="true">' + (paths[icon] || "") + "</svg>";
  }

  function previewCompareButton() {
    return [
      L.html('<button class="preview-compare-button" data-preview-original type="button" aria-label="按住顯示原圖" title="按住顯示原圖">'),
      iconSvg("eye"),
      "</button>"
    ].join("");
  }

  function renderAdjustmentCard(cardID, title, controlsHTML, headerControlHTML) {
    return [
      '<section class="adjustment-active-panel" data-adjustment-panel-content="' + cardID + '" role="tabpanel">',
      title ? '<h2 class="section-title adjustment-card-title"><span>' + title + "</span>" + (headerControlHTML || "") + "</h2>" : "",
      '<div class="controls">' + controlsHTML + "</div>",
      "</section>"
    ].join("");
  }

  function renderAdjustmentPanel() {
    var adjustment = currentAdjustment();
    var sourceToneZones = adjustment.sourceToneZones || {};
    var panels = adjustmentPanelsByMode[state.adjustmentMode];
    var activePanel = panels.some(function (panel) { return panel[0] === state.activeAdjustmentPanel; })
      ? state.activeAdjustmentPanel
      : panels[0][0];
    var activeContent = "";
    if (activePanel === "highlight") {
      activeContent = renderToneAdjustmentCard(L.text("亮部調整"), "highlight", adjustment.highlightExposure, adjustment.highlightIntensity, adjustment.highlightWarmth, adjustment.highlightGrain, sourceToneZones.highlights);
    } else if (activePanel === "midtone") {
      activeContent = renderToneAdjustmentCard(L.text("中調調整"), "midtone", adjustment.midtoneExposure, adjustment.midtoneIntensity, adjustment.midtoneWarmth, adjustment.midtoneGrain, sourceToneZones.midtones);
    } else if (activePanel === "shadow") {
      activeContent = renderToneAdjustmentCard(L.text("暗部調整"), "shadow", adjustment.shadowExposure, adjustment.shadowIntensity, adjustment.shadowWarmth, adjustment.shadowGrain, sourceToneZones.shadows);
    } else if (activePanel === "chemistry") {
      activeContent = renderChemistryAdjustmentCard(adjustment);
    } else if (activePanel === "film") {
      activeContent = renderFilmAdjustmentCard(adjustment);
    } else if (activePanel === "scanner") {
      activeContent = renderScannerAdjustmentCard(adjustment);
    } else if (activePanel === "frameWatermark") {
      activeContent = renderFrameWatermarkCard(adjustment);
    } else {
      activeContent = renderGlobalAdjustmentCard(adjustment);
    }
    return [
      renderStyleSelectionCard(),
      renderAdjustmentModeSwitch(),
      '<section class="section card adjustment-workspace">',
      renderAdjustmentTabs(activePanel),
      activeContent,
      "</section>"
    ].join("");
  }

  function selectAdjustmentPanel(panel) {
    if (panel !== "frameWatermark") {
      state.adjustmentMode = adjustmentPanelsByMode.film.some(function (item) { return item[0] === panel; }) ? "film" : "digital";
    }
    state.activeAdjustmentPanel = panel;
    localStorage.setItem("photoStyle.adjustmentMode", state.adjustmentMode);
    localStorage.setItem("photoStyle.activeAdjustmentPanel", panel);
  }

  function renderAdjustmentModeSwitch() {
    return L.html('<div class="adjustment-mode-switch" role="group" aria-label="調整模式">') + [["film", L.text("底片")], ["digital", L.text("數位")]].map(function (mode) {
      return '<button type="button" class="adjustment-mode" id="adjustment-mode-' + mode[0] + '" data-adjustment-mode="' + mode[0] + '" aria-pressed="' + (state.adjustmentMode === mode[0] ? "true" : "false") + '">' + mode[1] + '</button>';
    }).join("") + '</div>';
  }

  function renderAdjustmentTabs(activePanel) {
    var panels = adjustmentPanelsByMode[state.adjustmentMode];
    return L.html('<nav class="adjustment-tabs" role="tablist" aria-label="調整區域">') + panels.map(function (panel) {
      var active = activePanel === panel[0];
      return '<button class="adjustment-tab ' + (active ? "active" : "") + '" data-adjustment-panel="' + panel[0] + '" type="button" role="tab" aria-selected="' + (active ? "true" : "false") + '">' + escapeHtml(L.text(panel[1])) + "</button>";
    }).join("") + "</nav>";
  }

  function renderStyleSelectionCard() {
    var adjustment = currentAdjustment();
    return [
      '<section class="section card adjustment-section style-selection-card">',
      '<div class="style-selection-title">',
      '<span class="style-selection-left"><span class="eyebrow">' + escapeHtml(L.text('目前風格')) + '</span>' + renderAdjustmentStyleSelect() + "</span>",
      L.html('<button type="button" class="save-film-button" data-action="saveCustomFilm" aria-label="儲存自訂底片" title="儲存自訂底片"') + (!state.hasImage || photoIsBusy(state) || state.cropEditing ? ' disabled' : '') + '>' + iconSvg("saveFilm") + '</button>',
      "</div>",
      '<div class="style-selection-controls">',
      renderRange(L.text("風格強度"), "intensity", adjustment.intensity == null ? 50 : adjustment.intensity),
      "</div>",
      "</section>"
    ].join("");
  }

  function renderAdjustmentStyleSelect() {
    var selected = state.styles.find(function (style) { return style.id === currentLookID(); });
    return '<strong class="inspector-style-name">' + escapeHtml(selected ? styleTitle(selected) : L.text("選擇風格")) + '</strong>';
  }

  function renderLibraryCurrent(selected, isFilm) {
    return '<section class="film-current card" aria-label="' + escapeHtml(L.text(isFilm ? '目前底片' : '目前風格')) + '">' +
      (state.outputImage ? '<img class="film-current-image" src="' + escapeHtml(state.outputImage) + L.html('" alt="目前照片的處理預覽">') : '<span class="film-current-placeholder">' + iconSvg(isFilm ? "film" : "styles") + '</span>') +
      '<div class="film-current-copy"><span class="eyebrow">' + (isFilm ? L.text('目前底片') : L.text('目前風格')) + '</span><div class="library-card-heading"><h2>' +
      renderHelp(selected ? L.text(selected.subtitle) : L.text('可先加入工作台，再開啟照片套用。'), selected ? styleTitle(selected) : (isFilm ? L.text('選一卷底片') : L.text('選擇風格'))) + '</h2></div></div>' +
      L.html('<button class="button" data-page="home" type="button">回到工作台</button></section>');
  }

  function renderLibraryCard(style, enabled, busy) {
    var isFilm = !!style.isFilmStock || !!style.isOriginal || !!style.isCustom;
    var active = style.id === currentLookID();
    var included = enabled.indexOf(style.id) >= 0;
    var locked = busy || (included && enabled.length <= 1);
    var colors = style.palette || ["#403c35", "#bba87c", "#efe4cd"];
    var details = L.text(style.subtitle) || '';
    if (isFilm && L.text(style.filmAlgorithm)) details += L.text("\n\n感光與顯影特性\n") + L.text(style.filmAlgorithm);
    var id = escapeHtml(style.id);
    return '<article class="film-stock-card library-card' + (included ? ' selected' : '') + (active ? ' active' : '') + '" ' +
      (isFilm ? 'data-film-stock="' + id + '"' : 'data-style="' + id + '" data-style-card="' + id + '"') + '>' +
      '<div class="film-stock-band" style="background:linear-gradient(110deg,' + colors.map(escapeHtml).join(',') + ')"><span>' + escapeHtml(isFilm ? L.text(style.filmFamilyTitle) : (style.isMonochrome ? L.text('黑白風格') : L.text('彩色風格'))) + '</span>' +
      '<label class="film-stock-select"><input id="' + (isFilm ? 'film' : 'style') + '-choice-' + id + '" type="checkbox" data-toggle-' + (isFilm ? 'film' : 'style') + '="' + id + L.html('" aria-label="將 ') + escapeHtml(styleTitle(style)) + L.html(' 加入工作台"') + (included ? ' checked' : '') + (locked ? ' disabled' : '') + '><span>' + (included ? L.text('已選取') : L.text('選取')) + '</span></label></div>' +
      '<div class="film-stock-body"><div class="library-card-heading"><h2>' + renderHelp(details, styleTitle(style)) + (active ? L.html('<span class="film-applied-badge">使用中</span>') : '') +
      (isPromptCustomizedForLanguage(style) ? '<span class="style-prompt-badge">' + escapeHtml(text("promptCustomized")) + '</span>' : '') + '</h2>' +
      ((style.isOriginal || style.isCustom) ? "" : '<button class="film-prompt-edit" data-edit-style-prompt="' + id + L.html('" type="button" aria-label="編輯 ') + escapeHtml(styleTitle(style)) + L.html(' 的 AI 提示詞">AI 描述</button>')) + '</div>' +
      '<div class="film-stock-actions">' +
      (style.isCustom ? '<button class="button custom-film-export" data-action="exportCustomFilm" data-film-id="' + id + '" type="button"' + (busy ? ' disabled' : '') + '>' + iconSvg('exportImage') + '<span>' + L.text('匯出') + '</span></button><button class="button custom-film-delete" data-action="deleteCustomFilm" data-film-id="' + id + '" type="button"' + (busy ? ' disabled' : '') + '>' + iconSvg('trash') + '<span>' + L.text('刪除') + '</span></button>' : '') +
      '</div></div></article>';
  }

  function renderStylePage() {
    var selected = state.styles.find(function (style) { return style.id === state.selectedStyle && !style.isFilmStock; });
    var styles = applyStyleOrder(catalogStyles(), readStyleOrder()).filter(function (style) { return !style.isFilmStock && !style.isOriginal; });
    var enabled = readEnabledStyleIDs();
    var count = styles.filter(function (style) { return enabled.indexOf(style.id) >= 0; }).length;
    return [
      renderPageHeading("風格庫", L.text("風格庫"), L.text("複選喜歡的風格加入工作台，按套用切換效果。拖曳卡片可排序常用項目，AI 描述可編輯提示詞。")),
      renderLibraryCurrent(selected, false),
      '<p class="film-result-count" role="status">' + styles.length + L.text(' 款風格 · 已選 ') + count + L.html(' 款加入工作台</p>'),
      L.html('<section class="film-stock-grid style-grid library-grid" aria-label="風格選擇">'),
      styles.map(function (style) { return renderLibraryCard(style, enabled, photoIsBusy(state)); }).join(''),
      '</section>'
    ].join('');
  }

  function renderFilmPage() {
    var groups = [["custom", L.text("自訂底片")],
      ["negative", L.text("彩色負片")], ["cinema", L.text("電影負片")],
      ["reversal", L.text("反轉片")], ["monochrome", L.text("黑白")],
      ["instant", L.text("即影即有")], ["creative", L.text("特殊底片／製程")], ["camera", L.text("模擬相機")]];
    function groupID(film) { return film.isCustom ? "custom" : film.filmFamily; }
    function groupIndex(film) { return groups.findIndex(function (group) { return group[0] === groupID(film); }); }
    var films = catalogStyles().filter(function (style) { return !style.isOriginal && (style.isFilmStock || style.isCustom); })
      .sort(function (a, b) {
        return groupIndex(a) - groupIndex(b) || styleTitle(a).localeCompare(styleTitle(b), L.locale(state.language), { numeric: true, sensitivity: "base" }) || a.id.localeCompare(b.id);
      });
    var enabled = readEnabledStyleIDs();
    var enabledFilmCount = films.filter(function (film) { return enabled.indexOf(film.id) >= 0; }).length;
    var categories = [["all", L.text("全部")], ["negative", L.text("彩色負片")], ["cinema", L.text("電影負片")],
      ["reversal", L.text("反轉片")], ["monochrome", L.text("黑白")], ["instant", L.text("即影即有")], ["creative", L.text("特殊底片／製程")], ["camera", L.text("模擬相機")]];
    var family = state.filmFamily || "all";
    var query = (state.filmQuery || "").trim().toLocaleLowerCase();
    function matches(film) {
      return (family === "all" || film.filmFamily === family) &&
        (styleTitle(film) + " " + L.text(film.subtitle) + " " + L.text(film.filmFamilyTitle) + " " + film.title).toLocaleLowerCase().indexOf(query) >= 0;
    }
    var visible = films.filter(matches);
    var folded = state.showAllFilms ? 0 : (state.styles || []).filter(function (style) { return style.mergedInto && !style.isHiddenFromCatalog && matches(style); }).length;
    var busy = photoIsBusy(state);
    return [
      renderPageHeading("底片收藏", L.text("底片收藏"), L.text("複選喜歡的底片加入工作台，隨時切換並調整各自的效果。"), '<button class="button film-import-button" data-action="importCustomFilm" type="button"' + (busy ? ' disabled' : '') + '>' + iconSvg("folderOpen") + '<span>' + L.text("匯入") + '</span></button>'),
      L.html('<div class="film-library-tools"><div class="film-categories" role="group" aria-label="底片分類">'),
      categories.map(function (category) {
        var count = films.filter(function (film) { return category[0] === "all" || film.filmFamily === category[0]; }).length;
        return '<button type="button" data-film-family="' + category[0] + '" aria-pressed="' + (family === category[0]) + '">' + category[1] + '<span>' + count + '</span></button>';
      }).join(""),
      '</div><label class="film-search">' + iconSvg("search") + L.html('<input id="filmSearch" type="search" aria-label="搜尋底片" placeholder="搜尋底片名稱或特色" value="') + escapeHtml(state.filmQuery || "") + '"></label></div>',
      '<p class="film-result-count" role="status">' + visible.length + L.text(' 款底片與製程 · 已選 ') + enabledFilmCount + L.text(' 款加入工作台') +
        (folded ? L.text(' · 效果相近的 ') + folded + L.text(' 款已收起，可在設定開啟「顯示所有底片」') : '') + '</p>',
      L.html('<section class="film-stock-grid library-grid compact-film-grid" aria-label="底片選擇">'),
      visible.map(function (film, index) {
        var groupStart = index === 0 || groupID(visible[index - 1]) !== groupID(film);
        var group = groups[groupIndex(film)];
        return (groupStart ? '<h3 class="film-group-divider">' + escapeHtml(group ? group[1] : L.text(film.filmFamilyTitle)) + '</h3>' : '') + renderLibraryCard(film, enabled, busy);
      }).join(''),
      visible.length ? '' : L.html('<div class="film-empty">沒有符合的底片。試試其他分類或關鍵字。</div>'),
      '</section>'
    ].join("");
  }

  window.handleUpdateComplete = function (payload) {
    if (!payload || typeof payload.tag !== 'string' || document.getElementById('updateCompleteDialog')) return;
    // Wait for an existing modal to close; native delivery retries without duplicating this dialog.
    if (document.querySelector('dialog[open]') || app.querySelector('.prompt-dialog-backdrop')) return;
    var previousFocus = document.activeElement;
    var dialog = document.createElement('dialog');
    dialog.id = 'updateCompleteDialog';
    dialog.className = 'prompt-dialog update-complete-dialog';
    dialog.setAttribute('aria-labelledby', 'updateCompleteTitle');
    dialog.setAttribute('aria-describedby', 'updateCompleteVersion');
    var highlights = Array.isArray(payload.highlights) ? payload.highlights : [];
    var notes = payload.notes;
    var language = L.resolve(state.language);
    var localized = function (value) { return value && (value[language] || value.english) || ''; };
    var displayTag = function (tag) { return String(tag || '').replace(/^v/, '').replace(/-build-?/, ' build '); };
    var details = '<ul>' + highlights.filter(function (item) { return typeof item === 'string'; }).map(function (item) {
      return '<li>' + escapeHtml(L.text(item)) + '</li>';
    }).join('') + '</ul>';
    if (notes && Array.isArray(notes.releases) && notes.labels) {
      details = '<p class="update-comparison">' + escapeHtml(localized(notes.labels.comparison) + displayTag(notes.previousTag)) + '</p>';
      if (notes.baselineUnknown) details += '<p>' + escapeHtml(localized(notes.labels.fallback)) + '</p>';
      if (notes.releases.length > 1) details += '<p>' + escapeHtml(localized(notes.labels.included)) + '</p>';
      details += notes.releases.map(function (release) {
        return '<section class="update-release"><h3>' + escapeHtml(displayTag(release.tag)) + '</h3><ul>' +
          (release.changes || []).map(function (change) {
            return '<li><strong>' + escapeHtml(localized(notes.labels[change.kind])) + '</strong> — ' + escapeHtml(localized(change.text)) + '</li>';
          }).join('') + '</ul></section>';
      }).join('');
      if (notes.earlierHistory) details += '<p>' + escapeHtml(localized(notes.labels.older)) + '</p>';
    }
    dialog.innerHTML = '<div class="prompt-dialog-head"><div><h2 id="updateCompleteTitle">' + escapeHtml(L.text('更新完成')) +
      '</h2><p id="updateCompleteVersion">' + escapeHtml(L.text('目前版本：' + (payload.version || ''))) +
      '</p></div><button type="button" class="collapse-button" data-update-close aria-label="' + escapeHtml(L.text('關閉視窗')) + '">' +
      iconSvg('x') + '</button></div><div class="update-complete-body selectable">' + details +
      '</div><div class="prompt-dialog-actions"><button type="button" class="button primary" data-update-close autofocus>' +
      escapeHtml(L.text('好')) + '</button></div>';
    dialog.querySelectorAll('[data-update-close]').forEach(function (button) {
      button.addEventListener('click', function () { dialog.close(); });
    });
    dialog.addEventListener('keydown', function (event) { event.stopPropagation(); });
    dialog.addEventListener('keyup', function (event) { event.stopPropagation(); });
    dialog.addEventListener('close', function () {
      post('acknowledgeUpdateNotice', { tag: payload.tag });
      dialog.remove();
      if (previousFocus && previousFocus.isConnected && !previousFocus.closest('[inert]')) previousFocus.focus({ preventScroll: true });
    }, { once: true });
    document.body.appendChild(dialog);
    dialog.showModal();
  };

  window.handlePhotoEXIF = function (payload) {
    var previous = document.getElementById("exifDialog");
    if (previous) previous.close();
    var dialog = document.createElement("dialog");
    dialog.id = "exifDialog";
    dialog.className = "prompt-dialog exif-dialog";
    dialog.setAttribute("aria-labelledby", "exifDialogTitle");
    var groups = payload.groups || [];
    dialog.innerHTML = '<div class="prompt-dialog-head"><div><h2 id="exifDialogTitle">EXIF</h2><p class="selectable">' +
      escapeHtml(payload.filename || "") + '</p></div><button class="collapse-button" data-exif-close aria-label="' +
      escapeHtml(L.text("關閉視窗")) + '">' + iconSvg("x") + '</button></div><div class="exif-dialog-body selectable">' +
      (groups.length ? groups.map(function (group) {
        return '<section class="exif-group"><h3>' + escapeHtml(L.text(group.title)) + '</h3><dl>' +
          group.rows.map(function (row) { return '<div class="exif-row"><dt>' + escapeHtml(L.text(row.label)) +
            '</dt><dd>' + escapeHtml(row.localized ? L.text(row.value) : row.value) + '</dd></div>'; }).join("") + '</dl></section>';
      }).join("") : '<p>' + escapeHtml(L.text(payload.message || "此檔案沒有可顯示的 EXIF 資訊。")) + '</p>') +
      '</div><div class="prompt-dialog-actions"><button class="button primary" data-exif-close>' + escapeHtml(L.text("關閉視窗")) + '</button></div>';
    dialog.querySelectorAll("[data-exif-close]").forEach(function (button) {
      button.addEventListener("click", function () { dialog.close(); });
    });
    dialog.addEventListener("keydown", function (event) { event.stopPropagation(); });
    dialog.addEventListener("keyup", function (event) { event.stopPropagation(); });
    dialog.addEventListener("close", function () { dialog.remove(); });
    document.body.appendChild(dialog);
    dialog.showModal();
  };

  function renderPromptDialog() {
    var styleID = state.promptDialog && state.promptDialog.styleID;
    var style = (state.styles || []).find(function (candidate) { return candidate.id === styleID; });
    if (!style) return "";
    var prompt = localizedStylePrompt(style);
    var defaultPrompt = localizedStyleDefaultPrompt(style);
    return [
      '<dialog id="promptEditorDialog" class="prompt-dialog" aria-labelledby="promptDialogTitle">',
      '<div class="prompt-dialog-head">',
      '<div><div class="help-label"><h2 id="promptDialogTitle">' + renderHelp(text("promptDialogHint"), text("promptDialogTitle")) + "</h2></div>",
      '<p>' + escapeHtml(styleTitle(style)) + "</p></div>",
      '<button class="collapse-button" data-prompt-dialog-close type="button" aria-label="' + escapeHtml(text("cancel")) + '" title="' + escapeHtml(text("cancel")) + '">' + iconSvg("x") + "</button>",
      "</div>",
      '<div class="prompt-dialog-body">',
      '<textarea id="promptEditorText" class="prompt-editor-text" data-prompt-style="' + escapeHtml(styleID) + '" data-default-prompt="' + escapeHtml(defaultPrompt) + '">' + escapeHtml(prompt) + "</textarea>",
      "</div>",
      '<div class="prompt-dialog-actions">',
      '<button class="button primary" data-prompt-save="' + escapeHtml(style.id) + '" type="button">' + escapeHtml(text("save")) + "</button>",
      '<button class="button" data-prompt-dialog-close type="button">' + escapeHtml(text("cancel")) + "</button>",
      '<button class="button" data-prompt-reset="' + escapeHtml(style.id) + '" type="button">' + escapeHtml(text("restore")) + "</button>",
      "</div>",
      "</dialog>"
    ].join("");
  }

  function closePromptDialog() {
    var styleID = state.promptDialog.styleID;
    state.promptDialog = { open: false, styleID: null };
    render();
    var opener = app.querySelector('[data-edit-style-prompt="' + CSS.escape(styleID || '') + '"]');
    if (opener) opener.focus({ preventScroll: true });
  }

  function renderGlobalAdjustmentCard(adjustment) {
    var look = state.styles.find(function (style) { return style.id === currentLookID(); });
    var monochrome = !!(look && look.isMonochrome);
    var controls = [
      renderRange(L.text("曝光"), "exposure", adjustment.exposure == null ? 0 : adjustment.exposure, -100, 100),
      renderRange(L.text("鮮豔度"), "vibrance", adjustment.vibrance || 0, -100, 100, 1, "", null, monochrome),
      renderRange(L.text("飽和度"), "saturation", adjustment.saturation || 0, -100, 100, 1, "", null, monochrome),
      renderRange(L.text("色溫"), "whiteBalanceWarmth", adjustment.whiteBalanceWarmth == null ? 0 : adjustment.whiteBalanceWarmth, -100, 100),
      renderRange(L.text("色偏"), "whiteBalanceTint", adjustment.whiteBalanceTint == null ? 0 : adjustment.whiteBalanceTint, -100, 100),
      renderRange(L.text("對比"), "contrast", adjustment.contrast == null ? 0 : adjustment.contrast, -100, 100),
      renderRange(L.text("降噪"), "denoise", adjustment.denoise || 0),
      renderRange(L.text("模擬鏡頭模糊"), "backgroundBlur", adjustment.backgroundBlur || 0),
      renderRange(L.text("膚色冷暖"), "skinWarmth", adjustment.skinWarmth || 0, -100, 100, 1, "", L.text("只調整膚色區域：負值偏冷、正值偏暖，0 為中性。黑白風格不適用。"), monochrome),
      renderRange(L.text("美白"), "skinWhitening", adjustment.skinWhitening || 0),
      renderRange(L.text("磨皮"), "skinSmoothing", adjustment.skinSmoothing || 0)
    ];
    if (state.hdrFeatureEnabled !== false) {
      controls.push(renderRange(L.text("HDR 模擬"), "hdrAmount", adjustment.hdrAmount == null ? 25 : adjustment.hdrAmount));
    }
    if (adjustment.sourceToneZones) {
      controls.push('<div class="help-label panel-current">' + renderHelp(L.text("LLM 風格參數採分區套用，詳細數值顯示於亮部、中調與暗部的「LLM 區域語意參數」。"), L.text("區域風格參數")) + '</div>');
    }
    controls.push(
      renderSelect(L.text("效果計算"), "effectsRevision", String(clamp(Math.floor(adjustment.effectsRevision || 0), 0, 4)), [
        { id: "4", title: L.text("最新版") }, { id: "3", title: L.text("第三版") }, { id: "2", title: L.text("第二版") }, { id: "1", title: L.text("第一版") }, { id: "0", title: L.text("舊版") }
      ], false, L.text("最新版讓感光層的顯影差異只作用在底片，風格強度低於 100 時白色不再偏色（Gold 200 原本偏藍）。第三版讓滑桿從頭到尾都有作用：分區顆粒疊加在整體顆粒上，高光補償平均增加，電影拷貝片改用自己的褪色速率，正片負沖改為實拍對照量得的高反差與偏色。第二版重做曝光、亮度、對比、HDR、鮮豔度與飽和度：提高曝光時天空與皮膚不再整片變白，亮度與對比不再吃掉暗部，亮部能壓回層次而不發灰，HDR 不再泛白，鮮豔度會保護膚色；磨皮只柔化膚質、保留五官，預覽與輸出一致；底片的膚色依實測皮膚光譜校正，不再偏黃。第一版讓顯影、藥水、顆粒、白平衡、降噪、暗角與磨皮等調整真正有作用，也不再跟著風格強度打折。早先儲存的照片停在原本的版本，外觀不變；切換後可能需要重新微調。"))
    );
    return renderAdjustmentCard("global", "", controls.join(""));
  }

  function renderToneAdjustmentCard(title, prefix, exposure, intensity, warmth, grain, planTone) {
    var selected = state.styles.find(function (style) { return style.id === currentLookID(); });
    var monochrome = !!(selected && selected.isMonochrome);
    var controls = [
      renderRange(L.text("曝光"), prefix + "Exposure", exposure || 0, -100, 100),
      renderRange(L.text("映射"), prefix + "Intensity", intensity || 0, 0, 100, 1, "", L.text("此項目暫時停用。"), true)
    ];
    if (!monochrome) controls.push(renderRange(L.text("色溫"), prefix + "Warmth", warmth || 0, -100, 100));
    controls.push(renderRange(L.text("顆粒"), prefix + "Grain", grain || 0));
    if (planTone) {
      controls.push(L.html('<p class="panel-current">LLM 區域語意參數</p>'));
      if (!monochrome) controls.push(renderRange(L.text("飽和基調"), prefix + "PlanBaseTone", planTone.baseTone || 0, -100, 100));
      controls.push(renderRange(L.text("區域對比"), prefix + "PlanContrast", planTone.contrast || 0, -100, 100));
      if (!monochrome) controls.push(renderRange(L.text("色偏"), prefix + "PlanTint", planTone.tint || 0, -100, 100));
      // 亮部沒有陰影可調、暗部沒有高光可收，這兩個組合永遠不會改變畫面。
      if (prefix !== "shadow") controls.push(renderRange(L.text("高光回收"), prefix + "PlanHighlights", planTone.highlights || 0, -100, 100));
      if (prefix !== "highlight") controls.push(renderRange(L.text("陰影調整"), prefix + "PlanShadows", planTone.shadows || 0, -100, 100));
      controls.push(renderRange(L.text("淡化"), prefix + "PlanFade", planTone.fade || 0));
      controls.push(renderRange(L.text("柔化"), prefix + "PlanSoftness", planTone.softness || 0));
    }
    return renderAdjustmentCard(prefix, title, controls.join(""));
  }

  function renderFilmDisclosure(id, controls) {
    return '<details class="film-disclosure" data-film-disclosure="' + id + '"' + (filmDisclosureState[id] ? ' open' : '') + L.html('><summary>範圍與亮部門檻</summary><div class="film-detail-controls">') + controls + '</div></details>';
  }

  // 底片面板的一個分類：小標題加上同類項目。
  function renderFilmSection(title, controls, className) {
    return '<div class="film-section' + (className ? ' ' + className : '') + '" role="group" aria-label="' + escapeHtml(title) + '"><h3>' + escapeHtml(title) + '</h3>' + controls.join('') + '</div>';
  }

  // 第二張照片屬於照片內容，不在配方裡；原片與數位風格同樣可用。
  function renderSecondExposure(adjustment) {
    var second = state.secondExposure, busy = !state.hasImage || photoIsBusy(state) ? " disabled" : "";
    var value = function (key, fallback) { return adjustment[key] == null ? fallback : adjustment[key]; };
    var title = L.text("重複曝光"), status = !second ? L.text("尚未選擇") : second.missing ? L.text("找不到檔案") + " · " + second.name : second.name;
    var controls = [
      '<div class="film-calibration-header"><h3>' + renderHelp(L.text("同一格底片曝光兩次：兩張照片的光量在感光之前相加，再一起沖洗。一張的亮部會蓋過另一張，暗部則透出另一張的影像，剪影疊上花草或天空的效果最明顯。第二張只用在目前這張照片，切換底片時會保留。"), title) + '</h3>' +
        '<span class="film-calibration-status" title="' + escapeHtml(status) + '">' + escapeHtml(status) + '</span></div>',
      '<div class="film-calibration-actions"><button class="button" type="button" data-action="chooseSecondExposure"' + busy + '>' + (second ? L.text("更換照片…") : L.text("選擇第二張照片…")) + '</button>' +
        (second ? '<button class="button" type="button" data-action="removeSecondExposure"' + busy + '>' + L.text("移除") + '</button>' : '') + '</div>'
    ];
    if (second) controls.push(
      renderRange(L.text("第二張比例"), "secondShare", value("secondShare", 50), 5, 95, 1, "%", L.text("第二張占總曝光量的比例，兩張合計維持正常曝光。50 為各半；提高後第二張更明顯，原本的照片變淡。")),
      renderRange(L.text("第二張大小"), "secondScale", value("secondScale", 100), 100, 200, 1, "%", L.text("100 為剛好填滿畫面；放大後可用下方的位置選擇要疊上的部分。")),
      renderRange(L.text("第二張水平位置"), "secondX", value("secondX", 0), -100, 100, 1, "", L.text("正值向右移。第二張在這個方向剛好填滿畫面、沒有多出的部分時無法移動，請先放大。")),
      renderRange(L.text("第二張垂直位置"), "secondY", value("secondY", 0), -100, 100, 1, "", L.text("正值向上移。第二張在這個方向剛好填滿畫面、沒有多出的部分時無法移動，請先放大。")),
      renderToggle(L.text("第二張左右翻轉"), "secondMirror", !!value("secondMirror", false))
    );
    return '<div class="film-section" role="group" aria-label="' + title + '">' + controls.join('') + '</div>';
  }

  function renderChemistryAdjustmentCard(adjustment) {
    var selected = state.styles.find(function (style) { return style.id === currentLookID(); });
    var monochrome = !!(selected && selected.isMonochrome);
    // 舊版計算的藥水只作用在底片與原片；新版對所有風格都有作用。
    var disabled = !(adjustment.effectsRevision >= 1) && !!(selected && !selected.isOriginal && (!selected.filmFamily || selected.filmFamily === "camera"));
    var value = function (key, fallback) { return adjustment[key] == null ? fallback : adjustment[key]; };
    var tone = [], texture = [], layers = [], process = [];
    tone.push(renderRange(L.text("增感／減感沖洗"), "pushProcessing", value("pushProcessing", 0), -1, 3, 0.5, L.text(" 級"), L.text("以較高（正）或較低（負）的感光度拍攝，再延長或縮短顯影。增感使反差與顆粒增加、暗部細節減少，減感相反；中灰亮度不變。負片依 Kodak Portra 800、Tri-X 400 與 T-MAX 400 的原廠曲線，黑白幻燈片依 Agfa Scala；彩色反轉片沒有公布曲線，為估計值。即影即有、濕版、特藝彩色、加色網屏、反裝底片、藍曬、蛋白相紙、鈀金相紙與 Agfacolor 不適用。"), !(selected && selected.supportsPushProcessing)));
    tone.push(renderRange(L.text("顯影反差"), "developerContrast", value("developerContrast", 1), 0.6, 1.5, 0.01, "\u00d7", L.text("調整顯影後的整體階調；1 保留原本反差。"), disabled));
    tone.push(renderRange(L.text("感度補償"), "developerSpeed", value("developerSpeed", 0), -1, 1, 0.05, " EV", L.text("微調感度位置；正值提亮，負值壓暗，與全區曝光分開保存。"), disabled));
    tone.push(renderRange(L.text("高光補償"), "developerCompensation", value("developerCompensation", 0), 0, 100, 1, "", L.text("逐漸壓縮高光，保留較亮區域的層次；0 關閉。"), disabled));
    texture.push(renderRange(L.text("顯影顆粒"), "developerGrain", value("developerGrain", 0), 0, 100, 1, "", L.text("調整顯影造成的細微密度起伏，與底片顆粒量分開控制。"), disabled));
    texture.push(renderRange(L.text("邊緣清晰度"), "developerAcutance", value("developerAcutance", 0), 0, 100, 1, "", L.text("強化明暗交界；過高可能產生邊緣光暈。"), disabled));
    layers.push(renderRange(L.text("紅色層反差"), "developerRed", value("developerRed", 0), -20, 20, 0.5, "", L.text("調整此色層在亮部與暗部的反應差異；0 保留原有色彩。"), disabled || monochrome));
    layers.push(renderRange(L.text("綠色層反差"), "developerGreen", value("developerGreen", 0), -20, 20, 0.5, "", L.text("調整此色層在亮部與暗部的反應差異；0 保留原有色彩。"), disabled || monochrome));
    layers.push(renderRange(L.text("藍色層反差"), "developerBlue", value("developerBlue", 0), -20, 20, 0.5, "", L.text("調整此色層在亮部與暗部的反應差異；0 保留原有色彩。"), disabled || monochrome));
    var developmentHelp = L.text('模擬顯影的進行與藥水的消耗。設為 0 時關閉，以下各項都不會生效；提高後，時間越長、溫度越高、藥水越活躍，反差越強。擴散影響明暗交界的範圍，提高攪拌會減弱藥水耗竭造成的局部差異。');
    process.push(renderRange(L.text("顯影效果"), "developmentAmount", value("developmentAmount", 0), 0, 100, 1, "", developmentHelp));
    process.push(renderRange(L.text("顯影時間"), "developmentTime", value("developmentTime", 50)));
    process.push(renderRange(L.text("擴散範圍"), "developmentDiffusion", value("developmentDiffusion", 0.15), 0.02, 1, 0.01, "%"));
    process.push(renderRange(L.text("攪拌補充"), "developmentAgitation", value("developmentAgitation", 50)));
    process.push(renderRange(L.text("顯影溫度"), "developerTemperature", value("developerTemperature", 20), 10, 40, 1, " °C", L.text("以 20°C 為參考的相對反應速率模型，溫度越高反差越強；需啟用顯影效果，不是特定藥水的時間表。Polaroid Spectra、669 與 667 依原廠 13°C 與 35°C 的曲線直接改變成品：低溫偏暗、高溫偏亮，彩色片的色調也隨之改變，不需啟用顯影效果。"), false));
    process.push(renderRange(L.text("顯影劑活性"), "developerActivity", value("developerActivity", 100), 20, 200, 1, "", L.text("顯影劑的相對活性，100 為參考；越高反差越強。需啟用顯影效果。"), false));
    var filmOnly = disabled ? '<p class="panel-current">' + escapeHtml(L.text("舊版計算的增減感、顆粒與色層反差只作用在底片與原片。到數位調整的「整體」分頁，把「效果計算」改成最新版，這裡就能調整。")) + '</p>' : "";
    return renderAdjustmentCard("chemistry", null, [
      filmOnly,
      renderFilmSection(L.text("增減感與階調"), tone),
      renderFilmSection(L.text("顆粒與邊緣"), texture),
      renderFilmSection(L.text("色層反差"), layers),
      renderFilmSection(L.text("顯影過程"), process)
    ].join(''));
  }

  function renderFilmAdjustmentCard(adjustment) {
    var selected = state.styles.find(function (style) { return style.id === currentLookID(); });
    var monochrome = !!(selected && selected.isMonochrome);
    var value = function (key, fallback) { return adjustment[key] == null ? fallback : adjustment[key]; };
    var grainHelp = L.text("以多層晶體捕光呈現顆粒、細節遮蔽與底片返照。") + text("grainBaselineHint") + L.text("尺寸以長邊 3000 像素為基準，預覽與匯出依原圖比例調整；聚集程度控制晶體聚集，彩色比例控制各色層差異。黑白風格維持中性顆粒。");
    var printing = [], grain = [], sharpness = [], layers = [], shooting = [], aging = [], dust = [], glow = [], filter = [], toning = [];
    grain.push(renderRange(L.text("顆粒量"), "grain", value("grain", 0), 0, 100, 1, "", grainHelp));
    var filmStock = !!(selected && selected.filmFamily && selected.filmFamily !== "camera");
    // 藍曬、蛋白相紙與鈀金相紙只有一種著色物質，沒有各自獨立的感色層。
    var singleLayer = filmStock && !selected.supportsFilmGrain;
    var enlarging = filmStock && printsTransparency(adjustment, selected);
    var reversal = filmStock && selected.isReversal && !enlarging;
    var scanning = filmStock && value("scannerProfile", "off") !== "off";
    var directFilmScan = scanning && value("scannerSource", "film") === "film";
    var printHelp = filmStock
      ? (reversal ? L.text('正片直接觀看，略過印相光源；曝光正值變亮、負值變暗。') : enlarging ? L.text('幻燈片成像、印相與觀看分開計算；曝光正值變亮、負值變暗。') : L.text('負片成像、印相與觀看分開計算；曝光正值變亮、負值變暗。'))
      : L.text('在目前風格上調整印相與觀看光源、曝光及反差；原始參考、0 EV 與反差 50 保留原有外觀。黑白風格維持灰階。');
    if (directFilmScan || reversal) printHelp = L.text("掃描或正片模式在成品上套用印相光源色彩補償；曝光正值變亮、負值變暗。原始參考不改變光源色調。");
    if (monochrome) printHelp += " " + L.text("黑白相紙不會染上光源的顏色：色溫較低的光反差較柔，較高的光反差較強。");
    printHelp += " " + L.text("高光抑制開啟時，提高 EV 會柔和壓縮高光；降低 EV 依曝光倍率計算。0 EV 保留原有外觀。");
    var lights = state.filmIlluminants;
    var silverHelp = L.text("底片預設保留片種原有的銀密度。提高數值讓更多銀留在片上，反差更高、色彩更淡；降低則相反，中灰亮度大致不變。回到預設只清除額外調整，不會移除底片本身的保留銀。");
    printing.push(
      renderSelect(L.text("印相光源"), "printIlluminant", value("printIlluminant", "reference"), lights, false, printHelp),
      renderRange(L.text("銀鹽密度"), "silverRetention", value("silverRetention", 0), -100, 100, 1, "", silverHelp, !filmStock),
      renderRange(L.text("全區曝光補償"), "printExposure", value("printExposure", 0), Math.min(state.exposureExpansionEnabled ? -16 : -8, value("printExposure", 0)), Math.max(state.exposureExpansionEnabled ? 16 : 8, value("printExposure", 0)), 0.05, " EV", L.text("同時增加或減少三區相同的 EV，保留原有明暗差距。關閉高光抑制時，+1 EV 將線性 RGB 加倍；開啟時另保護高光。任一區達到範圍界限時，整組停止。")),
      renderRange(L.text("中調曝光補償"), "printExposureMidtones", value("printExposureMidtones", value("printExposure", 0)), Math.min(state.exposureExpansionEnabled ? -16 : -8, value("printExposureMidtones", value("printExposure", 0))), Math.max(state.exposureExpansionEnabled ? 16 : 8, value("printExposureMidtones", value("printExposure", 0))), 0.05, " EV", L.text("柔和調整此區域，並適度影響相鄰明暗區域，以保留反差、避免提亮後灰平或出現明暗斷層。數值是區域調整目標，實際增益隨亮度平滑變化；三區同值時等於全域曝光。")),
      renderRange(L.text("暗部曝光補償"), "printExposureShadows", value("printExposureShadows", value("printExposure", 0)), Math.min(state.exposureExpansionEnabled ? -16 : -8, value("printExposureShadows", value("printExposure", 0))), Math.max(state.exposureExpansionEnabled ? 16 : 8, value("printExposureShadows", value("printExposure", 0))), 0.05, " EV", L.text("柔和調整此區域，並適度影響相鄰明暗區域，以保留反差、避免提亮後灰平或出現明暗斷層。數值是區域調整目標，實際增益隨亮度平滑變化；三區同值時等於全域曝光。")),
      renderRange(reversal ? L.text("觀看反差") : L.text("印相反差"), "printContrast", value("printContrast", 50), 0, 100, 1, "", L.text("50 為目前風格或底片的基準；提高數值增加明暗反差，降低數值讓階調更柔和。")),
      renderRange(L.text("暗角"), "vignetteBalance", vignetteBalance(adjustment), -100, 100)
    );
    grain.push(renderRange(L.text("顆粒尺寸"), "grainSize", value("grainSize", 1), 0.5, 4, 0.05, " px"));
    grain.push(renderRange(L.text("聚集程度"), "grainClumping", value("grainClumping", 0)));
    grain.push(renderRange(L.text("彩色比例"), "grainChroma", value("grainChroma", 0), 0, 100, 1, "", L.text("三個感光層各自獨立的顆粒比例；0 為單色顆粒，100 為各層完全獨立，彩色斑點最明顯。需啟用顆粒。"), monochrome || singleLayer));
    grain.push(renderRange(L.text("底片顆粒特性"), "filmGrain", value("filmGrain", 0), 0, 100, 1, "", L.text("彩色底片的三個感光層各有獨立的顆粒，依 Kodak 的分層顆粒曲線，沒有公布資料的片種取相近底片；黑白底片的顆粒隨銀密度增加，亮部比暗部明顯。Autochrome 的彩色斑點來自染色澱粉粒，也由這裡調整，0 為關閉。其他底片 0 為原本的顆粒，需啟用顆粒。黑白幻燈片、以彩色藥水沖洗的黑白片、藍曬、蛋白相紙與鈀金相紙不適用。"), !(selected && selected.supportsFilmGrain)));
    grain.push(renderRange(L.text("片幅長邊"), "filmWidthMM", value("filmWidthMM", 36), 8, 120, 1, " mm", L.text("以毫米指定曝光片幅長邊；同樣輸出尺寸下，片幅越大，顆粒及光學散射尺度越小。"), false));
    grain.push(renderRange(L.text("粒徑分布"), "grainDistribution", value("grainDistribution", 0), 0, 100, 1, "", L.text("增加大小晶體的分布寬度，並校正平均覆蓋面積；需啟用顆粒。"), false));
    grain.push(renderRange(L.text("乳劑分層"), "grainLayering", value("grainLayering", 0), 0, 100, 1, "", L.text("讓暗部由粗晶體、亮部由細晶體構成，平均亮度不變；0 為各階調粒徑相同，需啟用顆粒。"), false));
    sharpness.push(renderRange(L.text("底片清晰度"), "filmSharpness", value("filmSharpness", 0), 0, 100, 1, "", L.text("依原廠資料表的 MTF 曲線重現底片的細節衰減與顯影邊緣效應；沒有公布資料的片種取同級底片。0 關閉。"), !(selected && selected.supportsFilmSharpness)));
    sharpness.push(renderRange(L.text("乳劑解析力衰減"), "emulsionMTF", value("emulsionMTF", 0), 0, 100, 1, "", L.text("模擬片種與色層的光學細節衰減；0 保留原始解析力。"), false));
    layers.push(renderRange(L.text("色層感光差異"), "layerResponse", value("layerResponse", 0), 0, 100, 1, "", L.text("各感色層使用獨立暗部、斜率與高光曲線；0 保留原曲線。"), !filmStock || monochrome));
    layers.push(renderRange(L.text("感光層校正"), "layerCalibration", value("layerCalibration", 0), 0, 100, 1, "", L.text("依 24 色卡的實測反射率修正各感光層的曝光，讓紅色不偏橘、膚色更準；有原廠特性曲線的底片，亮部與暗部的層次也依曲線呈現。中灰不變，0 為校正前的樣貌。"), !(selected && selected.supportsLayerCalibration)));
    // 只有修訂過的片種才有新舊之分，其他片種不顯示。
    if (selected && selected.supportsColorRevision) layers.push(renderRange(L.text(monochrome ? "反差修訂" : "色彩修訂"), "colorRevision", value("colorRevision", 0), 0, 100, 1, "", L.text(monochrome ? "新選用時採用重新調整過的掃描反差：與同一張負片印在相紙上的反差一致。0 為修訂前的樣貌，早先儲存的照片維持不變。" : selected.id === "filmRedscale" ? "新選用時採用依實拍照片校正的色調：暗部深紅，亮部轉為明亮的黃色。0 為校正前較暗的橘紅色，早先儲存的照片維持不變。" : "新選用時採用重新調整過的灰階偏色與掃描彩度：掃描的彩度與同款底片印成相片的結果較一致，中性灰也不再明顯偏黃。0 為修訂前的樣貌，早先儲存的照片維持不變。"), false));
    layers.push(renderRange(L.text("色層抑制"), "couplerAmount", value("couplerAmount", 0), 0, 100, 1, "", L.text("模擬色層間的密度依賴顯影抑制；0 關閉，並非一般彩度。"), !filmStock));
    layers.push(renderRange(L.text("層間效應"), "interimageAmount", value("interimageAmount", 0), 0, 100, 1, "", L.text("已顯影的色層抑制相鄰色層，提高色彩分離與邊緣反差；均勻灰階維持不變，0 關閉。"), !filmStock || monochrome || singleLayer));
    layers.push(renderRange(L.text("抑制擴散範圍"), "couplerRadius", value("couplerRadius", 0.1), 0, 1, 0.01, "%", L.text("抑制劑影響鄰近區域的範圍，以畫面長邊百分比表示；需啟用色層抑制或層間效應。"), !filmStock));
    shooting.push(renderRange(L.text("拍攝曝光"), "shootingExposure", value("shootingExposure", 0), -2, 4, 0.5, L.text(" 級"), L.text("拍攝時多曝（正）或少曝（負）幾級，沖印時再把中灰調回原位，因此不是單純變亮或變暗。多曝時暗部打開、亮部較早變淡，彩色底片顆粒變細、黑白底片變粗；少曝時暗部灰濁、細節消失，彩色底片顆粒變粗。能承受多少依底片而定：Portra 400 多曝 4 級仍然正常，Phoenix 200 多曝 1 級亮部就失去層次；底片飽和後，成品會偏亮、淡薄。暗部的灰濁程度依 Portra 400 的實際掃描校正。幻燈片、即影即有與歷史製程沒有沖印補償這一步，不適用。"), !(selected && selected.supportsShootingExposure)));
    shooting.push(renderRange(L.text("拍攝光線"), "takingLight", value("takingLight", 0), -100, 100, 1, "", L.text("底片依日光或鎢絲燈配色；光線不符又沒加濾鏡時會偏色，而且暗部與亮部偏得不一樣。正值偏暖，如日光底片拍鎢絲燈；負值偏藍，如燈光底片拍日光；±100 相當於日光與鎢絲燈互換。依各底片的感光光譜計算，與白平衡不同。黑白與色層特殊的底片不適用。"), !(selected && selected.supportsTakingLight)));
    shooting.push(renderRange(L.text("預先曝光"), "flashExposure", value("flashExposure", 0), 0, 100, 1, "%", L.text("拍攝前後讓整張底片均勻多受一點弱光，電影攝影常用來柔化反差、帶出暗部細節：暗部抬高、反差降低、色彩變淡。數值是補光占中灰曝光的百分比，12 約低三級、25 約低兩級，與業界各自定義的「幾 % flash」不能直接換算。負片會調回中灰亮度，亮部因此略暗；幻燈片與即影即有則整體變亮。"), !filmStock));
    shooting.push(renderRange(L.text("補光色溫"), "flashColor", value("flashColor", 0), -100, 100, 1, "", L.text("補光的顏色，主要留在暗部。正值偏暖，負值偏藍；±100 相當於 Kodak 85B 與 80A 濾鏡。需先提高預先曝光，黑白底片不適用。"), !filmStock || monochrome));
    shooting.push(renderRange(L.text("漏光"), "lightLeak", value("lightLeak", 0), 0, 100, 1, "", L.text("相機背蓋的遮光海綿老化或沒關緊時，光線由縫隙照到底片。光從底片背面進來，最先照到感紅層，因此邊緣是紅、橘，往中心轉黃，最強處接近白；黑白、即影即有與彩色乾版等底片只變亮，不帶顏色。漏光與拍攝的光一起顯影，顆粒與反差由底片決定。每 14 約加一級，0 關閉。"), !filmStock));
    shooting.push(renderRange(L.text("漏光位置"), "lightLeakPosition", value("lightLeakPosition", 90), 0, 360, 1, "°", L.text("縫隙在畫面邊緣的位置，由上方中央起順時針計算：0 為上、90 為右、180 為下、270 為左。裁切時漏光留在原本的底片邊緣。需先提高漏光。"), !filmStock));
    shooting.push(renderRange(L.text("漏光範圍"), "lightLeakSpread", value("lightLeakSpread", 50), 0, 100, 1, "", L.text("光線往畫面內照進多遠：0 只在邊緣，100 可達畫面中央。需先提高漏光。"), !filmStock));
    shooting.push(renderRange(L.text("互易律失效"), "reciprocityAmount", value("reciprocityAmount", 0), 0, 100, 1, "", L.text("依虛擬曝光時間調整感度與色層響應；0 關閉。"), !filmStock));
    shooting.push(renderRange(L.text("虛擬曝光秒數"), "exposureSeconds", value("exposureSeconds", 1), 0.0001, 3600, 0.0001, " s", L.text("需先提高互易律失效。曝光越久，底片感度下降越多；採用原廠補償資料時，開始下降的時間依底片而定，多數為 1 秒，Provia 100F、Astia 100F、Velvia 100 與 Acros 100 要到一、兩分鐘，在那之前不會有變化。不改動原圖 EXIF。"), !filmStock));
    shooting.push(renderRange(L.text("原廠補償資料"), "reciprocityData", value("reciprocityData", 0), 0, 100, 1, "", L.text("依各款底片公布的長時間曝光補償表，計算感度下降、偏色與反差。沒有公布的片種取同類底片的平均；特藝彩色、濕版、蛋白相紙、Autochrome、Dufaycolor、Paget 與 Kodachrome 1940s 沿用共用公式。0 為全部使用共用公式；需先提高互易律失效。"), !(selected && selected.supportsReciprocityData)));
    aging.push(renderRange(L.text("底片過期"), "expiredYears", value("expiredYears", 0), 0, 60, 1, L.text(" 年"), L.text("模擬沒拍過的底片放了多年才使用。天然輻射會讓底片在拍照前就先受一點光：暗部變灰、反差與感度下降、暗部顆粒變粗並帶偏色，亮部幾乎不變；感度越高越明顯，冷藏也擋不住。數值依 NASA 兩次太空任務量測十款底片的結果求得，天然背景取每年 0.1 rad；高溫與潮濕造成的變質沒有數據，未計入。掃描來源為「底片」時先扣掉一半灰霧（設計值，模擬沖印店的修正），「相片」則不扣。即影即有、特藝彩色與歷史製程不適用。"), !(selected && selected.supportsExpiry)));
    aging.push(renderRange(L.text("染料褪色"), "dyeFading", value("dyeFading", 0), 0, 60, 1, L.text(" 年"), L.text("模擬彩色照片在暗處存放多年後的褪色。幻燈片依 1964 年 Ektachrome 的實測，青染料最先消失，畫面轉紅；掃描來源選「相片」時依 Kodak Ektacolor 37 相紙的實測，青染料先褪、白底逐漸泛黃，程度隨保存濕度而定；相紙選電影拷貝片時依 Kodak 公布的 1982 年以前拷貝片，青染料最先消失、黃染料次之，最後只剩洋紅，整個畫面變成粉紅；選「底片」時掃描的是負片，依 Vericolor III，變化很小。較新的底片與相紙穩定得多，請視為等效年數。黑白、加色、特藝彩色與即影即有不適用。"), !(selected && selected.supportsDyeFading)));
    aging.push(renderRange(L.text("保存濕度"), "fadingHumidity", value("fadingHumidity", 100), 0, 100, 1, "", L.text("相片褪色時的保存環境。0 為乾燥（24°C、濕度 40%）：只有青染料明顯消失，相片偏紅；100 為潮濕（26°C、濕度 60%）：三層染料都褪，紙基泛黃，相片偏黃褐。依 Kodak Ektacolor 37 相紙在兩種條件下的原廠量測；電影拷貝片依 Kodak 公布的溫度與濕度係數換算，潮濕時約快 2.5 倍，片基不泛黃。需先提高染料褪色，掃描來源選「相片」；幻燈片與底片掃描只有一種條件的數據，不適用。"), !(selected && selected.supportsDyeFading) || selected.isReversal || directFilmScan));
    aging.push(renderRange(L.text("展示照度"), "displayLight", value("displayLight", 0), 0, 1500, 10, " lux", L.text("相片掛在牆上或放在櫥窗時每天照 12 小時的照度，照的年數就是染料褪色的年數。0 為收在相簿裡；一般室內約 120 lux，窗邊約 1300 lux。見光時洋紅染料最先消失，相片偏青綠，而且亮部比暗部褪得快，與暗處褪色偏紅相反。洋紅與青依 Kodak Ektacolor 74 與 37 相紙的實測，黃染料沒有數據，取與青相同。需先提高染料褪色，掃描來源選「相片」；電影拷貝片不適用。"), !(selected && selected.supportsDyeFading) || selected.isReversal || directFilmScan));
    dust.push(renderRange(L.text("灰塵與毛屑"), "filmDust", value("filmDust", 0), 0, 100, 1, "", L.text("底片表面的灰塵與細毛在掃描或放大時擋住光：負片的成品是白點與白絲，正片是黑點。數量與大小依 35 mm 底片的實測統計，100 為嚴重髒污，20 接近沒擦乾淨的底片，0 關閉。痕跡固定在底片上，裁切時不會移動；片幅越大，痕跡相對越小。"), !filmStock));
    dust.push(renderRange(L.text("刮痕"), "filmScratches", value("filmScratches", 0), 0, 100, 1, "", L.text("片基上的細刮痕，多半沿著走片方向：負片的成品是白線，正片是黑線。數值越高條數越多，0 關閉。"), !filmStock));
    dust.push(renderRange(L.text("痕跡排列"), "dustPattern", value("dustPattern", 1), 1, 100, 1, "", L.text("換一組灰塵與刮痕的位置。每張照片的痕跡各自不同；同一張照片用同一個數值，每次都相同。需先提高灰塵與毛屑或刮痕。"), !filmStock || (!value("filmDust", 0) && !value("filmScratches", 0))));
    var bloomHelp = L.text('讓明亮邊緣泛出中性的柔和光暈。強度設為 0 時關閉，提高強度即可啟用。範圍為原圖長邊的百分比，提高範圍會擴大光暈；降低亮部門檻可涵蓋更多亮部，提高門檻則集中於最亮區域。');
    glow.push(renderRange(L.text("柔光強度"), "bloomAmount", value("bloomAmount", 0), 0, 100, 1, "", bloomHelp));
    glow.push(renderFilmDisclosure("bloom", [
      renderRange(L.text("柔光範圍"), "bloomRadius", value("bloomRadius", 0.4), 0.05, 2, 0.01, "%"),
      renderRange(L.text("亮部門檻"), "bloomThreshold", value("bloomThreshold", 75))
    ].join('')));
    var halationHelp = (monochrome ? L.text('黑白風格呈現灰階返照光暈，維持純黑白。') : L.text('在明暗交界呈現紅橙色的底片返照。')) + L.text('強度設為 0 時關閉，提高強度即可啟用。範圍為原圖長邊的百分比，提高範圍會擴大返照光暈；降低亮部門檻可讓更多亮部產生返照。');
    glow.push(renderRange(L.text("紅暈強度"), "halationAmount", value("halationAmount", 0), 0, 100, 1, "", halationHelp));
    glow.push(renderFilmDisclosure("halation", [
      renderRange(L.text("紅暈範圍"), "halationRadius", value("halationRadius", 0.1), 0.01, 0.3, 0.01, "%"),
      renderRange(L.text("亮部門檻"), "halationThreshold", value("halationThreshold", 75))
    ].join('')));
    glow.push(renderRange(L.text("基底抗暈"), "halationBase", value("halationBase", 50), 0, 100, 1, "", L.text("增加吸收並減弱基底返照；50 保留既有返照比例，需啟用紅暈。"), false));
    glow.push(renderRange(L.text("紅暈光環"), "halationRing", value("halationRing", 0), 0, 100, 1, "", L.text("依片基厚度與全反射計算返照落點，在強光周圍形成光環；濕版等玻璃板較厚，光環也大得多。0 為一般柔和紅暈，需啟用紅暈。"), false));
    var filterHelp = L.text('調整原圖各色轉為灰階的明暗關係，選用黑白風格或黑白底片時生效。先選擇濾鏡色彩，再調整濃度；無濾鏡或濃度 0 時不套用。');
    filter.push(renderSelect(L.text("濾鏡色彩"), "monochromeFilter", value("monochromeFilter", "none"), [
      { id: "none", title: L.text("無濾鏡") }, { id: "yellow", title: L.text("黃色 · 柔和對比") },
      { id: "orange", title: L.text("橙色 · 加深天空") }, { id: "red", title: L.text("紅色 · 強烈對比") },
      { id: "green", title: L.text("綠色 · 提亮綠葉") }
    ], !monochrome, filterHelp));
    filter.push(renderRange(L.text("濾鏡濃度"), "monochromeFilterStrength", value("monochromeFilterStrength", 0), 0, 100, 1, "", null, !monochrome || value("monochromeFilter", "none") === "none"));
    toning.push(renderSelect(L.text("相片調色"), "printToner", value("printToner", "none"), [
      { id: "none", title: L.text("無調色") }, { id: "sepia", title: L.text("硫化 · 棕褐") },
      { id: "selenium", title: L.text("硒 · 紫褐深黑") }, { id: "gold", title: L.text("金 · 藍黑") },
      { id: "blue", title: L.text("鐵藍 · 藍色") }
    ], !monochrome, L.text("模擬黑白相片的化學調色，只影響黑白風格：硫化轉為棕褐並變淡，硒偏紫褐並加深最暗處，金偏藍黑，鐵藍轉為藍色並變濃。")));
    toning.push(renderRange(L.text("調色程度"), "tonerAmount", value("tonerAmount", 100), 0, 100, 1, "", L.text("影像銀轉換的比例。硫化與鐵藍從亮部開始，未達 100 時暗部仍保留黑色；硒與金整體依比例轉換。"), !monochrome || value("printToner", "none") === "none"));
    toning.push(renderSelect(L.text("正片染色"), "baseTint", value("baseTint", "none"), [
      { id: "none", title: L.text("無染色") }, { id: "roseDoree", title: L.text("Rose Dorée · 深暖粉") }, { id: "peachblow", title: L.text("Peachblow · 膚粉") },
      { id: "afterglow", title: L.text("Afterglow · 橙") }, { id: "firelight", title: L.text("Firelight · 黃橙") }, { id: "candleflame", title: L.text("Candleflame · 橙黃") },
      { id: "sunshine", title: L.text("Sunshine · 黃") }, { id: "verdante", title: L.text("Verdante · 綠") }, { id: "aquagreen", title: L.text("Aquagreen · 藍綠") },
      { id: "turquoise", title: L.text("Turquoise · 藍") }, { id: "azure", title: L.text("Azure · 天藍") }, { id: "nocturne", title: L.text("Nocturne · 紫藍") },
      { id: "purplehaze", title: L.text("Purplehaze · 藍紫") }, { id: "fleurDeLis", title: L.text("Fleur de Lis · 偏藍的紫") }, { id: "amaranth", title: L.text("Amaranth · 紅紫") },
      { id: "caprice", title: L.text("Caprice · 冷粉紅") }, { id: "inferno", title: L.text("Inferno · 洋紅") }
    ], !monochrome, L.text("把黑白影像印在預先染色的電影正片上，只影響黑白風格：亮部染成單一顏色，暗部仍是黑色，可與相片調色併用。顏色依 Kodak 1929 年公布的 Sonochrome 主波長、透光率與光譜重建；深色片實際放映會更暗。")));
    toning.push(renderRange(L.text("染色濃度"), "baseTintAmount", value("baseTintAmount", 100), 0, 100, 1, "", L.text("染料的濃度；100 為原片的顏色，越低越接近無染色的黑白片。"), !monochrome || value("baseTint", "none") === "none"));
    return renderAdjustmentCard("film", null, [
      renderFilmSection(L.text("印相與影調"), printing),
      renderFilmSection(L.text("底片顆粒"), grain),
      renderFilmSection(L.text("清晰度"), sharpness),
      renderFilmSection(L.text("感光層與色彩"), layers),
      renderFilmSection(L.text("拍攝條件"), shooting),
      renderSecondExposure(adjustment),
      renderFilmSection(L.text("過期與褪色"), aging),
      renderFilmSection(L.text("灰塵與刮痕"), dust),
      renderFilmSection(L.text("柔光與紅暈"), glow),
      renderFilmSection(L.text("黑白濾鏡"), filter),
      renderFilmSection(L.text("黑白調色與染色"), toning)
    ].join(''));
  }

  // 幻燈片只有放大到 Ilfochrome 相紙時才經過印相；其他相紙是給負片用的。
  function printsTransparency(adjustment, selected) {
    return !!(selected && selected.supportsTransparencyPrint) && adjustment.scannerSource === "paper" && adjustment.paperProfile === "ilfochrome";
  }

  function renderPrintRecipeControls(adjustment, selected) {
    if (adjustment.scannerSource !== "paper") return "";
    var filmStock = !!(selected && selected.filmFamily && selected.filmFamily !== "camera" && !selected.isOriginal);
    var reversal = !!(selected && selected.isReversal);
    var value = function (key, fallback) { return adjustment[key] == null ? fallback : adjustment[key]; };
    var transparency = !!(selected && selected.supportsTransparencyPrint);
    var disabled = !filmStock || (reversal && !printsTransparency(adjustment, selected)) || value("scannerSource", "film") !== "paper";
    var printRecipes = state.printRecipes || [];
    var matchedRecipe = filmStock && !reversal && printRecipes.find(function (recipe) {
      return ["paperScatter", "paperWhite", "paperDensityOffset"].every(function (key) {
        var defaults = {paperScatter:0, paperWhite:100, paperDensityOffset:0};
        return value(key, defaults[key]) === recipe[key];
      });
    });
    var recipeOptions = [{id:"", disabled:true, title: L.text("自訂印相")}].concat(printRecipes);
    var printRecipeControls = [];
    if (transparency) {
      printRecipeControls.push(renderSelect(L.text("相片材料"), "paperProfile", printsTransparency(adjustment, selected) ? "ilfochrome" : "reference", [{id:"reference",title:L.text("直接觀看，不印相")},{id:"ilfochrome",title:L.text("Ilfochrome 相紙模擬")}], !filmStock, L.text("Ilfochrome（Cibachrome）直接由幻燈片放大成相片：黑位比幻燈片淺，亮部與暗部收得較柔和，顏色再經過一次相紙染料。依原廠曲線、感光層與染料模擬。")));
    } else {
      printRecipeControls.push(renderSelect(L.text("相片配方"), "printRecipe", matchedRecipe ? matchedRecipe.id : "", recipeOptions,
        disabled, L.text("配方只套用散射、紙白與紙黑密度，保留目前相片材料，可自由搭配。掃描來源設為相片，保留底掃開關與風格；反轉片不適用。")));
      printRecipeControls.push(renderSelect(L.text("相片材料"), "paperProfile", value("paperProfile", "reference") === "ilfochrome" ? "reference" : value("paperProfile", "reference"), [{id:"reference",title:L.text("底片預設")},{id:"glossy",title:L.text("亮面印相")},{id:"matte",title:L.text("霧面印相")},{id:"warmFiber",title:L.text("暖調纖維紙")},{id:"professional",title:L.text(selected && selected.isMonochrome && !selected.printsOnColorPaper ? "ILFORD Multigrade 纖維紙模擬" : "Kodak Endura 相紙模擬")},{id:"cinema",title:L.text("Kodak 2383 電影拷貝模擬")},{id:"cinemaPremier",title:L.text("Kodak 2393 Premier 電影拷貝模擬")},{id:"cinemaEterna",title:L.text("Fujifilm 3513DI 電影拷貝模擬")}], disabled, L.text("紙材可用於光學印相及相片掃描；直接掃描底片與正片不套用。標示廠牌的材料依原廠曲線、感光層與染料模擬。2393 的亮部略偏黃綠；3513DI 彩度較低，暗部偏青、亮部偏黃綠。")));
    }
    printRecipeControls.push(renderRange(L.text("紙基散射"), "paperScatter", value("paperScatter", 0), 0, 100, 1, "", L.text("印相後的紙基散射會保留於相片掃描；直接掃描底片與正片不套用。"), disabled));
    printRecipeControls.push(renderRange(L.text("紙白反射率"), "paperWhite", value("paperWhite", 100), 80, 100, 1, "", L.text("光學印相紙白的相對反射率；100 不額外降低紙白。"), disabled));
    printRecipeControls.push(renderRange(L.text("紙黑密度偏移"), "paperDensityOffset", value("paperDensityOffset", 0), -1, 1, 0.01, "", L.text("調整相片材料的最大密度；正值使紙黑更深、暗部反差略增，相片掃描也會保留此效果。"), disabled));
    return renderFilmSection(L.text("相片印製"), printRecipeControls, "print-recipe-controls");
  }

  function renderScannerAdjustmentCard(adjustment) {
    var selected = state.styles.find(function (style) { return style.id === currentLookID(); });
    var film = !!(selected && selected.supportsScanner);
    var monochrome = !!(selected && selected.isMonochrome);
    var reversal = !!(selected && selected.isReversal);
    var value = function (key, fallback) { return adjustment[key] == null ? fallback : adjustment[key]; };
    var enabled = film && value("scannerProfile", "off") !== "off";
    var labScan = enabled && !selected.isOriginal && value("scannerSource", "film") === "film";
    var method = [
      renderSelect(L.text("掃描風格"), "scannerProfile", film ? (value("scannerProfile", "neutral") === "off" ? "neutral" : value("scannerProfile", "neutral")) : "off", [
        {id:"off",title:L.text("關閉")}, {id:"neutral",title:L.text("中性掃描")}, {id:"warmCool",title:L.text("暖調掃描")},
        {id:"softPortrait",title:L.text("柔和人像")}, {id:"vivid",title:L.text("鮮明掃描")},
        {id:"coolClean",title:L.text("冷色清透")}, {id:"fadedVintage",title:L.text("復古褪色")},
        {id:"frontierSP500",title:L.text("Frontier SP500 模擬")}, {id:"noritsuHS1800",title:L.text("Noritsu HS-1800 模擬")}, {id:"flextightX5",title:L.text("Flextight X5 模擬")}, {id:"coolscan9000",title:L.text("Coolscan 9000 ED 模擬")}, {id:"epsonV850",title:L.text("Epson V850 Pro 模擬")}
      ].filter(function (option) { return film ? option.id !== "off" : option.id === "off"; }), !film, film ? L.text("中性保留原色；暖調帶暖中調與冷亮部；柔和人像降低彩度與反差；鮮明增加色彩與反差；冷色清透偏冷；復古褪色提亮黑位。") : L.text("數位模擬不使用底片掃描；此區已關閉並停用。選擇底片或原片後可使用。")),
      renderSelect(L.text("掃描來源"), "scannerSource", value("scannerSource", "film"), [
        {id:"film",title:L.text("底片沖掃")}, {id:"paper",title:L.text("相片")}
      ], !film || (reversal && !selected.supportsTransparencyPrint) || !!(selected && selected.isOriginal), reversal && selected.supportsTransparencyPrint
        ? L.text("直接掃描幻燈片，或先放大成 Ilfochrome 相片再掃描。")
        : L.text("底片沖掃：照片先成像在底片上，沖洗後掃描底片，負片再扣除片基並反轉成正像。相片：沖洗後先印成相片，再掃描相片。選用相片配方會切換為相片，保留掃描風格。")),
      renderRange(L.text("自動加減光"), "scanDodging", value("scanDodging", 0), 0, 100, 1, "", L.text("沖印店掃描時逐張做的加減光：壓低過亮的天空、提亮暗部，細節的反差與顏色不變，全白的地方維持白。份量由每張照片的明暗差距決定，反差小的照片幾乎不變。50 自然，100 最強，0 關閉。掃描來源須為「底片沖掃」。"), !labScan),
      renderRange(L.text("自動灰平衡"), "scanBalance", value("scanBalance", 0), 0, 100, 1, "", L.text("沖印店掃描時逐張校正色偏，例如日光底片拍鎢絲燈的橘色。確定是偏色才修正，並保留一部分；綠地、花田與顏色正常的照片不變。0 關閉。掃描來源須為「底片沖掃」，黑白底片不適用。"), !labScan || monochrome),
      renderRange(L.text("掃描銳化"), "scanSharpness", value("scanSharpness", 0), 0, 100, 1, "", L.text("沖印店掃描時的銳化：三色同時變化的邊緣與紋理變俐落，各色獨立的彩色顆粒變平順；黑白底片的顆粒會跟著變銳利。放大檢視時最明顯。50 適中，100 最強，0 關閉。掃描來源須為「底片沖掃」。"), !labScan)
    ];
    var color = [
      renderRange(L.text("色彩濃度"), "scanSaturation", value("scanSaturation", 50), 0, 100, 1, "", L.text("50 保留原色彩，0 轉為灰階。"), !enabled || monochrome),
      renderRange(L.text("色層分離"), "scanDensityCorrection", value("scanDensityCorrection", 100), 0, 100, 1, "", L.text("校正負片染料在掃描時互相混入的色彩；降低可保留較多混色。"), !enabled || monochrome || reversal || value("scannerSource", "film") === "paper" || !!(selected && selected.isOriginal)),
      renderRange(L.text("掃描雜散光"), "scanFlare", value("scanFlare", 0), 0, 100, 1, "", L.text("模擬掃描器內部漏入的光，改變高密度區的層次與反差；0 關閉。"), !enabled),
      renderRange(L.text("中調冷暖"), "scanMidtoneWarmth", value("scanMidtoneWarmth", 0), -100, 100, 1, "", L.text("正值偏暖黃，負值偏冷藍；在目前掃描風格上微調。"), !enabled || monochrome),
      renderRange(L.text("亮部冷暖"), "scanHighlightWarmth", value("scanHighlightWarmth", 0), -100, 100, 1, "", L.text("正值偏暖黃，負值偏冷藍；接近純白時逐漸減弱染色。"), !enabled || monochrome)
    ];
    return renderAdjustmentCard("scanner", null, [
      renderFilmSection(L.text("掃描方式"), method),
      renderPrintRecipeControls(adjustment, selected),
      renderFilmSection(L.text("掃描色彩與層次"), color)
    ].join(""));
  }

  function renderFrameWatermarkCard(adjustment) {
    return renderAdjustmentCard("frameWatermark", L.text("外框與浮水印"), [
      renderToggle(L.text("外框"), "frameEnabled", adjustment.frameEnabled),
      renderSelect(L.text("外框樣式"), "frameStyle", adjustment.frameStyle, state.frameStyles, !adjustment.frameEnabled),
      renderToggle(L.text("日期"), "dateEnabled", adjustment.dateEnabled),
      renderSelect(L.text("日期格式"), "dateStyle", adjustment.dateStyle, state.dateStyles, !adjustment.dateEnabled, L.text("以日期背相機的橘紅色數位印字與柔和光暈，把日期印在照片右下角。")),
      renderSelect(L.text("日期來源"), "dateSource", adjustment.dateSource || (adjustment.dateEnabled ? "today" : "captured"), [{ id: "captured", title: L.text("拍攝日期") }, { id: "today", title: L.text("今天") }],
        !adjustment.dateEnabled, L.text("拍攝日期取自照片的拍攝資料；照片沒有紀錄時改印今天。"))
    ].join(""));
  }

  // 曝光秒數橫跨一秒的萬分之一到一小時，拉桿改以快門刻度排列，每格約 1/3 級。
  var exposureTimes = [10000, 8000, 6400, 5000, 4000, 3200, 2500, 2000, 1600, 1250, 1000, 800, 640, 500, 400, 320, 250, 200, 160,
    125, 100, 80, 60, 50, 40, 30, 25, 20, 15, 13, 10, 8, 6, 5, 4].map(function (part) { return Number((1 / part).toFixed(6)); }).concat(
    [0.3, 0.4, 0.5, 0.6, 0.8, 1, 1.3, 1.6, 2, 2.5, 3.2, 4, 5, 6, 8, 10, 13, 16, 20, 25, 32, 40, 50, 64, 80, 100, 120, 160, 200, 240,
      320, 400, 480, 640, 800, 1000, 1300, 1600, 2000, 2500, 3000, 3600]);

  // 不在刻度上的數值（例如由工具設定）落在兩格之間，不改動原值。
  function exposureTimePosition(seconds) {
    var index = exposureTimes.findIndex(function (time) { return time >= seconds; });
    if (index <= 0) return index < 0 ? exposureTimes.length - 1 : 0;
    var low = exposureTimes[index - 1], high = exposureTimes[index];
    return index - 1 + Math.log(seconds / low) / Math.log(high / low);
  }

  function exposureTimeText(seconds) {
    return seconds < 0.28 ? "1/" + Math.round(1 / seconds) : String(Number(Number(seconds).toFixed(2)));
  }

  function rangeValueText(value, low, high, step, unit, key) {
    if (key === "exposureSeconds") return exposureTimeText(clamp(value, low, high)) + (unit || "");
    if (key === "silverRetention" && Number(value) === 0) return L.text("底片預設");
    var decimals = step < 1 ? String(step).split(".")[1].length : 0;
    // Keep native/MCP decimals rather than rounding them to a slider step.
    var numeric = Number(clamp(value, low, high).toFixed(Math.max(decimals, 6)));
    var label = low < 0 && high > 0 && numeric > 0 ? "+" + numeric : String(numeric);
    return label + (unit || "");
  }

  var adjustmentHelpText = {
  "intensity": "控制風格本身的套用程度；數值越高風格越明顯。曝光、白平衡、降噪、暗角與膚色等修正不受影響，會完整作用；「效果計算」選舊版時，修正會依同一比例減弱。",
  "exposure": "調整整體明暗；正值變亮，負值變暗，0 不補償。",
  "vibrance": "優先調整較淡的色彩，減少已濃郁色彩的變化；0 保留原色。黑白風格不適用。",
  "saturation": "調整整體色彩濃度；負值降低、正值提高，−100 移除此步驟的色彩。黑白風格不適用。",
  "whiteBalanceWarmth": "調整整體色溫；正值偏暖，負值偏冷，0 保留目前白平衡。",
  "whiteBalanceTint": "調整白平衡的綠色與洋紅色偏移，協助修正光源偏色；0 不偏移。",
  "contrast": "調整整體明暗反差；正值加強，負值柔化，0 保留基準。",
  "denoise": "降低影像雜訊；提高數值會增加平滑程度，也可能減少細節，0 關閉。",
  "backgroundBlur": "模擬背景失焦，突出主體；數值越高模糊越強，0 關閉。",
  "skinWhitening": "提亮偵測到的膚色區域；提高數值加強效果，0 關閉。",
  "skinSmoothing": "柔化偵測到的膚色細節；提高數值增加平滑程度，0 關閉。",
  "hdrAmount": "調整 HDR 模擬的明暗層次與局部反差；0 關閉，不是多張曝光合成。",
  "vignetteBalance": "正值壓暗畫面邊緣，負值提亮邊緣，0 不增加暗角補償。",
  "grainSize": "調整顆粒尺寸，以長邊 3000 像素為基準；數值越高顆粒越大。",
  "grainClumping": "調整顆粒聚集程度；提高數值讓顆粒較集中成團。",
  "grainChroma": "調整顆粒中的彩色成分；0 為中性顆粒，黑白底片停用此項。",
  "developmentTime": "調整模擬顯影的時間；越長反差越強，越短越柔和。需先提高顯影效果。",
  "developmentDiffusion": "調整顯影影響的擴散範圍，以原圖長邊百分比表示；需啟用顯影效果。",
  "developmentAgitation": "攪拌越勤，顯影越充分，反差越高，顯影液耗竭造成的局部差異也越小；0 接近靜置顯影，反差柔和。需啟用顯影效果。",
  "bloomRadius": "調整柔光擴散範圍，以原圖長邊百分比表示；需先提高柔光強度。",
  "bloomThreshold": "控制哪些亮部產生柔光；降低可涵蓋更多區域，提高則集中於更亮的部分。",
  "halationRadius": "調整紅暈擴散範圍，以原圖長邊百分比表示；開啟紅暈光環時，光環的大小也一起改變。需先提高紅暈強度。",
  "halationThreshold": "控制哪些亮部產生紅暈；降低可涵蓋更多亮部，提高則集中於最亮區域。",
  "monochromeFilterStrength": "調整黑白濾鏡對各種原色明暗的影響；0 不套用，需先選擇濾鏡色彩。",
  "frameEnabled": "在輸出照片周圍加入外框；關閉後不加入外框。",
  "frameStyle": "選擇外框的外觀；需先開啟外框。",
  "dateEnabled": "在照片上加入日期印字；關閉後不顯示日期。",
  "Exposure": "調整目前亮部、中調或暗部分區的明暗；正值提亮，負值壓暗。",
  "Warmth": "調整目前明暗分區的冷暖；正值偏暖，負值偏冷。",
  "Grain": "調整目前明暗分區的顆粒量；提高數值加強該區顆粒。",
  "PlanBaseTone": "調整此分區語意配方的飽和基調；0 不增加此項調整。",
  "PlanContrast": "調整此分區語意配方的反差；正值加強，負值柔化。",
  "PlanTint": "調整此分區語意配方的色偏；0 不增加色偏。",
  "PlanHighlights": "調整此分區語意配方的高光層次；無法還原已完全剪裁的細節。",
  "PlanShadows": "調整此分區語意配方的陰影層次，影響暗部細節呈現。",
  "PlanFade": "提高數值可增加此分區語意配方的褪色感，柔化深色層次。",
  "PlanSoftness": "調整此分區語意配方的柔化程度；0 不增加柔化。",
  "language": "選擇介面語言；自動偵測會依系統語言決定。",
  "appearance": "選擇介面明暗與配色，不影響匯出照片。",
  "showHelp": "控制滑鼠停留時的自動提示；關閉後仍可左鍵點擊有底線的標籤查看說明。"
};

  function adjustmentHelp(key) {
    var region = /^(highlight|midtone|shadow)(.+)$/.exec(key);
    return L.text(adjustmentHelpText[key] || (region && adjustmentHelpText[region[2]]) || "");
  }

  // 第二張照片填滿畫面後，在該方向多出的部分占畫面的比例；沒有多出就無從移動。
  function secondExposureSlack(horizontal, adjustment) {
    var second = state.secondExposure || {}, frame = state.cropSourceImageSize || {};
    var size = [Number(second.width), Number(second.height)], area = [Number(frame.width), Number(frame.height)];
    if (!(size[0] > 0 && size[1] > 0 && area[0] > 0 && area[1] > 0)) return 1;
    var fill = Math.max(area[0] / size[0], area[1] / size[1]) * Number(adjustment.secondScale || 100) / 100, axis = horizontal ? 0 : 1;
    return size[axis] * fill / area[axis] - 1;
  }

  // Match processor dependencies without resetting the user's stored child values.
  function rangeDependencyDisabled(key, adjustment) {
    var parents = {
      exposureSeconds: "reciprocityAmount", reciprocityData: "reciprocityAmount",
      developmentTime: "developmentAmount", developmentDiffusion: "developmentAmount",
      developmentAgitation: "developmentAmount", developerTemperature: "developmentAmount",
      developerActivity: "developmentAmount",
      bloomRadius: "bloomAmount", bloomThreshold: "bloomAmount",
      halationRadius: "halationAmount", halationThreshold: "halationAmount",
      halationBase: "halationAmount", halationRing: "halationAmount",
      flashColor: "flashExposure", lightLeakPosition: "lightLeak", lightLeakSpread: "lightLeak", fadingHumidity: "dyeFading", displayLight: "dyeFading"
    };
    // 即影即有的顏色直接受沖洗溫度影響，不需要另外開啟顯影效果。
    var look = state.styles.find(function (style) { return style.id === currentLookID(); });
    if (key === "developerTemperature" && look && look.respondsToTemperature) return false;
    // 電影拷貝片不展示，第三版計算沒有見光褪色。
    if (key === "displayLight" && adjustment.effectsRevision >= 3 && /^cinema/.test(adjustment.paperProfile || "")) return true;
    if (/^second(Share|Scale|X|Y)$/.test(key)) {
      if (!state.secondExposure) return true;
      return (key === "secondX" || key === "secondY") && secondExposureSlack(key === "secondX", adjustment) < .005;
    }
    if (parents[key]) return !(adjustment[parents[key]] > 0);
    if (key === "couplerRadius") return !(adjustment.couplerAmount > 0 || adjustment.interimageAmount > 0);
    if (["grainSize", "grainClumping", "grainChroma", "grainDistribution", "grainLayering", "filmGrain", "filmWidthMM"].indexOf(key) < 0) return false;
    // 三層完全獨立時，彩色比例不再有作用。
    if (key === "grainChroma" && adjustment.filmGrain >= 100) return true;
    // Zone grain can remain active with global grain at zero. Substrate return
    // also samples the emulsion's crystal field, even with all grain amounts off.
    var emulsionActive = ["grain", "highlightGrain", "midtoneGrain", "shadowGrain", "halationAmount"].some(function (field) {
      return adjustment[field] > 0;
    });
    return !emulsionActive && !(key === "filmWidthMM" && (adjustment.emulsionMTF > 0 || adjustment.filmSharpness > 0));
  }

  function updateRangeDependencies() {
    var adjustment = currentAdjustment();
    app.querySelectorAll("[data-adjustment][data-range-static-disabled]").forEach(function (input) {
      input.disabled = input.dataset.rangeStaticDisabled === "true" || rangeDependencyDisabled(input.dataset.adjustment, adjustment);
    });
  }

  function renderRange(label, key, value, min, max, step, unit, help, disabled) {
    var staticDisabled = !!disabled;
    disabled = staticDisabled || rangeDependencyDisabled(key, currentAdjustment());
    help = help || adjustmentHelp(key);
    var low = min == null ? 0 : min;
    var high = max == null ? 100 : max;
    var increment = step == null ? 1 : step;
    var numeric = clamp(value, low, high);
    var signed = low < 0 && high > 0;
    var valueText = rangeValueText(numeric, low, high, increment, unit, key);
    if (key === "exposureSeconds") {
      low = 0; high = exposureTimes.length - 1; increment = 1;
      numeric = exposureTimePosition(numeric);
    }
    return [
      '<div class="control-row" data-reset-adjustment="' + key + '">',
      '<div class="control-label"><label class="help-label" for="adjustment-' + key + '">' + renderHelp(help, label) + '</label><span data-value-label="' + key + '">' + valueText + "</span></div>",
      '<input class="range-slider ' + (signed ? "signed-range" : "positive-range") + '" type="range" id="adjustment-' + key + '" aria-label="' + label + '" min="' + low + '" max="' + high + '" step="any" value="' + numeric + '" data-range-step="' + increment + '" data-range-unit="' + (unit || '') + '" data-range-min="' + low + '" data-range-max="' + high + '" data-adjustment="' + key + '" data-range-static-disabled="' + staticDisabled + '"' + (disabled ? ' disabled' : '') + '>',
      "</div>"
    ].join("");
  }

  function renderToggle(label, key, value) {
    return [
      '<div class="toggle-row">',
      "<span>" + renderHelp(adjustmentHelp(key), label) + "</span>",
      '<button class="switch ' + (value ? "on" : "") + '" data-toggle="' + key + '" type="button" aria-label="' + label + '" aria-pressed="' + (value ? "true" : "false") + '"></button>',
      "</div>"
    ].join("");
  }

  function renderSelect(label, key, value, options, disabled, help) {
    help = help || adjustmentHelp(key);
    return [
      '<div class="select-row">',
      '<label class="help-label" for="' + key + '">' + renderHelp(help, label) + '</label>',
      '<select id="' + key + '" data-select="' + key + '" ' + (disabled ? "disabled" : "") + ">",
      options.map(function (option) {
        return '<option value="' + option.id + '" ' + (option.id === value ? "selected" : "") + (option.disabled ? " disabled" : "") + ">" + escapeHtml(L.text(option.title)) + "</option>";
      }).join(""),
      "</select>",
      "</div>"
    ].join("");
  }

  function renderAI() {
    return [
      renderPageHeading("本機智慧分析", L.text("AI 核心"), L.text("所有影像分析都在裝置端執行，模型與照片不離開你的裝置。")),
      '<section class="section">',
      '<div class="card model-group-card">',
      renderCustomModel(),
      state.ai.import && state.ai.import.active ? renderModelImport(state.ai.import) : "",
      "</div>",
      "</section>",
      renderRepositoryDownload()
    ].join("");
  }

  function modelFileSize(bytes) {
    if (!bytes) return L.text("大小待下載時確認");
    return bytes >= 1000000000 ? (bytes / 1000000000).toFixed(2) + " GB" : (bytes / 1000000).toFixed(1) + " MB";
  }

  function renderRepositoryDownload() {
    if (state.ai.mlxAvailable === false && state.repositoryFormat === "mlx") state.repositoryFormat = "gguf";
    var format = state.repositoryFormat || "mlx";
    var repository = state.ai.repository || {};
    var matches = repository.format === format;
    var loading = !!repository.loading;
    var busy = modelOperationIsBusy();
    var disabled = busy || loading ? " disabled" : "";
    var results = matches ? repository.results || [] : [];
    var id = matches ? repository.id || "" : "";
    var mainFiles = repository.mainFiles || [];
    var projectors = repository.projectorFiles || [];
    var mainPath = mainFiles.some(function (f) { return f.path === state.repositoryMainPath; }) ? state.repositoryMainPath : "";
    var projectorPath = projectors.some(function (f) { return f.path === state.repositoryProjectorPath; }) ? state.repositoryProjectorPath : "";
    if (!mainPath && mainFiles.length === 1) mainPath = mainFiles[0].path;
    if (!projectorPath && projectors.length === 1) projectorPath = projectors[0].path;
    function fileOptions(files, selected) {
      return L.html('<option value="">請選擇檔案</option>') + files.map(function (file) {
        return '<option value="' + escapeHtml(file.path) + '"' + (file.path === selected ? ' selected' : '') + '>' +
          escapeHtml(file.path + (file.size ? ' · ' + modelFileSize(file.size) : '')) + '</option>';
      }).join("");
    }
    return [
      '<section class="section"><div class="help-label"><h2 class="section-title">' + renderHelp(L.text("從 Hugging Face 搜尋或輸入模型網址。MLX 會下載完整資料夾；GGUF 請搭配對應的視覺編碼器。"), L.text("模型下載")) + "</h2></div>",
      '<div class="card repository-card">',
      '<form id="modelRepositoryForm" class="repository-search">',
      L.html('<label class="repository-field"><span>格式</span><select id="repositoryFormat"') + (busy ? ' disabled' : '') + '>',
      state.ai.mlxAvailable === false ? '' : option('mlx', 'MLX · Apple Silicon', format), option('gguf', 'GGUF · llama.cpp', format), '</select></label>',
      L.html('<label class="repository-field"><span>模型名稱或 Repository</span><input id="modelRepositoryQuery" type="search" placeholder="例如 Qwen3.5 或 mlx-community/Qwen3.5-4B-4bit" value="') + escapeHtml(state.repositoryQuery || '') + '"' + (busy ? ' disabled' : '') + '></label>',
      '<button class="button" type="submit"' + disabled + L.html('>查詢模型</button></form>'),
      '<div class="repository-suggestions">',
      renderHelp(L.text('僅列出 2026 年起發表、支援照片分析的模型。選項隨上方格式切換，點選可查看檔案與下載大小。'), L.text('快速查看')),
      modelRepositorySuggestions.map(function (model) {
        return '<button type="button" data-repository="' + escapeHtml(model[format]) + '" data-repository-format="' + escapeHtml(format) +
          '" data-tooltip="' + escapeHtml(model.title + L.text(' · 發表於 ') + model.released + (format === 'mlx' ? L.text(' · 4-bit 量化') : L.text(' · 含視覺 mmproj'))) + '"' + disabled + '>' +
          escapeHtml(model.title + ' · ' + format.toUpperCase()) + '</button>';
      }).join(''),
      '</div>',
      format === 'mlx' && state.ai.mlxAvailable === false ? '<p class="status-line">' + escapeHtml(L.text(state.ai.mlxMessage) || '') + '</p>' : '',
      '<p class="status-line" role="status">' + escapeHtml(matches ? L.text(repository.message) || L.text('搜尋名稱或貼上 Hugging Face repository。') : L.text('按查詢模型以取得此格式的模型。')) + '</p>',
      loading ? L.html('<button class="button" type="button" data-action="cancelModelRepositoryQuery">取消查詢</button>') : '',
      results.length ? L.html('<label class="repository-field"><span>搜尋結果</span><select id="repositoryResult"') + disabled + L.html('><option value="">選擇模型以查看檔案</option>') + results.map(function (result) {
        return '<option value="' + escapeHtml(result.id) + '">' + escapeHtml(result.id) + '</option>';
      }).join('') + '</select></label>' : '',
      id ? '<div class="repository-detail"><strong>' + escapeHtml(id) + L.html('</strong><span class="model-meta">固定版本 ') + escapeHtml((repository.revision || '').slice(0, 10)) + '</span>' +
        (format === 'mlx' ? '<p class="status-line">' + (repository.files || []).length + L.text(' 個檔案 · ') + modelFileSize(repository.totalBytes) + '</p>' :
          L.html('<div class="repository-files"><label class="repository-field"><span>GGUF 主模型</span><select id="repositoryMainFile"') + disabled + '>' + fileOptions(mainFiles, mainPath) + '</select></label>' +
          L.html('<label class="repository-field"><span>對應的 mmproj</span><select id="repositoryProjectorFile"') + disabled + '>' + fileOptions(projectors, projectorPath) + '</select></label></div>') + '</div>' : '',
      id ? '<button id="downloadRepository" class="button primary" type="button"' + (busy || loading || (format === 'gguf' && (!mainPath || !projectorPath)) ? ' disabled' : '') + L.html('>下載並使用模型</button>') : '',
      state.ai.download && state.ai.download.active ? renderDownload(state.ai.download) : '',
      '</div></section>'
    ].join('');
  }

  function bindRepositoryEvents() {
    var query = app.querySelector('#modelRepositoryQuery');
    if (query) {
      query.addEventListener('input', function () { state.repositoryQuery = query.value; });
      query.addEventListener('compositionstart', function () { isComposingRepositoryQuery = true; });
      query.addEventListener('compositionend', function () {
        state.repositoryQuery = query.value;
        isComposingRepositoryQuery = false;
        render();
      });
    }
    var format = app.querySelector('#repositoryFormat');
    if (format) format.addEventListener('change', function () {
      state.repositoryFormat = format.value;
      state.repositoryMainPath = state.repositoryProjectorPath = '';
      post('cancelModelRepositoryQuery');
      render();
    });
    var form = app.querySelector('#modelRepositoryForm');
    if (form) form.addEventListener('submit', function (event) {
      event.preventDefault();
      var value = (state.repositoryQuery || '').trim();
      if (!value || modelOperationIsBusy() || (state.ai.repository && state.ai.repository.loading)) return;
      state.repositoryMainPath = state.repositoryProjectorPath = '';
      post(value.indexOf('/') >= 0 ? 'inspectModelRepository' : 'searchModelRepositories', { query: value, format: state.repositoryFormat || 'mlx' });
    });
    var result = app.querySelector('#repositoryResult');
    if (result) result.addEventListener('change', function () {
      if (!result.value) return;
      state.repositoryQuery = result.value;
      state.repositoryMainPath = state.repositoryProjectorPath = '';
      post('inspectModelRepository', { query: result.value, format: state.repositoryFormat || 'mlx' });
    });
    app.querySelectorAll('[data-repository]').forEach(function (button) {
      button.addEventListener('click', function () {
        state.repositoryQuery = button.dataset.repository;
        state.repositoryFormat = button.dataset.repositoryFormat;
        state.repositoryMainPath = state.repositoryProjectorPath = '';
        post('inspectModelRepository', { query: state.repositoryQuery, format: state.repositoryFormat });
      });
    });
    [['repositoryMainFile', 'repositoryMainPath'], ['repositoryProjectorFile', 'repositoryProjectorPath']].forEach(function (pair) {
      var select = app.querySelector('#' + pair[0]);
      if (select) select.addEventListener('change', function () { state[pair[1]] = select.value; render(); });
    });
    var download = app.querySelector('#downloadRepository');
    if (download) download.addEventListener('click', function () {
      var main = app.querySelector('#repositoryMainFile'), projector = app.querySelector('#repositoryProjectorFile');
      post('downloadModelRepository', { mainPath: main ? main.value : '', projectorPath: projector ? projector.value : '' });
    });
  }

  function renderCustomModel() {
    var choices = state.ai.modelChoices || [];
    var selectable = choices.filter(function (choice) { return choice.format !== "mlx" || state.ai.mlxAvailable !== false; });
    var selected = choices.find(function (choice) { return choice.id === state.ai.selectedModelID; });
    var unavailable = choices.filter(function (choice) { return !choice.ready; });
    var disabled = modelOperationIsBusy() ? " disabled" : "";
    var scanning = !!state.ai.modelDirectoryScanning;
    var options = selectable.map(function (choice) {
      return '<option value="' + escapeHtml(choice.id) + '"' + (choice.id === state.ai.selectedModelID ? " selected" : "") +
        (choice.ready ? "" : " disabled") + '>' + escapeHtml((choice.format === "mlx" ? "MLX · " : "GGUF · ") + choice.title + (choice.ready ? "" : L.text("（無法使用）"))) + '</option>';
    });
    return [
      '<div class="model-card custom-model-card">',
      '<div class="help-label"><p class="model-title">' + renderHelp(L.text("支援 GGUF（主模型＋mmproj）與 MLX 視覺模型。選取上層目錄後，可直接切換其中的模型。"), L.text("本機模型")) + "</p></div>",
      '<div class="model-actions">',
      '<button class="button primary" type="button" data-action="openModelDirectory"' + disabled + L.html('>選取模型目錄</button>'),
      '<button class="button" type="button" data-action="openCustomModel"' + disabled + L.html('>匯入模型檔案</button>'),
      '</div>',
      '<p class="model-directory-path" data-model-directory-path>' + escapeHtml(state.ai.modelDirectoryPath || L.text("尚未選取目錄；也可以從下方切換已匯入或下載的模型。")) + '</p>',
      '<p class="status-line" data-model-directory-status role="status">' + escapeHtml(scanning ? L.text("正在掃描模型目錄…") : (L.text(state.ai.modelDirectoryMessage) || L.text("目錄中的模型會直接使用原始檔案，不會複製。"))) + '</p>',
      scanning ? L.html('<div class="model-actions"><button class="button" type="button" data-action="cancelModelDirectoryScan">取消掃描</button></div>') : '',
      '<div class="model-picker-field">',
      L.html('<label for="localModelPicker">使用的模型</label>'),
      '<select id="localModelPicker" data-model-picker aria-describedby="modelSelectionStatus"' + (disabled || (!selectable.length ? " disabled" : "")) + '>' + options.join("") + '</select>',
      '</div>',
      selected ? '<p class="model-selected-title">' + escapeHtml(selected.title) + '</p>' : '',
      '<p class="status-line" id="modelSelectionStatus" data-model-selection-status role="status">' + escapeHtml(L.text(state.ai.message) || (state.ai.ready ? L.text("模型已就緒。") : L.text("請選擇可用的 GGUF 或 MLX 視覺模型。"))) + '</p>',
      unavailable.length ? '<ul class="model-unavailable-list">' + unavailable.map(function (choice) {
        return '<li>' + escapeHtml(choice.title) + '：' + escapeHtml(L.text(choice.message) || L.text("模型或 mmproj 不完整，無法使用。")) + '</li>';
      }).join("") + '</ul>' : '',
      state.ai.modelDirectoryPath && !scanning && !choices.some(function (choice) { return choice.source === "directory"; })
        ? L.html('<p class="status-line">此目錄沒有可列出的 GGUF 或 MLX 視覺模型。請確認檔案位置與格式。</p>') : '',
      "</div>"
    ].join("");
  }

  function modelOperationIsBusy() {
    return !!(state.ai.busy || state.ai.modelDirectoryScanning || photoIsBusy(state));
  }

  function renderModelImport(progress) {
    return '<div class="card status-card" data-model-import-progress>' +
      '<p class="status-line"><strong>' + (progress.isCancelling ? L.text("正在取消匯入") : L.text("正在匯入模型")) + '</strong></p>' +
      '<p class="status-line">' + escapeHtml(progress.fileName || "") + '</p>' +
      '<progress max="1" value="' + clamp(progress.fraction, 0, 1) + '"></progress>' +
      '<p class="status-line">' + (progress.completedFiles || 0) + '/' + (progress.totalFiles || 0) + L.text(' 個檔案 · ') + (progress.percent || 0) + '%</p>' +
      '<button class="button" data-action="cancelImport" ' + (progress.isCancelling ? 'disabled' : '') + L.html('>取消匯入</button></div>');
  }

  function renderDownload(download) {
    return [
      '<div class="card status-card download-status">',
      L.html('<p class="status-line"><strong>正在下載 ') + escapeHtml(download.fileName || "") + "</strong></p>",
      '<div class="download-progress-row">',
      L.html('<progress aria-label="模型下載進度" max="1" value="') + clamp(download.fraction, 0, 1) + '"></progress>',
      L.html('<button class="button" type="button" data-action="cancelDownload">取消下載</button>'),
      '</div>',
      '<p class="status-line">' + (download.completedFiles || 0) + "/" + (download.totalFiles || 0) + L.text(" 個檔案 · ") + (download.percent || 0) + "%</p>",
      "</div>"
    ].join("");
  }

  var settingsSection = "general";

  function renderExportSettings() {
    var prefs = Object.assign({maxPixel:0, format:'png', colorSpace:'sRGB', jpegQuality:95, webpQuality:95, webpLossless:false, pngDepth:8, tiffDepth:16, tiffCompression:1, writeExif:true}, state.exportSettings || {});
    var explanations = {
      "colorSpace": "轉換至所選色彩空間並嵌入 ICC 色彩描述檔。",
      "maxPixel": "0 表示原始尺寸；只縮小、不放大，包含裁切與外框，套用於單張及批次輸出。",
      "jpegQuality": "品質越高，檔案通常越大。JPEG 與 WebP 為 8 bit。",
      "pngDepth": "PNG 使用無損壓縮，不提供有損品質設定。",
      "webpQuality": "品質越高，檔案通常越大。JPEG 與 WebP 為 8 bit。"
    };
    function select(key, title, choices) {
      return '<div class="settings-row"><span id="export-label-' + key + '">' + renderHelp(explanations[key] ? L.text(explanations[key]) : '', L.text(title)) + '</span><select id="export-' + key + '" aria-labelledby="export-label-' + key + '" data-export-setting="' + key + '">' + choices.map(function(c) { return option(c[0], L.text(c[1]), String(prefs[key])); }).join('') + '</select></div>';
    }
    function number(key, title, min, max, suffix, disabled) {
      return '<div class="settings-row"><span id="export-label-' + key + '">' + renderHelp(explanations[key] ? L.text(explanations[key]) : '', L.text(title)) + '</span><div class="export-number-control"><input id="export-' + key + '" aria-labelledby="export-label-' + key + '" data-export-setting="' + key + '" type="number" min="' + min + '" max="' + max + '" step="1" value="' + prefs[key] + '"' + (disabled ? ' disabled' : '') + '><span>' + suffix + '</span></div></div>';
    }
    var formatSettings = {
      jpeg: number('jpegQuality', '影像品質', 1, 100, '%'),
      png: select('pngDepth', '位元深度', [['8','8 bit／色彩通道'],['16','16 bit／色彩通道']]),
      webp: select('webpLossless', '壓縮模式', [['false','有損壓縮'],['true','無損壓縮']]) + number('webpQuality', '影像品質', 1, 100, '%', prefs.webpLossless),
      tiff: select('tiffDepth', '位元深度', [['8','8 bit／色彩通道'],['16','16 bit／色彩通道']]) + select('tiffCompression', '壓縮模式', [['1','無壓縮'],['5','LZW（無損）']])
    };
    return '<div class="settings-row"><span id="export-label-writeExif">' + L.text('寫入 EXIF') + '</span><button id="export-writeExif" class="switch ' + (prefs.writeExif ? 'on' : '') + '" type="button" role="switch" aria-labelledby="export-label-writeExif" aria-checked="' + Boolean(prefs.writeExif) + '"></button></div>' +
      select('colorSpace', '輸出色彩空間', [['sRGB','sRGB'],['adobeRGB','Adobe RGB (1998)'],['displayP3','Display P3']]) +
      number('maxPixel', '最大輸出尺寸（最長邊）', 0, 100000, 'px') +
      select('format', '預設輸出格式', [['jpeg','JPEG'],['png','PNG'],['webp','WebP'],['tiff','TIFF']]) +
      (formatSettings[prefs.format] || '');
  }

  function renderSettings() {
    function accelerationOptions(key, selected, labels) {
      var available = Array.isArray(state[key]) ? state[key] : [];
      if (!available.length) return option("", L.text("未偵測到可用後端"), "");
      return available.map(function (id) { return option(id, L.text(labels[id] || id), selected); }).join("");
    }
    var rawLabels = Object.assign({system: "系統原生解析", software: "內建軟體解析 (測試中)"}, state.rawDecoderLabels || {});
    var computeLabels = Object.assign({system: "系統原生加速", vulkan: "Vulkan 加速"}, state.computeBackendLabels || {});
    var exposureExpansionHelp = L.text("預設關閉，印相／觀看曝光範圍為 ±8 EV；開啟後擴大至 ±16 EV。關閉時仍保留已設定的超範圍數值。");
    var modernFilmExposureHelp = L.text("使用更強的高光抑制並保留色彩；EV 值過高時，容易使畫面扁平、缺乏層次。");
    var highlightProtectionHelp = L.text("預設開啟，提高曝光時柔和壓縮高光。關閉後不再壓縮高光；降低曝光皆依 2^EV 計算，不自動補亮暗部。");
    var lensCorrectionHelp = L.text("預設開啟，使用系統 RAW 解析器提供的鏡頭校正，預覽與匯出同步套用。僅適用支援校正的 RAW；內建軟體解析、內嵌 JPEG 與一般圖片不套用。");
    var hdrFeatureHelp = L.text("預設開啟，可在全域調整中設定 HDR 模擬強度。關閉後隱藏該滑桿，預覽與匯出皆不套用 HDR 模擬；原有強度設定會保留。");
    var originalResolutionHelp = (state.effectiveRAWDecoderBackend || state.rawDecoderBackend) === "software" ? L.text("預設關閉；內建軟體解析的 RAW 使用半尺寸處理，其他圖片使用最長邊 2048 px。開啟後使用原檔，匯出皆使用全尺寸。") : L.text("預設關閉，使用最長邊 2048 px 的處理縮圖；開啟後使用原檔。若設備效能不足，建議關閉以加快操作。");
    var version = state.appVersion || (window.__appInfo ? window.__appInfo.version + " build " + window.__appInfo.build : "—");
    var categories = [["general", "一般"], ["develop", "顯影"], ["acceleration", "加速"], ["export", "輸出"], ["mcp", "MCP"], ["about", "關於"]];
    var panels = {
      general: [
      '<div class="settings-row"><span>' + renderHelp(adjustmentHelp("language"), L.text("語言")) + '</span><select id="languageSelect">',
      option("automatic", L.text("自動偵測"), state.language),
      option("traditionalChinese", L.text("繁體中文"), state.language),
      option("english", L.text("英文"), state.language),
      option("japanese", L.text("日文"), state.language),
      option("korean", L.text("韓語"), state.language),
      "</select></div>",
      '<div class="settings-row"><span>' + renderHelp(adjustmentHelp("appearance"), L.text("外觀")) + '</span><select id="appearanceSelect">',
      option("comfortable", L.text("舒適"), state.appearance),
      option("bright", L.text("明亮"), state.appearance),
      option("dark", L.text("暗色"), state.appearance),
      "</select></div>",
      '<div class="settings-row"><span>' + renderHelp(adjustmentHelp("showHelp"), L.text("自動顯示功能說明")) + '</span><button id="showHelpToggle" class="switch ' + (state.showHelp ? 'on' : '') + L.html('" type="button" role="switch" aria-label="自動顯示功能說明" aria-checked="') + state.showHelp + '"></button></div>',
      ].join(""),
      acceleration: [
      '<div class="settings-row"><span id="rawAccelerationLabel">' + renderHelp(L.text("切換後重新解析目前的 RAW，並保留調整。內建軟體解析使用 CPU；編輯採半尺寸，匯出採全尺寸。高光範圍與細節可能不同，建議先使用系統原生解析。"), L.text("RAW 加速")) + '</span>',
      '<select id="rawDecoderSelect" aria-labelledby="rawAccelerationLabel"' + (photoIsBusy(state) || !(state.rawDecoders || []).length ? ' disabled' : '') + '>',
      accelerationOptions("rawDecoders", state.rawDecoderBackend, rawLabels),
      '</select></div>',
      state.rawDecoderBackend === "software" && state.softwareRAWFallback
        ? '<div class="settings-row" role="status"><span>' + L.text("目前照片使用系統原生解析，內建解析器無法解析此檔案。") + '</span></div>' : '',
      '<div class="settings-row"><span id="computeAccelerationLabel">' + renderHelp(L.text("選擇影像計算後端，套用於預覽與匯出。Vulkan 處理底片、顯影與掃描，其他效果保留系統原生處理。"), L.text("計算加速")) + '</span>',
      '<select id="computeBackendSelect" aria-labelledby="computeAccelerationLabel"' + (photoIsBusy(state) || state.isRenderingPreview || !(state.computeBackends || []).length ? ' disabled' : '') + '>',
      accelerationOptions("computeBackends", state.computeBackend, computeLabels),
      '</select></div>',
      state.computeBackendMessage ? '<div class="settings-row" role="status"><span>' + escapeHtml(L.text(state.computeBackendMessage)) + '</span></div>' : ''
      ].join(""),
      export: [
      '<div class="settings-row export-directory-row"><span>' + L.text("預設輸出目錄") + '</span><div class="export-directory-control">',
      '<span class="export-directory-path selectable" title="' + escapeHtml(state.defaultExportDirectory || "") + '">' + escapeHtml(state.defaultExportDirectory || L.text("未設定")) + '</span>',
      '<button class="button" type="button" data-action="chooseExportDirectory">' + L.text("選擇目錄") + '</button></div></div>',
      renderExportSettings()
      ].join(""),
      develop: [
      '<div class="settings-row"><span>' + renderHelp(originalResolutionHelp, L.text("使用原檔編輯")) + '</span><span id="originalResolutionHelp" hidden>' + escapeHtml(originalResolutionHelp) + '</span>',
      '<button id="originalResolutionToggle" class="switch ' + (state.originalResolutionEditing !== false ? "on" : "") + L.html('" type="button" role="switch" aria-label="使用原檔編輯" aria-describedby="originalResolutionHelp" aria-checked="') + (state.originalResolutionEditing !== false ? "true" : "false") + '" ' + (photoIsBusy(state) ? "disabled" : "") + '></button></div>',
      '<div class="settings-row"><span>' + renderHelp(exposureExpansionHelp, L.text("使用曝光拓展")) + '</span><span id="exposureExpansionHelp" hidden>' + escapeHtml(exposureExpansionHelp) + '</span>',
      '<button id="exposureExpansionToggle" class="switch ' + (state.exposureExpansionEnabled ? "on" : "") + L.html('" type="button" role="switch" aria-label="使用曝光拓展" aria-describedby="exposureExpansionHelp" aria-checked="') + Boolean(state.exposureExpansionEnabled) + '" ' + (photoIsBusy(state) ? "disabled" : "") + '></button></div>',
      '<div class="settings-row"><span>' + L.text("顯示所有底片") + '</span>',
      '<button id="showAllFilmsToggle" class="switch ' + (state.showAllFilms ? "on" : "") + L.html('" type="button" role="switch" aria-label="顯示所有底片" aria-checked="') + Boolean(state.showAllFilms) + '"></button></div>',
      '<div class="settings-row"><span>' + renderHelp(modernFilmExposureHelp, L.text("使用新式底片曝光")) + '</span><span id="modernFilmExposureHelp" hidden>' + escapeHtml(modernFilmExposureHelp) + '</span>',
      '<button id="modernFilmExposureToggle" class="switch ' + (state.modernFilmExposureEnabled === true ? "on" : "") + L.html('" type="button" role="switch" aria-label="使用新式底片曝光" aria-describedby="modernFilmExposureHelp" aria-checked="') + (state.modernFilmExposureEnabled === true ? "true" : "false") + '" ' + (photoIsBusy(state) ? "disabled" : "") + '></button></div>',
      '<div class="settings-row"><span>' + renderHelp(highlightProtectionHelp, L.text("使用高光抑制")) + '</span><span id="highlightProtectionHelp" hidden>' + escapeHtml(highlightProtectionHelp) + '</span>',
      '<button id="highlightProtectionToggle" class="switch ' + (state.highlightProtectionEnabled !== false ? "on" : "") + L.html('" type="button" role="switch" aria-label="使用高光抑制" aria-describedby="highlightProtectionHelp" aria-checked="') + (state.highlightProtectionEnabled !== false ? "true" : "false") + '" ' + (photoIsBusy(state) ? "disabled" : "") + '></button></div>',
      '<div class="settings-row"><span>' + renderHelp(hdrFeatureHelp, L.text("啟用 HDR 模擬")) + '</span><span id="hdrFeatureHelp" hidden>' + escapeHtml(hdrFeatureHelp) + '</span>',
      '<button id="hdrFeatureToggle" class="switch ' + (state.hdrFeatureEnabled !== false ? "on" : "") + L.html('" type="button" aria-label="啟用 HDR 模擬" aria-describedby="hdrFeatureHelp" aria-pressed="') + (state.hdrFeatureEnabled !== false ? "true" : "false") + '"></button></div>',
      '<div class="settings-row"><span>' + renderHelp(lensCorrectionHelp, L.text("啟用鏡頭修正")) + '</span><span id="lensCorrectionHelp" hidden>' + escapeHtml(lensCorrectionHelp) + '</span>',
      '<button id="lensCorrectionToggle" class="switch ' + (state.lensCorrectionEnabled !== false ? "on" : "") + L.html('" type="button" role="switch" aria-label="啟用鏡頭修正" aria-describedby="lensCorrectionHelp" aria-checked="') + (state.lensCorrectionEnabled !== false ? "true" : "false") + '" ' + (photoIsBusy(state) ? "disabled" : "") + '></button></div>',
      ].join(""),
      mcp: [
      L.html('<div class="settings-row"><span>本機 MCP 伺服器</span><button id="mcpEnabledToggle" class="switch ') + (state.mcp.enabled ? "on" : "") + L.html('" type="button" aria-label="本機 MCP 伺服器" aria-pressed="') + Boolean(state.mcp.enabled) + '"></button></div>',
      L.html('<div class="settings-row"><span>MCP 狀態</span><span>') + escapeHtml(L.text(state.mcp.status)) + '</span></div>',
      L.html('<div class="settings-row"><span>MCP 位址</span><code class="selectable">') + escapeHtml(state.mcp.endpoint) + '</code></div>',
      L.html('<div class="settings-row"><span>用戶端連線設定</span><button class="button" data-action="copyMCPConfiguration" ') + (!state.mcp.running ? "disabled" : "") + L.html('>複製 MCP 設定</button></div>'),
      typeof state.mcp.connectionFile === 'string' && state.mcp.connectionFile.trim()
        ? L.html('<div class="settings-row"><span>設定檔</span><code class="selectable mcp-path">') + escapeHtml(state.mcp.connectionFile) + '</code></div>' : '',
      ].join(""),
      about: [
      L.html('<div class="settings-row"><span>版本</span><span class="mono">') + escapeHtml(version) + "</span></div>",
      '<div class="settings-row"><span>GitHub</span><a class="button" href="https://github.com/VaderChen/FilmDevelop">VaderChen/FilmDevelop ↗</a></div>',
      L.html('<div class="settings-row"><span>檢查更新</span><button class="button" type="button" data-action="checkAppUpdate">檢查更新</button></div>'),
      ].join(""),
    };
    if (window.PhotoNativeBridge) {
      panels.general += '<div class="settings-row"><span>資料移轉</span><button class="button" data-action="showMigrationReport">檢視移轉紀錄</button></div>' +
        '<div class="settings-row"><span>照片配方與分類備份</span><button class="button" data-action="exportLibraryArchive">匯出資料庫…</button></div>' +
        '<div class="settings-row"><span>從另一台電腦移入</span><button class="button" data-action="importLibraryArchive">匯入並重新定位…</button></div>';
    }
    return renderPageHeading("偏好設定", L.text("設定"), L.text("依照你的工作方式調整語言、外觀與影像功能。")) +
      '<div class="settings-layout"><nav class="settings-navigation" aria-label="' + escapeHtml(L.text("設定")) + '">' +
      categories.map(function (category) {
        return '<button type="button" id="settings-' + category[0] + '" data-settings-section="' + category[0] +
          '" class="settings-category' + (settingsSection === category[0] ? ' active' : '') +
          '" aria-current="' + (settingsSection === category[0] ? 'page' : 'false') + '">' + escapeHtml(L.text(category[1])) + '</button>';
      }).join("") + '</nav><section class="settings-content" aria-labelledby="settings-' + settingsSection +
      '"><div class="card settings-card">' + panels[settingsSection] + '</div></section></div>';
  }

  function renderPageHeading(eyebrow, title, description, actions) {
    return [
      '<div class="page-heading">',
      '<p class="eyebrow">' + escapeHtml(L.text(eyebrow)) + "</p>",
      '<div class="page-title-row"><h1>' + renderHelp(description, title) + "</h1>" + (actions || "") + "</div>",
      "</div>"
    ].join("");
  }

  function renderHelp(description, label) {
    if (!description || description.trim() === String(label).trim()) return escapeHtml(label);
    return '<span id="help-' + (++helpSequence) + '" class="help-title" role="button" tabindex="0" data-tooltip="' + escapeHtml(description) + '">' + escapeHtml(label) + '</span>';
  }

  function prepareNativeTooltips() {
    // 保留操作說明與快捷鍵；可見文字已完整說明的名稱不再重複彈出。
    app.querySelectorAll('[title]').forEach(function (node) {
      var description = node.dataset.tooltip || node.title;
      node.removeAttribute('title');
      if (!description || description.replace(/\s+/g, ' ').trim() === node.textContent.replace(/\s+/g, ' ').trim()) {
        delete node.dataset.tooltip;
        return;
      }
      node.dataset.tooltip = description;
      if (!node.matches('button,input,select,textarea,a[href],[tabindex]')) node.tabIndex = 0;
    });
  }

  function hideTooltip() {
    clearTimeout(tooltipDismissTimer);
    if (tooltipAnchor) {
      var ids = (tooltipAnchor.getAttribute('aria-describedby') || '').split(/\s+/).filter(function (id) { return id && id !== 'instantTooltip'; });
      if (ids.length) tooltipAnchor.setAttribute('aria-describedby', ids.join(' '));
      else tooltipAnchor.removeAttribute('aria-describedby');
    }
    tooltipAnchor = null;
    if (tooltip) tooltip.hidden = true;
  }

  function showTooltip(anchor, explicit) {
    if ((!state.showHelp && !explicit) || !tooltip || !anchor || !anchor.isConnected || !anchor.dataset.tooltip) return;
    clearTimeout(tooltipDismissTimer);
    if (tooltipAnchor !== anchor) hideTooltip();
    tooltipAnchor = anchor;
    tooltip.textContent = anchor.dataset.tooltip;
    tooltip.hidden = false;
    var ids = (anchor.getAttribute('aria-describedby') || '').split(/\s+/).filter(Boolean);
    if (ids.indexOf(tooltip.id) < 0) ids.push(tooltip.id);
    anchor.setAttribute('aria-describedby', ids.join(' '));
    var bounds = anchor.getBoundingClientRect();
    var width = tooltip.offsetWidth, height = tooltip.offsetHeight;
    var left = Math.max(12, Math.min(innerWidth - width - 12, bounds.left + bounds.width / 2 - width / 2));
    var above = bounds.top - height - 8, below = bounds.bottom + 8;
    // Title help should leave the slider/action directly below it available.
    var top = anchor.classList.contains('help-title') ? above : below;
    if (top < 12) top = below;
    if (top + height > innerHeight - 12) top = above;
    top = Math.max(12, Math.min(innerHeight - height - 12, top));
    tooltip.style.left = left + 'px';
    tooltip.style.top = top + 'px';
  }

  function initializeAutoHideScrollbars() {
    var timers = new WeakMap();
    var active = new Set();
    function hide(node) {
      clearTimeout(timers.get(node));
      node.classList.remove('scroll-active');
      timers.delete(node);
      active.delete(node);
    }
    function reveal(node) {
      if (!(node instanceof Element)) return;
      var css = getComputedStyle(node);
      var vertical = node.scrollHeight > node.clientHeight && /^(auto|scroll)$/.test(css.overflowY);
      var horizontal = node.scrollWidth > node.clientWidth && /^(auto|scroll)$/.test(css.overflowX);
      if (!vertical && !horizontal) return;
      node.classList.add('scroll-active');
      active.add(node);
      clearTimeout(timers.get(node));
      timers.set(node, setTimeout(function () { hide(node); }, 1000));
    }
    function ancestors(target, visit) {
      var node = target instanceof Element ? target : null;
      while (node) { visit(node); node = node.parentElement; }
    }
    // 只有使用者操作才喚醒；重繪後還原 scrollTop 不應重新顯示捲軸。
    document.addEventListener('wheel', function (event) {
      ancestors(event.target, reveal);
    }, { passive: true });
    document.addEventListener('keydown', function (event) {
      if (['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'PageUp', 'PageDown', 'Home', 'End', ' '].indexOf(event.key) < 0) return;
      if (event.target instanceof Element && event.target.closest('input, textarea, select, [contenteditable=true]')) return;
      ancestors(event.target, reveal);
    });
    document.addEventListener('touchmove', function (event) {
      ancestors(event.target, reveal);
    }, { passive: true });
    document.addEventListener('scroll', function (event) {
      if (active.has(event.target)) reveal(event.target);
    }, true);
    // 接近固定寬度的捲軸軌道時顯示，保留滑鼠拖曳操作。
    document.addEventListener('pointermove', function (event) {
      ancestors(event.target, function (node) {
        var rect = node.getBoundingClientRect();
        if ((event.clientX >= rect.right - 10 && event.clientX <= rect.right) ||
            (event.clientY >= rect.bottom - 10 && event.clientY <= rect.bottom)) reveal(node);
      });
    }, { passive: true });
    window.addEventListener('blur', function () { active.forEach(hide); });
  }

  function initializeTooltips() {
    tooltip = document.createElement('div');
    tooltip.id = 'instantTooltip';
    tooltip.className = 'instant-tooltip';
    tooltip.setAttribute('role', 'tooltip');
    tooltip.hidden = true;
    document.body.appendChild(tooltip);
    function trigger(target) { return target instanceof Element ? target.closest('[data-tooltip]') : null; }
    function explicitHelp(target) {
      var anchor = trigger(target);
      if (!anchor) return null;
      // Dedicated help labels and passive captions open help; action buttons
      // keep their normal action even when they also have a hover tooltip.
      return anchor.classList.contains('help-title') ||
        !anchor.closest('button,a[href],input,select,textarea,[role="button"],[data-action]') ? anchor : null;
    }
    function containsTooltip(target) { return target instanceof Node && (tooltip.contains(target) || (tooltipAnchor && tooltipAnchor.contains(target))); }
    function dismissLater() {
      clearTimeout(tooltipDismissTimer);
      // Only dismissal waits briefly, so the pointer can cross the bubble gap.
      tooltipDismissTimer = setTimeout(function () {
        if (tooltipAnchor && (tooltipAnchor.contains(document.activeElement) ||
            tooltipAnchor.matches(':hover') || tooltip.matches(':hover'))) return;
        hideTooltip();
      }, 120);
    }
    document.addEventListener('pointerover', function (event) {
      if (tooltip.contains(event.target)) { clearTimeout(tooltipDismissTimer); return; }
      var anchor = trigger(event.target);
      if (anchor) showTooltip(anchor);
    });
    document.addEventListener('pointerout', function (event) {
      if (containsTooltip(event.target) && !containsTooltip(event.relatedTarget)) dismissLater();
    });
    document.addEventListener('focusin', function (event) {
      var anchor = trigger(event.target);
      if (anchor) showTooltip(anchor); else hideTooltip();
    });
    document.addEventListener('focusout', function (event) {
      if (tooltipAnchor && tooltipAnchor.contains(event.target) && !containsTooltip(event.relatedTarget)) dismissLater();
    });
    document.addEventListener('click', function (event) {
      var anchor = explicitHelp(event.target);
      if (anchor) {
        // Cancel label activation before it focuses/clicks the associated input.
        event.preventDefault();
        event.stopPropagation();
        showTooltip(anchor, true);
        return;
      }
      if (!containsTooltip(event.target)) hideTooltip();
    }, true);
    document.addEventListener('dblclick', function (event) {
      var anchor = explicitHelp(event.target);
      if (!anchor) return;
      // A help gesture must not bubble into row reset or card actions.
      event.preventDefault();
      event.stopPropagation();
      showTooltip(anchor, true);
    }, true);
    document.addEventListener('keydown', function (event) {
      var anchor = explicitHelp(event.target);
      if ((event.key === 'Enter' || event.key === ' ') && anchor) {
        event.preventDefault();
        event.stopPropagation();
        showTooltip(anchor, true);
        return;
      }
      if (event.key === 'Escape' && !tooltip.hidden) {
        hideTooltip();
        event.preventDefault();
        event.stopImmediatePropagation();
      }
    }, true);
    document.addEventListener('scroll', function (event) {
      if (!tooltip.contains(event.target)) hideTooltip();
    }, true);
    window.addEventListener('resize', hideTooltip);
    window.addEventListener('blur', hideTooltip);
  }

  function option(value, label, selected) {
    return '<option value="' + value + '" ' + (value === selected ? "selected" : "") + ">" + label + "</option>";
  }

  function menuPosition(event) {
    var rect = event.currentTarget.getBoundingClientRect();
    return {x: event.clientX || rect.left + 12, y: event.clientY || rect.top + 12};
  }

  function bindPhotoDirectoryEvents() {
    app.querySelectorAll('[data-action="browsePhotoDirectory"]').forEach(function (button) {
      if (button._recentDirectoryMenuBound) return;
      button._recentDirectoryMenuBound = true;
      button.addEventListener('contextmenu', function (event) {
        event.preventDefault();
        event.stopPropagation();
        if (!photoIsBusy(state)) flushPhotoEdits('showRecentPhotoDirectories', {menuAnchor: menuPosition(event)});
      });
    });
    if (heldPhotoDirectory) {
      // 節點離開文件時捲動位置會歸零；其餘事件仍在原節點上。
      var heldList = heldPhotoDirectory.querySelector('.photo-thumbnail-list');
      if (heldList) heldList.scrollLeft = Math.max(0, Number(thumbnailViewport.left) || 0);
      heldPhotoDirectory = null;
      focusPendingDirectoryPhoto();
      updateThumbnailArrows();
      return;
    }
    markPhotoDirectory();
    var displaySelect = app.querySelector('#photoDisplayMode');
    if (displaySelect) displaySelect.addEventListener('change', function () {
      photoDisplayMode = displaySelect.value;
      localStorage.setItem('photoStyle.photoDisplayMode', photoDisplayMode);
      window.handlePhotoDirectoryState(state.photoDirectory);
      var list = app.querySelector('.photo-thumbnail-list');
      if (list) list.scrollLeft = 0;
      rememberThumbnailViewport();
      scheduleThumbnailRequest();
      var refreshedSelect = app.querySelector('#photoDisplayMode');
      if (refreshedSelect) refreshedSelect.focus({ preventScroll: true });
    });
    var thumbnailSizeSelect = app.querySelector("#photoThumbnailSize");
    if (thumbnailSizeSelect) thumbnailSizeSelect.addEventListener("change", function () {
      state.thumbnailSize = normalizedThumbnailSize(thumbnailSizeSelect.value);
      localStorage.setItem("photoStyle.thumbnailSize", state.thumbnailSize);
      // Resize the existing strip without reloading thumbnails or the source photo.
      var directory = app.querySelector(".photo-directory");
      if (directory) directory.dataset.thumbnailSize = state.thumbnailSize;
      fitPreviewImage();
      rememberThumbnailViewport();
      scheduleThumbnailRequest();
    });
    app.querySelectorAll("[data-directory-photo]").forEach(function (button) {
      button.addEventListener("contextmenu", function (event) {
        event.preventDefault();
        event.stopPropagation();
        if (photoIsBusy(state) || (state.photoDirectory && state.photoDirectory.isScanning)) return;
        var id = button.dataset.directoryPhoto;
        syncDirectorySelection();
        if (!directorySelection.ids.has(id)) selectThumbnail(id, {});
        var ids = visibleDirectoryPhotos().filter(function (item) { return directorySelection.ids.has(item.id); }).map(function (item) { return item.id; });
        flushPhotoEdits("showPreviewMenu", { id: id, ids: ids, menuAnchor: menuPosition(event) });
      });
      button.addEventListener("click", function (event) {
        if (photoIsBusy(state) || (state.photoDirectory && state.photoDirectory.isScanning)) return;
        selectThumbnail(button.dataset.directoryPhoto, event);
        if (selectionModifier(event) || event.shiftKey) return;
        flushPhotoEdits("selectDirectoryPhoto", { id: button.dataset.directoryPhoto });
        discardPendingPhotoEdits();
      });
    });
    function scrollThumbnails(steps) {
        var list = app.querySelector(".photo-thumbnail-list");
        var card = list && list.querySelector(".photo-thumbnail");
        if (!card) return;
        var pitch = card.getBoundingClientRect().width + (parseFloat(getComputedStyle(list).columnGap) || 0);
        list.scrollBy({ left: steps * pitch,
          behavior: document.hidden || window.matchMedia("(prefers-reduced-motion: reduce)").matches ? "auto" : "smooth" });
        rememberThumbnailViewport();
        scheduleThumbnailRequest();
    }
    app.querySelectorAll("[data-thumbnail-scroll]").forEach(function (button) {
      button.addEventListener("click", function () { scrollThumbnails(Number(button.dataset.thumbnailScroll)); });
    });
    var browser = app.querySelector(".photo-thumbnail-browser");
    if (browser) {
      var lastWheelStep = -Infinity;
      var lastWheelDirection = 0;
      browser.addEventListener("wheel", function (event) {
        if (event.ctrlKey) return;
        var delta = Math.abs(event.deltaX) > Math.abs(event.deltaY) ? event.deltaX : event.deltaY;
        if (!delta) return;
        event.preventDefault();
        event.stopPropagation();
        var direction = delta > 0 ? 1 : -1;
        var now = performance.now();
        // Trackpads send many events per gesture; step at a readable pace.
        if (direction === lastWheelDirection && now - lastWheelStep < 160) return;
        lastWheelStep = now;
        lastWheelDirection = direction;
        scrollThumbnails(direction * 3);
      }, { passive: false });
    }
    var list = app.querySelector(".photo-thumbnail-list");
    if (list) list.addEventListener("scroll", function () {
      rememberThumbnailViewport();
      scheduleThumbnailRequest();
    }, { passive: true });
    observePhotoThumbnails();
  }

  function bindEvents() {
    var sidebarToggle = app.querySelector('.sidebar-collapse-toggle');
    if (sidebarToggle) sidebarToggle.addEventListener('click', function () {
      state.sidebarCollapsed = !state.sidebarCollapsed;
      localStorage.setItem('photoStyle.sidebarCollapsed', String(state.sidebarCollapsed));
      app.querySelector('.home-workspace').classList.toggle('sidebar-collapsed', state.sidebarCollapsed);
      sidebarToggle.setAttribute('aria-expanded', String(!state.sidebarCollapsed));
      sidebarToggle.setAttribute('aria-label', state.sidebarCollapsed ? L.text('展開底片收藏') : L.text('收合底片收藏'));
      fitPreviewImage();
      scheduleThumbnailRequest();
    });
    app.querySelectorAll('[data-toggle-sidebar-group]').forEach(function (button) {
      button.addEventListener('click', function () {
        var group = button.dataset.toggleSidebarGroup;
        var key = group === 'custom' ? 'sidebarCustomCollapsed' : 'sidebarBuiltinCollapsed';
        state[key] = !state[key];
        localStorage.setItem('photoStyle.sidebarGroup.' + group, String(state[key]));
        render();
        var heading = app.querySelector('[data-toggle-sidebar-group="' + group + '"]');
        if (heading) heading.focus({ preventScroll: true });
      });
    });
    bindRepositoryEvents();
    bindPhotoDirectoryEvents();
    app.querySelectorAll("[data-toggle-film]").forEach(function (input) {
      input.addEventListener("change", function () {
        if (!photoIsBusy(state)) toggleStyleEnabled(input.dataset.toggleFilm);
        render();
      });
    });
    app.querySelectorAll("[data-film-family]").forEach(function (button) {
      button.addEventListener("click", function () { state.filmFamily = button.dataset.filmFamily; render(); });
    });
    var filmSearch = app.querySelector("#filmSearch");
    if (filmSearch) {
      filmSearch.addEventListener("compositionstart", function () { isComposingFilmQuery = true; });
      filmSearch.addEventListener("input", function (event) {
        state.filmQuery = filmSearch.value;
        if (!event.isComposing) render();
      });
      filmSearch.addEventListener("compositionend", function () {
        isComposingFilmQuery = false; state.filmQuery = filmSearch.value; render();
      });
    }
    var generation = photoEditGeneration;
    app.querySelectorAll("[data-page]").forEach(function (button) {
      button.addEventListener("click", function () {
        flushPhotoEdits();
        discardPendingPhotoEdits();
        liquifyBrush.close();
        state.page = button.dataset.page;
        render();
      });
    });

    app.querySelectorAll("[data-action]").forEach(function (button) {
      button.addEventListener("click", function () {
        if (button.dataset.action === "retryPreview") {
          // 使用者要求重試時，相同的資料 URL 也要重新解碼。
          var failedPreview = app.querySelector(".preview-image");
          if (failedPreview) failedPreview._requestedPreviewSource = null;
        }
        if (button.dataset.action === "exportCustomFilm") {
          if (!photoIsBusy(state)) post("exportCustomFilm", { id: button.dataset.filmId });
          return;
        }
        if (button.dataset.action === "deleteCustomFilm") {
          if (photoIsBusy(state)) return;
          flushPhotoEdits("deleteCustomFilm", { id: button.dataset.filmId });
          discardPendingPhotoEdits();
          return;
        }
        if (button.dataset.action === "resetAdjustments") {
          if (!state.hasImage || photoIsBusy(state)) return;
          discardPendingPhotoEdits();
          state.cropEditing = false;
          liquifyBrush.close();
          syncDirectorySelection();
          var resetIDs = visibleDirectoryPhotos().filter(function (item) {
            return directorySelection.ids.has(item.id);
          }).map(function (item) { return item.id; });
          post("resetAdjustments", { style: state.selectedStyle, ids: resetIDs });
          render();
          return;
        }
        if (button.dataset.action === "updateCalculation") {
          if (!state.hasImage || photoIsBusy(state)) return;
          syncDirectorySelection();
          flushPhotoEdits("updateCalculation", { ids: visibleDirectoryPhotos().filter(function (item) {
            return directorySelection.ids.has(item.id);
          }).map(function (item) { return item.id; }) });
          discardPendingPhotoEdits();
          render();
          return;
        }
        if (["saveCustomFilm", "undoEdit", "redoEdit", "applyStyle", "saveImage", "browseFiles", "browsePhotoDirectory", "importColorCalibration", "clearColorCalibration", "chooseSecondExposure", "removeSecondExposure"].indexOf(button.dataset.action) >= 0) {
          flushPhotoEdits(button.dataset.action);
          discardPendingPhotoEdits();
          render();
          return;
        }
        post(button.dataset.action);
      });
    });

    app.querySelectorAll("[data-zoom]").forEach(function (button) {
      button.addEventListener("click", function () { window.handleDesktopCommand(button.dataset.zoom); });
    });
    bindCropEditor();
    bindPreviewGestures();
    bindWhiteBalancePicker();
    repairBrush.bind();
    liquifyBrush.bind();
    var previewMenuFrame = app.querySelector(".preview-frame");
    if (previewMenuFrame) previewMenuFrame.addEventListener("contextmenu", function (event) {
      event.preventDefault();
      cancelPreviewGesture();
      if (!photoIsBusy(state)) flushPhotoEdits("showPreviewMenu", {menuAnchor: menuPosition(event)});
    });
    var closeHistogram = app.querySelector('[data-close-histogram]');
    if (closeHistogram) closeHistogram.addEventListener('click', function () {
      state.histogramVisible = false;
      app.querySelector('.preview-histogram').hidden = true;
    });
    bindPreviewFeedback();

    app.querySelectorAll("[data-style]").forEach(function (button) {
      button.addEventListener("pointerdown", function (event) {
        if (photoIsBusy(state) || event.button !== 0 || event.target.closest("button,input,label,a,select,textarea")) return;
        hideTooltip();
        var grid = button.closest(".style-grid");
        styleDrag = {
          button: button,
          grid: grid,
          pointerId: event.pointerId,
          startX: event.clientX,
          startY: event.clientY,
          moved: false
        };
        if (button.setPointerCapture && event.pointerId != null) {
          button.setPointerCapture(event.pointerId);
        }
      });
      button.addEventListener("pointermove", function (event) {
        if (!styleDrag || styleDrag.button !== button) return;
        var dx = event.clientX - styleDrag.startX;
        var dy = event.clientY - styleDrag.startY;
        if (!styleDrag.moved && Math.hypot(dx, dy) < 10) return;

        var grid = styleDrag.grid || button.closest(".style-grid");
        if (!grid) return;
        styleDrag.moved = true;
        event.preventDefault();
        button.classList.add("dragging");
        grid.classList.add("drag-active");

        var nextSibling = null;
        Array.prototype.some.call(grid.querySelectorAll("[data-style-card]"), function (card) {
          if (card === button) return false;
          var rect = card.getBoundingClientRect();
          if (event.clientY < rect.top || (event.clientY <= rect.bottom && event.clientX < rect.left + rect.width / 2)) {
            nextSibling = card;
            return true;
          }
          return false;
        });

        if (nextSibling) {
          grid.insertBefore(button, nextSibling);
        } else {
          grid.appendChild(button);
        }
      });
      button.addEventListener("pointerup", function () {
        if (!styleDrag || styleDrag.button !== button) return;
        var didMove = styleDrag.moved;
        var grid = styleDrag.grid || button.closest(".style-grid");
        button.classList.remove("dragging");
        if (grid) grid.classList.remove("drag-active");
        styleDrag = null;
        if (didMove) {
          button.dataset.dragCompleted = "true";
          if (grid) {
            persistStyleOrder(Array.prototype.map.call(grid.querySelectorAll("[data-style-card]"), function (card) {
              return card.dataset.styleCard;
            }));
          }
        }
      });
      button.addEventListener("pointercancel", function () {
        if (styleDrag && styleDrag.button === button) {
          var grid = styleDrag.grid || button.closest(".style-grid");
          button.classList.remove("dragging");
          if (grid) grid.classList.remove("drag-active");
          styleDrag = null;
        }
      });
    });

    app.querySelectorAll("[data-toggle-style]").forEach(function (input) {
      input.addEventListener("change", function () {
        if (photoIsBusy(state)) return;
        toggleStyleEnabled(input.dataset.toggleStyle);
        render();
      });
    });

    app.querySelectorAll("[data-edit-style-prompt]").forEach(function (button) {
      button.addEventListener("pointerdown", function (event) {
        event.stopPropagation();
      });
      button.addEventListener("click", function (event) {
        event.preventDefault();
        event.stopPropagation();
        state.promptDialog = { open: true, styleID: button.dataset.editStylePrompt };
        render();
      });
    });

    var promptDialog = app.querySelector("#promptEditorDialog");
    if (promptDialog) {
      promptDialog.addEventListener("cancel", function (event) { event.preventDefault(); closePromptDialog(); });
      promptDialog.addEventListener("keydown", function (event) { event.stopPropagation(); });
      promptDialog.addEventListener("keyup", function (event) { event.stopPropagation(); });
      promptDialog.showModal();
      promptDialog.querySelector("textarea").focus({ preventScroll: true });
    }
    app.querySelectorAll("[data-prompt-dialog-close]").forEach(function (element) {
      element.addEventListener("click", function (event) {
        closePromptDialog();
      });
    });

    app.querySelectorAll("[data-prompt-save]").forEach(function (button) {
      button.addEventListener("click", function () {
        var editor = app.querySelector("#promptEditorText");
        post("updateStylePrompt", { style: button.dataset.promptSave, language: languageKey(), prompt: editor ? editor.value : "" });
        closePromptDialog();
      });
    });

    app.querySelectorAll("[data-prompt-reset]").forEach(function (button) {
      button.addEventListener("click", function () {
        var editor = app.querySelector("#promptEditorText");
        if (editor) editor.value = editor.dataset.defaultPrompt || "";
        post("resetStylePrompt", { style: button.dataset.promptReset, language: languageKey() });
        closePromptDialog();
      });
    });

    app.querySelectorAll("[data-select-style], [data-film-stock]").forEach(function (button) {
      button.addEventListener("contextmenu", function (event) {
        var id = button.dataset.selectStyle || button.dataset.filmStock;
        var film = (state.styles || []).find(function (style) { return style.id === id; });
        if (!film || !film.isCustom) return;
        event.preventDefault();
        event.stopPropagation();
        if (!photoIsBusy(state)) flushPhotoEdits("showCustomFilmMenu", { id: id, menuAnchor: menuPosition(event) });
      });
    });
    app.querySelectorAll("[data-select-style]").forEach(function (button) {
      button.addEventListener("click", function () {
        if (photoIsBusy(state)) return;
        setCurrentStyle(button.dataset.selectStyle, true);
        render();
      });
    });

    app.querySelectorAll("[data-adjustment-mode]").forEach(function (button) {
      button.addEventListener("click", function () {
        if (state.adjustmentMode === button.dataset.adjustmentMode) return;
        flushPhotoEdits();
        state.adjustmentMode = button.dataset.adjustmentMode;
        var panels = adjustmentPanelsByMode[state.adjustmentMode];
        var activePanel = panels.some(function (panel) { return panel[0] === state.activeAdjustmentPanel; })
          ? state.activeAdjustmentPanel : panels[0][0];
        selectAdjustmentPanel(activePanel);
        render();
      });
    });

    app.querySelectorAll("[data-adjustment-panel]").forEach(function (button) {
      button.addEventListener("click", function () {
        flushPhotoEdits();
        selectAdjustmentPanel(button.dataset.adjustmentPanel);
        render();
      });
    });

    app.querySelectorAll("[data-film-disclosure]").forEach(function (details) {
      details.addEventListener("toggle", function () {
        if (details.isConnected) filmDisclosureState[details.dataset.filmDisclosure] = details.open;
      });
    });

    app.querySelectorAll('[data-reset-adjustment]').forEach(function (row) {
      row.addEventListener('dblclick', function (event) {
        var input = row.querySelector('[data-adjustment]');
        var defaults = state.adjustmentDefaults || {};
        var key = row.dataset.resetAdjustment;
        // 選用欄位不寫入配方，宿主的預設值因此沒有它們。
        var value = defaults[key] == null ? { grainLayering: 0, interimageAmount: 0, layerCalibration: 0, colorRevision: 0, effectsRevision: 0, filmSharpness: 0, filmGrain: 0, pushProcessing: 0, shootingExposure: 0, reciprocityData: 0, dyeFading: 0, fadingHumidity: 100, displayLight: 0, scanDodging: 0, scanBalance: 0, scanSharpness: 0, filmDust: 0, filmScratches: 0, dustPattern: 1, expiredYears: 0, flashExposure: 0, flashColor: 0, takingLight: 0, lightLeak: 0, lightLeakPosition: 90, lightLeakSpread: 50, halationRing: 0, tonerAmount: 100, baseTintAmount: 100 }[key] : defaults[key];
        if (key === 'vignetteBalance') value = vignetteBalance(defaults);
        var plan = /^(highlight|midtone|shadow)Plan(.+)$/.exec(key);
        if (plan) {
          var zone = { highlight: 'highlights', midtone: 'midtones', shadow: 'shadows' }[plan[1]];
          var field = plan[2].charAt(0).toLowerCase() + plan[2].slice(1);
          value = ((defaults.sourceToneZones || {})[zone] || {})[field] || 0;
        }
        if (!input || input.disabled || !row.isConnected || generation !== photoEditGeneration || photoIsBusy(state) || !state.hasImage || typeof value !== 'number') return;
        event.preventDefault();
        event.stopPropagation();
        hideTooltip();
        flushLiveAdjustment();
        endLiveAdjustment();
        input.value = key === 'exposureSeconds' ? exposureTimePosition(value) : value;
        input.dispatchEvent(new Event('input', { bubbles: true }));
        input.dispatchEvent(new Event('change', { bubbles: true }));
      });
    });

    app.querySelectorAll("[data-adjustment]").forEach(function (input) {
      updateRangeVisual(input);
      input.addEventListener("keydown", function (event) {
        if (input.disabled || !input.isConnected || generation !== photoEditGeneration || photoIsBusy(state)) return;
        var direction = { ArrowRight: 1, ArrowUp: 1, ArrowLeft: -1, ArrowDown: -1 }[event.key];
        if (!direction) return;
        event.preventDefault();
        input.value = Number(input.value) + direction * Number(input.dataset.rangeStep || 1);
        input.dispatchEvent(new Event("input", { bubbles: true }));
        input.dispatchEvent(new Event("change", { bubbles: true }));
      });
      input.addEventListener("pointerdown", function () {
        if (input.disabled || !input.isConnected || generation !== photoEditGeneration || photoIsBusy(state)) return;
        beginLiveAdjustment();
      });
      input.addEventListener("input", function () {
        if (input.disabled || !input.isConnected || generation !== photoEditGeneration || photoIsBusy(state)) return;
        var key = input.dataset.adjustment;
        var label = app.querySelector('[data-value-label="' + key + '"]');
        var value = normalizeRangeInput(input);
        beginLiveAdjustment();
        updateRangeVisual(input);
        if (label) label.textContent = formatRangeValue(input, value);
        updateLocalAdjustment(key, value);
        scheduleLiveAdjustment(key, key === "printExposure" ? currentAdjustment().printExposure : value);
      });
      input.addEventListener("change", function () {
        if (input.disabled || !input.isConnected || generation !== photoEditGeneration || photoIsBusy(state)) return;
        var key = input.dataset.adjustment;
        var value = normalizeRangeInput(input);
        beginLiveAdjustment();
        var label = app.querySelector('[data-value-label="' + key + '"]');
        if (label) label.textContent = formatRangeValue(input, value);
        updateRangeVisual(input);
        updateLocalAdjustment(key, value);
        pendingLiveAdjustment = { style: state.selectedStyle, key: key, value: key === "printExposure" ? currentAdjustment().printExposure : value, generation: photoEditGeneration };
        flushLiveAdjustment();
        endLiveAdjustment();
      });
    });

    app.querySelectorAll("[data-toggle]").forEach(function (button) {
      button.addEventListener("click", function () {
        var adjustment = currentAdjustment();
        var key = button.dataset.toggle;
        var next = !adjustment[key];
        adjustment[key] = next;
        updateLocalAdjustment(key, next);
        // 與宿主相同：新開啟的日期印字採用拍攝日期。
        if (key === "dateEnabled" && next && !adjustment.dateSource) updateLocalAdjustment("dateSource", "captured");
        post("updateAdjustment", { style: state.selectedStyle, key: key, value: next });
        render();
      });
    });

    app.querySelectorAll("[data-select]").forEach(function (select) {
      select.addEventListener("change", function () {
        if (select.disabled || !select.isConnected || generation !== photoEditGeneration || photoIsBusy(state)) return;
        var key = select.dataset.select;
        if (key === "printRecipe") {
          var recipe = (state.printRecipes || []).find(function (item) { return item.id === select.value; });
          if (!recipe) { render(); return; }
          ["paperScatter", "paperWhite", "paperDensityOffset"].forEach(function (field) {
            updateLocalAdjustment(field, recipe[field]);
          });
          updateLocalAdjustment("scannerSource", "paper");
          post("updateAdjustment", { style: state.selectedStyle, key: key, value: recipe.id });
          render();
          return;
        }
        if (key === "scannerSource" && select.value === "paper") {
          var transparency = state.styles.find(function (style) { return style.id === currentLookID(); });
          if (transparency && transparency.supportsTransparencyPrint) updateLocalAdjustment("paperProfile", "ilfochrome");
        }
        if (key === "cropAspectRatio" && select.value === "original") {
          cancelCropEditing();
          return;
        }
        if (key === "cropAspectRatio" && select.value === "reset") {
          holdCropPreview();
          var originalCrop = { cropAspectRatio: "original", cropRotation: 0, cropScale: 100,
            cropWidth: 100, cropHeight: 100, cropHorizontalPosition: 0, cropVerticalPosition: 0 };
          updateLocalCropValues(originalCrop);
          scheduleCropAdjustment(originalCrop);
          state.cropEditing = false;
          flushCropAdjustment();
          resetPreviewZoom();
          render();
          return;
        }
        if (key === "cropAspectRatio") beginCropEditing();
        // 選單值是文字，配方欄位是數值。
        var selectValue = key === "effectsRevision" ? Number(select.value) : select.value;
        updateLocalAdjustment(key, selectValue);
        if (key === "cropAspectRatio") {
          state.cropEditing = select.value !== "original";
          var cropValues = { cropAspectRatio: select.value, cropScale: 100,
            cropWidth: 100, cropHeight: 100, cropHorizontalPosition: 0, cropVerticalPosition: 0 };
          updateLocalCropValues(cropValues);
          scheduleCropAdjustment(cropValues);
          if (!state.cropEditing) flushCropAdjustment();
          resetPreviewZoom();
        } else {
          post("updateAdjustment", { style: state.selectedStyle, key: key, value: selectValue });
        }
        render();
        if (key === "cropAspectRatio") focusCropEditor();
      });
    });

    app.querySelectorAll("[data-crop-edit]").forEach(function (button) {
      button.addEventListener("click", function () {
        beginCropEditing();
        state.cropEditing = true;
        resetPreviewZoom();
        render();
        focusCropEditor();
      });
    });

    app.querySelectorAll("[data-crop-cancel]").forEach(function (button) {
      button.addEventListener("click", cancelCropEditing);
    });
    app.querySelectorAll("[data-crop-done]").forEach(function (button) {
      button.addEventListener("click", function () {
        if (pendingCropValues) holdCropPreview();
        state.cropEditing = false;
        flushCropAdjustment();
        resetPreviewZoom();
        render();
      });
    });

    app.querySelectorAll("[data-preview-original]").forEach(function (button) {
      var showOriginal = function (event) {
        event.preventDefault();
        setPreviewImageSource(true);
        if (button.setPointerCapture && event.pointerId != null) {
          button.setPointerCapture(event.pointerId);
        }
      };
      var showStyled = function (event) {
        if (event) event.preventDefault();
        setPreviewImageSource(false);
      };

      button.addEventListener("pointerdown", showOriginal);
      button.addEventListener("pointerup", showStyled);
      button.addEventListener("pointercancel", showStyled);
      button.addEventListener("pointerleave", showStyled);
      button.addEventListener("lostpointercapture", showStyled);
      button.addEventListener("contextmenu", function (event) { event.preventDefault(); });
      button.addEventListener("keydown", function (event) {
        if (event.key === " " || event.key === "Enter") {
          showOriginal(event);
        }
      });
      button.addEventListener("keyup", function (event) {
        if (event.key === " " || event.key === "Enter") {
          showStyled(event);
        }
      });
    });

    var modelPicker = app.querySelector("[data-model-picker]");
    if (modelPicker) {
      // With no placeholder option, leave an unset native selection empty instead
      // of allowing the browser to claim the first model is already selected.
      modelPicker.value = state.ai.selectedModelID || "";
      modelPicker.addEventListener("change", function () {
        var choice = (state.ai.modelChoices || []).find(function (model) { return model.id === modelPicker.value; });
        modelPicker.value = state.ai.selectedModelID || "";
        if (!modelPicker.isConnected || modelOperationIsBusy() || !choice || !choice.ready) return;
        post("selectModel", { id: choice.id });
      });
    }

    var mcpToggle = app.querySelector("#mcpEnabledToggle");
    if (mcpToggle) mcpToggle.addEventListener("click", function () {
      post("setMCPEnabled", { enabled: !state.mcp.enabled });
    });

    var appearanceSelect = document.getElementById("appearanceSelect");
    if (appearanceSelect) {
      appearanceSelect.addEventListener("change", function () {
        setAppearance(appearanceSelect.value);
        render();
      });
    }

    var computeBackendSelect = document.getElementById("computeBackendSelect");
    if (computeBackendSelect) computeBackendSelect.addEventListener("change", function () {
      if (photoIsBusy(state) || state.isRenderingPreview || computeBackendSelect.value === state.computeBackend) return;
      computeBackendSelect.disabled = true;
      pendingComputeBackendSwitch = "compute-" + Date.now() + "-" + (++computeBackendSwitchSequence);
      flushPhotoEdits("setComputeBackend", { backend: computeBackendSelect.value, requestID: pendingComputeBackendSwitch });
      // 在宿主接收指令前就提供回饋；後續只由同一筆要求的狀態解除。
      state.isSwitchingComputeBackend = true;
      updateBusyDialog();
    });
    var rawDecoderSelect = document.getElementById("rawDecoderSelect");
    if (rawDecoderSelect) rawDecoderSelect.addEventListener("change", function () {
      rawDecoderSelect.disabled = true;
      post("setRAWDecoderBackend", { backend: rawDecoderSelect.value });
    });

    var languageSelect = document.getElementById("languageSelect");
    if (languageSelect) {
      languageSelect.addEventListener("change", function () {
        state.language = languageSelect.value;
        localStorage.setItem("photoStyle.language", state.language);
        post("setLanguage", { language: languageKey(), preference: state.language });
        render();
      });
    }

    var showHelpToggle = document.getElementById("showHelpToggle");
    if (showHelpToggle) showHelpToggle.addEventListener("click", function () {
      state.showHelp = !state.showHelp;
      localStorage.setItem("photoStyle.showHelp", String(state.showHelp));
      hideTooltip();
      render();
    });

    app.querySelectorAll("[data-settings-section]").forEach(function (button) {
      button.addEventListener("click", function () {
        settingsSection = button.dataset.settingsSection;
        render();
      });
    });

    var writeExifToggle = app.querySelector('#export-writeExif');
    if (writeExifToggle) writeExifToggle.addEventListener('click', function () {
      post('setExportSettings', {key:'writeExif', value:writeExifToggle.getAttribute('aria-checked') !== 'true'});
    });
    app.querySelectorAll('[data-export-setting]').forEach(function (input) {
      input.addEventListener('change', function () {
        if (input.type === 'number' && !input.reportValidity()) return;
        var key = input.dataset.exportSetting;
        var value = key === 'webpLossless' ? input.value === 'true' :
          (key === 'format' || key === 'colorSpace' ? input.value : Number(input.value));
        if (key === 'maxPixel') {
          value = value === 0 ? 0 : Math.max(8, Math.round(value / 8) * 8);
          input.value = String(value);
        }
        post('setExportSettings', {key:key, value:value});
      });
    });

    var originalResolutionToggle = document.getElementById("originalResolutionToggle");
    if (originalResolutionToggle) {
      originalResolutionToggle.addEventListener("click", function () {
        if (photoIsBusy(state)) return;
        state.originalResolutionEditing = state.originalResolutionEditing === false;
        post("setOriginalResolutionEditing", { enabled: state.originalResolutionEditing });
        render();
      });
    }

    var exposureExpansionToggle = document.getElementById("exposureExpansionToggle");
    if (exposureExpansionToggle) {
      exposureExpansionToggle.addEventListener("click", function () {
        if (photoIsBusy(state)) return;
        state.exposureExpansionEnabled = !state.exposureExpansionEnabled;
        post("setExposureExpansionEnabled", { enabled: state.exposureExpansionEnabled });
        render();
      });
    }
    var showAllFilmsToggle = document.getElementById("showAllFilmsToggle");
    if (showAllFilmsToggle) {
      showAllFilmsToggle.addEventListener("click", function () {
        state.showAllFilms = !state.showAllFilms;
        post("setShowAllFilms", { enabled: state.showAllFilms });
        render();
      });
    }
    var modernFilmExposureToggle = document.getElementById("modernFilmExposureToggle");
    if (modernFilmExposureToggle) {
      modernFilmExposureToggle.addEventListener("click", function () {
        if (photoIsBusy(state)) return;
        state.modernFilmExposureEnabled = !state.modernFilmExposureEnabled;
        post("setModernFilmExposureEnabled", { enabled: state.modernFilmExposureEnabled });
        render();
      });
    }
    var highlightProtectionToggle = document.getElementById("highlightProtectionToggle");
    if (highlightProtectionToggle) {
      highlightProtectionToggle.addEventListener("click", function () {
        if (photoIsBusy(state)) return;
        state.highlightProtectionEnabled = state.highlightProtectionEnabled === false;
        post("setHighlightProtectionEnabled", { enabled: state.highlightProtectionEnabled });
        render();
      });
    }
    var lensCorrectionToggle = document.getElementById("lensCorrectionToggle");
    if (lensCorrectionToggle) {
      lensCorrectionToggle.addEventListener("click", function () {
        if (photoIsBusy(state)) return;
        state.lensCorrectionEnabled = state.lensCorrectionEnabled === false;
        post("setLensCorrectionEnabled", { enabled: state.lensCorrectionEnabled });
        render();
      });
    }
    var hdrFeatureToggle = document.getElementById("hdrFeatureToggle");
    if (hdrFeatureToggle) {
      hdrFeatureToggle.addEventListener("click", function () {
        state.hdrFeatureEnabled = state.hdrFeatureEnabled === false;
        post("setHDRFeatureEnabled", { enabled: state.hdrFeatureEnabled });
        render();
      });
    }
  }

  function focusCropEditor() {
    var box = app.querySelector("[data-crop-box]");
    if (box && state.cropEditing) box.focus({ preventScroll: true });
  }

  function beginCropEditing() {
    clearCropPreviewHandoff();
    if (cropEditSnapshot) return;
    var adjustment = currentAdjustment();
    cropEditSnapshot = {};
    ["cropAspectRatio", "cropRotation", "cropScale", "cropWidth", "cropHeight", "cropHorizontalPosition", "cropVerticalPosition"].forEach(function (key) {
      cropEditSnapshot[key] = adjustment[key] == null ? (key === "cropRotation" ? 0 : adjustment[key]) : adjustment[key];
    });
  }

  function cancelCropEditing() {
    clearCropPreviewHandoff();
    if (cropEditSnapshot) updateLocalCropValues(cropEditSnapshot);
    cropEditSnapshot = null;
    pendingCropValues = pendingCropStyle = null;
    cropGesture = null;
    isDraggingCrop = false;
    state.cropEditing = false;
    resetPreviewZoom();
    render();
  }

  // 裁切完成後保留目前畫面；原生結果及瀏覽器解碼都完成才交接。
  // 使用顯示中的圖層與座標，避免拿未裁切的舊 outputImage 填補等待空檔。
  function holdCropPreview() {
    if (cropPreviewHandoff) return;
    var frame = app.querySelector(".preview-frame");
    var image = frame && frame.querySelector(".preview-image");
    if (!image || !frame.clientWidth || !frame.clientHeight) return;
    var layer = document.createElement("div");
    layer.className = "crop-preview-hold";
    layer.setAttribute("aria-hidden", "true");
    layer.inert = true;
    var content = document.createElement("div");
    content.className = "crop-preview-hold-content";
    content.style.width = frame.clientWidth + "px";
    content.style.height = frame.clientHeight + "px";
    [image, frame.querySelector("[data-crop-box]")].forEach(function (node) {
      if (!node) return;
      var copy = node.cloneNode(true);
      copy.classList.replace("preview-image", "crop-held-image");
      copy.querySelectorAll("button, .crop-move-surface").forEach(function (control) { control.remove(); });
      [copy].concat(Array.from(copy.querySelectorAll("*"))).forEach(function (child) {
        Array.from(child.attributes).forEach(function (attribute) {
          if (attribute.name === "id" || attribute.name === "tabindex" || attribute.name.indexOf("data-") === 0) child.removeAttribute(attribute.name);
        });
      });
      content.appendChild(copy);
    });
    layer.appendChild(content);
    cropPreviewHandoff = { layer: layer, width: frame.clientWidth, height: frame.clientHeight,
      generation: state.photoGeneration, look: currentLookID(), revision: state.previewRevision, ready: false };
  }

  function clearCropPreviewHandoff() {
    if (cropPreviewHandoff) cropPreviewHandoff.layer.remove();
    cropPreviewHandoff = null;
  }

  function updateCropPreviewHandoff() {
    var held = cropPreviewHandoff;
    if (!held) return;
    if (held.generation !== state.photoGeneration || held.look !== currentLookID() || state.isLoadingImage || sourceBrushEditing()) {
      clearCropPreviewHandoff();
      return;
    }
    var frame = app.querySelector(".preview-frame");
    if (!frame) return;
    var image = frame.querySelector(".preview-image:not(.crop-source-image)");
    if (held.ready && image && image.getAttribute("src") === state.outputImage && image.complete && image.naturalWidth && !image._pendingPreviewDecode) {
      // 不讓一般預覽的淡入底圖再次顯露提交前的原圖。
      cancelPreviewReveal(image);
      clearCropPreviewHandoff();
      return;
    }
    frame.appendChild(held.layer);
    var scale = Math.min(frame.clientWidth / held.width, frame.clientHeight / held.height);
    held.layer.firstElementChild.style.transform = "translate(-50%, -50%) scale(" + scale + ")";
  }

  function bindCropEditor() {
    var box = app.querySelector("[data-crop-box]");
    if (!box || !isCropEditorVisible(currentAdjustment())) return;
    var generation = photoEditGeneration;

    function startCropGesture(event, mouseFallback) {
      if (cropGesture) return;
      if (event.button !== 0 || !box.isConnected || generation !== photoEditGeneration || photoIsBusy(state)) return;
      fitPreviewImage();
      if (!previewFit) return;
      var rotationHandle = event.target.closest("[data-crop-rotate]");
      var handle = event.target && event.target.closest
        ? event.target.closest("[data-crop-handle]")
        : null;
      var moveSurface = event.target && event.target.closest
        ? event.target.closest("[data-crop-move]")
        : null;
      if (!handle && !moveSurface && !rotationHandle) return;

      event.preventDefault();
      event.stopPropagation();
      isDraggingCrop = true;
      document.body.classList.add("preview-gesture-active");
      var geometry = cropGeometry(currentAdjustment());
      cropGesture = {
        mode: rotationHandle ? "rotate" : (handle ? "resize" : "move"),
        startRotation: currentAdjustment().cropRotation || 0,
        centerX: box.getBoundingClientRect().left + box.clientWidth / 2,
        centerY: box.getBoundingClientRect().top + box.clientHeight / 2,
        handle: handle ? handle.dataset.cropHandle : null,
        pointerId: event.pointerId,
        startClientX: event.clientX,
        startClientY: event.clientY,
        geometry: geometry
      };
      box.classList.toggle("is-rotating", !!rotationHandle);
      if (mouseFallback) {
        cropMouseFallbackController = new AbortController();
        var options = { signal: cropMouseFallbackController.signal };
        document.addEventListener("mousemove", moveCropGesture, options);
        document.addEventListener("mouseup", finishCropGesture, options);
      } else if (box.setPointerCapture && event.pointerId != null) {
        box.setPointerCapture(event.pointerId);
      }
    }
    box.addEventListener("pointerdown", function (event) { startCropGesture(event, false); });
    // WebKit's native select may consume the next pointerdown while still
    // delivering mousedown. Start that first drag without synthesizing a click.
    box.addEventListener("mousedown", function (event) { startCropGesture(event, true); });

    function moveCropGesture(event) {
      if (!box.isConnected || generation !== photoEditGeneration || photoIsBusy(state)) return;
      if (!cropGesture || cropGesture.pointerId !== event.pointerId) return;
      event.preventDefault();
      var values = cropGesture.mode === "rotate" ? cropRotateValues(event, cropGesture)
        : cropGesture.mode === "move" ? cropMoveValues(event, cropGesture) : cropResizeValues(event, cropGesture);
      updateLocalCropValues(values);
      updateCropEditorLayout();
      scheduleCropAdjustment(values);
    }
    box.addEventListener("pointermove", moveCropGesture);

    var finishCropGesture = function (event) {
      if (!box.isConnected || generation !== photoEditGeneration) return;
      if (!cropGesture || cropGesture.pointerId !== event.pointerId) return;
      event.preventDefault();
      cropGesture = null;
      if (cropMouseFallbackController) { cropMouseFallbackController.abort(); cropMouseFallbackController = null; }
      box.classList.remove("is-rotating");
      isDraggingCrop = false;
      document.body.classList.remove("preview-gesture-active");
      // Commit once when the crop editor is completed, not after every drag.
    };

    box.querySelectorAll("[data-crop-rotate]").forEach(function (zone) {
      zone.addEventListener("keydown", function (event) {
        var direction = { ArrowLeft: -1, ArrowDown: -1, ArrowRight: 1, ArrowUp: 1 }[event.key];
        if (!direction || photoIsBusy(state)) return;
        event.preventDefault();
        var values = { cropRotation: roundedCropValue(clamp((currentAdjustment().cropRotation || 0) + direction * (event.shiftKey ? 1 : 0.1), -45, 45)) };
        updateLocalCropValues(values);
        scheduleCropAdjustment(values);
        updateCropEditorLayout();
      });
    });
    var rotationReset = app.querySelector("[data-crop-rotation-reset]");
    if (rotationReset) rotationReset.addEventListener("click", function () {
      if (photoIsBusy(state)) return;
      updateLocalCropValues({ cropRotation: 0 });
      scheduleCropAdjustment({ cropRotation: 0 });
      updateCropEditorLayout();
    });
    box.addEventListener("pointerup", finishCropGesture);
    box.addEventListener("pointercancel", finishCropGesture);
    box.addEventListener("lostpointercapture", finishCropGesture);
    box.addEventListener("contextmenu", function (event) { event.preventDefault(); });
  }

  function cropRotateValues(event, gesture) {
    var start = Math.atan2(gesture.startClientY - gesture.centerY, gesture.startClientX - gesture.centerX);
    var now = Math.atan2(event.clientY - gesture.centerY, event.clientX - gesture.centerX);
    var delta = Math.atan2(Math.sin(now - start), Math.cos(now - start)) * 180 / Math.PI;
    var value = clamp(gesture.startRotation + delta, -45, 45);
    return { cropRotation: event.shiftKey ? Math.round(value) : roundedCropValue(value) };
  }

  function cropMoveValues(event, gesture) {
    var geometry = gesture.geometry;
    var dx = (event.clientX - gesture.startClientX) / Math.max(previewFit.baseWidth, 1);
    var dy = (event.clientY - gesture.startClientY) / Math.max(previewFit.baseHeight, 1);
    var x = clamp(geometry.x + dx, 0, 1 - geometry.width);
    var y = clamp(geometry.y + dy, 0, 1 - geometry.height);
    return cropPositionValues(x, y, geometry.width, geometry.height);
  }

  function cropResizeValues(event, gesture) {
    var geometry = gesture.geometry;
    var point = cropPointerUnit(event);
    var handle = gesture.handle || "se";
    var usesWest = handle.indexOf("w") >= 0;
    var usesNorth = handle.indexOf("n") >= 0;
    var adjustment = currentAdjustment();

    if ((adjustment.cropAspectRatio || "original") === "free") {
      var left = geometry.x;
      var top = geometry.y;
      var right = geometry.x + geometry.width;
      var bottom = geometry.y + geometry.height;
      if (usesWest) left = clamp(point.x, 0, right - 0.2);
      else right = clamp(point.x, left + 0.2, 1);
      if (usesNorth) top = clamp(point.y, 0, bottom - 0.2);
      else bottom = clamp(point.y, top + 0.2, 1);
      var width = right - left;
      var height = bottom - top;
      return Object.assign({
        cropWidth: roundedCropValue(width * 100),
        cropHeight: roundedCropValue(height * 100)
      }, cropPositionValues(left, top, width, height));
    }

    var oppositeX = usesWest ? geometry.x + geometry.width : geometry.x;
    var oppositeY = usesNorth ? geometry.y + geometry.height : geometry.y;
    var widthScale = Math.abs(point.x - oppositeX) / Math.max(geometry.baseWidth, 0.0001);
    var heightScale = Math.abs(point.y - oppositeY) / Math.max(geometry.baseHeight, 0.0001);
    var scale = clamp(Math.min(widthScale, heightScale), 0.2, 1);
    var nextWidth = geometry.baseWidth * scale;
    var nextHeight = geometry.baseHeight * scale;
    var nextX = usesWest ? oppositeX - nextWidth : oppositeX;
    var nextY = usesNorth ? oppositeY - nextHeight : oppositeY;
    nextX = clamp(nextX, 0, 1 - nextWidth);
    nextY = clamp(nextY, 0, 1 - nextHeight);
    return Object.assign({ cropScale: roundedCropValue(scale * 100) }, cropPositionValues(
      nextX,
      nextY,
      nextWidth,
      nextHeight
    ));
  }

  function cropPointerUnit(event) {
    var frame = app.querySelector(".preview-frame");
    if (!frame || !previewFit) return { x: 0.5, y: 0.5 };
    var frameRect = frame.getBoundingClientRect();
    var imageLeft = (previewFit.frameWidth - previewFit.baseWidth) / 2;
    var imageTop = (previewFit.frameHeight - previewFit.baseHeight) / 2;
    return {
      x: clamp((event.clientX - frameRect.left - imageLeft) / Math.max(previewFit.baseWidth, 1), 0, 1),
      y: clamp((event.clientY - frameRect.top - imageTop) / Math.max(previewFit.baseHeight, 1), 0, 1)
    };
  }

  function cropPositionValues(x, y, width, height) {
    var availableX = Math.max(0, 1 - width);
    var availableY = Math.max(0, 1 - height);
    return {
      cropHorizontalPosition: roundedCropValue(availableX > 0.0001 ? (x / availableX * 2 - 1) * 100 : 0),
      cropVerticalPosition: roundedCropValue(availableY > 0.0001 ? (y / availableY * 2 - 1) * 100 : 0)
    };
  }

  function roundedCropValue(value) {
    return Math.round(value * 10) / 10;
  }

  function updateLocalCropValues(values) {
    var nextAdjustments = Object.assign({}, state.adjustments || {});
    var current = Object.assign({}, nextAdjustments[state.selectedStyle] || currentAdjustment(), values || {});
    nextAdjustments[state.selectedStyle] = current;
    state.adjustments = nextAdjustments;
  }

  function scheduleCropAdjustment(values) {
    if (pendingCropStyle !== state.selectedStyle) pendingCropValues = null;
    pendingCropStyle = state.selectedStyle;
    pendingCropGeneration = photoEditGeneration;
    pendingCropValues = Object.assign({}, pendingCropValues || {}, values || {});
    // Crop gestures are local until Done or another action commits the photo.
  }

  function flushCropAdjustment() {
    cropEditSnapshot = null;
    if (cropUpdateTimer) {
      clearTimeout(cropUpdateTimer);
      cropUpdateTimer = null;
    }
    if (!pendingCropValues) return;
    var payload = { style: pendingCropStyle, cropValues: pendingCropValues };
    var generation = pendingCropGeneration;
    pendingCropValues = null;
    pendingCropStyle = null;
    if (generation === photoEditGeneration && !photoIsBusy(state)) post("updateAdjustment", payload);
  }

  function bindPreviewFeedback() {
    var image = app.querySelector(".preview-image");
    if (image && !image._feedbackBound) {
      image._feedbackBound = true;
      ["load", "error"].forEach(function (event) {
        image.addEventListener(event, function () {
          if (!image.isConnected) return;
          image._previewError = event === "error";
          updatePreviewFeedback();
        });
      });
    }
    updatePreviewFeedback();
  }

  function updatePreviewFeedback() {
    var frame = app.querySelector(".preview-frame");
    var feedback = app.querySelector("[data-preview-feedback]");
    if (!frame || !feedback) return;
    var image = frame.querySelector(".preview-image");
    var detecting = (state.isRenderingPreview && state.previewPhase === "subject") || !!(state.subjectMask && state.subjectMask.detecting);
    var processing = state.isLoadingImage || state.isRenderingPreview || detecting || !!(cropPreviewHandoff && !cropPreviewHandoff.ready);
    var decoding = !!image && (!image.complete || !!image._pendingPreviewDecode);
    var revealing = !!image && !!image._previewReveal;
    var ready = !!image && image.complete && image.naturalWidth > 0;
    if (ready) image._hasDisplayedPreview = true;
    var retainedPreview = !!image && !!image._hasDisplayedPreview;
    var placeholder = frame.querySelector(".preview-loading-image");
    if (placeholder) placeholder.hidden = ready || retainedPreview;
    var failed = !processing && !decoding && (state.previewFailed || (!!image && (!ready || image._previewError)) || (state.hasImage && !state.outputImage));
    var active = processing || decoding || revealing;
    frame.setAttribute("aria-busy", active ? "true" : "false");
    // 讀圖、顯影與主體偵測共用照片下方狀態列，不覆蓋照片或中斷編輯。
    feedback.hidden = !active && !failed;
    feedback.classList.toggle("is-error", failed);
    feedback.querySelector(".preview-spinner").hidden = !active;
    feedback.querySelector("[data-action=cancelSubjectMaskDetection]").hidden = !detecting;
    feedback.querySelector("[data-action=retryPreview]").hidden = !failed;
    feedback.querySelector("[data-action=setupRAWDecoder]").hidden = !failed || !state.rawDecoderRequired;
    feedback.querySelector("[data-preview-feedback-title]").textContent = L.text(failed && state.rawDecoderRequired ? "此 RAW 需要補充解碼器" : failed ? "無法顯示照片預覽"
      : detecting ? "正在偵測主體遮罩"
      : state.isLoadingImage || (state.isRenderingPreview && state.previewPhase === "thumbnail") ? "正在讀取圖片"
      : state.isRenderingPreview || cropPreviewHandoff ? "正在更新預覽" : "正在顯示照片");
    if (image) image.style.visibility = ready || retainedPreview ? "" : "hidden";
    var status = app.querySelector(".preview-status");
    if (status) {
      status.hidden = !feedback.hidden;
      status.textContent = previewStatusText();
    }
  }

  window.handlePreviewMenu = function (payload) {
    var command = payload.command;
    if (!state.hasImage || photoIsBusy(state)) return;
    if (command === 'histogram') {
      state.histogramVisible = true;
      updatePreviewHistogram();
    } else if (command === 'source' || command === 'free') {
      var select = app.querySelector('#previewCropAspectRatio');
      if (select) { select.value = command; select.dispatchEvent(new Event('change', { bubbles: true })); }
    } else {
      var button = app.querySelector('[data-action="' + command + '"]');
      if (button && !button.disabled) button.click();
    }
  };

  function bindWhiteBalancePicker() {
    var button = app.querySelector('[data-white-balance-picker]');
    var frame = app.querySelector('.preview-frame');
    if (!button || !frame) return;
    if (button.disabled) state.whiteBalancePicking = false;
    function refresh() {
      button.setAttribute('aria-pressed', String(state.whiteBalancePicking));
      frame.classList.toggle('white-balance-picking', state.whiteBalancePicking);
    }
    refresh();
    button.addEventListener('click', function () {
      cancelPreviewGesture();
      state.whiteBalancePicking = !state.whiteBalancePicking;
      refresh();
    });
    frame.addEventListener('pointerdown', function (event) {
      if (!state.whiteBalancePicking || event.button !== 0 || event.target.closest('.preview-histogram,[data-preview-original]')) return;
      event.preventDefault(); event.stopImmediatePropagation();
      var image = frame.querySelector('.preview-image');
      if (!image || !image.complete || !image.naturalWidth || image._pendingPreviewDecode ||
          state.isRenderingPreview || photoIsBusy(state) || pendingLiveAdjustment || adjustmentInteraction ||
          pendingStyleSelection || (image.currentSrc || image.src) !== state.outputImage) return;
      var rect = image.getBoundingClientRect();
      var x = (event.clientX - rect.left) / rect.width;
      var y = (event.clientY - rect.top) / rect.height;
      if (x < 0 || x >= 1 || y < 0 || y >= 1) return;
      var sample = document.createElement('canvas'); sample.width = sample.height = 5;
      var context = sample.getContext('2d', { colorSpace: 'srgb', willReadFrequently: true });
      var sx = Math.max(0, Math.min(image.naturalWidth - 1, Math.floor(x * image.naturalWidth) - 2));
      var sy = Math.max(0, Math.min(image.naturalHeight - 1, Math.floor(y * image.naturalHeight) - 2));
      var width = Math.min(5, image.naturalWidth - sx), height = Math.min(5, image.naturalHeight - sy);
      context.drawImage(image, sx, sy, width, height, 0, 0, width, height);
      var pixels = context.getImageData(0, 0, width, height).data;
      var rgb = [0, 0, 0];
      for (var i = 0; i < pixels.length; i += 4) for (var c = 0; c < 3; c++) rgb[c] += pixels[i + c] / (255 * width * height);
      state.whiteBalancePicking = false; refresh();
      flushPhotoEdits();
      post('sampleWhiteBalance', { rgb: rgb, x: x, y: y, photoGeneration: state.photoGeneration,
        previewRevision: state.previewRevision, style: state.selectedStyle, customFilmID: state.selectedCustomFilmID });
    }, true);
  }

  function rgbHistogramBins(pixels) {
    var channels = [new Uint32Array(256), new Uint32Array(256), new Uint32Array(256)];
    for (var i = 0; i < pixels.length; i += 4) {
      if (!pixels[i + 3]) continue;
      for (var c = 0; c < 3; c++) channels[c][pixels[i + c]]++;
    }
    return channels;
  }

  // 純黑、純白或單色背景會在少數幾格形成尖峰；以最高的一格縮放會把其餘亮度壓成一條線。
  // 忽略最高的七格來決定高度，尖峰畫到上緣為止。只有少數幾種顏色的圖沒有分布可言，仍以最高的一格縮放。
  function histogramScale(channels) {
    var peak = 1, typical = 0;
    channels.forEach(function (bins) {
      var sorted = Array.from(bins).sort(function (a, b) { return b - a; });
      peak = Math.max(peak, sorted[0]); typical = Math.max(typical, sorted[7]);
    });
    return typical ? Math.min(peak, Math.max(typical * 1.15, peak / 25)) : peak;
  }

  function updatePreviewHistogram() {
    var panel = app.querySelector('.preview-histogram');
    if (!panel) return;
    panel.hidden = !state.histogramVisible || isCropEditorVisible(currentAdjustment());
    if (panel.hidden) return;
    var image = app.querySelector('.preview-image');
    var canvas = panel.querySelector('canvas');
    if (!image || !image.complete || !image.naturalWidth) return;
    var source = image.currentSrc || image.src;
    if (canvas._histogramSource === source) return;
    var sample = document.createElement('canvas');
    // Count actual preview pixels; resizing first blends distinct 8-bit levels.
    sample.width = image.naturalWidth;
    sample.height = image.naturalHeight;
    try {
      var context = sample.getContext('2d', { willReadFrequently: true, colorSpace: 'srgb', colorType: 'unorm8' });
      context.drawImage(image, 0, 0, sample.width, sample.height);
      // The preview is already display-mapped sRGB. Read unsigned 8-bit values
      // explicitly, without a second gamma conversion or per-photo stretching.
      var pixels = context.getImageData(0, 0, sample.width, sample.height, {
        colorSpace: 'srgb', pixelFormat: 'rgba-unorm8'
      }).data;
      var channels = rgbHistogramBins(pixels);
      var scale = histogramScale(channels);
      var graph = canvas.getContext('2d');
      graph.clearRect(0, 0, 256, 100);
      graph.globalCompositeOperation = 'source-over';
      graph.strokeStyle = 'rgba(255,255,255,.12)';
      [64, 128, 192].forEach(function (x) { graph.beginPath(); graph.moveTo(x, 0); graph.lineTo(x, 100); graph.stroke(); });
      graph.globalCompositeOperation = 'screen';
      ['#ff5252', '#53dc77', '#559cff'].forEach(function (color, c) {
        graph.beginPath(); graph.moveTo(0, 100);
        for (var x = 0; x < 256; x++) graph.lineTo(x, 99 - Math.min(1, channels[c][x] / scale) * 94);
        graph.lineTo(255, 100); graph.closePath();
        graph.fillStyle = color; graph.globalAlpha = 0.25; graph.fill();
        graph.globalAlpha = 1; graph.strokeStyle = color; graph.lineWidth = 1; graph.stroke();
      });
      graph.globalCompositeOperation = 'source-over';
      canvas._histogramSource = source;
    } catch (_) {
      canvas._histogramSource = null;
      panel.hidden = true;
    }
  }

  function bindPreviewGestures() {
    if (isCropEditorVisible(currentAdjustment())) return;
    var frame = app.querySelector(".preview-frame");
    var image = app.querySelector(".preview-image");
    if (!frame || !image) return;

    var isPreviewControl = function (event) {
      return event.target && event.target.closest && event.target.closest("[data-preview-original], .preview-histogram");
    };
    var lockPreviewScroll = function () {
      document.body.classList.add("preview-gesture-active");
    };
    var unlockPreviewScroll = function () {
      if (previewPointers.size === 0) {
        document.body.classList.remove("preview-gesture-active");
      }
    };
    var rememberPointer = function (event) {
      previewPointers.set(event.pointerId, { x: event.clientX, y: event.clientY });
    };

    frame.addEventListener("wheel", function (event) {
      event.preventDefault();
      if (previewPointers.size || !event.deltaY) return;
      // Normalize mouse wheels and trackpads to pixels; zoom around the cursor.
      var unit = event.deltaMode === 1 ? 16 : (event.deltaMode === 2 ? frame.clientHeight : 1);
      var delta = clamp(event.deltaY * unit, -240, 240);
      setPreviewScaleAt(previewTransform.scale * Math.exp(-delta * 0.003), event.clientX, event.clientY);
    }, { passive: false });
    var gestureScale = 1;
    frame.addEventListener("gesturestart", function (event) {
      event.preventDefault();
      gestureScale = previewTransform.scale;
    }, { passive: false });
    frame.addEventListener("gesturechange", function (event) {
      event.preventDefault();
      var rect = frame.getBoundingClientRect();
      setPreviewScaleAt(gestureScale * event.scale, event.clientX || rect.left + rect.width / 2, event.clientY || rect.top + rect.height / 2);
    }, { passive: false });

    frame.addEventListener("pointerdown", function (event) {
      if (sourceBrushEditing() || isPreviewControl(event) || event.button !== 0) return;
      event.preventDefault();
      lockPreviewScroll();
      rememberPointer(event);
      clearTimeout(previewHoldTimer);
      if (previewPointers.size === 1 && !state.isLoadingImage) {
        previewHoldTimer = setTimeout(function () {
          previewHoldTimer = null;
          if (!frame.isConnected || !previewGesture || previewGesture.moved || previewPointers.size !== 1) return;
          previewGesture.moved = true; // A long press must not also become a double-click zoom.
          state.histogramVisible = true;
          updatePreviewHistogram();
        }, 800);
      }
      frame.classList.toggle("is-panning", previewTransform.scale > 1);
      if (frame.setPointerCapture && event.pointerId != null) {
        frame.setPointerCapture(event.pointerId);
      }

      if (previewPointers.size === 2) {
        var points = Array.from(previewPointers.values());
        previewGesture = {
          mode: "pinch",
          distance: distanceBetween(points[0], points[1]),
          midpoint: midpointBetween(points[0], points[1]),
          scale: previewTransform.scale,
          x: previewTransform.x,
          y: previewTransform.y,
          moved: false
        };
      } else {
        previewGesture = {
          mode: "pan",
          pointerId: event.pointerId,
          startX: event.clientX,
          startY: event.clientY,
          x: previewTransform.x,
          y: previewTransform.y,
          moved: false
        };
      }
    });

    frame.addEventListener("pointermove", function (event) {
      if (!previewPointers.has(event.pointerId) || !previewGesture) return;
      event.preventDefault();
      rememberPointer(event);

      if (previewPointers.size >= 2 && previewGesture.mode === "pinch") {
        var points = Array.from(previewPointers.values()).slice(0, 2);
        var distance = distanceBetween(points[0], points[1]);
        var midpoint = midpointBetween(points[0], points[1]);
        if (previewGesture.distance <= 0) return;
        var nextScale = previewGesture.scale * (distance / previewGesture.distance);
        previewGesture.moved = true;
        setPreviewScaleAt(nextScale, midpoint.clientX, midpoint.clientY, previewGesture.scale, previewGesture.x, previewGesture.y);
        return;
      }

      if (previewGesture.mode === "pan" && previewGesture.pointerId === event.pointerId) {
        var dx = event.clientX - previewGesture.startX;
        var dy = event.clientY - previewGesture.startY;
        if (Math.hypot(dx, dy) > 4) { previewGesture.moved = true; clearTimeout(previewHoldTimer); }
        previewTransform.x = previewGesture.x + dx;
        previewTransform.y = previewGesture.y + dy;
        applyPreviewTransform();
      }
    });

    var endPointer = function (event) {
      clearTimeout(previewHoldTimer);
      if (!previewPointers.has(event.pointerId)) return;
      previewPointers.delete(event.pointerId);
      if (event.type === "pointerup" && previewGesture && previewGesture.mode === "pan" && !previewGesture.moved) {
        handlePreviewTap(event.clientX, event.clientY);
      }
      if (previewPointers.size === 1) {
        var entry = Array.from(previewPointers.entries())[0];
        var point = entry[1];
        previewGesture = {
          mode: "pan",
          pointerId: entry[0],
          startX: point.x,
          startY: point.y,
          x: previewTransform.x,
          y: previewTransform.y,
          moved: false
        };
      } else if (previewPointers.size === 0) {
        previewGesture = null;
      }
      frame.classList.toggle("is-panning", previewPointers.size > 0 && previewTransform.scale > 1);
      unlockPreviewScroll();
    };

    frame.addEventListener("pointerup", endPointer);
    frame.addEventListener("pointercancel", endPointer);
    frame.addEventListener("lostpointercapture", endPointer);
    frame.addEventListener("contextmenu", function (event) { event.preventDefault(); });
  }

  function distanceBetween(a, b) {
    return Math.hypot(a.x - b.x, a.y - b.y);
  }

  function midpointBetween(a, b) {
    return {
      x: (a.x + b.x) / 2,
      y: (a.y + b.y) / 2,
      clientX: (a.x + b.x) / 2,
      clientY: (a.y + b.y) / 2
    };
  }

  function handlePreviewTap(clientX, clientY) {
    var now = Date.now();
    var close = Math.hypot(clientX - lastPreviewTap.x, clientY - lastPreviewTap.y) < 28;
    if (now - lastPreviewTap.time < 300 && close) {
      togglePreviewOneToOne(clientX, clientY);
      lastPreviewTap = { time: 0, x: 0, y: 0 };
    } else {
      lastPreviewTap = { time: now, x: clientX, y: clientY };
    }
  }

  function cancelPreviewGesture() {
    clearTimeout(previewHoldTimer);
    previewHoldTimer = null;
    var frame = app.querySelector(".preview-frame");
    var pointerIDs = Array.from(previewPointers.keys());
    previewPointers.clear();
    previewGesture = null;
    document.body.classList.remove("preview-gesture-active");
    if (!frame) return;
    frame.classList.remove("is-panning");
    pointerIDs.forEach(function (id) {
      if (frame.hasPointerCapture && frame.hasPointerCapture(id)) frame.releasePointerCapture(id);
    });
  }

  function resetPreviewZoom() {
    cancelPreviewGesture();
    previewTransform = { scale: 1, x: 0, y: 0 };
    applyPreviewTransform();
  }

  function previewScaleLimits() {
    if (!previewFit || !previewFit.baseScale) return { min: 1, max: 4, oneToOne: 1 };
    var oneToOne = Math.max(1, (previewFit.originalWidth || previewFit.naturalWidth) / previewFit.baseWidth / (window.devicePixelRatio || 1));
    return {
      min: 1,
      max: Math.max(4, oneToOne * 3),
      oneToOne: oneToOne
    };
  }

  function applyPreviewTransform() {
    var image = app.querySelector(".preview-image");
    if (!image || !previewFit) return;

    if (isCropEditorVisible(currentAdjustment())) {
      previewTransform = { scale: 1, x: 0, y: 0 };
      image.style.width = Math.round(previewFit.baseWidth) + "px";
      image.style.height = Math.round(previewFit.baseHeight) + "px";
      image.style.left = Math.round((previewFit.frameWidth - previewFit.baseWidth) / 2) + "px";
      image.style.top = Math.round((previewFit.frameHeight - previewFit.baseHeight) / 2) + "px";
      updateCropEditorLayout();
      return;
    }

    var limits = previewScaleLimits();
    previewTransform.scale = clamp(previewTransform.scale, limits.min, limits.max);
    var frame = app.querySelector(".preview-frame");
    if (frame) {
      frame.classList.toggle("is-zoomed", previewTransform.scale > limits.min);
      frame.classList.toggle("is-panning", previewPointers.size > 0 && previewTransform.scale > limits.min);
    }

    var displayWidth = previewFit.baseWidth * previewTransform.scale;
    var displayHeight = previewFit.baseHeight * previewTransform.scale;
    var maxX = Math.max(0, (displayWidth - previewFit.frameWidth) / 2);
    var maxY = Math.max(0, (displayHeight - previewFit.frameHeight) / 2);
    previewTransform.x = clamp(previewTransform.x, -maxX, maxX);
    previewTransform.y = clamp(previewTransform.y, -maxY, maxY);

    positionPreviewLayer(image, displayWidth, displayHeight);
    // 淡入底圖也須適應目前視窗；複製的像素尺寸會在外框重排後造成縮放跳動。
    var base = image._previewReveal && image._previewReveal.base;
    if (base) {
      var size = base._previewGeometry;
      var scale = Math.min(previewFit.frameWidth / size.width, previewFit.frameHeight / size.height) * previewTransform.scale;
      positionPreviewLayer(base, size.width * scale, size.height * scale);
    }
  }

  function positionPreviewLayer(image, width, height) {
    var maxX = Math.max(0, (width - previewFit.frameWidth) / 2);
    var maxY = Math.max(0, (height - previewFit.frameHeight) / 2);
    image.style.width = width + "px";
    image.style.height = height + "px";
    image.style.left = ((previewFit.frameWidth - width) / 2 + clamp(previewTransform.x, -maxX, maxX)) + "px";
    image.style.top = ((previewFit.frameHeight - height) / 2 + clamp(previewTransform.y, -maxY, maxY)) + "px";
  }

  function setPreviewScaleAt(nextScale, clientX, clientY, fromScale, fromX, fromY) {
    if (!previewFit) return;
    var frame = app.querySelector(".preview-frame");
    if (!frame) return;

    var limits = previewScaleLimits();
    var oldScale = fromScale || previewTransform.scale || 1;
    var oldX = fromX == null ? previewTransform.x : fromX;
    var oldY = fromY == null ? previewTransform.y : fromY;
    nextScale = clamp(nextScale, limits.min, limits.max);

    var rect = frame.getBoundingClientRect();
    var pointX = clientX - rect.left;
    var pointY = clientY - rect.top;
    var oldWidth = previewFit.baseWidth * oldScale;
    var oldHeight = previewFit.baseHeight * oldScale;
    var oldLeft = (previewFit.frameWidth - oldWidth) / 2 + oldX;
    var oldTop = (previewFit.frameHeight - oldHeight) / 2 + oldY;
    var unitX = oldWidth > 0 ? (pointX - oldLeft) / oldWidth : 0.5;
    var unitY = oldHeight > 0 ? (pointY - oldTop) / oldHeight : 0.5;
    var nextWidth = previewFit.baseWidth * nextScale;
    var nextHeight = previewFit.baseHeight * nextScale;

    previewTransform.scale = nextScale;
    previewTransform.x = pointX - unitX * nextWidth - (previewFit.frameWidth - nextWidth) / 2;
    previewTransform.y = pointY - unitY * nextHeight - (previewFit.frameHeight - nextHeight) / 2;
    applyPreviewTransform();
    repairBrush.redraw();
    liquifyBrush.redraw();
  }

  function togglePreviewOneToOne(clientX, clientY) {
    if (!previewFit) return;
    var limits = previewScaleLimits();
    var target = Math.abs(previewTransform.scale - limits.oneToOne) < 0.04 ? 1 : limits.oneToOne;
    setPreviewScaleAt(target, clientX, clientY);
  }

  function fitPreviewImage() {
    var frame = app.querySelector(".preview-frame");
    var image = app.querySelector(".preview-image");
    if (!frame || !image) return;
    // Partial thumbnail updates and pane reflow can resize the canvas without a
    // window resize. Keep its absolute-positioned image aligned immediately.
    if (observedPreviewFrame !== frame && window.ResizeObserver) {
      if (!previewResizeObserver) previewResizeObserver = new ResizeObserver(function () {
        fitPreviewImage();
      });
      previewResizeObserver.disconnect();
      observedPreviewFrame = frame;
      previewResizeObserver.observe(frame);
    }

    function applyFit() {
      // Native progress updates rebuild the frame while retaining this image.
      // A queued load callback must measure its current frame, not the detached
      // frame captured before decoding (whose client size is zero).
      var currentFrame = app.querySelector(".preview-frame");
      if (!image.isConnected || image.parentElement !== currentFrame) return;
      // Crop geometry is known before the newly inserted source image decodes.
      // Do not retain the previous (possibly cropped) preview's coordinate space.
      var cropMode = isCropEditorVisible(currentAdjustment());
      var cropSize = cropMode ? (state.cropSourceImageSize || {}) : {};
      var naturalWidth = image.naturalWidth || Number(cropSize.width) || 0;
      var naturalHeight = image.naturalHeight || Number(cropSize.height) || 0;
      if (!naturalWidth || !naturalHeight) return;

      var frameWidth = currentFrame.clientWidth;
      var frameHeight = currentFrame.clientHeight;
      if (frameWidth <= 0 || frameHeight <= 0) return;
      var padding = 0;
      var comparingOriginal = image._requestedPreviewSource === state.sourceImage && state.sourceImage !== state.outputImage;
      var outputSize = (cropMode || sourceBrushEditing()) ? (state.cropSourceImageSize || {}) : ((comparingOriginal ? state.sourceImageSize : state.previewOutputSize) || {});
      if (!cropMode && !sourceBrushEditing()) outputSize = filmHoverPreview.displaySize(image.currentSrc || image.src) || outputSize;
      if (state.isLoadingImage || image._isLoadingPreview) outputSize = {};
      var geometryWidth = Number(outputSize.width) || naturalWidth;
      var geometryHeight = Number(outputSize.height) || naturalHeight;
      var scale = Math.min(
        Math.max(frameWidth - padding, 1) / geometryWidth,
        Math.max(frameHeight - padding, 1) / geometryHeight
      );
      var sourceSize = state.sourceImageSize || {};
      var originalWidth = Number(sourceSize.width) || naturalWidth;
      var originalHeight = Number(sourceSize.height) || naturalHeight;

      previewFit = {
        frameWidth: frameWidth,
        frameHeight: frameHeight,
        naturalWidth: naturalWidth,
        naturalHeight: naturalHeight,
        originalWidth: originalWidth,
        originalHeight: originalHeight,
        baseScale: geometryWidth * scale / naturalWidth,
        baseWidth: geometryWidth * scale,
        baseHeight: geometryHeight * scale
      };
      applyPreviewTransform();
      updateCropPreviewHandoff();
      updatePreviewHistogram();
      repairBrush.redraw();
      liquifyBrush.redraw();
    }

    // Apply crop sizing synchronously; load will refine pixel dimensions later.
    applyFit();
    if (!image.complete) image.addEventListener("load", applyFit, { once: true });
  }

  // MCP replies only after the current preview has decoded and its geometry is applied.
  window.flushPhotoUI = async function () {
    var image;
    do {
      image = app.querySelector(".preview-image");
      if (image && image._pendingPreviewDecode) await image._pendingPreviewDecode;
      if (image) await image.decode().catch(function () {});
    } while (image !== app.querySelector(".preview-image") || (image && image._pendingPreviewDecode));
    fitPreviewImage();
    updatePreviewFeedback();
  };

  function cropGeometry(adjustment) {
    var image = app.querySelector(".crop-source-image");
    var sourceWidth = Number((state.cropSourceImageSize || {}).width) || (image ? (image.naturalWidth || 1) : 1);
    var sourceHeight = Number((state.cropSourceImageSize || {}).height) || (image ? (image.naturalHeight || 1) : 1);
    var sourceAspect = sourceWidth / Math.max(sourceHeight, 1);
    var cropAspect = adjustment.cropAspectRatio || "original";
    var isPortrait = sourceHeight > sourceWidth;
    var targetAspect = null;
    if (cropAspect === "threeTwo") targetAspect = isPortrait ? 2 / 3 : 3 / 2;
    else if (cropAspect === "oneOne") targetAspect = 1;
    else if (cropAspect === "fourThree") targetAspect = isPortrait ? 3 / 4 : 4 / 3;
    else if (cropAspect === "sixteenNine") targetAspect = isPortrait ? 9 / 16 : 16 / 9;

    var baseWidth = 1;
    var baseHeight = 1;
    if (targetAspect && Math.abs(sourceAspect - targetAspect) > 0.000001) {
      if (sourceAspect > targetAspect) baseWidth = targetAspect / sourceAspect;
      else baseHeight = sourceAspect / targetAspect;
    }

    var isFree = cropAspect === "free";
    var widthScale = clamp(isFree ? adjustment.cropWidth : adjustment.cropScale, 20, 100) / 100;
    var heightScale = clamp(isFree ? adjustment.cropHeight : adjustment.cropScale, 20, 100) / 100;
    var width = baseWidth * widthScale;
    var height = baseHeight * heightScale;
    var horizontalUnit = (clamp(adjustment.cropHorizontalPosition, -100, 100) / 100 + 1) / 2;
    var verticalUnit = (clamp(adjustment.cropVerticalPosition, -100, 100) / 100 + 1) / 2;
    return {
      x: (1 - width) * horizontalUnit,
      y: (1 - height) * verticalUnit,
      width: width,
      height: height,
      baseWidth: baseWidth,
      baseHeight: baseHeight
    };
  }

  function updateCropEditorLayout() {
    if (!previewFit || !isCropEditorVisible(currentAdjustment())) return;
    var box = app.querySelector("[data-crop-box]");
    var sourceImage = app.querySelector(".crop-source-image");
    if (!box || !sourceImage) return;

    var geometry = cropGeometry(currentAdjustment());
    var sourceLeft = (previewFit.frameWidth - previewFit.baseWidth) / 2;
    var sourceTop = (previewFit.frameHeight - previewFit.baseHeight) / 2;
    var cropLeft = geometry.x * previewFit.baseWidth;
    var cropTop = geometry.y * previewFit.baseHeight;
    var cropWidth = geometry.width * previewFit.baseWidth;
    var cropHeight = geometry.height * previewFit.baseHeight;

    box.style.left = Math.round(sourceLeft + cropLeft) + "px";
    box.style.top = Math.round(sourceTop + cropTop) + "px";
    box.style.width = Math.max(28, Math.round(cropWidth)) + "px";
    box.style.height = Math.max(28, Math.round(cropHeight)) + "px";
    var rotation = currentAdjustment().cropRotation || 0;
    var radians = rotation * Math.PI / 180;
    var c = Math.abs(Math.cos(radians)), s = Math.abs(Math.sin(radians));
    var scale = Math.max(c + s * previewFit.baseHeight / previewFit.baseWidth, c + s * previewFit.baseWidth / previewFit.baseHeight);
    var transform = "rotate(" + rotation + "deg) scale(" + scale + ")";
    sourceImage.style.transform = transform;
    var windowImage = box.querySelector(".crop-window-image");
    windowImage.style.width = previewFit.baseWidth + "px";
    windowImage.style.height = previewFit.baseHeight + "px";
    windowImage.style.left = -cropLeft + "px";
    windowImage.style.top = -cropTop + "px";
    windowImage.style.transform = transform;
    var angle = app.querySelector("[data-crop-rotation-reset]");
    if (angle) angle.textContent = rotation.toFixed(1) + "°";
  }

  function cancelPreviewReveal(image) {
    var reveal = image._previewReveal;
    if (!reveal) return;
    image._previewReveal = null;
    reveal.animation.cancel();
    reveal.base.remove();
  }

  function updatePreviewImage(image, nextSource) {
    if (!nextSource || image._requestedPreviewSource === nextSource) return;
    image._requestedPreviewSource = nextSource;
    image._previewError = false;
    // 保留已顯示的像素，新結果解碼完成後才交換，過期結果不進入畫面。
    var loadingPreview = state.isLoadingImage || nextSource === state.loadingPreviewImage;
    var generation = state.photoGeneration;
    var decoded = new Image();
    decoded.src = nextSource;
    var pending = decoded.decode().then(function () {
      if (!image.isConnected || image._requestedPreviewSource !== nextSource || image._photoGeneration !== generation) return;
      // 底層保留列表縮圖／上一個編輯結果，新成品以 0→100% 不透明度逐步顯露。
      // 比較原圖、懸停及減少動態效果不延遲；每次最多保留一個暫存底圖。
      var frame = image.parentElement;
      var revealingPhoto = image._isLoadingPreview;
      cancelPreviewReveal(image);
      // 快取解碼可能早於 load／ResizeObserver；先讓底圖填滿當前可用範圍。
      fitPreviewImage();
      var handoff = !loadingPreview && nextSource === state.outputImage && !sourceBrushEditing()
        && image.complete && image.naturalWidth
        && !window.matchMedia("(prefers-reduced-motion: reduce)").matches ? image.cloneNode(false) : null;
      if (handoff) {
        handoff.className = "preview-handoff";
        handoff._previewGeometry = { width: previewFit.baseWidth, height: previewFit.baseHeight };
        handoff.removeAttribute("alt");
        handoff.setAttribute("aria-hidden", "true");
        handoff.style.position = "absolute";
        handoff.style.pointerEvents = "none";
        handoff.style.objectFit = "contain";
        frame.insertBefore(handoff, image);
      }
      image._isLoadingPreview = loadingPreview;
      image.src = nextSource;
      image._hasDisplayedPreview = true;
      if (handoff) {
        var animation = image.animate([{ opacity: 0 }, { opacity: 1 }], { duration: revealingPhoto ? 650 : 180, easing: "ease-in-out" });
        var reveal = { animation: animation, base: handoff };
        image._previewReveal = reveal;
        animation.onfinish = animation.oncancel = function () {
          handoff.remove();
          if (image._previewReveal === reveal) image._previewReveal = null;
          if (image.isConnected) updatePreviewFeedback();
        };
      }
      fitPreviewImage();
    }).catch(function () {
      if (image.isConnected && image._requestedPreviewSource === nextSource) image._previewError = true;
    }).then(function () {
      if (image._pendingPreviewDecode === pending) image._pendingPreviewDecode = null;
      updateCropPreviewHandoff();
      if (image.isConnected) updatePreviewFeedback();
    });
    image._pendingPreviewDecode = pending;
  }

  function setPreviewImageSource(showOriginal) {
    var image = app.querySelector(".preview-image:not(.crop-source-image)");
    if (!image) return;

    var nextSource = sourceBrushEditing() ? sourceBrushImage() : (showOriginal ? state.sourceImage : (filmHoverPreview.imageSource() || state.outputImage));
    if (!nextSource) return;

    updatePreviewImage(image, nextSource);
    updatePreviewFeedback();
    fitPreviewImage();
  }

  function updateLocalAdjustment(key, value) {
    var nextAdjustments = Object.assign({}, state.adjustments || {});
    var current = Object.assign({}, nextAdjustments[state.selectedStyle] || currentAdjustment());
    if (key === "printExposure") {
      var previous = Number(current.printExposure || 0);
      var keys = ["printExposureHighlights", "printExposureMidtones", "printExposureShadows"];
      var zones = keys.map(function (zone) { return current[zone] == null ? previous : Number(current[zone]); });
      var delta = clamp(value - previous, -16 - Math.min.apply(null, zones.concat(previous)), 16 - Math.max.apply(null, zones.concat(previous)));
      current.printExposure = previous + delta;
      keys.forEach(function (zone, index) { current[zone] = zones[index] + delta; });
      ["printExposure"].concat(keys).forEach(function (zone) {
        var input = app.querySelector('[data-adjustment="' + zone + '"]');
        if (!input) return;
        input.min = Math.min(Number(input.min), current[zone]);
        input.max = Math.max(Number(input.max), current[zone]);
        input.dataset.rangeMin = input.min; input.dataset.rangeMax = input.max;
        input.value = current[zone];
        updateRangeVisual(input);
        var label = app.querySelector('[data-value-label="' + zone + '"]');
        if (label) label.textContent = formatRangeValue(input, current[zone]);
      });
    } else if (key === "vignetteBalance") {
      var balanced = clamp(value, -100, 100);
      current.vignette = balanced > 0 ? balanced : 0;
      current.devignette = balanced < 0 ? -balanced : 0;
    } else if (!updateLocalPlanTone(current, key, value)) {
      current[key] = value;
    }
    nextAdjustments[state.selectedStyle] = current;
    state.adjustments = nextAdjustments;
    updateRangeDependencies();
  }

  function updateLocalPlanTone(adjustment, key, value) {
    var match = /^(highlight|midtone|shadow)Plan(BaseTone|Contrast|Tint|Highlights|Shadows|Fade|Softness)$/.exec(key);
    if (!match) return false;

    var zoneKey = match[1] === "highlight" ? "highlights" : (match[1] === "midtone" ? "midtones" : "shadows");
    var fieldMap = {
      BaseTone: "baseTone",
      Contrast: "contrast",
      Tint: "tint",
      Highlights: "highlights",
      Shadows: "shadows",
      Fade: "fade",
      Softness: "softness"
    };
    var toneZones = Object.assign({}, adjustment.sourceToneZones || {});
    var tone = Object.assign({}, toneZones[zoneKey] || {});
    tone[fieldMap[match[2]]] = value;
    toneZones[zoneKey] = tone;
    adjustment.sourceToneZones = toneZones;
    return true;
  }

  function normalizeRangeInput(input) {
    var low = Number(input.dataset.rangeMin || input.min || 0);
    var high = Number(input.dataset.rangeMax || input.max || 100);
    var step = Number(input.dataset.rangeStep || 1);
    var value = Number(clamp(Math.round((Number(input.value) - low) / step) * step + low, low, high).toFixed(6));
    input.value = value;
    return input.dataset.adjustment === "exposureSeconds" ? exposureTimes[value] : value;
  }

  function formatRangeValue(input, value) {
    if (input.dataset.adjustment === "exposureSeconds") return exposureTimeText(value) + (input.dataset.rangeUnit || "");
    var low = Number(input.dataset.rangeMin || input.min || 0);
    var high = Number(input.dataset.rangeMax || input.max || 100);
    return rangeValueText(value, low, high, Number(input.dataset.rangeStep || 1), input.dataset.rangeUnit || "", input.dataset.adjustment);
  }

  function updateRangeVisual(input) {
    var low = Number(input.dataset.rangeMin || input.min || 0);
    var high = Number(input.dataset.rangeMax || input.max || 100);
    var value = clamp(input.value, low, high);
    var span = high - low || 1;
    var thumb = ((value - low) / span) * 100;
    var zero = low < 0 && high > 0 ? ((0 - low) / span) * 100 : 0;
    var fillStart = Math.min(thumb, zero);
    var fillEnd = Math.max(thumb, zero);
    input.style.setProperty("--range-fill-start", fillStart + "%");
    input.style.setProperty("--range-fill-end", fillEnd + "%");
  }

  function beginLiveAdjustment() {
    isDraggingAdjustment = true;
    if (adjustmentInteraction) return;
    adjustmentInteraction = {
      style: state.selectedStyle,
      photoGeneration: state.photoGeneration,
      interactionID: String(Date.now()) + ":" + (++adjustmentInteractionSequence),
      // 未裁切來源沒有顯示時，拖曳期間不必另外顯影一次。
      editorVisible: sourceBrushEditing() || isCropEditorVisible(currentAdjustment())
    };
    post("beginAdjustmentPreview", adjustmentInteraction);
  }

  function endLiveAdjustment() {
    isDraggingAdjustment = false;
    if (!adjustmentInteraction) return;
    var interaction = adjustmentInteraction;
    adjustmentInteraction = null;
    post("endAdjustmentPreview", interaction);
  }

  function scheduleLiveAdjustment(key, value) {
    pendingLiveAdjustment = { style: state.selectedStyle, key: key, value: value, generation: photoEditGeneration };
    if (liveAdjustmentTimer) return;

    liveAdjustmentTimer = setTimeout(function () {
      liveAdjustmentTimer = null;
      flushLiveAdjustment();
    }, 80);
  }

  function flushLiveAdjustment() {
    if (liveAdjustmentTimer) {
      clearTimeout(liveAdjustmentTimer);
      liveAdjustmentTimer = null;
    }
    if (!pendingLiveAdjustment) return;
    var pending = pendingLiveAdjustment;
    pendingLiveAdjustment = null;
    if (pending.generation === photoEditGeneration && !photoIsBusy(state)) {
      post("updateAdjustment", Object.assign({}, adjustmentInteraction || {}, { style: pending.style, key: pending.key, value: pending.value }));
    }
  }

  function photoIsBusy(value) {
    return !!(value.isSwitchingComputeBackend || value.isApplyingLiquify || value.isRepairingImage || value.isLoadingImage || value.isComputing || value.isSavingImage || value.isMCPMutating ||
      (value.subjectMask && value.subjectMask.detecting && !value.isRenderingPreview));
  }

  function flushPhotoEdits(action, payload) {
    if (action && liquifyBrush) liquifyBrush.cancelStroke();
    clearTimeout(liveAdjustmentTimer);
    clearTimeout(cropUpdateTimer);
    liveAdjustmentTimer = cropUpdateTimer = null;
    var adjustments = [];
    if (pendingLiveAdjustment && pendingLiveAdjustment.generation === photoEditGeneration) {
      adjustments.push({ style: pendingLiveAdjustment.style, key: pendingLiveAdjustment.key, value: pendingLiveAdjustment.value });
    }
    if (pendingCropValues && pendingCropGeneration === photoEditGeneration) {
      holdCropPreview();
      adjustments.push({ style: pendingCropStyle, cropValues: pendingCropValues });
    }
    if (pendingCropValues) { state.cropEditing = false; cropEditSnapshot = null; }
    pendingLiveAdjustment = pendingCropValues = pendingCropStyle = null;
    endLiveAdjustment();
    if (photoIsBusy(state) && action !== "confirmClose") return;
    if (action) {
      var command = Object.assign({}, payload || {});
      if (adjustments.length) command.adjustments = adjustments;
      post(action, command);
    } else if (adjustments.length) {
      post("updateAdjustment", { adjustments: adjustments });
    }
  }

  // Go 宿主在關閉視窗前要求提交尚未送出的編輯。
  window.commitPhotoEdits = function (action) { flushPhotoEdits(action); };

  function discardPendingPhotoEdits() {
    if (cropMouseFallbackController) { cropMouseFallbackController.abort(); cropMouseFallbackController = null; }
    cropEditSnapshot = null;
    endLiveAdjustment();
    photoEditGeneration += 1;
    clearTimeout(liveAdjustmentTimer);
    clearTimeout(cropUpdateTimer);
    liveAdjustmentTimer = cropUpdateTimer = null;
    pendingLiveAdjustment = pendingCropValues = pendingCropStyle = null;
    isDraggingAdjustment = isDraggingCrop = false;
    cropGesture = null;
    document.body.classList.remove("preview-gesture-active");
  }

  function finishAdjustmentGesture() {
    // A click without a value change does not emit `change` on a range control.
    // Defer until any final change event has run before replacing its DOM node.
    var interaction = adjustmentInteraction;
    if (!interaction) return;
    setTimeout(function () {
      if (!isDraggingAdjustment || adjustmentInteraction !== interaction) return;
      flushLiveAdjustment();
      endLiveAdjustment();
      render();
    }, 0);
  }

  window.handleBatchExportProgress = function (payload) {
    if (!state.isSavingImage || !state.batchExport || !payload || payload.id !== state.batchExport.id) return;
    if (Number(payload.progress) < Number(state.batchExport.progress)) return;
    state.batchExport = payload;
    updateBusyDialog();
  };

  function updateBusyDialog() {
    var wasComputeSwitch = busyDialog.dataset.operation === "computeBackend";
    busyDialog.dataset.operation = state.isSwitchingComputeBackend ? "computeBackend" : "";
    var modelDownload = state.isRepairingImage && state.repairModelProgress;
    var batch = state.isSavingImage && state.batchExport;
    var batchDetails = document.getElementById('batchExportDetails');
    batchDetails.hidden = !batch;
    var downloadBar = document.getElementById('repairDownloadProgress');
    var downloadBytes = document.getElementById('repairDownloadBytes');
    downloadBar.hidden = downloadBytes.hidden = !modelDownload;
    app.inert = !!modelDownload || exportDevelopment.isVisible() || !!(state.isSwitchingComputeBackend || state.isLoadingImage || state.isComputing || state.isSavingImage || state.isMCPMutating);
    if (modelDownload) {
      computeStartedAt = null;
      if (computeTimer) { clearInterval(computeTimer); computeTimer = null; }
      busyTitle.textContent = L.text(modelDownload.preparing ? '正在準備本機修復工具…' : '正在下載修復模型');
      setBusyStep(state.isCancellingRepair ? L.text('正在取消…') : L.text(modelDownload.preparing ? '下載完成，正在準備模型。' : '首次使用需下載模型，之後可離線修復。'));
      setBusyItems([]);
      var total = Math.max(0, Number(modelDownload.total) || 0);
      var received = Math.min(total, Math.max(0, Number(modelDownload.received) || 0));
      if (modelDownload.preparing || !total) downloadBar.removeAttribute('value');
      else downloadBar.value = received / total;
      downloadBar.setAttribute('aria-label', busyTitle.textContent);
      downloadBytes.textContent = (total ? Math.floor(received / total * 100) + '% · ' : '') + (received / 1000000).toFixed(1) + ' / ' + (total / 1000000).toFixed(1) + ' MB';
      busyTime.hidden = true;
      busyCancel.hidden = false;
      busyCancel.disabled = !!state.isCancellingRepair;
      busyCancel.textContent = L.text(state.isCancellingRepair ? '正在取消…' : '取消下載');
      if (busyDialog.hidden) { busyDialog.hidden = false; busyCancel.focus({preventScroll:true}); }
    } else if (state.isSwitchingComputeBackend) {
      computeStartedAt = null;
      if (computeTimer) { clearInterval(computeTimer); computeTimer = null; }
      busyTitle.textContent = L.text("正在切換計算加速");
      setBusyStep(state.isRenderingPreview ? L.text("正在更新預覽") : "");
      setBusyItems([]);
      busyTime.hidden = true;
      busySeconds.textContent = "0";
      busyCancel.hidden = true;
      if (busyDialog.hidden) {
        busyDialog.hidden = false;
        busyDialog.querySelector('.busy-panel').focus({ preventScroll: true });
      }
    } else if (state.isLoadingImage) {
      computeStartedAt = null;
      busyTitle.textContent = L.text("正在讀取圖片");
      setBusyStep("");
      setBusyItems([]);
      busyTime.hidden = true;
      busySeconds.textContent = "0";
      busyCancel.hidden = true;
      busyDialog.hidden = true;
      if (computeTimer) {
        clearInterval(computeTimer);
        computeTimer = null;
      }
    } else if (state.isComputing) {
      if (!computeStartedAt) computeStartedAt = Date.now();
      busyTitle.textContent = state.isCancellingComputation ? L.text("正在取消 AI 分析") : L.text("AI 正在重新計算中");
      setBusyStep(state.computationStep || L.text("分析照片並規劃調整參數"));
      setBusyItems(state.computationItems || [], state.computationCompletedItems || 0);
      busyTime.hidden = false;
      busyCancel.hidden = !(state.canCancelComputation || state.isCancellingComputation);
      busyCancel.disabled = !!state.isCancellingComputation;
      busyCancel.textContent = state.isCancellingComputation ? L.text("正在取消…") : L.text("取消分析");
      busyDialog.hidden = false;
      updateBusySeconds();
      if (!computeTimer) computeTimer = setInterval(updateBusySeconds, 250);
    } else if (state.isSavingImage) {
      computeStartedAt = null;
      busyTitle.textContent = L.text(batch ? (batch.title || "正在批次輸出照片") : "正在輸出照片");
      setBusyStep(batch ? batch.stage : (state.savingStep || L.text("準備輸出")));
      setBusyItems([]);
      busyTime.hidden = true;
      busySeconds.textContent = "0";
      busyCancel.hidden = true;
      if (batch) {
        var progress = clamp(Number(batch.progress) || 0, 0, 1);
        var bar = document.getElementById('batchExportProgress');
        bar.value = progress;
        bar.setAttribute('aria-label', busyTitle.textContent);
        document.getElementById('batchExportFilename').textContent = batch.filename || '';
        document.getElementById('batchExportCount').textContent = Math.floor(progress * 100) + '% · ' +
          L.text('第 ' + batch.current + ' 張／共 ' + batch.total + ' 張') + ' · ' +
          L.text('成功：' + batch.succeeded + ' 張／失敗：' + batch.failed + ' 張');
        if (busyDialog.hidden) {
          busyDialog.hidden = false;
          busyDialog.querySelector('.busy-panel').focus({ preventScroll: true });
        }
      } else { busyDialog.hidden = true; }
      if (computeTimer) {
        clearInterval(computeTimer);
        computeTimer = null;
      }
    } else {
      computeStartedAt = null;
      busyDialog.hidden = true;
      setBusyStep("");
      setBusyItems([]);
      busyTime.hidden = false;
      busyCancel.hidden = true;
      busySeconds.textContent = "0";
      if (computeTimer) {
        clearInterval(computeTimer);
        computeTimer = null;
      }
    }
    if (wasComputeSwitch && busyDialog.hidden && !app.inert) {
      var computeSelect = document.getElementById("computeBackendSelect");
      if (computeSelect && !computeSelect.disabled) computeSelect.focus({ preventScroll: true });
    }
  }

  function setBusyStep(step) {
    if (!busyStep) return;
    busyStep.textContent = L.text(step || "");
    busyStep.hidden = !step;
  }

  function setBusyItems(items, completedCount) {
    if (!busyItems) return;
    busyItems.replaceChildren();
    var rows = Array.isArray(items) ? items : [];
    var completed = Math.round(clamp(Number(completedCount) || 0, 0, rows.length));
    rows.forEach(function (item, index) {
      var row = document.createElement("li");
      row.className = index < completed ? "completed" : (index === completed ? "active" : "pending");
      row.textContent = L.text(item);
      if (index === completed) row.setAttribute("aria-current", "step");
      busyItems.appendChild(row);
    });
    busyItems.hidden = !busyItems.children.length;
  }

  function updateBusySeconds() {
    if (!computeStartedAt) return;
    busySeconds.textContent = String(Math.floor((Date.now() - computeStartedAt) / 1000));
  }

  window.handleUIPreferences = function () {
    state.sidebarCustomCollapsed = localStorage.getItem("photoStyle.sidebarGroup.custom") === "true";
    state.sidebarBuiltinCollapsed = localStorage.getItem("photoStyle.sidebarGroup.builtin") === "true";
    state.sidebarCollapsed = localStorage.getItem("photoStyle.sidebarCollapsed") === "true";
    state.showHelp = localStorage.getItem("photoStyle.showHelp") !== "false";
    state.thumbnailSize = normalizedThumbnailSize(localStorage.getItem("photoStyle.thumbnailSize"));
    state.appearance = localStorage.getItem("photoStyle.appearance") || "comfortable";
    state.adjustmentMode = localStorage.getItem("photoStyle.adjustmentMode") || "film";
    state.activeAdjustmentPanel = localStorage.getItem("photoStyle.activeAdjustmentPanel") || "chemistry";
    photoDisplayMode = localStorage.getItem("photoStyle.photoDisplayMode") || "standard";
    state.styles = applyStyleOrder(state.styles,readStyleOrder());
    render();
  };
  window.handleNativeState = function (payload) {
    if (pendingComputeBackendSwitch && payload) {
      if (payload.computeBackendSwitchRequestID === pendingComputeBackendSwitch) {
        pendingComputeBackendSwitch = null;
      } else {
        // 切換前排隊中的預覽／設定回覆不能提早關閉對話框。
        payload = Object.assign({}, payload, { isSwitchingComputeBackend: true });
      }
    }
    if (pendingStyleSelection && payload) {
      if ((payload.selectedCustomFilmID || payload.selectedStyle) === pendingStyleSelection || payload.externalEdit || photoIsBusy(payload)) {
        pendingStyleSelection = null;
      } else if (payload.selectedStyle) {
        // A queued preview acknowledgement must not re-enable the film just removed.
        var pendingFilm = state.styles.find(function (film) { return film.id === pendingStyleSelection; });
        payload = Object.assign({}, payload, { selectedStyle: pendingFilm && pendingFilm.baseStyle || pendingStyleSelection, selectedCustomFilmID: pendingFilm && pendingFilm.isCustom ? pendingStyleSelection : null });
      }
    }
    var nextState = Object.assign({}, state, payload || {});
    // A new operation, AI result, or native style switch invalidates local edits.
    // Ordinary preview/progress refreshes must keep an active gesture intact.
    var enteredBusy = !photoIsBusy(state) && photoIsBusy(nextState);
    var changedStyle = nextState.selectedStyle !== state.selectedStyle || nextState.selectedCustomFilmID !== state.selectedCustomFilmID;
    var changedPhoto = nextState.photoGeneration !== state.photoGeneration;
    if (payload && (payload.externalEdit || payload.expandAdjustments || enteredBusy || changedStyle || changedPhoto)) {
      discardPendingPhotoEdits();
    }
    if (payload && payload.externalEdit) {
      state.cropEditing = false;
      state.promptDialog.open = false;
    }
    var hadImages = !!state.outputImage;
    var previousSourceImage = state.sourceImage;
    repairBrush.receive(nextState);
    if (!state.isLoadingImage && nextState.isLoadingImage) resetPreviewZoom();
    var changedFilmVisibility = payload && payload.showAllFilms !== undefined && payload.showAllFilms !== state.showAllFilms;
    state = Object.assign({}, state, payload || {});
    liquifyBrush.receive(state);
    if (cropPreviewHandoff) {
      cropPreviewHandoff.ready = state.previewRevision > cropPreviewHandoff.revision && !state.isRenderingPreview;
    }
    if (pendingCropValues && pendingCropGeneration === photoEditGeneration && pendingCropStyle === state.selectedStyle) {
      updateLocalCropValues(pendingCropValues);
    }
    if (changedPhoto || changedStyle || enteredBusy) state.whiteBalancePicking = false;
    if (changedPhoto || (!state.photoGeneration && payload && Object.prototype.hasOwnProperty.call(payload, "sourceImage") && payload.sourceImage !== previousSourceImage)) {
      resetPreviewZoom();
    }
    state.styles = applyStyleOrder(state.styles || [], readStyleOrder());
    persistSelectedStyle(state.selectedStyle);
    if (payload && payload.expandAdjustments) {
      selectAdjustmentPanel("film");
    }
    if (!Object.prototype.hasOwnProperty.call(payload || {}, "sourceImage") && hadImages) {
      state.sourceImage = state.sourceImage || null;
    }
    // Native and MCP selection is authoritative, including styles hidden in the library.
    var enabled = readEnabledStyleIDs();
    if (!changedFilmVisibility && !currentFoldedStyle() && enabled.indexOf(currentLookID()) < 0 && state.styles.some(function (style) { return style.id === currentLookID() && !style.isHiddenFromCatalog; })) {
      persistEnabledStyleIDs(enabled.concat([currentLookID()]));
    }
    if ((currentAdjustment().cropAspectRatio || "original") === "original") {
      state.cropEditing = false;
    }
    // 縮圖與進度的背景更新不重建正在捕捉指標的液化畫布。
    if (liquifyBrush.isDrawing() && !changedPhoto && !changedStyle && !enteredBusy && !(payload && payload.externalEdit)) {
      updatePreviewFeedback();
      updateBusyDialog();
      return;
    }
    if (isDraggingCrop) {
      updateCropEditorLayout();
      updatePreviewFeedback();
      updateBusyDialog();
      return;
    }
    if (isDraggingAdjustment) {
      setPreviewImageSource(false);
      updatePreviewFeedback();
      updateBusyDialog();
      return;
    }
    render();
  };

  window.handleNativeToast = function (payload) {
    var message = payload && payload.message ? payload.message : "";
    if (!message) return;
    if (exportDevelopment.isVisible() && message.indexOf('已匯出：') === 0) {
      deferredExportToast = payload;
      return;
    }
    toast.textContent = L.text(message);
    toast.hidden = false;
    if (toastTimer) clearTimeout(toastTimer);
    // 一般提示停留 2.6 秒；批次失敗清單等較長的內容依字數延長，最多 12 秒。
    toastTimer = setTimeout(function () {
      toast.hidden = true;
    }, Math.min(12000, Math.max(2600, toast.textContent.length * 90)));
  };

  window.handleDesktopCommand = function (command) {
    filmHoverPreview.cancel();
    if (exportDevelopment.isVisible() || document.querySelector('dialog[open]')) return;
    if (["browseFiles", "browsePhotoDirectory", "undoEdit", "redoEdit"].indexOf(command) >= 0) {
      if (photoIsBusy(state)) return;
      flushPhotoEdits(command);
      return;
    }
    if (command === "styles") command = "films";
    if (command === "runAI" || command === "exportImage") {
      if (photoIsBusy(state)) return;
      flushPhotoEdits(command === "runAI" ? "applyStyle" : "saveImage");
      discardPendingPhotoEdits();
      render();
      return;
    }
    if (["home", "films", "ai", "settings"].indexOf(command) >= 0) {
      flushPhotoEdits();
      discardPendingPhotoEdits();
      liquifyBrush.close();
      state.page = command;
      render();
      return;
    }
    if (state.page !== "home" || !state.hasImage || isCropEditorVisible(currentAdjustment())) return;
    if (command === "zoomFit") { resetPreviewZoom(); return; }
    var frame = app.querySelector(".preview-frame");
    if (!frame) return;
    var rect = frame.getBoundingClientRect();
    setPreviewScaleAt(previewTransform.scale * (command === "zoomIn" ? 1.25 : 0.8), rect.left + rect.width / 2, rect.top + rect.height / 2);
  };

  window.handleNativeFileOpen = function (value) {
    if (photoIsBusy(state)) return;
    flushPhotoEdits("openNativeFile", { id: value.id });
  };

  document.addEventListener("DOMContentLoaded", function () {
    initializeTooltips();
    initializeAutoHideScrollbars();
    if (busyCancel) {
      busyCancel.addEventListener("click", function () {
        post(state.isRepairingImage && state.repairModelProgress ? "cancelRepairBrush" : (state.isComputing ? "cancelComputation" : "cancelSubjectMaskDetection"));
      });
    }
    document.addEventListener("keydown", function (event) {
      if (exportDevelopment.isVisible()) { event.preventDefault(); return; }
      var editing = event.target.closest("input, textarea, select, button, [contenteditable=true]");
      if (!editing && event.code === "Space" && state.page === "home" && state.sourceImage && !state.cropEditing && !sourceBrushEditing()) {
        event.preventDefault();
        setPreviewImageSource(true);
      }
      if (event.key === "Escape" && liquifyBrush.escape()) { event.preventDefault(); return; }
      if (event.key === "Escape" && repairBrush.escape()) { event.preventDefault(); return; }
      if (event.key === "Escape" && state.whiteBalancePicking) {
        state.whiteBalancePicking = false; render();
      }
      if (event.key === "Escape" && state.cropEditing) {
        event.preventDefault();
        cancelCropEditing();
      }
      if (event.key === "Escape" && state.promptDialog && state.promptDialog.open) {
        state.promptDialog = { open: false, styleID: null };
        render();
      }
    });
    document.addEventListener("keyup", function (event) {
      if (event.code === "Space") setPreviewImageSource(false);
    });
    document.addEventListener("pointerup", finishAdjustmentGesture);
    document.addEventListener("pointercancel", finishAdjustmentGesture);
    window.addEventListener("resize", scheduleThumbnailRequest);
    window.addEventListener("beforeunload", rememberThumbnailViewport);
    window.addEventListener("blur", function () {
      if (cropMouseFallbackController) { cropMouseFallbackController.abort(); cropMouseFallbackController = null; }
      cropGesture = null;
      isDraggingCrop = false;
      var cropBox = app.querySelector("[data-crop-box]");
      if (cropBox) cropBox.classList.remove("is-rotating");
      cancelPreviewGesture();
      setPreviewImageSource(false);
      finishAdjustmentGesture();
    });
    setAppearance(state.appearance);
    render();
    post("setLanguage", { language: languageKey(), preference: state.language, initial: true, systemLanguage: L.resolve("automatic") });
    post("getState");
  });

  window.addEventListener("resize", fitPreviewImage);
})();
