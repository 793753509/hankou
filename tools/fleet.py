"""Render an original city fleet with 32 orthographic views and seated variants."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
from PIL import Image,ImageFont,ImageDraw
import json,subprocess
root=Path(__file__).resolve().parents[1]
out=root/'game/art'
work=root/'build/fleet'
specs=[
 ('双拼出租',4.34,1.8,10.9),('旅行轿车',4.34,1.8,11.6),('微型电车',2.96,1.54,9.4),
 ('双门跑车',4.31,1.84,14.8),('方顶越野',4.38,1.91,11.4),('双排皮卡',5.04,1.92,11.8),
 ('平顶面包',4.48,1.72,9.5),('通勤中巴',6.12,2.08,8.6),('厢式货车',5.46,1.99,8.1),
 ('急救车',4.98,1.94,11.2),('商务客车',4.86,1.87,10.4),('木材平板',5.38,1.97,8.8),
 ('红踏板',1.64,.53,7.7),('外卖电车',1.68,.59,7.5),('复古踏板',1.77,.57,8.8),
 ('整流跑摩',2.07,.63,14.1),('低座巡航',2.26,.68,11.8),('高脚越野',2.17,.61,11.4),
 ('弯梁摩托',1.97,.52,8.9),('长途拉力',2.23,.73,12.2),('短轴电驴',1.68,.50,7.0),
 ('街头裸车',2.03,.57,12.4),('长叉太子',2.52,.64,10.3),('货运两轮',2.05,.75,7.9)]
steps=32
def render(k):
    name,l,w,limit=specs[k]
    two=k>=12
    scale=.94 if two else .827
    dims,anchor=((144,144),(72,92)) if two else ((256,210),(128,128))
    stream=subprocess.check_output(list(map(str,[work/'fleet',k,l,w,steps])))
    n=dims[0]*dims[1]*4
    assert len(stream)==n*steps*(2 if two else 1)
    frames=[]
    for i in range(0,len(stream),n):
        im=Image.frombytes('RGBA',dims,stream[i:i+n])
        a,b,c,d=im.getbbox()
        if min(a,b,dims[0]-c,dims[1]-d)<1:raise ValueError((name,a,b,c,d))
        frames.append((im.crop((a,b,c,d)),a-anchor[0],b-anchor[1]))
    return dict(name=name,half=[round(l*scale*.5,3),round(w*scale*.5,3)],limit=limit,two=two,frames=[0]*len(frames)),frames
def main():
    work.mkdir(parents=True,exist_ok=True)
    subprocess.run(['c++','-O3','-std=c++17',str(root/'tools/fleet.cpp'),'-o',str(work/'fleet')],check=True)
    with ThreadPoolExecutor(max_workers=4) as t:result=list(t.map(render,range(len(specs))))
    meta=[r[0] for r in result]
    for sheet,start in enumerate([0,6,12,18]):
        images=[]
        for k in range(start,start+6):
            meta[k]['sheet']=sheet
            images.extend((k,i,*v) for i,v in enumerate(result[k][1]))
        atlas=Image.new('RGBA',(2048,2048))
        x=y=row=2
        for k,i,im,u,v in sorted(images,key=lambda item:-item[2].height):
            if x+im.width+2>atlas.width:x,y,row=2,y+row+4,0
            assert y+im.height+2<atlas.height
            meta[k]['frames'][i]=[x,y,im.width,im.height,u,v]
            atlas.paste(im,(x,y))
            x+=im.width+4;row=max(row,im.height)
        atlas.crop((0,0,atlas.width,((y+row+5)//4)*4)).save(out/f'fleet{sheet}.png')
        print(sheet,'rows',y+row,flush=True)
    (out/'fleet.json').write_text(json.dumps(dict(steps=steps,models=meta),separators=(',',':'),ensure_ascii=False))
    demo=Image.new('RGB',(4*306,6*172+72),'#101e27')
    pen=ImageDraw.Draw(demo)
    fontpath=root/'build/source.ttf' if (root/'build/source.ttf').exists() else out/'han.ttf'
    def font(n):return ImageFont.truetype(str(fontpath),n)
    pen.text((20,13),'江城夜行     /     汉口路上     ·     24 种可驾驶车辆',font=font(28),fill='#ffcd74')
    for k,(model,frames) in enumerate(result):
        x=306*(k%4);y=68+172*(k//4)
        pen.rectangle((x+6,y,x+298,y+165),'#23343e' if k<12 else '#19343a')
        pen.text((x+19,y+10),f'{k+1:02}   '+model['name'],font=font(17),fill='#eef6ea')
        for i,cx in ([(31,x+153)] if k<12 else [(31,x+83),(steps+17,x+217)]):
            im,_,_=frames[i]
            scale=min(272/im.width if k<12 else 129/im.width,121/im.height)
            im=im.resize((round(im.width*scale),round(im.height*scale)),Image.Resampling.NEAREST)
            demo.paste(im,(cx-im.width//2,y+99-im.height//2),im)
    demo.save(work/'Fleet.png')
if __name__=='__main__':main()
