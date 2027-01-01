#!/usr/bin/env python3
"""驗證 Go／原生契約、既有配方保留、真實渲染和錯誤發布邊界。"""
import argparse
import copy
import hashlib
import json
from pathlib import Path
import struct
import subprocess
import tempfile

root = Path(__file__).resolve().parents[2]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--engine', type=Path, default=root/'build/engine-macos/FilmDevelopEngine.app/Contents/MacOS/filmdevelop-engine')
args = parser.parse_args()
worker = args.engine.resolve()
cli = root/'build/filmdevelop'
subprocess.run(['go','-C',str(root/'desktop'),'build','-o',str(cli),'./cmd/filmdevelop'],check=True)
run = Path(tempfile.mkdtemp(prefix='engine-smoke-',dir=root/'build'))
results = []
comparator = root/'build/engine-compare-images'
subprocess.run(['xcrun','swiftc',str(root/'engine/verification/compare-images.swift'),'-o',str(comparator)],check=True)

def native(method, payload):
    request={'version':1,'id':'smoke','method':method,'payload':payload}
    p=subprocess.run([str(worker)],input=json.dumps(request),capture_output=True,text=True,timeout=90)
    replies=[json.loads(line) for line in p.stdout.splitlines()]
    assert replies and replies[-1]['kind']=='result', (p.stderr,replies[-1:] or p.stdout)
    assert p.returncode==0
    assert all(r['id']=='smoke' and r['version']==1 for r in replies)
    return replies[-1]['payload']

def host(method, payload):
    path=run/'host-request.json';path.write_text(json.dumps(payload))
    return json.loads(subprocess.check_output([str(cli),'-engine',str(worker),'-method',method,'-request',str(path)],text=True))

catalog=host('catalog',None)
reference_catalog=json.loads((root/'desktop/internal/recipes/catalog.json').read_text())
assert {s['id'] for s in catalog['styles']}=={s['id'] for s in reference_catalog['styles']}
recipes={s['id']:{'version':1,'style':s['id'],'adjustment':s['adjustment'],'repairPatches':[],'detectSubject':False} for s in catalog['styles']}
for name, recipe in recipes.items():
    assert host('normalizeRecipe',recipe)==recipe, name
results.append({'case':f"{len(recipes)} 個預設與相容配方往返",'passed':True})
# 同一份實際配方經由 Go → C++ → Go 往返；不將序列化冒充 C++ 渲染。
subprocess.run(['cmake','-S',str(root/'engine/cpp'),'-B',str(root/'build/engine-contract-macos'),'-G','Ninja'],check=True,stdout=subprocess.DEVNULL)
subprocess.run(['cmake','--build',str(root/'build/engine-contract-macos')],check=True,stdout=subprocess.DEVNULL)
fixture=run/'recipe-fixture.json';fixture.write_text(json.dumps(recipes['filmPortra400']))
response=subprocess.check_output([str(cli),'-native','-engine',str(root/'build/engine-contract-macos/filmdevelop-contract-smoke'),'-method','normalizeRecipe','-request',str(fixture)],text=True)
# 選用欄位寫成 null 與省略同義；C++ 一律輸出 null，Go 則省略。
drop_null=lambda recipe:{k:v for k,v in recipe.items() if v is not None}
assert drop_null(json.loads(response))==drop_null(recipes['filmPortra400'])
results.append({'case':'實際配方 Go／C++ 契約往返','passed':True})

# 非對稱、非正方形來源可暴露方向、裁切及通道錯誤。
w,h=97,65
stride=(w*3+3)//4*4
pixels=bytearray()
for y in range(h):
    row=b''.join(bytes(((x*7+y*3)%256,(y*11+x)%256,(x*3+y*5)%256)) for x in range(w))
    pixels.extend(row+b'\0'*(stride-len(row)))
bmp=b'BM'+struct.pack('<IHHI',54+len(pixels),0,0,54)+struct.pack('<IiiHHIIiiII',40,w,h,1,24,0,len(pixels),2835,2835,0,0)+pixels
source=run/'來源照片.bmp';source.write_bytes(bmp)
original_hash=hashlib.sha256(bmp).hexdigest()

def make_job(recipe,path,backend='system',fmt='png',depth=16):
    return {'input':{'path':str(source),'rawDecoder':'system','lensCorrection':True},
      'output':{'path':str(path),'format':fmt,'bitDepth':depth,'colorSpace':'sRGB','quality':.95,'maxPixel':0,'webPLossless':False,'tiffCompression':1},
      'recipe':recipe,'computeBackend':backend,'preview':False,'previewMaxPixel':1024}

def go_job(job,name,success=True):
    path=run/(name+'.json');path.write_text(json.dumps(job))
    p=subprocess.run([str(cli),'-engine',str(worker),'-method','render','-request',str(path)],capture_output=True,text=True,timeout=90)
    assert (p.returncode==0)==success, (name,p.stdout,p.stderr)
    return p

variants=[('original',recipes['original'],'system','png',16),('portra',recipes['filmPortra400'],'system','png',16),
          ('vulkan',recipes['filmPortra400'],'vulkan','png',16),('bw',recipes['filmHP5'],'system','png',16),
          ('hidden-camera',recipes['gr3-sky-orange'],'system','png',16)]
edited=host('editRecipe',{'recipe':recipes['filmPortra400'],'changes':[
    {'key':'exposure','value':12},{'key':'hdrAmount','value':20},
    {'cropValues':{'cropAspectRatio':'oneOne','cropRotation':8,'cropScale':80}},
    {'key':'developerContrast','value':1.2},{'key':'printExposure','value':3}]})
assert edited['adjustment']['exposure']==12 and edited['adjustment']['hdrToneCurve'] is not None
tone=host('editRecipe',{'recipe':recipes['original'],'changes':[{'key':'shadowPlanBaseTone','value':15.5}]})
assert tone['adjustment']['sourceToneZones']['shadows']['base_tone']==16
assert host('projectRecipes',{'original':tone})['original']['sourceToneZones']['shadows']['baseTone']==16
results.append({'case':'共用驗證與分區配方語意','passed':True})
variants.append(('composite',edited,'system','png',16))
for fmt,depth in [('jpeg',8),('webp',8),('tiff',16),('png',8)]:
    variants.append((fmt,recipes['original'],'system',fmt,depth))
for name,recipe,backend,fmt,depth in variants:
    job=make_job(recipe,run/(name+'-go.'+fmt),backend,fmt,depth)
    p=go_job(job,name)
    direct=copy.deepcopy(job);direct['output']['path']=str(run/(name+'-native.'+fmt))
    # 宿主替新選用的底片附上照片編號（檔案末 32 KB 雜湊的前 4 位元組）；直接呼叫引擎時須帶同一個，顆粒排列才相同。
    if recipe['adjustment']['filmEffects'].get('frame_variation',0)>0:
        direct['input']['frameSeed']=max(int.from_bytes(hashlib.sha256(bmp[-32768:]).digest()[:4],'big'),1)
    expected=native('render',direct)
    actual=json.loads(p.stdout)
    assert actual.pop('bytes')==Path(job['output']['path']).stat().st_size
    assert expected.pop('bytes')==Path(direct['output']['path']).stat().st_size
    assert actual==expected, (name,actual,expected)
    comparison=json.loads(subprocess.check_output([str(comparator),job['output']['path'],direct['output']['path']]))
    # 相同原生 GPU 路徑的獨立程序在浮點量化邊界可差 1 階；不容許可見像素漂移。
    tolerance=2/65535 if depth==16 else 1/255
    assert comparison['maxError']<=tolerance, (name,comparison)
    results.append({'case':name,'passed':True,'pixelComparison':comparison,'tolerance':tolerance,
                    'byteIdentical':Path(job['output']['path']).read_bytes()==Path(direct['output']['path']).read_bytes()})

# 裁切框落在像素中間時，最外一列不得變成半透明的暗線；均勻影像的成品必須處處相同。
flat=run/'flat.bmp'; fw,fh=301,203; row=b'\x8c'*(fw*3); row+=b'\0'*(-len(row)%4)
flat.write_bytes(b'BM'+struct.pack('<IHHI',54+len(row)*fh,0,0,54)+struct.pack('<IiiHHIIiiII',40,fw,fh,1,24,0,len(row)*fh,2835,2835,0,0)+row*fh)
for name,crop in [('resized',{}),('fourThree',{'cropAspectRatio':'fourThree','cropScale':77}),('free',{'cropAspectRatio':'free','cropWidth':71,'cropHeight':53,'cropHorizontalPosition':13,'cropRotation':-17})]:
    recipe=copy.deepcopy(recipes['original']); recipe['adjustment'].update(crop)
    job=make_job(recipe,run/('crop-'+name+'.tiff'),fmt='tiff'); job['input']['path']=str(flat); job['output']['tiffCompression']=1
    if name=='resized': job['output']['maxPixel']=100  # 203 列縮成 67.4 列，邊緣不能整除
    native('render',job)
    data=Path(job['output']['path']).read_bytes(); order='<' if data[:2]==b'II' else '>'; start=struct.unpack(order+'I',data[4:8])[0]; tags={}
    for i in range(struct.unpack(order+'H',data[start:start+2])[0]):
        tag,kind,count=struct.unpack(order+'HHI',data[start+2+12*i:start+10+12*i]); size={3:2,4:4}.get(kind,0)*count
        at=start+10+12*i if size<=4 else struct.unpack(order+'I',data[start+10+12*i:start+14+12*i])[0]
        if size: tags[tag]=struct.unpack(order+{3:'H',4:'I'}[kind]*count,data[at:at+size])
    samples=struct.unpack(order+'%dH'%(sum(tags[279])//2),b''.join(data[a:a+n] for a,n in zip(tags[273],tags[279]))); channels=tags[277][0]
    assert all(max(samples[c::channels])-min(samples[c::channels])<=2 for c in range(channels)), ('裁切邊緣出現半透明像素',name)
results.append({'case':'裁切與縮小的邊緣完整','passed':True})

# 外框只能加在照片四周；照片本身必須與不加外框時逐像素相同，不得因邊框寬度帶小數而重新取樣變糊。
framed={}
for enabled in (False,True):
    recipe=copy.deepcopy(recipes['original']); recipe['adjustment'].update({'frameEnabled':enabled,'frameStyle':'whitePaperThin'})
    path=run/('frame-%d.bmp'%enabled); job=make_job(recipe,run/('frame-%d.png'%enabled),depth=8); native('render',job)
    subprocess.run(['/usr/bin/sips','-s','format','bmp',job['output']['path'],'--out',str(path)],check=True,capture_output=True)
    data=path.read_bytes(); start=struct.unpack('<I',data[10:14])[0]; width,height=struct.unpack('<ii',data[18:26]); size=struct.unpack('<H',data[28:30])[0]//8
    stride=(width*size+3)//4*4; lines=[data[start+y*stride:start+y*stride+width*size] for y in range(abs(height))]
    framed[enabled]=(width,abs(height),size,lines if height<0 else lines[::-1])
(iw,ih,size,plain),(fw,fh,_,border)=framed[False],framed[True]; left,top=(fw-iw)//2,(fh-ih)//2
assert left>0 and [line[left*size:(left+iw)*size] for line in border[top:top+ih]]==plain, '外框改變了照片內容'
results.append({'case':'外框不改變照片內容','passed':True})

def bitmap(name,recipe,origin):
    """輸出成 8 位元並讀回；傳回寬、高與取像素的函式（左上為原點，紅綠藍）。"""
    job=make_job(recipe,run/(name+'.png'),depth=8); job['input']['path']=str(origin); native('render',job); path=run/(name+'.bmp')
    subprocess.run(['/usr/bin/sips','-s','format','bmp',job['output']['path'],'--out',str(path)],check=True,capture_output=True)
    data=path.read_bytes(); start=struct.unpack('<I',data[10:14])[0]; width,height=struct.unpack('<ii',data[18:26]); size=struct.unpack('<H',data[28:30])[0]//8; stride=(width*size+3)//4*4
    def pixel(x,y):
        at=start+(y if height<0 else height-1-y)*stride+x*size; return data[at+2],data[at+1],data[at]
    return width,abs(height),pixel

# 拉直照片時不得變糊：週期 5 像素的細條紋轉 2 度後，明暗差仍要接近原來的樣子。
import math
stripes=run/'stripes.bmp'; fw,fh=301,203; row=b''.join(bytes([round(128+60*math.sin(2*math.pi*x/5))])*3 for x in range(fw)); row+=b'\0'*(-len(row)%4)
stripes.write_bytes(b'BM'+struct.pack('<IHHI',54+len(row)*fh,0,0,54)+struct.pack('<IiiHHIIiiII',40,fw,fh,1,24,0,len(row)*fh,2835,2835,0,0)+row*fh)
contrast=[]
for angle in (0,2):
    recipe=copy.deepcopy(recipes['original']); recipe['adjustment']['cropRotation']=angle; recipe['adjustment']['filmEffects']['effects_revision']=2
    width,height,pixel=bitmap('stripes-%d'%angle,recipe,stripes); values=[pixel(x,y)[1] for y in range(height//2-20,height//2+20) for x in range(width//2-50,width//2+50)]
    mean=sum(values)/len(values); contrast.append((sum((v-mean)**2 for v in values)/len(values))**.5)
assert contrast[1]>.9*contrast[0], ('拉直後細節變糊',contrast)
results.append({'case':'拉直保留細節','passed':True,'contrast':contrast})

# 漏光由指定的邊緣進來：彩色負片偏紅、黑白片不帶顏色，另一側不變。
for style in ('filmPortra400','filmTriX400'):
    leaked=[]
    for amount in (0,60):
        recipe=copy.deepcopy(recipes[style]); recipe['adjustment']['grain']=0
        recipe=host('editRecipe',{'recipe':recipe,'changes':[{'key':'lightLeak','value':amount},{'key':'lightLeakSpread','value':10}]}) if amount else recipe
        width,height,pixel=bitmap('leak-%s-%d'%(style,amount),recipe,flat); leaked.append((pixel(width-2,height//2),pixel(2,height//2)))
    (edge,far),(bright,still)=leaked
    assert max(abs(a-b) for a,b in zip(far,still))<=1 and bright[0]-edge[0]>15, (style,leaked)
    assert (bright[0]-bright[2]>30) if style=='filmPortra400' else abs(bright[0]-bright[2])<=abs(edge[0]-edge[2])+2, (style,leaked)
results.append({'case':'漏光的位置與顏色','passed':True})

for key,value in [('version',99),('unknownAdjustment',1)]:
    recipe=copy.deepcopy(recipes['original'])
    if key=='version': recipe['version']=value
    else: recipe['adjustment'][key]=value
    target=run/(key+'.png');go_job(make_job(recipe,target),key,False);assert not target.exists()
    results.append({'case':'拒絕 '+key,'passed':True})
target=run/'existing.png';target.write_bytes('不可覆蓋'.encode())
go_job(make_job(recipes['original'],target),'existing',False);assert target.read_bytes()=='不可覆蓋'.encode()
assert hashlib.sha256(source.read_bytes()).hexdigest()==original_hash
assert not list(run.glob('.filmdevelop-work-*'))
results.append({'case':'原圖、既有成品及暫存生命週期','passed':True})
report={'passed':True,'scope':'Go 宿主與直接 Swift 完整入口的像素一致性；非 Windows 演算法驗收','cases':results}
(run/'report.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
print(json.dumps({'passed':True,'cases':len(results),'report':str(run/'report.json')},ensure_ascii=False))
