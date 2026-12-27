#!/usr/bin/env python3
"""封裝 Apple Silicon 混合 DMG；正式封裝必須完成 Developer ID 簽章與 Apple 公證。"""
import argparse
import hashlib
import json
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import tempfile
import time
from windows_resources import ROOT, project_version
from release_audit import audit


def run(*args, capture=False):
    return subprocess.run(list(map(str,args)),check=True,text=True,
                          stdout=subprocess.PIPE if capture else None).stdout


MACHO_MAGIC = {bytes.fromhex(value) for value in ('cffaedfe','cefaedfe','feedfacf','feedface','cafebabe','bebafeca','cafebabf','bfbafeca')}


def is_macho(path):
    with path.open('rb') as file:
        return file.read(4) in MACHO_MAGIC


def check_minimum_macos(paths, minimum):
    """每個執行檔的最低系統都不得高於 Info.plist 宣告的版本。"""
    def number(text):
        return tuple(map(int,(text.split('.')+['0'])[:2]))
    failures = []
    for path in paths:
        versions = re.findall(r'^\s*minos (\S+)$',run('xcrun','vtool','-show-build',path,capture=True),re.M)
        if not versions or any(number(value) > number(minimum) for value in versions):
            failures.append(f"{path.name}（{'、'.join(versions) or '未標示'}）")
    if failures:
        raise ValueError(f'最低系統版本高於 macOS {minimum}：'+'；'.join(failures))


def sign_app(app, identity):
    paths = sorted(app.rglob('*'),key=lambda path:len(path.parts),reverse=True)
    for path in paths:
        if path.is_symlink():
            continue
        if path.is_file():
            if is_macho(path):
                run('codesign','--force','--timestamp','--options','runtime','--sign',identity,path)
        elif path.suffix in ('.app','.framework','.xpc','.bundle'):
            # SwiftPM 資源 bundle 沒有可執行檔，由外層 App 的資源簽章封存。
            info_path = path/'Contents/Info.plist'
            if not info_path.is_file():
                info_path = path/'Info.plist'
            info = plistlib.loads(info_path.read_bytes()) if info_path.is_file() else {}
            if info.get('CFBundleExecutable'):
                run('codesign','--force','--timestamp','--options','runtime','--sign',identity,path)
    run('codesign','--force','--timestamp','--options','runtime','--sign',identity,app)
    run('codesign','--verify','--deep','--strict',app)
    audit(app)


def notarize(path, profile, log):
    output = run('xcrun','notarytool','submit',path,'--keychain-profile',profile,
                 '--no-s3-acceleration','--output-format','json',capture=True)
    log.with_name(log.stem+'-submit.json').write_text(output)
    submission = json.loads(output)['id']
    output = run('xcrun','notarytool','wait',submission,'--keychain-profile',profile,
                 '--timeout','30m','--output-format','json',capture=True)
    log.write_text(output)
    result = json.loads(output)
    if result.get('status') != 'Accepted':
        run('xcrun','notarytool','log',submission,'--keychain-profile',profile,
            log.with_name(log.stem+'-issues.json'))
        raise ValueError(f"Apple 公證失敗：{result.get('status')}，提交 ID {result.get('id')}")


def staple(path):
    for attempt in range(10):
        result = subprocess.run(['xcrun','stapler','staple',str(path)],capture_output=True,text=True)
        if result.returncode == 0:
            run('xcrun','stapler','validate',path)
            return
        if attempt < 9:
            time.sleep(6)
    raise ValueError(f'Apple 公證票證附加失敗：{path.name}\n{result.stderr}')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--identity',help='正式發布使用的 Developer ID Application 名稱或雜湊')
    parser.add_argument('--notary-profile',help='已儲存在本機 Keychain 的 notarytool 設定名稱')
    parser.add_argument('--variant', choices=('all', 'current', 'legacy'), default='all',
                        help='預設同時建立目前混合版與舊 Swift 更新器相容套件')
    args = parser.parse_args()
    if bool(args.identity) != bool(args.notary_profile) or args.identity == '-':
        parser.error('正式封裝需同時指定 Developer ID --identity 及 --notary-profile')
    if args.notary_profile:
        run('xcrun','notarytool','history','--keychain-profile',args.notary_profile,
            '--output-format','json',capture=True)
    version = project_version()
    app = ROOT/'build/desktop/FilmDevelopGo.app'
    info = plistlib.loads((app/'Contents/Info.plist').read_bytes())
    assert info['CFBundleExecutable'] == 'FilmDevelopGo'
    assert info['CFBundleShortVersionString'] == version['version'] and info['CFBundleVersion'] == version['build']
    assert (app/'Contents/Resources/Engine/FilmDevelopEngine.app/Contents/MacOS/filmdevelop-engine').is_file()
    run('codesign','--verify','--deep','--strict',app)
    audit(app)
    bridge = ROOT/'build/desktop/FilmDevelopBridge'
    if args.variant != 'current' and not bridge.is_file():
        raise ValueError('請先建置 FilmDevelopBridge 過渡啟動器')
    executables = [path for path in app.rglob('*') if path.is_file() and not path.is_symlink() and is_macho(path)]
    check_minimum_macos(executables+([bridge] if args.variant != 'current' else []),info['LSMinimumSystemVersion'])
    destination = ROOT/'dist/macos-arm64'
    destination.mkdir(parents=True,exist_ok=True)
    variants = ('current', 'legacy') if args.variant == 'all' else (args.variant,)
    # 標準 App 只簽章、公證一次；相容包直接內含完全相同的成品。
    with tempfile.TemporaryDirectory(prefix='filmdevelop-canonical-',dir=ROOT/'build') as canonical_work:
        canonical = Path(canonical_work)/'FilmDevelop.app'
        run('ditto',app,canonical)
        if args.identity:
            sign_app(canonical,args.identity)
            archive = Path(canonical_work)/'notarize.zip'
            run('ditto','-c','-k','--sequesterRsrc','--keepParent',canonical,archive)
            notarize(archive,args.notary_profile,destination/'notary-app.json')
            staple(canonical)
            run('spctl','--assess','--type','execute','--verbose=2',canonical)
        for variant in variants:
            legacy = variant == 'legacy'
            prefix = 'legacy-' if legacy else ''
            name = (f"FilmYourPhoto-{version['version']}-build-{version['build']}-arm64.dmg" if legacy else
                    f"FilmDevelop-{version['version']}-build{version['build']}-macos-arm64.dmg")
            with tempfile.TemporaryDirectory(prefix='filmdevelop-package-',dir=ROOT/'build') as temporary:
                work = Path(temporary)
                payload = work/'payload'
                payload.mkdir()
                staged = payload/'FilmDevelop.app'
                if legacy:
                    resources = staged/'Contents/Resources'
                    (staged/'Contents/MacOS').mkdir(parents=True)
                    (resources/'Migration').mkdir(parents=True)
                    run('ditto',canonical,resources/'Migration/FilmDevelop.app')
                    shutil.copy2(bridge,staged/'Contents/MacOS/FilmDevelopGo')
                    shutil.copy2(canonical/'Contents/Resources/FilmDevelop.icns',resources/'FilmDevelop.icns')
                    (resources/'Updater').mkdir()
                    shutil.copy2(canonical/'Contents/Resources/Updater/install.sh',resources/'Updater/install.sh')
                    # 舊 Go 1243 的驗證器也需要標準引擎路徑；指向包內同一份引擎。
                    (resources/'Engine').symlink_to('Migration/FilmDevelop.app/Contents/Resources/Engine',target_is_directory=True)
                    staged_info = dict(info, CFBundleIdentifier='person.vader.PhotoStyleApp',
                                       FilmDevelopIdentityMigration=True, LSUIElement=True,
                                       LSMultipleInstancesProhibited=True)
                    (staged/'Contents/Info.plist').write_bytes(plistlib.dumps(staged_info))
                    # 不重簽內嵌標準 App，保留其相同簽章與公證票證。
                    options = ['--timestamp','--options','runtime'] if args.identity else []
                    for item in [staged/'Contents/MacOS/FilmDevelopGo',staged]:
                        run('codesign','--force',*options,'--sign',args.identity or '-',item)
                    run('codesign','--verify','--deep','--strict',staged)
                    if args.identity:
                        archive = work/'notarize.zip'
                        run('ditto','-c','-k','--sequesterRsrc','--keepParent',staged,archive)
                        notarize(archive,args.notary_profile,destination/'legacy-notary-app.json')
                        staple(staged)
                        run('spctl','--assess','--type','execute','--verbose=2',staged)
                else:
                    run('ditto',canonical,staged)
                privacy = audit(staged)
                (payload/'Applications').symlink_to('/Applications',target_is_directory=True)
                output = work/name
                run('hdiutil','create','-volname','FilmDevelop','-srcfolder',payload,'-format','UDZO',output)
                if args.identity:
                    run('codesign','--force','--timestamp','--sign',args.identity,output)
                    notarize(output,args.notary_profile,destination/(prefix+'notary-dmg.json'))
                    staple(output)
                    run('spctl','--assess','--type','open','--context','context:primary-signature','--verbose=2',output)
                run('hdiutil','verify',output)
                output.replace(destination/name)
            digest = hashlib.sha256()
            with (destination/name).open('rb') as file:
                for block in iter(lambda:file.read(1024*1024),b''):
                    digest.update(block)
            (destination/(prefix+'SHA256SUMS')).write_text(f'{digest.hexdigest()}  {name}\n')
            (destination/(prefix+'verification.json')).write_text(json.dumps({
                'version':version['version'],'build':version['build'],'asset':name,
                'variant':variant,'bundleIdentifier':('person.vader.PhotoStyleApp' if legacy else info['CFBundleIdentifier']),
                'identityMigration':legacy,'installedBundleIdentifier':info['CFBundleIdentifier'],
                'sha256':digest.hexdigest(),'developerIDSigned':bool(args.identity),
                'appleNotarized':bool(args.notary_profile),'stapled':bool(args.notary_profile),
                'privacyAudit':privacy
            },ensure_ascii=False,indent=2)+'\n')
            print(destination/name)


if __name__ == '__main__':
    main()
