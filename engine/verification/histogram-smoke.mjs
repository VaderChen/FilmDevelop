// 直方圖的縮放：尖峰不得把其餘亮度壓扁，只有少數顏色的圖維持原本比例。
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const source=readFileSync(new URL('../../PhotoStyleApp/Web/app.js',import.meta.url),'utf8');
const scale=new Function(source.match(/  function histogramScale\(channels\) \{[\s\S]*?\n  \}\n/)[0]+'return histogramScale;')();
const rgb=fill=>[0,1,2].map(()=>{const bins=new Uint32Array(256);fill(bins);return bins;});
const hill=bins=>{for(let x=0;x<256;x++)bins[x]=Math.round(1000*Math.exp(-(((x-120)/40)**2)));};
const smooth=scale(rgb(hill)),spiked=scale(rgb(bins=>{hill(bins);bins[0]=8000;bins[255]=20000;}));
assert(Math.abs(smooth-1000)<=1,'沒有尖峰時以最高的一格縮放');
assert(Math.abs(spiked-1000)<200,'純黑與純白的尖峰不影響其餘亮度的高度');
assert.equal(scale(rgb(bins=>{bins[10]=500;bins[200]=100;})),500,'只有兩種顏色時維持比例');
assert.equal(scale(rgb(()=>{})),1,'沒有像素時不得除以零');
console.log('直方圖縮放通過');
