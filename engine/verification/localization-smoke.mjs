// 以介面實際使用的翻譯函式，檢查所有字串在英、日、韓文都查得到譯文。用法：node engine/verification/localization-smoke.mjs
import { readFileSync, readdirSync } from 'node:fs';
import { runInNewContext, createContext, runInContext } from 'node:vm';
const web = new URL('../../PhotoStyleApp/Web/', import.meta.url), read = name => readFileSync(new URL(name, web), 'utf8');
const window = {}, context = createContext({ window, document: { documentElement: {}, querySelectorAll: () => [] }, localStorage: { getItem: () => null }, navigator: { language: 'en' } });
for (const name of ['localization-data.js', 'localization.js']) runInContext(read(name), context);
const L = window.PhotoL10n, missing = new Set(), han = /[\u4e00-\u9fff]/;
// 語言名稱以該語言顯示；結尾是冒號或空白、後面接變數的片段由完整句型翻譯，這裡無法還原。
const names = new Set(['繁體中文', '日文']), joined = after => /^\s*\+/.test(after);
let count = 0;
const check = (text, translate, where) => {
  count++;
  for (const language of ['english', 'korean']) { L.setLanguage(language); if (han.test(translate(text))) missing.add(`${where}：${JSON.stringify(text)}`); }
  // 日文同樣使用漢字，只能確認有查到對應項目。
  L.setLanguage('japanese'); if (translate(text) === text && !Object.hasOwn(window.PhotoLocalizationData, text) && !Object.hasOwn(window.PhotoLocalizationData, text.trim())) missing.add(`${where}（日文）：${JSON.stringify(text)}`);
};
for (const file of readdirSync(web).filter(name => name.endsWith('.js') && !name.startsWith('localization'))) {
  const source = read(file);
  for (const match of source.matchAll(/\bL\.text\(\s*("(?:[^"\\\n]|\\.)*"|'(?:[^'\\\n]|\\.)*')/g)) {
    const text = runInNewContext(match[1]);
    if (han.test(text) && !names.has(text) && !joined(source.slice(match.index + match[0].length))) check(text, L.text, `${file}:${source.slice(0, match.index).split('\n').length}`);
  }
}
for (const match of read('index.html').matchAll(/data-l10n(?:-aria|-alt)?="([^"]+)"/g)) if (han.test(match[1])) check(match[1], L.text, 'index.html');
const { styles } = JSON.parse(readFileSync(new URL('../../desktop/internal/recipes/catalog.json', import.meta.url)));
for (const style of styles) for (const text of [style.subtitle, style.filmAlgorithm, style.filmFamilyTitle]) if (text && han.test(text)) check(text, L.text, style.id);
// 主程式送到介面的錯誤、提示與對話框文字；資料格式的內部檢查與 MCP 協定訊息不在此列。
const host = new URL('../../desktop/internal/', import.meta.url), internal = new Set(['mcp.go', 'validation.go', 'smoke_support.go', 'parity_smoke.go']);
for (const folder of ['application', 'engine', 'transfer', 'photos', 'models', 'storage', 'updater']) {
  for (const file of readdirSync(new URL(folder, host)).filter(name => name.endsWith('.go') && !name.endsWith('_test.go') && !internal.has(name))) {
    readFileSync(new URL(`${folder}/${file}`, host), 'utf8').split('\n').forEach((line, index) => {
      for (const match of line.matchAll(/(?:errors\.New|fmt\.Errorf|writeError\{fmt\.Sprintf|writeError\{|localizer\(\))\(?("(?:[^"\\]|\\.)*")(?=[,)])/g)) {
        // 代入的檔名與原因照原樣保留，用不含漢字的內容代替。
        const text = JSON.parse(match[1]).replace(/%[a-z]|\{\d+\}/g, 'X');
        if (han.test(text)) check(text, L.text, `${folder}/${file}:${index + 1}`);
      }
    });
  }
}
// 批次失敗清單逐行翻譯，檔名保留。
L.setLanguage('english');
const batch = L.text('已完成 1／3 張照片。\n旅行：東京.jpg：無法解碼來源照片\n另有 2 項未完成。').split('\n');
if (batch.length !== 3 || han.test(batch[0] + batch[2]) || !batch[1].startsWith('旅行：東京.jpg: ') || han.test(batch[1].slice(10))) missing.add(`批次失敗清單：${JSON.stringify(batch)}`);

if (missing.size) { console.error([...missing].join('\n')); process.exit(1); }
console.log(`介面翻譯通過：${count} 個字串`);
