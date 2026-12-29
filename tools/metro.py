"""Hand-laid three-town terrain, streets, plots and an isometric miniature.
Coordinates in metres. One 24:12 surface feeds both the street and the atlas.
The road atlas, vehicle speed, navigation and the pause map share this file.
"""
import math,json,random
from math import sin,cos,pi,hypot,ceil
from PIL import Image, ImageDraw,ImageFont,ImageEnhance
import boulevard
import suspension
import canopy
from parcels import PLAN,develop,check_alignment
from fleet import root,out
import numpy as np
import waterside
from architecture import WALLS, shift
rng=random.Random(11917)
B=(-273,-183,469,393)
HILLS=[(-195,163,53,36,8.1),(-131,169,38,26,4.4),(132,157,50,40,9.8),(163,127,29,33,4.8),(-249,-134,22,27,4.6),(-39,-111,29,26,3.8)]
def height(x,y):
    return sum(h*.5*(1+cos(q*pi)) for a,b,w,d,h in HILLS if abs(x-a)<w and abs(y-b)<d and (q:=hypot((x-a)/w,(y-b)/d))<1)
# Straight tangents between intersections, short radiused returns only at a real bend.
def arc(points,r=7):
    res=[points[0]]
    for (ax,ay),(x,y),(bx,by) in zip(points,points[1:],points[2:]):
        s=min(r,hypot(x-ax,y-ay)*.4,hypot(x-bx,y-by)*.4)
        u=s/hypot(x-ax,y-ay);v=s/hypot(x-bx,y-by)
        for j in range(13):
            t=j/12
            res.append((x+u*(ax-x)*(1-t)**2+v*(bx-x)*t*t,y+u*(ay-y)*(1-t)**2+v*(by-y)*t*t))
    return res+[points[-1]]
def line(points,r=7):
    p=arc(points,r)
    path=[p[0]]
    for a,b in zip(p,p[1:]):
        n=max(1,ceil(hypot(a[0]-b[0],a[1]-b[1])/.5))
        path.extend((a[0]+(b[0]-a[0])*i/n,a[1]+(b[1]-a[1])*i/n) for i in range(1,n+1))
    row=[];s=0
    for i,(x,y) in enumerate(path):
        a,b=path[max(0,i-1)],path[min(i+1,len(path)-1)]
        s+=hypot(x-a[0],y-a[1])
        d=hypot(b[0]-a[0],b[1]-a[1])
        row.append((x,y,(a[1]-b[1])/d,(b[0]-a[0])/d,s))
    return row
ROADS=[]
def street(name,w,pts,r=7):
    ROADS.append((name,w,line(pts,r)))
# Ring, radial boulevards, outlying neighbourhoods
street('解放大道',7.6,[(-273,22),(-216,22),(-169,-1),(-132,-13),(-82,-13),(-60,10.2),(62,10.2)],14)
street('西北湖岸',5.8,[(-246,22),(-246,-22),(-213,-87),(-203,-128),(-179,-151),(-123,-151),(-85,-132),(-70,-89),(-101,-48),(-155,-35),(-205,-45),(-233,-26),(-246,-22)],17)
street('云杉西路',4.4,[(-273,-38),(-242,-38),(-216,-92),(-222,-157),(-190,-169),(-96,-169),(-74,-149),(-33,-148)],10)
street('金银湖路',5.4,[(-195,-183),(-195,-149),(-209.3,-102)])
street('环城北路',7.3,[(-273,54),(-223,54),(-180,29),(-122,29),(-56,-51),(-56,-98),(-76,-147),(-76,-183)],16)
street('发展大道',6.4,[(-105,158),(-105,72),(-88,50),(-56,31.8),(-14,31.8),(16,29.6),(59.71,29.6)],9)
street('硚口横街',5.3,[(-265,67),(-203,91),(-124,91),(-105,101),(-57,101),(-28,119)],12)
street('硚口直街',4.9,[(-206.9,-41.8),(-208,18),(-183,61),(-183,91)])
street('汉西路',5.4,[(-156,-36.8),(-156,71),(-183,95)],11)
street('码头货运路',6.4,[(-115,-45),(-115,24),(-128,47),(-128,91)])
street('西直街',5.4,[(-102.6,-50.4),(-73,-24),(-12,-24),(10,-22.5),(32,-23.4),(59.71,-23.4)],10)
street('粮店后巷',3.4,[(-90.3,53.4),(-93,47),(-93,15),(-73,-3.6),(-21,-3.6),(-14,-1.48),(-9,-1.48),(-3,-3.4),(9,-3.4),(18,-4.12),(38,-4.12),(59.71,-3.6)],4)
street('崇仁横街',3.7,[(-87,102),(-87,73),(-76,52.9),(-57,52.9),(-35,50.5),(-15,50.5),(5,53.5),(16,53.5),(30,50.3),(44,43),(59.71,43)],8)
street('中山大道',6.2,[(-5,-183),(-5,-98),(-34.5,-65),(-34.5,-22),(-32.6,3),(-32.8,9),(-34.5,17),(-34.5,107),(-29,117),(-29,159),(-19,210)],11)
street('花园路',4.9,[(47,-183),(49,-143),(42,-97),(14.5,-68),(14.5,-21.5),(7,-15.2),(7,-3.4)],3.3)
street('民生南路',3.62,[(13.2,-3.7),(13.2,26.5),(15.64,41),(15.64,63),(6,90),(6,100.3)],5)
street('青岛路',4.1,[(12,-159),(12,-103),(30,-75),(30,88),(-5,106),(-34,106)])
street('江滩大道',4.6,[(60,-183),(80,-130),(59.71,-73),(59.71,85),(31,116),(31,153),(17,210)],14)
street('机场南路',5.9,[(-56,-95),(-33,-148),(-15,-160),(56,-160),(77,-140)],9)
street('建设大道',4.8,[(-87.4,-129.9),(-33,-148),(-5,-128),(46,-128),(76,-119)])
street('天兴桥',8.1,[(-77.3,-80),(-50,-78),(-19,-82),(137,-82),(196,-121)],16)
street('江汉一桥',6.5,[(62,10.2),(131,10.2),(151,35),(166,37)])
# Neighbourhood connectors follow the market squares, workshops and quays.
street('里份直街',3.56,[(-14,-81.5),(-14,-56),(-18.5,-43),(-18.5,-23),(-17.74,6),(-18.5,32),(-18.5,60),(-27,79),(-34.5,84)])
street('沿江支路',3.28,[(46,-82),(46,-61),(44.76,-40),(44.76,-17),(46.3,23.6),(43.3,34.7),(41.7,64),(31,81),(28.4,87.1)])
street('保华街',3.62,[(-60.2,-48.1),(-35,-43),(-18.5,-43),(-4,-48),(14.5,-48),(30,-45),(44.9,-55),(59.71,-60)])
street('利济北路',4.28,[(-63.8,-41.8),(-51,-24),(-51,4),(-55,31.8),(-68,52.9)])
street('后湖支路',3.2,[(-14,-63.6),(2,-63.6),(14.5,-66)],4)
street('武胜横路',3.86,[(-87,73),(-65,71),(-45,66),(-34.5,67),(-18.5,69),(6,69),(30,70),(46,65),(59.71,65)],9)
street('小学斜巷',3.16,[(-34.4,-24),(-18.1,-6.1)])
street('花市联络道',3.16,[(-18.5,31.8),(-3.96,22.21),(-1.4,14.51),(3.55,10.2)],4)
street('河埠斜街',3.4,[(45.68,10.2),(59.71,29.6)])
street('戏院斜街',3.07,[(-14.7,-24),(7,-15.4)])
street('南园斜街',3.08,[(13.2,16.03),(30,29.6)])
street('硚口里巷',2.97,[(-85.5,49.1),(-81,31),(-68,9),(-51,-3.6)])
street('长堤街',5.4,[(-105,101),(-58,114),(-28,119),(31,126)])
street('古琴台路',5.3,[(-273,155),(-248,155),(-225,126),(-164,126),(-109,158),(-19,158),(29.6,157)],15)
street('汉水大桥',7.2,[(-183,91),(-183,126),(-216,163),(-236,210)],12)
street('月湖西街',4.3,[(-107.6,156.3),(-88,178),(-88,210)])
street('龟山盘山路',4.6,[(-250.7,153.8),(-212,187),(-167,183),(-154,165),(-180,150),(-209,155),(-202,168),(-188,168)],10)
street('山前路',4.2,[(-213.3,184.5),(-206,192),(-153,196),(-107,195),(-88,204),(-48,205),(-22,194)])
street('临江大道',6.1,[(139,-183),(149,-133),(112,-40),(110,47),(96,95),(73,155),(73,210)],21)
street('东湖路',5.7,[(196,37),(164,37),(139,12),(140,-28),(168,-65),(168,-102),(196,-142)],11)
street('黄鹤楼路',4.2,[(196,91),(166,91),(145,64),(100,81)])
street('和平大道',5.4,[(120,-56),(148,-56),(169,-37),(196,-37)])
street('武昌支路',4.7,[(160,-183),(160,-158),(186,-123),(186,-65),(166.3,-65.6)])
street('藏龙巷',3.8,[(110,40),(142,40),(153,54),(196,54)])
street('东郊环山公路',5.2,[(88,117),(123,101),(167,101),(186,134),(186,179),(155,197),(99,197),(73,175)],15)
street('蛇山路',4.9,[(77.8,143.4),(117,122),(149,123),(171,148),(152,177),(119,175),(103,157),(124,144),(139,154)],11)
street('大桥西引道',7.2,[(-217,49.8),(-193,76),(-156,76)],8)
street('大桥东引道',7.2,[(156,76),(182,76),(196,69)])
# Separate raised deck. There is no surface road through the river at this latitude.
DECK=(-156,156,76,3.6,32,4.35)
WATERS=[
 arc([(-205,-77),(-194,-122),(-171,-141),(-138,-141),(-101,-123),(-82,-92),(-108,-57),(-157,-44),(-193,-57),(-205,-77)],14),
 arc([(-98,166),(-86,159),(-54,164),(-31,180),(-38,197),(-58,201),(-79,189),(-98,166)],8),
 arc([(148,-15),(171,-31),(192,-24),(193,21),(173,26),(150,9),(148,-15)],8),
 arc([(69,-183),(89,-126),(62,-51),(62,86),(43,118),(42,153),(25,210),(65,210),(65,154),(91,89),(104,45),(104,-45),(140,-125),(125,-183)],14),
 arc([(-273,78),(-210,105),(-121,105),(-60,122),(52,136),(52,154),(-65,140),(-128,117),(-217,117),(-273,94)],9)]
# Original bridge decks at street grade, including local crossings over the Han.
CROSS=[(55,-86.4,108,8.8),(57,6.6,68,7.2),(-187,94,8,32),(-32.25,118,6.5,31),(28,125,6,32),(-108.35,101,6.7,26)]
def poly(rect):
    x,y,w,h=rect
    return [(x,y),(x+w,y),(x+w,y+h),(x,y+h)]
def mask():
    layer=Image.new('L',(B[2]*4,B[3]*4))
    d=ImageDraw.Draw(layer)
    def fill(pts,value):d.polygon([(round((x-B[0])*4),round((y-B[1])*4)) for x,y in pts],value)
    for water in WATERS:fill(water,255)
    for r in CROSS:fill(poly(r),0)
    return layer
def index(x,y):return int((x-B[0])*4),int((y-B[1])*4)
water=mask()
def wet(x,y):
    a,b=index(x,y)
    return not (0<=a<water.width and 0<=b<water.height) or water.getpixel((a,b))!=0
def fp(cx,cy,a,l,w):
    f,s=cos(a),sin(a)
    return [(cx+f*x-s*y,cy+s*x+f*y) for x,y in [(-l,-w),(l,-w),(l,w),(-l,w)]]
# Terrain and roads in the same projection as the vehicle pivots.
U,V=11264,6144
CX,CY=6144,3168
def pt(x,y,z=0):
    return round(CX+12*(x-y)),round(CY+6*(x+y)-14.697*(height(x,y)+z))
def native(x,y,z=0):
    return round(2*CX+24*(x-y)),round(2*CY+12*(x+y)-29.394*(height(x,y)+z))

def ground(buildings,trees,sites,scene,addresses,planting,keys):
    sheet=Image.new('RGB',(U,V),'#1d3540')
    pen=ImageDraw.Draw(sheet)
    point=pt
    def polygon(points,c,z=0):
        pen.polygon([point(x,y,z) for x,y in points],c)
    def stroke(points,c,width=1,z=0):
        pen.line([point(x,y,z) for x,y in points],c,width=width,joint='curve')
    # Broad differences in the soil follow districts, not a per-tile random palette.
    for y in range(-221,246,2):
        for x in range(-306,232,2):
            z=height(x,y)
            woodland=(x< -85 and y< -37) or y>142 or x>108 and y>85
            earth=(61,81,65) if woodland else ((88,80,64) if x< -116 and y>0 else (68,76,72))
            mix=sin(x*.079+y*.024)*3+sin(y*.201)*2+sin((x-y)*.124)*1.3+sin(x*.443)*1.3
            shade=24*(height(x-2,y)-height(x+2,y))+13*(height(x,y-2)-height(x,y+2))+z*2.4
            c=tuple(round(v+mix+shade+rng.uniform(-1,1)) for v in earth)
            polygon(poly((x,y,2,2)),c)
    for _ in range(97000):
        x,y=rng.uniform(-276,201),rng.uniform(-188,221)
        i,j=pt(x,y)
        c=rng.choice(['#4b5b40','#353c3a','#545744','#424a3e','#57634f','#3f4945'])
        pen.line((i,j,i+rng.randrange(1,6),j-1),c)
    for j,shape in enumerate(WATERS):
        polygon(shape,'#143748')
        for col,n in [('#203833',16),('#6d7255',11),('#96936e',8),('#3d7472',6),('#2e6067',4),('#224f5b',2)]:
            stroke(shape+[shape[0]],col,n)
    for i in range(138000):
        x,y=rng.uniform(-273,196),rng.uniform(-183,210)
        if not wet(x,y):continue
        u,v=pt(x,y)
        pen.line((u,v,u+rng.randrange(2,13),v),rng.choice(['#1f4f60','#1d4655','#265761','#41616a','#244452','#19303c']))
    waterside.shore(sheet,pt,WATERS,HILLS,polygon,stroke,wet,height,out)
    # A few distinct harbours, paved works aprons, allotments and ball courts.
    for ix,(x,y,w,h) in enumerate([(-246,31,19,13),(-152,45,18,16),(-174,31,17,15),(128,-16,10,14),
                           (-193,80,21,8),(119,60,18,9),(-263,-22,14,23),(3,119,15,9)]):
        if ix%3==0:
            polygon(poly((x,y,w,h)),'#325947')
            for item in [(x+.3,y+.3,w-.6,h-.6),(x+.5,y+h*.25,w*.18,h*.5),(x+w*.81,y+h*.25,w*.18,h*.5)]:
                stroke(poly(item)+poly(item)[:1],'#a1b092')
            stroke([(x+w/2,y+.3),(x+w/2,y+h-.3)],'#adbaab')
            stroke([(x+w/2+2*cos(a*.1),y+h/2+2*sin(a*.1)) for a in range(64)],'#c9b994')
        else:
            for i in range(w):polygon(poly((x+i,y,.92,h)),['#655744','#505c3c','#546738','#785935'][i%4])
    # Draw the entire built environment at native 24:12. Paving follows each
    # property line and road shoulder, with continuous soil in the gaps.
    sheet=sheet.resize((U*2,V*2),Image.Resampling.NEAREST)
    pen=ImageDraw.Draw(sheet)
    point=native
    parcels=list(buildings)
    for i,a in enumerate(scene['addresses']):
        x,y,w,h=a['rect']
        parcels.append((len(PLAN)+i,x+w*.5,y+h*.5,0,a['name'],i%4))
    shapes=PLAN+[(None,None,None,*a['rect'][2:]) for a in scene['addresses']]
    for k,x,y,t,_,v in parcels:
        w,h=shapes[k][3:5]
        polygon(fp(x,y,t,w/2+1.4,h/2+2.74),['#646058','#5b6060','#515e64','#635753'][v%4])
        polygon(fp(x,y,t,w/2+.56,h/2+.56),'#242e37')
    # Irregular pocket squares and pedestrian links set back from the streets.
    for hull in [
        [(-59,-21),(-35,-21),(-35,-5),(-52,-5),(-60,-10)],
        [(-35,-40),(-20,-41),(-19,-8),(-29,-9),(-31,-25)],
        [(31,-39),(43,-43),(44,-25),(41,-12),(31,-9)],
        [(-52,52),(-37,52),(-37,63),(-47,60),(-54,58)],
        [(31,33),(46,32),(40,46),(33,48)],
        [(45,32),(58,31),(58,60),(48,61),(43,50)],
        [(-71,4),(-55,-9),(-46,-2),(-46,12),(-60,12)]]:
        polygon(hull,'#50595a')
        stroke(hull+[hull[0]],'#746f62',3)
    for x,y,w,h in [(-49,13,10,11),(-30,-17,10,9),(47,14,11,11),(32,-16,11,9),(-49,55,10,5),
                    (-30,-39,9,10),(33,-40,9,10),(33,37,9,9),(-62,14,8,10),(33,-62,9,10)]:
        polygon(poly((x,y,w,h)),'#404c4f')
        for i in range(w):
            for j in range(h):
                polygon(poly((x+i,y+j,.943,.946)),rng.choice(['#635f58','#585b58','#63615d','#66625b']))
        border=poly((x+.31,y+.31,w-.62,h-.62))
        stroke(border+[border[0]],'#988767',2)
    waterside.urban(parcels,sites,shapes,fp,polygon,stroke)
    # Edge drop-offs and worn expansion joints on the bridges.
    for r in CROSS:
        x,y,w,h=r
        polygon(poly((x+.8,y+.8,w,h)),'#132d3b')
        polygon(poly(r),'#ad9874')
        polygon(poly((x+.19,y+.19,w-.38,h-.38)),'#444e58')
    boulevard.surface(pen,native,ROADS,rng)
    # Mountain lane termini are small paved viewpoints with room to turn.
    for x,y in [(-188,168),(139,154)]:
        for r0,color in [(3.78,'#898069'),(3.63,'#363c39'),(3.47,'#b6a787'),(3.33,'#2c3841')]:
            polygon([(x+r0*cos(i*pi/32),y+r0*sin(i*pi/32)) for i in range(64)],color)
        for t in [0,.68,1.36,2.04,2.72,3.4,4.08,4.76,5.44,6.12]:
            stroke([(x+2.72*cos(t+u*.065),y+2.72*sin(t+u*.065)) for u in range(6)],'#b69c56')
    # Mark the two paved ramps, not a ground-level crossing through the river.
    for start in [-156,124]:
        polygon(poly((start,72.4,32,7.2)),'#293542')
    suspension.shadow(sheet,native,DECK,wet)
    canopy.ground(sheet,native,scene,trees,planting,keys)
    waterside.details(sheet,native,scene,addresses,sites,rng)
    waterside.embankment(sheet,native,scene,out,rng)
    # Keep texture memory proportional to what the player sees.
    chunks=[]
    for j in range(0,V,384):
        for i in range(0,U,512):
            x=(i+256-CX)/24+(j+192-CY)/12;y=(j+192-CY)/12-(i+256-CX)/24
            if x< -331 or x>254 or y< -241 or y>268:continue
            name='terrain%03d'%len(chunks)
            sheet.crop((i*2,j*2,i*2+1024,j*2+768)).save(out/(name+'.png'),compress_level=2)
            chunks.append([name,(i-CX)*2,(j-CY)*2,1024,768])
    return sheet.reduce(2),chunks

# Each shop is drawn in its local basis; no screen-space skewing of an existing sprite.
def house(item,i):
    k,X,Y,angle,name,v=item
    title,flooring,sign,w,d,furn,loot=PLAN[k]
    x,y=w*.5,d*.5
    c,s=cos(angle),sin(angle)
    def local(u,v):return X+u*c-v*s,Y+u*s+v*c
    def pr(u,v,z=0):
        a,b=u*c-v*s,u*s+v*c
        return round(500+24*(a-b)),round(385+12*(a+b)-z)
    img=Image.new('RGBA',(1000,730))
    p=ImageDraw.Draw(img)
    def f(points,tint):p.polygon([pr(*a) for a in points],tint)
    def stripe(a,b,tint,n=1):p.line([pr(*a),pr(*b)],tint,n)
    def square(a,b,w,h,z,col):f([(a,b,z),(a+w,b,z),(a+w,b+h,z),(a,b+h,z)],col)
    def rect(side,t,k,z,length,h,col):
        q=[(t,k,z),(t+length,k,z),(t+length,k,z+h),(t,k,z+h)]
        f([(b,a,z) if side else (a,b,z) for a,b,z in q],col)
    def save(key):
        a,b,r,h=img.getbbox()
        img.crop((a,b,r,h)).save(out/(key+'.png'))
        return [a-500,b-385,r-a,h-b]
    # One fired-brick and stone palette from the river bend to the lake.
    finish=['cinnabar','slate','sand','marine','wine'][v]
    if k in (0,5) and i%3==1:finish='fern'
    if k==4:finish='lime'
    if k in (2,3) and i%2:finish='soot'
    wall,edge,coping,sill=WALLS[finish]
    tone=['#394854','#844635','#41495a','#723932','#36414c','#5a4442','#485c63'][(v+2*k+i)%7]
    signcolor=['#236662','#974832','#204a58','#8a402c','#277069','#703937','#965337','#455568'][k]
    H=[78,86,113,93,81,80,86,79][k]+3*v+6*(i%3)
    front=1 if c-s>=0 else -1
    flank=1 if c+s>=0 else -1
    square(-x-.11,-y-.11,w+.22,d+.22,1,'#252833')
    opt=random.Random(9091+19*i)
    for sidev,span,plane in [(True,y,x*flank),(False,x,y*front)]:
        stone=edge if sidev else wall
        rect(sidev,-span,plane,0,span*2,H,shift(stone,-14))
        if finish in ('lime','sand'):
            rect(sidev,-span,plane,0,span*2,H,stone)
            for _ in range(155):
                rect(sidev,opt.uniform(-span,span-.12),plane,opt.randrange(H-1),.11,1,shift(stone,opt.randint(-11,6)))
        else:
            for j in range(2,H-3,5):
                for col in range(ceil(2*span/.58)+1):
                    start=-span+.58*col-(.29 if j%2 else 0)
                    a=max(start,-span)
                    size=min(start+.54,span)-a
                    if size>0:rect(sidev,a,plane,j,size,4,shift(stone,opt.randint(-5,6)))
        # Different trades have different frontage. Brick courses, warehouse
        # corrugations, shop windows, clay tile dados and stone lintels.
        if k in [2,3]:
            for j in range(round(span*5)):
                rect(sidev,-span+j*.4,plane,0,.062,H-4,'#544f4e')
            for a in [-span+.42,span-.55]:
                rect(sidev,a,plane,0,.22,H-5,'#82766a')
        elif k in [1,4,7]:
            rect(sidev,-span,plane,5,span*2,11,['#2d454f','#3f5457','#70493d'][v%3])
            for q in range(round(span*4)):
                rect(sidev,-span+q*.5,plane,7,.036,7,'#766e62')
        else:
            for j in range(7,H-5,7):
                for a in range(int(span*2.1)):
                    rect(sidev,-span+a*.92+.4*(j%2),plane,j,.042,6,'#786050')
        rect(sidev,-span,plane,0,span*2,6,'#343942')
        rect(sidev,-span,plane,H-8,span*2,4,sill if sidev else coping)
        rect(sidev,-span,plane,H-3,span*2,3,'#242c36')
        if H>95:
            for a in [-span+.72,span-2.1]:
                rect(sidev,a-.09,plane,H-23,1.55,11,sill)
                rect(sidev,a,plane,H-21,1.37,8,'#253745')
                for col in range(4):
                    rect(sidev,a+.09+col*.32,plane,H-20,.23,6,opt.choice(['#eab772','#547079','#6a8680']))
        for t in [-span+.08,span-.28]:rect(sidev,t,plane,3,.23,H-7,sill if sidev else coping)
        for a in [-span+.68,span-2.41]:
            rect(sidev,a-.08,plane,16,1.9,34,'#d8be93')
            rect(sidev,a,plane,18,1.74,30,'#1b2d39')
            for j in range(3):
                for r in range(2):
                    rect(sidev,a+.058+j*.557,plane,20+r*14,.47,11,opt.choice(['#af8256','#e1b675','#e9d299','#324f5a','#4d6c71']))
            rect(sidev,a-.11,plane,15,1.98,3,'#baac8a')
        if sidev:
            # Usable side window coincides with the vault point, including rotated lots.
            rect(True,-.79,plane,13,1.58,37,'#dcc18b')
            rect(True,-.71,plane,16,1.42,31,'#152e39')
            for col in range(3):
                rect(True,-.65+.44*col,plane,18,.385,26,['#c48e58','#82a6a1','#ddb167'][(k+col)%3])
            rect(True,-.75,plane,32,1.5,2,'#594c43')
            if k in [1,3,4,6]:
                rect(True,-span+.48,plane,52,1.46,15,'#cdc1a0')
                for j in range(5):rect(True,-span+.55,plane,54+j*2,1.12,1,'#534e4d')
                rect(True,-span+.42,plane,6,.05,50,'#443e3a')
            elif k==2:
                rect(True,-span+.32,plane,H-28,span*2-.64,15,'#263e49')
                for j in range(round(span*2)-1):
                    rect(True,-span+.47+j,plane,H-26,.91,11,'#58727b')
            else:
                for a in [-span+.6,span-2.53]:
                    for j in range(3):rect(True,a+.07,plane,42+j*2,1.96,1,'#51413a')
            continue
        if k==2:
            for a in [-span+1.3,span-3.44]:
                rect(False,a,plane,0,2.28,57,'#303034')
                for j in range(1,55,4):rect(False,a+.09,plane,j,2.1,3,'#6d7170')
                rect(False,a-.08,plane,57,2.44,3,'#c48d3e')
        elif k in [1,4,6,7]:
            for a in [-span+.45,1.37]:
                size=span-1.82
                rect(False,a,plane,11,size,40,'#182935')
                for j in range(4):
                    t=a+.06+j*size/4
                    rect(False,t,plane,13,size/4-.13,35,['#a67446','#b08a60','#d6984f','#966148'][(j+v)%4] if k!=4 else '#84aba7')
                    rect(False,t,plane,41,size/4-.13,5,'#efd9a1')
                    for z in range(4):
                        rect(False,t+z*.116,plane,14,.093,opt.randint(2,11),'#5c524c')
                    rect(False,t,plane,29,size/4,2,'#413938')
        elif k in [0,5]:
            for a in [-span+.58,span-2.5]:
                for j in range(5):rect(False,a+.12+j*.39,plane,16,.065,33,'#744e3b')

        rect(False,-1.08,plane,0,2.16,55,'#292630')
        for t in [-1.04,.91]:rect(False,t,plane,0,.13,54,'#cab48a')
        rect(False,-.9,plane,0,1.8,49,'#101924')
        rect(False,-.81,plane,0,1.62,5,'#be9761')
        rect(False,-.81,plane,38,1.62,6,'#3f3937')
        for j in range(5):rect(False,-.75+j*.298,plane,40,.229,3,'#987956')
        # Perspective-aware shop fascia. Lay the text left to right on the visible side.
        rect(False,-2.53,plane,54,5.06,20,signcolor)
        rect(False,-2.53,plane,53,5.06,2,'#d4a661')
        left,right=sorted([pr(u,plane,57) for u in (-2.4,2.4)])
        if right[0]-left[0]>31:
            face=Image.new('RGBA',(110,20))
            ImageDraw.Draw(face).text((55,8),name,anchor='mm',font=ImageFont.truetype(str(out/'han.ttf'),16),fill='#fff3c8',stroke_width=0)
            face=face.resize((right[0]-left[0],18),Image.Resampling.LANCZOS)
            for col in range(face.width):
                img.alpha_composite(face.crop((col,0,col+1,18)),(left[0]+col,round(left[1]+(right[1]-left[1])*col/face.width-17)))
        if k in [1,4,6,7] and (i+v)%3==1:
            n=round((x*2-.35)/.49)
            r=(2*x-.35)/n
            a0=-x+.175
            for num in range(n):
                a=a0+num*r
                tint=(['#c15237','#efe1b0'] if k==6 else ['#297574','#e8cf94'] if k==1 else ['#426b7c','#7fb0af'] if k==4 else ['#a66637','#ba813c'])[num%2]
                f([(a,plane,55),(a+r,plane,55),(a+r,plane+front*.78,49),(a,plane+front*.78,49)],tint)
                rect(False,a,plane+front*.78,44,r,5,tint)
            stripe((a0,plane,56),(-a0,plane,56),'#392d30',2)
        elif k in [1,4,6,7]:
            # A shallow rain hood or a timber gallery with a zinc drip edge.
            cover=1.04 if i%2==0 else .65
            tint='#344c51' if k in (1,4) else '#763d34'
            for u in [-span+.27,span-.27]:
                stripe((u,plane+cover*front,3),(u,plane+cover*front,49),'#342c2c',6)
                stripe((u,plane+cover*front,3),(u,plane+cover*front,49),'#87674c',3)
            f([(-span,plane,54),(span,plane,54),(span,plane+front*cover,49),(-span,plane+front*cover,49)],tint)
            rect(False,-span,plane+front*cover,45,w,4,shift(tint,-14))
            rect(False,-span,plane+front*cover,45,w,1,'#daae75')
            for u in range(round(w*2)):
                stripe((-span+u*.5,plane,54),(-span+u*.5,plane+front*cover,49),'#27333a')
        if k in [0,5,6]:
            for a in [-x+.54,x-.54]:
                pos=pr(a,plane+front*.42,45)
                stripe((a,plane,61),(a,plane+front*.42,45),'#5c3220',2)
                u,v0=pos
                p.ellipse((u-6,v0-6,u+6,v0+7),'#ba3322','#833d21')
                p.ellipse((u-3,v0-4,u+3,v0+5),'#fc9947')
                p.line((u,v0+6,u,v0+13),'#ffbc54',2)
        elif k==4:
            u,v0=pr(-x+.73,plane,66)
            p.rectangle((u-10,v0-10,u+10,v0+10),'#dae2c6','#725038')
            p.rectangle((u-2,v0-7,u+2,v0+7),'#bd4436')
            p.rectangle((u-7,v0-2,u+7,v0+2),'#bd4436')
        elif k in [2,3]:
            for u in [-x+.68,x-.68]:
                for j in range(6):
                    rect(False,u,plane,4+j*4,.28,4,'#eead53' if j%2==1 else '#3e3f37')
            rect(False,-x+.38,plane,69,1.58,3,'#fbe6ba')
    if k==5 or k==0 and v%2==0:
        # Half-hipped roofs with ridge tiles and swept eaves on the lake houses.
        peak=H+33
        for j in [-1,1]:
            f([(x*j,-y-.19,H),(x*j,y+.19,H),(x*j*.58,0,peak)],'#484644')
        for sg in [-front,front]:
            f([(-x-.3,sg*(y+.37),H),(x+.3,sg*(y+.37),H),(.58*x,0,peak),(-.58*x,0,peak)],tone)
            for j in range(47):
                a=(j/23-1)
                stripe((a*x*.58,0,peak),(a*(x+.3),sg*(y+.37),H),'#473f39')
            stripe((-x-.3,sg*(y+.37),H),(x+.3,sg*(y+.37),H),'#b89869',3)
        stripe((-.7*x,0,peak),(.7*x,0,peak),'#ce935b',4)
    elif k in [0,1,5,6] or k==2:
        peak=H+(25 if k!=2 else 32)
        f([(flank*x,-y,H),(flank*x,y,H),(flank*x,0,peak)],edge)
        for sg in [-front,front]:
            f([(-x-.2,0,peak),(x+.2,0,peak),(x+.2,sg*(y+.32),H),(-x-.2,sg*(y+.32),H)],tone if sg==front else shift(tone,-13))
            for i0 in range(int(w*5)):
                u=-x+i0*.2
                stripe((u,0,peak),(u,sg*(y+.29),H),'#392f35' if sg<0 else '#433e3c')
            stripe((-x-.16,sg*(y+.32),H),(x+.16,sg*(y+.32),H),'#c39866',3)
            for j in range(1,12):
                v0=j/12
                stripe((-x-.2,sg*(y+.32)*v0,peak-(peak-H)*v0),(x+.2,sg*(y+.32)*v0,peak-(peak-H)*v0),shift(tone,9 if sg==front else -7))
        stripe((-x-.34,0,peak+1),(x+.34,0,peak+1),shift(tone,30),4)
        if i%4 in (0,2):
            # Raised brick vent above the rear pitch.
            a,b=x*.52,-front*.76
            z=peak+opt.randint(14,31)
            rect(False,a,b,peak-5,.63,z-peak+5,wall)
            rect(True,min(b,b-front*.51),a+(.63 if flank>0 else 0),peak-5,.51,z-peak+5,edge)
            square(a-.06,min(b,b-front*.51)-.06,.76,.63,z,sill)
            square(a+.1,min(b,b-front*.51)+.1,.43,.31,z+1,'#1b2733')
    else:
        square(-x-.11,-y-.11,w+.22,d+.22,H+2,'#b4a78f')
        square(-x+.12,-y+.12,w-.24,d-.24,H+3,tone)
        for m in range(int(w*2)):stripe((-x+.15+m*.48,-y+.2,H+3),(-x+.15+m*.48,y-.2,H+3),'#434751')
        for j in range(2):
            square(-x+1+j*1.64,-y+.76,1.45,1.45,H+4,'#273841')
            square(-x+1+j*1.64,-y+.76,1.31,1.31,H+14,'#c0b9a7')
            a,b=pr(-x+1.64+j*1.64,-y+1.43,H+16)
            p.ellipse((a-12,b-6,a+12,b+6),'#464d4e','#99958c')
    if k in [3,4,7]:
        for a,b in [(x-1.34,y-1.25),(x-1.34,y-2.33)]:
            square(a,b,.95,.93,H+8,'#203645')
            for j in range(3):stripe((a+j*.32,b,H+8),(a+j*.32,b+.93,H+8),'#608490')
        u,v0=pr(-x+1.4,y-1.3,H+1)
        p.rectangle((u-7,v0-16,u+7,v0),'#57433c','#443336')
        p.ellipse((u-7,v0-21,u+7,v0-13),'#ab7050','#e4a65d')
        stripe((x-.52,-y+.62,H),(x-.52,-y+.62,H+34),'#363b40',2)
        for j in range(3):stripe((x-.94,-y+.62,H+18+j*6),(x-.1,-y+.62,H+18+j*6),'#a69577')
    ext=save('block%03d'%i)
    img=Image.new('RGBA',(1000,730));p=ImageDraw.Draw(img)
    square(-x,-y,w,d,0,'#302e30')
    for j in range(round(d)):
        for a in range(round(w)):
            sq=w/round(w);sh=d/round(d)
            base='#8a7053' if flooring in ['wood','boards'] else '#767777' if k!=4 else '#8b9890'
            square(-x+a*sq,-y+j*sh,sq-.038,sh-.031,0,base)
    for sg in [-1,1]:
        for u in [-x,.89]:rect(False,u,y*sg,0,x-.89,13 if sg==front else 29,edge)
        rect(True,-y,sg*x,0,d,12 if sg==flank else 29,wall)
        stripe((sg*x,-y,13 if sg==flank else 29),(sg*x,y,13 if sg==flank else 29),'#d5af7e',2)
    room=save('suite%03d'%i)
    corners=fp(X,Y,angle,x,y)
    xs,ys=zip(*corners)
    from district import SIZES
    props=[]
    for j,(du,dv) in enumerate([(-1,-1),(1,1),(-1,1),(1,-1)]):
        obj=furn[j];sw,sh=SIZES[obj]
        a,b=local(du*(x-1.67),dv*(y-1.61))
        props.append([obj,a-sw/2,b-sh/2,sw,sh,loot[j].split() if j<2 else []])
    return dict(id='outer%03d'%i,name=name,rect=[min(xs),min(ys),max(xs)-min(xs),max(ys)-min(ys)],
        axis=[c,s],half=[x,y],center=[X,Y],ext=ext,room=room,style=k,doors=[local(0,y*front),local(0,-y*front)],window=local(x*flank,0),
        floors=[dict(title=sign,props=props)])
def compile_world():
    from parking import bake as initial
    from atlas_city import composite
    initial()
    scene=json.loads((out/'scenery.json').read_text())
    buildings,trees,cars,patrols,sites=develop(scene,ROADS,wet)
    print('lots',len(buildings),'trees',len(trees),'sites',len(sites),'cars',len(cars),'patrols',len(patrols),flush=True)
    check_alignment(scene,buildings,ROADS)
    addresses=[house(item,i) for i,item in enumerate(buildings)]
    planting=canopy.Planting(ROADS,wet,height)
    keys=planting.district(trees,scene)
    sheet,chunks=ground(buildings,trees,sites,scene,addresses,planting,keys)
    print('terrain',len(chunks),flush=True)
    composite(sheet,pt,scene,addresses,sites,trees,keys)
    bridge=suspension.bake(out,sheet,pt,DECK)
    # Native atlas view of the whole suspended span, before labels and UI.
    u,v=pt(sum(bridge['towers'])/2,DECK[2],DECK[5])
    detail=sheet.crop((u-864,v-570,u+864,v+402))
    (root/'build/atlas').mkdir(parents=True,exist_ok=True)
    ImageEnhance.Brightness(detail).enhance(1.13).save(root/'build/atlas/Span.png')
    mini=sheet.resize((4096,2234),Image.Resampling.LANCZOS)
    mask=Image.new('L',mini.size)
    ImageDraw.Draw(mask).polygon([(round(a*mini.width/U),round(b*mini.height/V)) for a,b in (pt(x,y) for x,y in poly(B))],255)
    mini=ImageEnhance.Color(ImageEnhance.Brightness(mini).enhance(1.24)).enhance(1.13)
    mini.putalpha(mask)
    mini.save(out/'metromap.png')
    mini.resize((1024,558),Image.Resampling.LANCZOS).save(out/'panorama.png')
    mini.resize((1360,742),Image.Resampling.LANCZOS).save(root/'build/atlas/City.png')
    # Half-metre scanline bands serve navigation, collision and reachability checks.
    wet_area=np.asarray(water).reshape(B[3]*2,2,B[2]*2,2).max(axis=(1,3))>0
    rects=[]
    for y,r in enumerate(wet_area):
        ends=np.flatnonzero(np.diff(np.pad(r.astype('int16'),(1,1))))
        for a,b in zip(ends[::2],ends[1::2]):
            rects.append([float(B[0]+a*.5),float(B[1]+y*.5),float((b-a)*.5),.5])
    (out/'metro.json').write_text(json.dumps(dict(bounds=B,hills=HILLS,deck=DECK,bridge=bridge,water=rects,
        ground=chunks,sites=sites,trees=trees,types=keys,foliage=canopy.foliage(),addresses=addresses,cars=cars,patrols=patrols,
        roads=boulevard.export(ROADS)),
        ensure_ascii=False,separators=(',',':')))
    print('m2 excluding water',int((~wet_area).sum())/4,'water spans',len(rects))
if __name__=='__main__':compile_world()
