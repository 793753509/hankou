"""Native 24:12 street painting for Hankou's residential lanes and Yangtze bank.
All drawing commands are original; no external map, textures or sign images.
"""
import math
from random import Random
import boroughs, townscape
from shopfronts import panel,letters
from architecture import Builder, House

DARK='#18252f'
GOLD='#e5ba7b'
IVORY='#ffe6b4'
RED='#933d31'
CORAL='#e26142'
JADE='#367578'
SKY='#8ad4c7'
WATER='#153343'
COAL='#242631'
BRASS='#be894d'

def ship(p,x,y,small=False):
    # The river ferry is part of the off-map water. The launch and cargo quay
    # silhouettes run parallel to the stone embankment.
    xy,box,face,line,d,pt=p.xy,p.box,p.face,p.line,p.d,p.P
    for r,col in [(1.15,'#41616d'),(.9,'#254557'),(.32,'#102733')]:
        p.poly([(x-r,y,0),(x+3.2+r,y,0),(x+3.2+r,y+7,0),(x+1.6,y+9+r,0),(x-r,y+7,0)],col)
    for z,c in [(1,DARK),(4,'#8e3f33'),(9,'#2a4d5a'),(12,'#729093'),(14,'#bfab87')]:
        p.poly([(x,y,z),(x+3.2,y,z),(x+3.2,y+7,z),(x+1.6,y+9,z),(x,y+7,z)],c)
        line((x+3.2,y,z),(x+3.2,y+7,z),c,4)
        line((x+3.2,y+7,z),(x+1.6,y+9,z),c,4)
    for i in range(7):
        line((x+3.21,y+i+.1,13),(x+3.21,y+i+.1,24),'#39444b',2)
        if i%2==0:
            a,b=pt(x+3.22,y+i+.4,8)
            d.ellipse((a-5,b-7,a+5,b+6),outline='#15212c',width=3)
    line((x+3.21,y+.09,24),(x+3.21,y+6.13,24),'#c7c9b7',2)
    if small:
        for j in range(3):
            for k in range(2):
                box(x+.14+k*1.47,y+.21+j*1.71,1.36,1.58,16,'#7c493c' if (k+j)%2 else '#316369',z=15)
        return
    box(x+.34,y+.69,2.43,5.86,22,'#e4d3a9','#ceb794','#807f71',14)
    face(1,y+.7,x+2.77,5.83,4,17,'#3b7486')
    for i in range(8):
        face(1,y+1.02+i*.67,x+2.77,.51,10,24,'#28414b')
        face(1,y+1.04+i*.67,x+2.77,.28,8,25,'#d18a4d' if i%3 else '#ecb85e')
    for i in range(3):face(0,x+.52+i*.73,y+6.57,.58,9,25,'#3e6473')
    box(x+.13,y+.53,2.86,6.22,3,'#728687','#587277','#425762',36)
    box(x+.55,y+4.69,2.07,1.61,16,'#d1ba92',z=39)
    for k in range(3):face(0,x+.72+k*.58,y+6.31,.46,8,44,'#436775')
    box(x+.45,y+4.5,2.32,1.98,2,'#487981',z=55)
    box(x+1.12,y+1.71,.84,.61,25,COAL,z=39)
    box(x+1.12,y+1.71,.84,.61,6,CORAL,z=54)
    for u,v,h in [(.56,6.47,58),(2.76,6.47,58),(1.56,4.77,83)]:
        line((x+u,y+v,38),(x+u,y+v,h),DARK,2)
        p.ellipse(x+u,y+v,h,2,2,IVORY);p.glow(x+u,y+v,h,27,26,'#efbb74',.68)
    line((x+1,y+4.77,79),(x+2.1,y+4.77,79),DARK,2)
    p.glow(x+2.79,y+3.5,30,68,44,'#fa9f50',.26)

def streetside(p,kind,w,h):
    """Signs, canopy and curb detail with distinct physical silhouettes."""
    box,face,line,ellipse,xy,d,r,pt=p.box,p.face,p.line,p.ellipse,p.xy,p.d,Random(kind),p.P
    xy(-.07,-.09,w+.26,h+.24,0,(9,17,25,140))
    if kind in ('oldpost','bundpost'):
        box(0,0,.29,.28,9,'#5d6059')
        line((.14,.14,7),(.14,.14,74),DARK,4)
        line((.12,.14,11),(.12,.14,71),'#908573')
        front='老里分' if kind=='oldpost' else '江汉关'
        for z,direction,col,label in [(53,1 if kind=='bundpost' else -1,'#184d66',front),(34,-1 if kind=='bundpost' else 1,'#21634d','江汉路')]:
            board,g=panel(66,17)
            pts=[(0,8),(10,0),(65,0),(65,16),(10,16)]
            g.polygon([(65-x if direction>0 else x,y) for x,y in pts],col,outline='#e9e7c4')
            letters(g,13 if direction>0 else 17,2,label,12,'#fff2d1',780,1)
            p.decal(0,-1.26,.18,z,board)
        ellipse(.15,.13,75,4,3,IVORY);p.glow(.15,.13,75,15,17,'#f2dba2',.35)
    elif kind in ('stonegate','jamb'):
        for z,sz,c in [(0,.83,'#6c625b'),(6,.74,'#d0b48d'),(9,.66,'#804539'),(45,.77,'#8a7864'),(50,.83,'#ddbf94')]:
            box((.83-sz)*.5,(.75-sz)*.5,sz,sz,36 if z==9 else 6,c,z=z)
        for z in range(12,45,4):face(0,.09,.7,.64,1,z,'#573731')
        if kind=='stonegate':
            box(-.04,.12,4.91,.58,14,'#ae9477',z=53)
            for i in range(4):
                box(-.09-i*.06,.02-i*.04,5.03+.12*i,.8+i*.08,3,'#3d5156',z=66+i*3)
            for j in range(24):
                box(-.27+.227*j,-.12,.12,1.04,2,'#556672',z=78)
            p.sign(0,1.36,.94,55,58,20,'同 兴 里','#363338','#f9d895',14)
            for u in [.59,4.1]:p.lantern(u,1.18,43)
    elif kind=='stalls':
        box(0,0,w,h,15,'#6e5540')
        for x in (0,w-.11):
            for y in (0,h-.11):box(x,y,.1,.1,43,'#71482e')
        for k,c in enumerate(['#768c4e','#e3833d','#a84332']):
            for _ in range(27):ellipse(.18+.82*k+r.random()*.68,.35+r.random(),16+r.randint(0,5),3,3,p.tint(c,r.randint(-15,16)))
        for k in range(10):
            c=RED if k%2 else '#dabe8b'
            box(-.08+k*.295,-.1,.295,h+.26,2,c,z=42)
            face(0,-.08+k*.295,h+.16,.294,6,37,c)
    elif kind=='flower':
        box(0,0,w,h,9,'#765345')
        box(-.03,-.03,w+.06,h+.06,3,'#a08e73',z=9)
        for k in range(146):
            c=r.choice(['#466744','#1c4842','#719056','#4f7846'] if k<124 else ['#c56850','#f0be82','#a22e3a'])
            ellipse(.11+r.random()*(w-.22),.13+r.random()*.56,r.randint(12,19),3 if k<124 else 2,2,c)
    elif kind=='bollard':
        box(0,0,w,h,4,'#4e5758')
        for z in range(4,15):ellipse(.31,.31,z,8 if z>11 else 6,3,'#eda139' if z in (6,7,8,13) else '#2e353a')
    elif kind in ('lifebelt','buoy'):
        if kind=='lifebelt':
            line((.14,.12,0),(.14,.12,34),'#402f2b',4)
            x,y=pt(.21,.21,26)
            for i in range(4):
                d.arc((x-12,y-12,x+12,y+12),i*90,i*90+73,CORAL,5)
                d.arc((x-12,y-12,x+12,y+12),i*90+73,i*90+90,IVORY,5)
        else:
            for z in range(18):
                ellipse(.58,.6,z,14 if z<10 else 10,7,CORAL if z<12 else '#b95035')
            for x in [.26,.84]:line((x,.52,20),(.55,.56,48),CORAL,3)
            ellipse(.55,.56,48,4,4,IVORY);p.glow(.55,.56,48,24,24,'#ff6958',.6)
    elif kind=='postbox':
        box(0,0,w,h,8,'#385155')
        box(.03,.03,w-.06,h-.06,27,'#267163',z=7)
        box(-.04,-.03,w+.08,h+.06,3,'#347562',z=34)
        face(0,.09,h,.48,3,27,DARK)
        face(0,.09,h,.48,1,30,IVORY)
        face(0,.18,h,.27,4,16,GOLD)
    elif kind=='lamp':
        box(0,0,w,h,10,'#574d44')
        line((.17,.17,4),(.17,.17,62),DARK,4)
        line((.16,.18,12),(.16,.18,59),'#79796e')
        for x in (-.42,.78):
            line((.17,.17,43),(x,.17,53),DARK,3)
            ellipse(x,.17,54,8,3,DARK)
            ellipse(x,.17,60,6,7,'#edad58')
            ellipse(x,.17,60,4,6,'#ffedbf')
            ellipse(x,.17,68,8,3,DARK)
            p.glow(x,.17,60,32,30,'#ffab43',.38)
    else:raise ValueError(kind)

def access(p,name,width):
    """An aged jade sill distinguishes the climbable casement from sealed glass."""
    y=boroughs.WINDOWS[name]
    face,line=p.face,p.line
    k=width+.07
    face(1,y-.86,k,1.72,34,6,'#20282a')
    face(1,y-.78,k,1.56,29,8,'#467c75')
    face(1,y-.69,k,1.38,25,10,'#244450')
    for j in range(4):
        a=y-.67+j*.34
        face(1,a,k,.30,23,11,'#436575' if j%2 else '#344f5c')
        if j%2==0:line((k,a,18),(k,a+.29,30),'#66959c',2)
    for t in [-.73,0,.69]:face(1,y+t,k,.067,27,9,'#91c6ae')
    for z in [8,28,35]:face(1,y-.75,k,1.5,2,z,'#9fceb0')
    p.box(k-.07,y-.85,.27,1.7,3,'#699d8d','#486961','#365e56',6)
    line((k+.2,y-.79,9),(k+.2,y+.79,9),'#abe3c3',2)
    p.glow(k,y,18,27,26,'#4fdbbe',.22)

def sill(p,name,w):
    y=boroughs.WINDOWS[name]
    p.xy(w-.36,y-.74,.36,1.48,1,'#619180')
    p.box(w-.04,y-.81,.16,1.62,8,'#8dc8b0','#497164','#42625c')
    for t in [y-.75,y+.72]:p.box(w-.04,t,.1,.095,29,'#35595a')
    p.line((w,y-.72,29),(w,y+.72,29),'#87bab0',2)

def number(p,a,h,n):
    x=a-1.97
    p.sign(0,x,h+.11,29,18,10,str(118+2*n),'#1a4d5a','#c7edd9',8)
    p.line((x-.05,h+.13,41),(x+.77,h+.13,41),'#131d26',3)
    p.line((x,h+.13,40),(x+.71,h+.13,40),'#abffe0',1)
    p.glow(x+.33,h+.1,40,18,18,'#8eefc3',.28)

def dial(shadow=False):
    a,g=panel(56,60)
    for radius,c in [(27,'#362927'),(26,'#b7905e'),(24,'#45352b'),(22,'#b79164' if shadow else '#e8b66c'),(20,'#d2bb8b' if shadow else '#ffdb8d')]:
        g.ellipse((28-radius,29-radius,28+radius,29+radius),c)
    for i in range(60):
        dx,dy=math.cos(i*math.pi/30),math.sin(i*math.pi/30)
        k=15 if i%5==0 else 18
        g.line((28+19*dx,29+19*dy,28+k*dx,29+k*dy),'#654332',2 if i%5==0 else 1)
    g.line([(18,21),(28,29),(41,18)],'#1e2530',3)
    g.ellipse((25,26,31,32),'#352b27',GOLD)
    return a

def customs(p):
    """Four playable storeys. The fourth is the clock chamber and roof walk."""
    box,face,line=p.box,p.face,p.line
    # The clock rises from a low stone parapet. Draw windows only on true floors.
    base=House('arcade',(92,58,53),'sand','terrace')
    Builder(p.d,p.P,p.decal,box).house(base,0,0,10,9)
    for side,w,y in [(0,10,9),(1,9,10)]:
        for i in range(7):
            a=.23+(w-.46)*i/6
            x,v=(a,y) if side==0 else (y,a)
            box(x-.13,v-.14,.29,.3,112,'#bba486','#ddc8a3','#9a8b76',84)
            box(x-.24,v-.18,.48,.4,6,'#d2c2a5','#c5af8c','#978972',85)
            for z in (92,181,189):box(x-.23,v-.2,.47,.42,5,'#d8c3a1','#ccb59a','#8f816e',z)
            if i<6 and i!=2 and i!=3:
                p.window(side,a+.25,y+.02,16,.98,40,False)
        for z,c in [(78,'#81715c'),(84,'#ccb699'),(193,'#81715c'),(198,'#dfcba9')]:
            face(side,-.1,y+.36,w+.2,5,z,c if not side else p.tint(c,-42))
    p.sign(0,3.22,9.19,53,86,24,' 江 汉 关 ','#483e35','#e6c07b',18)
    for z,w,h,c,l,r in [(205,4.18,11,'#c3b59d','#ad977b','#8a7868'),(216,3.76,70,'#d0bc99','#b9a382','#8a7868'),
                        (285,4.11,6,'#d0ba9c','#ba9b75','#8a7762'),(291,4.4,6,'#dbbc88','#93765d','#644d44')]:
        box(5-w/2,4.5-w/2,w,w,h,c,l,r,z)
    for side,y in [(0,6.4),(1,6.9)]:
        center=5 if side==0 else 4.5
        for t in (-1.73,-1.4,1.37,1.68):
            face(side,center+t,y,.15,67,217,'#e4cd9e' if not side else '#b49e7e')
        p.decal(side,center-28/24,y+.04,221,dial(bool(side)))
        p.glow(y if side else center,center if side else y,251,58,53,'#fac35d',.21)
    # A tapered oxidised metal lantern with four brass corner finials.
    for i in range(16):
        k=1.89-i*.065
        box(5-k,4.5-k,k*2,k*2,2,'#597d72','#416961' if i%4 else '#315148','#294b47',297+2*i)
    box(4.12,3.62,1.76,1.76,3,'#718575',z=329)
    for a in (4.28,5.58):
        for b in (3.78,5.08):box(a,b,.14,.14,14,'#ceb287',z=331)
    for x,y in [(3,2.5),(7,2.5),(3,6.5),(7,6.5)]:
        box(x-.14,y-.14,.28,.28,8,'#b59c78',z=296)
        p.ellipse(x,y,306,4,4,GOLD)
    box(4.03,3.53,1.94,1.94,5,'#548071',z=345)
    line((5,4.5,350),(5,4.5,384),DARK,3)
    p.ellipse(5,4.5,380,3,3,GOLD)

def signature(p,name,w,h,a):
    box,face,line,sign=p.box,p.face,p.line,p.sign
    if name=='court':
        # Carved lintel and stone voussoirs around the garden arch.
        for u in (a-1.39,a+1.02):
            for z in range(0,52,7):
                box(u,h,.37,.2,6,'#bdab90','#ad9678','#74675c',z)
        for z,c in [(50,'#977f60'),(53,'#c5ae8a'),(56,'#5a4c43')]:
            box(a-1.51,h,3.02,.27,3,c,z=z)
        sign(0,a-1.07,h+.13,58,52,19,'同兴里','#393131','#fedd9d',14)
        for x in (.8,w-.84):p.lantern(x,h+.36,42)
    elif name=='grocer':
        for x in (.15,a+1.08):
            p.window(0,x,h,9,2.08,35,True)
            for k in range(4):
                for j in range(8):
                    face(0,x+.05+j*.24,h+.02,.18,4+j%3,12+k*7,[RED,IVORY,'#cf8a41',JADE][(j+k)%4])
        for j in range(21):
            box(.18+j*.316,h,.32,.61,4,'#f0b155' if j%2 else '#9a3e2a',z=53)
        sign(0,.73,h+.06,59,134,21,'  惠 民 小 卖 部  ','#1a5d51','#ffdfa2',14)
        sign(1,.36,w+.03,26,20,34,'酒','#a14337','#feeac4',13)
    elif name=='school':
        for u in (.43,2.02,5.85,7.43,8.95):p.window(0,u,h,14,1.02,33)
        sign(0,a-2.52,h+.12,56,121,26,'  里 分 小 学  ','#673434','#efd39f',19)
        line((.52,h+.08,110),(.52,h+.08,205),DARK,2)
        p.poly([(.54,h,198),(1.87,h,193),(1.69,h,177),(.54,h,180)],'#aa4133')
        for x in (.23,w-.45):
            box(x,h,.25,.22,76,'#b5a891')
    elif name=='attic':
        sign(0,a-2.07,h+.09,50,100,22,' 南 巷 公 寓 ','#28343c','#ded3ad',15)
        for u in (a-1.17,a+.9):
            box(u,h,.26,.29,49,'#a07649',z=0)
        for j in range(5):
            face(0,.22+j*.44,h+.03,.38,13,21,'#133737')
            face(0,.24+j*.44,h+.04,.34,5,26,'#46736b')
            face(0,.31+j*.44,h+.05,.16,2,23,IVORY)
    elif name=='ferry':
        for x in [.31,1.68,5.34,6.8,7.82]:p.window(0,x,h,11,1.08,35,True)
        for x in (.44,2.6,4.96,7.08,8.53):
            line((x,h,78),(x,h+.8,60),'#36454b',3)
        box(-.11,h,w+.22,1.06,4,'#528290','#2b5261','#304653',60)
        line((0,h+1,59),(w,h+1,59),SKY,2)
        board,g=panel(154,25,'#1c4559')
        g.rectangle((0,0,153,24),outline='#76b3b4')
        letters(g,32,4,'江滩候船室',16,'#c7f8e7',890,4)
        g.polygon([(3,13),(25,13),(21,17),(8,17)],IVORY)
        g.rectangle((10,8,19,12),IVORY)
        g.line((5,20,23,20),SKY)
        g.line((15,5,15,9),IVORY)
        p.decal(0,.9,h+.06,65,board)
        p.glow(4.03,h,63,82,36,'#69dfe2',.25)
        for z in (20,24):face(1,.22,w,h-.44,3,z,'#387382')
    elif name=='fish':
        for x in (.38,1.76,6.09):p.window(0,x,h,9,1.16,33)
        board,g=panel(113,24,'#19455a')
        for y in [21,23]:g.line((4,y,109,y),SKY)
        g.ellipse((4,6,23,17),fill='#9ccfcc')
        g.polygon([(18,11),(29,4),(29,18)],'#9ccfcc')
        g.ellipse((7,8,10,11),fill='#17394a')
        letters(g,39,3,'江 鲜 铺',16,IVORY,800)
        p.decal(0,a-2.26,h+.02,52,board)
        for x in (2.76,5.61):p.lantern(x,h+.33,36)
    elif name=='wharf':
        for u in [.47,2.01,6.88,8.42]:
            p.window(0,u,h,16,1.14,26)
            p.window(0,u,h,104,1.14,31)
        for u in (a-1.12,a+.92):
            face(0,u,h,.23,51,0,'#3d4746')
            for k in range(1,48,8):line((u,h,k),(u+.22,h,k+5),'#ebae4c',3)
        sign(0,a-2.74,h+.13,57,133,26,'  汉 口 货 栈  ','#482f2b','#ebc489',20)
        sign(1,.34,w+.09,16,49,32,' 03 ','#1d3547',IVORY,26)

def rooms(p,name,z):
    labels={'school':['好好学习','阅览室'],'ferry':['汉口  轮渡'],'grocer':['烟 酒 糖'],
            'fish':['今日江鲜'],'customs':['通关验讫','航运处','江汉电台','钟楼机房'],
            'court':['家和兴旺','平安'],'attic':['门房','南巷公寓','听雨'],'wharf':['入库处','调度室']}
    if name in labels:
        p.sign(1,2.21,0,27,49,16,labels[name][z],'#404143','#ffdfa4',10)
    if name=='customs' and z==3:
        p.decal(0,3.82,0,11,dial(True))
        for i in range(4):
            p.line((3.72+i*.81,.08,43),(3.72+i*.81,.08,9),'#b98e58',1)
