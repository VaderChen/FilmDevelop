// 與 PhotoEmulsionExposureProcessor 的 Metal 晶體模型一致；p[8]、p[9] 為照片編號的低、高 16 位元。
vec4 field4(uint which, ivec2 q, int fw, int fh) {
    q=clamp(q,ivec2(0),ivec2(fw,fh)-1);
    return which==0?b[q.y*fw+q.x]:c[q.y*fw+q.x];
}
vec4 sample4(uint which, vec2 q, int fw, int fh) {
    ivec2 k=ivec2(floor(q)); vec2 f=floor((q-vec2(k))*256+.5)/256;
    return mix(mix(field4(which,k,fw,fh),field4(which,k+ivec2(1,0),fw,fh),f.x),
        mix(field4(which,k+ivec2(0,1),fw,fh),field4(which,k+ivec2(1,1),fw,fh),f.x),f.y);
}
vec4 linearA(vec2 q) {
    ivec2 k=ivec2(floor(q)); vec2 f=floor((q-vec2(k))*256+.5)/256;
    return mix(mix(sampleA(k),sampleA(k+ivec2(1,0)),f.x),
        mix(sampleA(k+ivec2(0,1)),sampleA(k+ivec2(1,1)),f.x),f.y);
}
uint eh(uint x) { x^=x>>16; x*=0x7feb352du; x^=x>>15; x*=0x846ca68bu; return x^(x>>16); }
float eu(uint x) { return (float(eh(x)>>8)+.5)/16777216.; }
uint cellSeed(ivec2 q,uint seed) { return eh(uint(q.x)*0x9e3779b9u ^ uint(q.y)*0x85ebca6bu ^ seed); }
int countPoisson(uint seed,float lambda) {
    float v=exp(-lambda),sum=v,u=eu(seed); int k=0;
    for(int j=1;j<20 && u>sum;++j) { v*=lambda/float(j);sum+=v;k=j; } return k;
}
vec4 canonicalSource(vec2 point, float scale) {
    return linearA(vec2(point.x*scale-.5,float(work.ah)-point.y*scale-.5));
}
vec3 crystalRadiance(vec2 point) { return max(straight(canonicalSource(point/p[4],p[5])),vec3(0)); }
// 快、中、慢三層的粒徑倍率（面積比 3:1:1/3）及隨曝光改變的捕光倍率；與 Swift sublayer、
// C++ EmulsionSettings 相同。p[6] 為分層強度，0 時沿用原本單一粒徑的算式。
float layerDiameter(uint layer) { return layer==1?1.:pow(3.,layer==0?p[6]*.5:-p[6]*.5); }
float layerCapture(uint layer,vec3 incident) {
    if(layer==1) return 1.;
    float t=clamp((log2(max(dot(incident,W),1e-6)/.18)+4)/8,0,1);
    return mix(1.,layer==0?1.8-1.6*t:.2+1.6*t,p[7]>0?p[6]*(1-p[7]):p[6]);
}
vec3 layerDepth(uint layer) {
    vec3 tau=mix(vec3(.70),layer==0?vec3(.25,.5,1.35):(layer==1?vec3(.5,1.35,.25):vec3(1.35,.25,.5)),p[2]);
    // p[7] 為三個感色層各自獨立的程度，見 PhotoFilmGrain.swift。
    return p[7]>0?mix(tau,layer==0?vec3(0,0,2.1):(layer==1?vec3(0,2.1,0):vec3(2.1,0,0)),p[7]):tau;
}
// 平坦場平均吸收率之比，讓分層不改變平均亮度。
vec3 layerGain(vec3 incident) {
    const float mu=1.2*2.598076211*(.25*.25+.25*.35+.35*.35)/3; vec3 uniformField=vec3(0),layered=vec3(0);
    for(uint layer=0;layer<3;++layer) {
        vec3 tau=layerDepth(layer);
        uniformField+=mu*(exp(-tau)-1); layered+=mu*(exp(-tau*layerCapture(layer,incident))-1);
    }
    return (1-exp(uniformField))/(1-exp(layered));
}
vec4 capture(vec2 coord) {
    vec2 point=coord*p[4]; vec4 original=canonicalSource(coord,p[5]);
    if(!(original.a>0)) return vec4(0);
    vec3 incident=max(straight(original),vec3(0)),total=vec3(0); float opacity=0; bool layered=p[6]>0;
    vec3 spacings=vec3(3.6*p[0]),speeds=vec3(1);
    // 晶體外接圓半徑的上限（以格距計）。碰不到的格子與晶體只會加零，因此不走訪。
    float widest=.35*1.0001*(p[3]>.0001?exp(p[3])/sqrt(sinh(2*p[3])/(2*p[3])):1.);
    if(layered) for(uint layer=0;layer<3;++layer) { spacings[layer]*=layerDiameter(layer);speeds[layer]=layerCapture(layer,incident); }
    for(int sub=0;sub<4;++sub) {
        vec2 q=point+vec2((sub&1)!=0?.25:-.25,(sub&2)!=0?.25:-.25)*p[4];
        vec3 remaining=incident; float throughput=1;
        for(uint layer=0;layer<3;++layer) {
            float spacing=spacings[layer]; uint seed=(uint(p[8])|(uint(p[9])<<16))^(0x243f6a88u+layer*0x9e3779b9u); ivec2 cell=ivec2(floor(q/spacing));
            float hits=0,reach=widest*spacing+p[4]*.01; vec3 footprint=vec3(0);
            ivec2 lo=max(cell-1,ivec2(floor((q-reach)/spacing))),hi=min(cell+1,ivec2(floor((q+reach)/spacing)));
            for(int cy=lo.y;cy<=hi.y;++cy) for(int cx=lo.x;cx<=hi.x;++cx) {
                ivec2 candidate=ivec2(cx,cy); uint key=cellSeed(candidate,seed);
                float group=eu(cellSeed(ivec2(floor(vec2(candidate)/5)),seed));
                int count=countPoisson(key,mix(1.2,.9+.6*group,p[1]));
                for(int j=0;j<count;++j) {
                    uint h=eh(key^uint(j+1)*0x63d83595u);
                    vec2 center=(vec2(candidate)+vec2(eu(h),eu(h^0xa511e9b3u)))*spacing;
                    vec2 d=q-center; if(dot(d,d)>reach*reach) continue;
                    float radius=(.25+.10*eu(h^0x3c6ef372u))*spacing;
                    if(p[3]>.0001) radius*=exp(p[3]*(2*eu(h^0x91e10da5u)-1))/sqrt(sinh(2*p[3])/(2*p[3]));
                    float angle=6.2831853*eu(h^0xbb67ae85u),cs=cos(angle),sn=sin(angle);
                    d=vec2(cs*d.x+sn*d.y,-sn*d.x+cs*d.y);
                    float edge=max(abs(d.x),max(abs(.5*d.x+.8660254*d.y),abs(-.5*d.x+.8660254*d.y)));
                    if(edge<=.8660254*radius) {
                        footprint+=(crystalRadiance(center)+crystalRadiance(center+vec2(radius*.5,0))+crystalRadiance(center-vec2(radius*.5,0)))/3;
                        hits+=1;
                    }
                }
            }
            vec3 tau=layerDepth(layer);
            throughput*=exp(-.70*hits);
            vec3 capacity=hits>0?footprint/hits:vec3(0);
            remaining-=min(remaining,capacity)*(1-exp(-tau*(layered?hits*speeds[layer]:hits)));
        }
        total+=incident-remaining; opacity+=1-throughput;
    }
    if(layered) total*=layerGain(incident);
    return vec4(total*(.25*original.a),opacity*(.25*original.a));
}
bool optics(uint i,uint x,uint y) {
    vec2 coord=vec2(float(x)+.5,float(work.height-y)-.5);
    if(work.op==26) {
        dst[i]=linearA((vec2(x,y)+.5)*vec2(work.aw,work.ah)/vec2(work.width,work.height)-.5);return true;
    }
    if(work.op==30) { dst[i]=capture(coord);return true; }
    if(work.op==31) {
        vec4 source=canonicalSource(coord,p[0]);
        float luma=dot(max(straight(source),vec3(0)),W),gate=smoothGate(p[2],p[2]+.25,luma);
        vec3 reflectance=p[4]>0?vec3(min(1,.65*exp(.5-p[3]))):min(vec3(1),vec3(.65,.16,.035)*exp(-vec3(1,1.8,2.5)*(p[3]-.5)));
        dst[i]=vec4(max(source.rgb-b[i].rgb,vec3(0))*reflectance*(p[1]*gate),source.a);return true;
    }
    if(work.op==35) { dst[i]=sampleA(ivec2(x,y+work.ah-work.height));return true; }
    if(work.op==90) { dst[i]=vec4(max(a[i].rgb*p[0]+b[i].rgb*p[1]+c[i].rgb*p[2],vec3(p[3])),a[i].a);return true; }
    if(work.op==91) {
        vec4 px=a[i];float coverage=px.a>0?clamp(b[i].a/px.a,0,1)/p[0]:0;vec3 color=straight(px);
        float grain=c[i].a*.35/max(1,max(color.r,max(color.g,color.b)));
        vec3 contrast=p[2]>0?min(grain*pv(3),vec3(1)):vec3(grain);
        dst[i]=vec4(mix(px.rgb,b[i].rgb/p[0],contrast)+c[i].rgb*mix(coverage,mix(1,coverage,grain),p[1]),px.a);return true;
    }
    // 原廠清晰度，與 film_optics.cpp 的 measured_sharpness 同步：窄核與鄰接亮度寫入一張，寬核寫入另一張。
    // 顯影中途的第二次曝光；a 為第一次曝光，b 為擴散到周圍的光。
    if(work.op==110) {
        vec4 s=a[i],n=b[i];const vec3 w=vec3(.2126729,.7151522,.0721750);
        float own=dot(s.rgb,w)/max(s.a,1e-20),level=max(mix(own,dot(n.rgb,w)/max(n.a,.0001),p[3]),0);
        dst[i]=s.a>0?vec4(s.rgb+vec3(p[0]*exp(-pow(level/p[1],p[2]))*s.a),s.a):vec4(0);return true;
    }
    if(work.op==111) {
        vec4 s=a[i];vec2 q=(vec2(float(x)+.5,float(work.height)-float(y)-.5)-vec2(p[3],p[4]))*p[7],n=vec2(p[5],p[6]);
        float deep=max(dot(q,n),0),along=q.y*n.x-q.x*n.y,level=0;
        for(int k=11;k<27;k+=4) {
            float opening=p[k+1]*p[8],wide=opening+p[10]*deep,aside=(along-p[k]*p[8]-p[k+3]*deep)/wide;
            level+=p[k+2]*opening/wide*exp(-.5*aside*aside);
        }
        dst[i]=vec4(s.rgb+pv(0)*(level*exp(-deep/p[9])*s.a),s.a);return true;
    }
    if(work.op==93) {
        int narrow=int(p[0]),wide=int(p[1]),spread=7+4*(narrow+1);
        precise vec4 core=vec4(a[i].rgb,dot(a[i].rgb,W))*vec4(pv(7),p[10]);
        precise vec3 soft=a[i].rgb*pv(spread);
        for(int k=1;k<=max(narrow,wide);++k) {
            vec3 pair=sampleA(ivec2(int(x)-k,y)).rgb+sampleA(ivec2(int(x)+k,y)).rgb;
            if(k<=narrow) core+=vec4(pair,dot(pair,W))*vec4(pv(7+4*k),p[10+4*k]);
            if(k<=wide) soft+=pair*pv(spread+3*k);
        }
        dst[i]=core;dst2[i]=vec4(soft,1);return true;
    }
    if(work.op==94) {
        int narrow=int(p[0]),wide=int(p[1]),spread=7+4*(narrow+1),column=int(i)-int(y)*int(work.width),last=int(work.height)-1;
        precise vec4 core=b[i]*vec4(pv(7),p[10]);
        precise vec3 soft=c[i].rgb*pv(spread);
        for(int k=1;k<=max(narrow,wide);++k) {
            int above=max(int(y)-k,0)*int(work.width)+column,below=min(int(y)+k,last)*int(work.width)+column;
            if(k<=narrow) core+=(b[above]+b[below])*vec4(pv(7+4*k),p[10+4*k]);
            if(k<=wide) soft+=(c[above].rgb+c[below].rgb)*pv(spread+3*k);
        }
        vec3 optical=mix(soft,core.rgb,pv(4));
        float ratio=clamp((max(dot(optical,W),0)+1e-4)/(max(core.a,0)+1e-4),.2,5);
        dst[i]=vec4(mix(a[i].rgb,optical*pow(ratio,p[2]),p[3]),a[i].a);return true;
    }
    if(work.op<21 || work.op>33) return false;
    vec4 px=a[i],result=px;
    if(work.op==21) result=vec4(px.r,b[i].g,c[i].b,1);
    else if(work.op==22) result=vec4(mix(px.rgb,b[i].rgb,p[0]),px.a);
    else if(work.op==23) result=vec4(vec3(max(dot(max(straight(px),vec3(0)),W)-p[0],0)*px.a),1);
    else if(work.op==24) result=vec4(px.rgb+max(c[i].r-b[i].r-1e-6,0)*p[0]*px.a,px.a);
    else if(work.op==25) {
        float z=log2(max(dot(straight(px),W),1e-6)/.18),n=z/(z<0?.65:1.35);
        vec3 v=vec3(1-smoothGate(-1.55,0,z),exp2(-.5*n*n),smoothGate(.55,2.55,z));
        result=vec4(px.a>0?v/max(dot(v,vec3(1)),.0001):vec3(0),1);
    } else if(work.op==27) result=vec4(px.rgb*px.rgb,1);
    else if(work.op==28) {
        vec3 variance=max(b[i].rgb-px.rgb*px.rgb,vec3(0)),slope=variance/(variance+p[0]);
        result=vec4(slope,1);dst2[i]=vec4(px.rgb*(1-slope),1);
    } else if(work.op==29) {
        vec2 pos=(vec2(x,y)+.5)*vec2(p[0],p[1])/vec2(work.width,work.height)-.5;
        result=vec4(px.rgb*sample4(0,pos,int(p[0]),int(p[1])).rgb+sample4(1,pos,int(p[0]),int(p[1])).rgb,1);
    } else if(work.op==32) {
        vec3 weights=max(b[i].rgb,vec3(0));result=vec4(px.rgb,dot(weights,pv(0))/max(dot(weights,vec3(1)),1e-6));
    } else if(work.op==33) {
        float fraction=px.a>0?clamp(b[i].a/px.a,0,1):0;vec3 color=straight(px);
        float peak=max(color.r,max(color.g,color.b));
        float grain=c[i].a*.35/max(1,peak);
        result=vec4(mix(px.rgb,b[i].rgb/p[0],p[1]>0?min(grain*pv(2),vec3(1)):vec3(grain))+c[i].rgb*fraction/p[0],px.a);
    }
    dst[i]=result;return true;
}
