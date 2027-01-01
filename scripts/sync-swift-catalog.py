#!/usr/bin/env python3
"""同步 Swift 配方模型與 Go 靜態目錄；不從 Go 重寫既有 Swift 金樣本。"""
import argparse
import json
from pathlib import Path
import subprocess
from swift_package_product import build_product

ROOT = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--check', action='store_true')
args = parser.parse_args()
build = ROOT / 'build/swift-catalog'
build.mkdir(parents=True, exist_ok=True)
source = build / 'Export.swift'
source.write_text('''import Foundation
import PhotoStyleShared
@main enum Export {
 static func main() throws {
  let styles = try PhotoStyle.allCases.map { style -> [String:Any] in
   let adjustment = StyleAdjustment.default(for:style)
   return ["id":style.rawValue, "mergedInto":style.mergedInto?.rawValue ?? "",
    "isHiddenFromCatalog":style.isHiddenFromCatalog,
    "title":style.title, "subtitle":style.subtitle, "isMonochrome":style.isMonochrome,
    "isOriginal":style == .original, "supportsScanner":style.filmStock != nil || style == .original,
    "isFilmStock":style.isLibraryLook, "filmFamily":style.libraryFamily,
    "filmFamilyTitle":style.libraryFamilyTitle, "isReversal":style.filmStock?.isReversal ?? false,
    "supportsPushProcessing":style.filmStock?.supportsPushProcessing ?? false,
    "supportsShootingExposure":style.filmStock?.supportsShootingExposure ?? false,
    "supportsFilmSharpness":style.filmStock?.supportsFilmSharpness ?? false,
    "supportsReciprocityData":style.filmStock?.supportsReciprocityData ?? false,
    "supportsTakingLight":style.filmStock?.supportsTakingLight ?? false,
    "supportsFilmGrain":style.filmStock?.supportsFilmGrain ?? false,
    "supportsDyeFading":style.filmStock?.supportsDyeFading ?? false,
    "printsOnColorPaper":style.isMonochrome && style.filmStock?.printsOnColorPaper == true, // 只標示印在彩色相紙上的黑白片
    "supportsExpiry":style.filmStock?.supportsExpiry ?? false,
    "supportsTransparencyPrint":style.filmStock?.isTransparency ?? false,
    "supportsLayerCalibration":style.filmStock?.supportsLayerCalibration ?? false,
    "supportsColorRevision":style.filmStock?.supportsColorRevision ?? false,
    "respondsToTemperature":style.filmStock?.respondsToTemperature ?? false,
    "filmAlgorithm":style.libraryAlgorithm,
    "adjustment":try JSONSerialization.jsonObject(with:JSONEncoder().encode(adjustment)),
    "developerDefaults":try JSONSerialization.jsonObject(with:JSONEncoder().encode(style.filmStock?.developerDefaults ?? .neutral)),
    "promptData":["prompts":style.llmDescriptions,"guidance":style.llmParameterGuidance,
                  "strength":[style.llmStrengthRange.lowerBound,style.llmStrengthRange.upperBound]]]
  }
  let output:[String:Any] = ["styles":styles, "request":["system":PhotoStyleAIRequest.systemInstruction, "grammar":PhotoStyleAIRequest.grammar]]
  FileHandle.standardOutput.write(try JSONSerialization.data(withJSONObject:output,options:[.sortedKeys]))
 }
}
''')
modules, objects = build_product(ROOT/'PhotoStyleShared', ROOT/'build/swift-tools/shared', 'PhotoStyleShared')
subprocess.run(['xcrun','swiftc','-O','-D','FILMDEVELOP_GO_HOST','-parse-as-library','-I',modules,
    str(ROOT/'PhotoStyleApp/PhotoStyle.swift'),str(ROOT/'PhotoStyleApp/Comparable+Clamped.swift'),
    str(ROOT/'PhotoStyleApp/PhotoStylePromptCatalog.swift'),str(ROOT/'PhotoStyleApp/PhotoStyleAIRequest.swift'),str(source),
    *objects,'-o',str(build/'export')],check=True)
exported = json.loads(subprocess.check_output([str(build/'export')]))
reference = exported['styles']
(build/'reference.json').write_text(json.dumps(reference,ensure_ascii=False,indent=2)+'\n')
catalog_path = ROOT/'desktop/internal/recipes/catalog.json'
prompts_path = ROOT/'desktop/internal/application/prompts.json'
migration_path = ROOT/'desktop/internal/recipes/migration.json'
catalog = json.loads(catalog_path.read_text())
prompts = json.loads(prompts_path.read_text())
migration = json.loads(migration_path.read_text())
prompts.update(exported['request']) # AI 系統提示與輸出語法
old = {style['id']:style for style in catalog['styles']}
styles = []
for raw in reference:
    style = dict(raw)
    prompt = style.pop('promptData')
    # 省略預設 false，維持移植前的金樣本形狀；隱藏項目仍完整保存。
    if not style['isHiddenFromCatalog']:
        del style['isHiddenFromCatalog']
    for flag in ('isReversal', 'supportsPushProcessing', 'supportsShootingExposure', 'supportsFilmSharpness', 'supportsReciprocityData', 'supportsTakingLight', 'supportsFilmGrain', 'supportsDyeFading', 'supportsExpiry', 'supportsTransparencyPrint',
                 'supportsLayerCalibration', 'supportsColorRevision', 'respondsToTemperature', 'printsOnColorPaper'):
        if not style[flag]:
            del style[flag]
    styles.append(style)
    prompts['styles'][style['id']] = prompt
    # 舊配方缺少沖洗設定時的補值；與新選用時的預設不同，改動會讓已存照片變樣。
    migration['developerDefaults'][style['id']] = style.pop('developerDefaults')
    # 隱藏的相容配方另存擷取資料；一般底片由 --check 與 Swift 直接比對。
    if style['id'] not in old and style.get('isHiddenFromCatalog'):
        fixture = ROOT/'desktop/internal/recipes/testdata'/f"swift-{style['id']}.json"
        if not args.check:
            fixture.write_text(json.dumps(style,ensure_ascii=False,indent=2)+'\n')
catalog['styles'] = styles
known = {style['id'] for style in styles}
for table in (prompts['styles'], migration['developerDefaults']):
    for name in set(table) - known:
        del table[name]

def keep_order(value, before):
    """沿用檔案原有的欄位順序，差異只顯示真正改變的內容。"""
    if isinstance(value, dict) and isinstance(before, dict):
        keys = [k for k in before if k in value] + [k for k in value if k not in before]
        return {k: keep_order(value[k], before.get(k)) for k in keys}
    if isinstance(value, list) and isinstance(before, list) and value and isinstance(value[0], dict) and 'id' in value[0]:
        named = {item.get('id'): item for item in before if isinstance(item, dict)}
        return [keep_order(item, named.get(item['id'])) for item in value]
    return value

for path, value in [(catalog_path,catalog),(prompts_path,prompts),(migration_path,migration)]:
    if args.check:
        assert json.loads(path.read_text()) == value, f'靜態資料與 Swift 不一致：{path.name}'
    else:
        before = path.read_text()
        separators = (',', ' : ') if '" : ' in before else None
        path.write_text(json.dumps(keep_order(value, json.loads(before)),ensure_ascii=False,indent=2,separators=separators)+'\n')
print(f'Swift／Go 目錄同步完成：{len(styles)} 個識別（包含隱藏相容配方）')
