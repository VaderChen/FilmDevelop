(function () {
  'use strict';
  var catalog = window.PhotoLocalizationData;
  var language;
  var indices = { english: 0, japanese: 1, korean: 2 };
  var locales = { traditionalChinese: 'zh-Hant', english: 'en', japanese: 'ja', korean: 'ko' };
  function preference() {
    return (window.__appInfo && window.__appInfo.languagePreference) || localStorage.getItem('photoStyle.language') || 'automatic';
  }
  function resolve(value) {
    if (locales[value]) return value;
    var system = (window.__appInfo && window.__appInfo.systemLanguage) || navigator.language || 'zh-Hant';
    return /^en/i.test(system) ? 'english' : /^ja/i.test(system) ? 'japanese' : /^ko/i.test(system) ? 'korean' : 'traditionalChinese';
  }
  function locale(value) { return locales[resolve(value)]; }
  function regexEscape(value) { return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'); }
  var templates = Object.keys(catalog).filter(function (key) { return /\{\d+\}/.test(key); }).sort(function (a,b) { return b.replace(/\{\d+\}/g,'').length-a.replace(/\{\d+\}/g,'').length; }).map(function (key) {
    var order = [], offset = 0, pattern = '^';
    key.replace(/\{(\d+)\}/g, function (match, id, at) {
      pattern += regexEscape(key.slice(offset, at)) + '([\\s\\S]*?)'; order.push(Number(id)); offset = at + match.length;
    });
    return { key: key, regex: new RegExp(pattern + regexEscape(key.slice(offset)) + '$'), order: order };
  });
  // Only known built-in names and nested errors are translated; user arguments stay literal.
  var nestedArguments = {"以「{0}」為基礎儲存的自訂參數。": 0, "無法啟動：{0}": 0, "照片調整暫時無法儲存：{0}": 0, "無法還原模型目錄，請確認磁碟已連接或重新選擇。{0}": 0, "無法還原模型目錄，請重新選擇。{0}": 0, "無法讀取圖片：{0}": 0, "匯出失敗：{0}": 0, "無法記住這張照片：{0}": 0, "無法載入 AI 核心：{0}。{1}": 1, "MLX 分析失敗，照片未變更。{0}": 0, "無法讀取 MLX 模型：{0}": 0, "無法讀取照片目錄：{0}": 0, "無法刪除檔案：{0}": 0, "已完成 {0}／{1} 張照片。{2}": 2, "發布成品失敗：{0}": 0, "寫入 EXIF 失敗：{0}": 0, "同步匯出檔案失敗：{0}": 0, "取代匯出檔案失敗：{0}": 0, "影像引擎無法啟動；共用設定與資料管理仍可使用：{0}": 0, "宿主資料尚未就緒：{0}": 0, "液化已套用，但無法保存：{0}": 0, "照片目錄尚未定位：{0}": 0, "無法恢復上次目錄，原紀錄已保留：{0}": 0, "可用分類暫時未能保存：{0}": 0, "無法啟動原生引擎：{0}": 0, "補充 RAW 解碼失敗，請確認 Adobe DNG Converter 支援此相機：{0}": 0, "無法讀取調整紀錄，原檔已保留：{0}": 0, "更新驗證失敗：{0}：{1}": 1, "{0}；已還原舊版程式": 0, "目前程式檔案驗證失敗：{0}": 0, "程式目錄需要寫入權限才能更新：{0}": 0};
  // 查完整句子或句型；查不到傳回空字串。
  function lookup(key, depth) {
    if (Object.prototype.hasOwnProperty.call(catalog, key)) return catalog[key][indices[language]];
    for (var i = 0; i < templates.length; i++) {
      var item = templates[i], match = item.regex.exec(key);
      if (match) return catalog[item.key][indices[language]].replace(/\{(\d+)\}/g, function (_, id) { var argument = match[item.order.indexOf(Number(id)) + 1]; return depth < 4 && nestedArguments[item.key] === Number(id) ? text(argument, depth + 1) : argument; });
    }
    return '';
  }
  // 影像元件的內部錯誤沒有逐條翻譯，改用通用說明並保留代碼。
  function failure(key, depth) {
    var code = /^([\s\S]*)（(0x[0-9a-f]+)）$/.exec(key);
    return code ? (lookup(code[1], depth) || lookup('影像元件發生錯誤', depth)) + ' (' + code[2] + ')' : lookup(key, depth);
  }
  // 主程式把檔名或工作名稱放在原因前面（「IMG_1.jpg：無法解碼來源照片」）；只翻譯查得到的原因，前面照原樣保留。
  function reason(key, depth) {
    for (var at = key.indexOf('：'); at > 0; at = key.indexOf('：', at + 1)) {
      var result = failure(key.slice(at + 1), depth);
      if (result) return key.slice(0, at) + (language === 'japanese' ? '：' : ': ') + result;
    }
    return '';
  }
  function text(value, depth) {
    depth = depth || 0;
    if (value === undefined || value === null) return '';
    value = String(value);
    if (language === 'traditionalChinese') return value;
    // 單位等片段的鍵本身帶有空白，要先以原字串查；去掉空白後查不到。
    if (Object.prototype.hasOwnProperty.call(catalog, value)) return catalog[value][indices[language]];
    var key = value.trim(), translated = lookup(key, depth);
    // 多行內容（批次失敗清單、移轉紀錄）沒有整段譯文時逐行翻譯。
    if (!translated && value.indexOf('\n') >= 0) return value.split('\n').map(function (line) { return text(line, depth); }).join('\n');
    if (!translated && key.indexOf('：') + key.indexOf('（0x') > -2) translated = failure(key, depth) || reason(key, depth);
    return translated ? value.slice(0, value.indexOf(key)) + translated + value.slice(value.indexOf(key) + key.length) : value;
  }
  // Only used on compile-time HTML fragments. Dynamic names and prompts pass through escapeHtml unchanged.
  var staticKeys = Object.keys(catalog).filter(function (key) { return !/\{\d+\}/.test(key); }).sort(function (a,b) { return b.length-a.length; });
  var staticPattern = new RegExp(staticKeys.map(regexEscape).join('|'), 'g');
  function html(value) {
    if (language === 'traditionalChinese') return value;
    return value.replace(staticPattern, function (key) {
      return catalog[key][indices[language]].replace(/&/g,'&amp;').replace(/"/g,'&quot;').replace(/</g,'&lt;').replace(/>/g,'&gt;');
    });
  }
  function setLanguage(value) {
    language = resolve(value);
    document.documentElement.lang = locales[language];
    document.querySelectorAll('[data-l10n]').forEach(function (node) { node.textContent = text(node.dataset.l10n); });
    document.querySelectorAll('[data-l10n-aria]').forEach(function (node) { node.setAttribute('aria-label', text(node.dataset.l10nAria)); });
    document.querySelectorAll('[data-l10n-alt]').forEach(function (node) { node.alt = text(node.dataset.l10nAlt); });
  }
  window.PhotoL10n = { text: text, html: html, setLanguage: setLanguage, resolve: resolve, locale: locale, preference: preference };
  setLanguage(preference());
})();
