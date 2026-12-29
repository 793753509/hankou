"""Original 24:12 pixel art for the theatre row and southern garden walk."""
import math
from random import Random
import quarters
from shopfronts import panel, letters

INK='#172430'
BRASS='#d39e60'
IVORY='#ffdfaa'
STEEL='#718593'
SLATE='#36465a'
RED='#b03e32'
WOOD='#915340'
TEAL='#347878'
MINT='#8ee5c0'
GOLD='#ffb054'
PROPS=set(quarters.SPECIAL)-{'lamp','bollard','lifebelt','postbox'}


def street(p,kind,w,h):
    b,f,l,e,xy,d=p.box,p.face,p.line,p.ellipse,p.xy,p.d
    r=Random(kind)
    x,y=w*.5,h*.5
    xy(-.07,-.09,w+.26,h+.24,0,(9,17,25,140))
    if kind=='hedge':
        b(0,0,w,h,9,'#715949')
        b(-.05,-.05,w+.1,h+.1,3,'#b1a07a',z=8)
        for k in range(185):
            c=r.choice(['#405343','#467143','#8ea154'] if k<150 else ['#f09a5d','#eccc93','#d2586b'])
            e(r.uniform(.04,w-.04),r.uniform(.04,h-.04),r.randint(11,23),3,2,c)
    elif kind in ('fountain','well','sundial'):
        radius=int(w*31)
        for z in range(10):e(x,y,z,radius-3 if 3<z<8 else radius,radius//2,'#998772' if z==9 else '#615855')
        e(x,y,10,radius-7,(radius-7)//2,INK if kind=='well' else TEAL)
        if kind=='fountain':
            for j in range(48):
                u,v=p.P(x,y,11)
                a=r.randrange(-79,79);m=r.randrange(-29,29)
                d.line((u+a,v+m,u+a+6,v+m),r.choice(['#74acb1','#255862','#99bfb2']))
            for z in range(11,63):
                k=9+(z%22)**2//12
                e(x,y,z,k,k//2,'#786f65' if z%22<19 else '#b19a79')
            for a in range(10):
                t=a*math.pi/5
                dx,dy=math.cos(t),math.sin(t)
                for m in range(24):
                    e(x+m*.06*dx,y+m*.06*dy,51+2.8*m-.19*m*m,1,1,'#99ceca')
            e(x,y,64,6,5,'#cfd6c4');p.glow(x,y,38,90,55,'#68d9c7',.22)
        elif kind=='well':
            for j in (.16,w-.25):b(j,y,.1,.12,44,WOOD)
            b(.07,y,w-.15,.15,5,WOOD,z=43)
            l((x,y,46),(x,y,16),BRASS,2)
            b(x-.27,y-.25,.54,.46,10,'#875335',z=14)
        else:
            e(x,y,11,radius-7,(radius-7)//2,BRASS)
            p.poly([(x,y,11),(x,y,36),(x+.41,y,11)],SLATE)
            for j in range(12):e(x+.54*math.sin(j*.524),y+.54*math.cos(j*.524),12,2,1,IVORY)
    elif kind=='bandstand':
        for j in range(3):b(.14*j,.14*j,w-.28*j,h-.28*j,4,'#c09d74',z=j*4)
        for a in [.5,w-.68]:
            for o in [.51,h-.68]:
                b(a,o,.15,.15,59,RED,z=11)
                for z in (12,57,65):b(a-.05,o-.05,.25,.25,4,BRASS,z=z)
        for z,span,base,c in [(69,2.51,93,'#407276'),(94,1.79,124,'#347074')]:
            for i in range(4):
                a=math.pi*i/2+math.pi/4
                def tile(t,step):
                    s=1-step
                    return (x+span*math.cos(t)*s*1.44,y+span*math.sin(t)*s*1.44,base-(base-z)*s**2)
                for j in range(10):
                    A,B=j/10,(j+1)/10
                    p.poly([tile(a,A),tile(a+1.57,A),tile(a+1.57,B),tile(a,B)],p.tint(c,-i*9))
                    l(tile(a,A),tile(a+1.57,A),'#183344')
                    l(tile(a,A),tile(a,B),BRASS,2)
        e(x,y,125,5,5,BRASS);l((x,y,122),(x,y,141),IVORY,2)
        for u in (.48,w-.48):p.lantern(u,h-.26,57)
    elif kind in ('kiosk','tramstop'):
        for u in [.04,w-.16]:b(u,.03,.1,.12,54,SLATE)
        b(0,0,w,.12,31,'#5a4c47',z=14)
        b(-.14,-.08,w+.28,h+.3,5,'#517e75' if kind=='tramstop' else RED,z=53)
        if kind=='kiosk':
            b(.06,.36,w-.12,.74,17,WOOD)
            for j in range(4):
                b(.12+j*.41,.48,.35,.47,4+2*(j%2),'#e2c293',z=17)
                f(0,.21+j*.41,.49,.18,1,20,INK)
            p.sign(0,.26,.17,31,35,18,'书 报',RED,IVORY,12)
        else:
            b(.16,.26,w-.32,.57,12,WOOD)
            p.sign(0,.29,.15,21,55,20,'电车站','#184857',IVORY,12)
    elif kind=='presscart':
        b(.18,.14,w-.35,h-.25,7,WOOD,z=10)
        for x1 in [.41,w-.45]:
            u,v=p.P(x1,h,9)
            d.ellipse((u-8,v-8,u+8,v+8),INK,BRASS,2)
            e(x1,h,9,3,3,STEEL)
            for j in range(8):b(x1-.17,.21,.56,.65,2,'#b69f74' if j%2 else IVORY,z=17+j*2)
            b(x1+.08,.19,.08,.7,1,INK,z=33)
    elif kind=='sampan':fixture(p,'boat',w,h)
    elif kind=='vases':fixture(p,'clay',w,h)
    elif kind=='lockers':fixture(p,'slots',w,h)
    elif kind=='rope':
        for z in range(0,24,2):
            e(x,y,z,17,9,BRASS)
            e(x,y,z+1,16,8,'#8f6948')
            e(x,y,z+1,6,3,INK)
    else:raise ValueError(kind)


def fixture(p,kind,w,h):
    b,f,l,e,xy,d=p.box,p.face,p.line,p.ellipse,p.xy,p.d
    x,y=w*.5,h*.5
    r=Random(kind)
    def table(z):
        for u in [.05,w-.17]:
            for v in [.03,h-.13]:b(u,v,.1,.1,z,WOOD)
        b(0,0,w,h,3,BRASS,z=z-3)
    if kind=='oven':
        b(0,0,w,h,32,'#914139')
        for z in range(0,32,4):
            f(0,0,h,w,1,z,'#512f2c')
            for i in range(5):f(0,(z%8)*.047+i*.4,h,.045,4,z,'#6a3024')
        b(-.06,-.06,w+.12,h+.12,4,STEEL,z=32)
        b(.34,.34,.47,.42,18,SLATE,z=36)
        b(.29,.29,.58,.54,4,STEEL,z=53)
        f(0,.31,h,1.45,18,8,INK)
        f(0,.41,h,1.25,4,10,RED)
        for i in range(7):
            u=.48+i*.16
            p.poly([(u,h,10),(u+.13,h,10),(u+.06,h,r.randint(14,22))],GOLD)
        p.glow(x,h,13,33,26,'#fb8333',.52)
    elif kind=='clay':
        for j,(u,v) in enumerate([(.39,.33),(1.09,.27),(.86,.61),(1.52,.63)]):
            m=26-j*3
            c=['#b5684c','#4c969a','#a65b3e','#ca8c58'][j]
            for z in range(m):
                k=round(5+5*math.sin((z/m+.08)*math.pi))
                e(u,v,z,k,k//2,p.tint(c,37 if z in (6,8,m-2) else -7))
            e(u,v,m,6,3,BRASS);e(u,v,m,4,2,INK)
    elif kind in ('camera','projector'):
        if kind=='camera':
            for a,o in [(.03,.2),(w-.08,.15),(x,h-.1)]:l((a,o),(x,y,24),WOOD,3)
            b(.23,.17,.69,.58,14,WOOD,z=23)
            for i in range(6):b(.32,.54+i*.06,.52,.06,11,INK if i%2 else SLATE,z=25)
            e(.59,.94,30,7,7,INK);e(.59,.95,30,4,4,STEEL);e(.57,.95,32,2,2,IVORY)
        else:
            table(14);b(.31,.13,1,.54,13,SLATE,z=14)
            for u in [.39,1.1]:
                a,o=p.P(u,.42,34)
                d.ellipse((a-10,o-10,a+10,o+10),INK,STEEL,2)
                for t in range(5):
                    q=a+5*math.cos(t*1.26);s=o+5*math.sin(t*1.26)
                    d.ellipse((q-2,s-2,q+2,s+2),STEEL)
            b(.24,.7,.43,.12,7,BRASS,z=18)
    elif kind=='backdrop':
        for u in (0,w-.12):b(u,0,.12,h,48,WOOD)
        b(0,.07,w,.1,3,BRASS,z=46)
        board,g=panel(72,44,'#9faab2')
        g.ellipse((46,7,59,20),IVORY)
        for i in range(3):
            g.polygon([(0,44),(0,26+i*5),(18,11+i*7),(37,25+i*6),(54,21+i*6),(72,26+i*4),(72,44)],
                      ['#6d9290','#516d70','#30504e'][i])
        for k in range(11):g.line((5+k*6,37,9+k*6,37),STEEL)
        p.decal(0,.1,h,3,board)
    elif kind=='drum':
        for z in range(25):
            k=14+round(4*math.sin(z/8))
            e(x,y,z,k,k//2,BRASS if z in (1,2,20,22) else RED)
        e(x,y,25,15,8,IVORY)
        for i in (0,.26):l((x-.27+i,y-.2,26),(x+.37-i,y+.27,28),WOOD,2)
    elif kind=='costume':
        for u in (.03,w-.15):b(u,y,.11,.13,43,WOOD)
        b(.03,y,w,.11,3,BRASS,z=42)
        for i,c in enumerate([RED,TEAL,'#55405b','#d9803c','#286179']):
            a=.18+i*.35
            l((a+.16,y,42),(a+.16,y,37),BRASS)
            b(a,y-.11,.34,.41,32,c,z=6)
            for z in (8,21,35):f(0,a,y+.31,.34,2,z,IVORY)
            f(0,a+.16,y+.3,.045,29,6,BRASS)
    elif kind in ('pastry','type','orchids'):
        table(15)
        if kind=='pastry':
            for j in range(2):
                for i in range(5):
                    u,v=.26+i*.39,.19+j*.36
                    e(u,v,17,7,5,WOOD);e(u,v,19,6,4,BRASS);e(u,v,20,4,2,IVORY)
            for a in (.04,w-.08):b(a,.09,.04,.58,15,STEEL,z=15)
            b(0,0,w,h,2,(150,197,195,210),z=30)
        elif kind=='type':
            for i in range(8):
                for j in range(5):b(i*.2,.01+j*.19,.16,.14,r.randint(2,5),p.tint(STEEL,r.randint(-29,31)),z=15)
        else:
            for a in (.27,.71,1.18,1.65):
                b(a-.18,.24,.34,.4,7,WOOD,z=15)
                for j in range(8):
                    u,v,z=a+r.uniform(-.21,.21),r.uniform(.19,.76),r.randint(28,40)
                    l((a,.42,21),(u,v,z),'#47713c',2)
                    e(u,v,z,3,2,r.choice(['#e07684','#eca04d','#efdfaa','#84a042']))
    elif kind=='press':
        b(.11,.08,w-.22,h-.16,21,SLATE)
        b(0,0,w,h,3,STEEL,z=21)
        for u in (.29,2.15):
            b(u,.1,.24,.94,16,SLATE,z=24)
            b(u-.05,.07,.32,1,2,BRASS,z=39)
        for v,z in [(.3,33),(.56,27),(.72,36)]:
            b(.47,v,1.68,.17,5,INK if z<33 else STEEL,z=z)
        b(.77,.73,1,.57,1,IVORY,z=27)
        for k in range(3):xy(.86,.87+.11*k,.8,.02,28,INK)
        a,o=p.P(2.31,1.21,25)
        d.ellipse((a-11,o-11,a+11,o+11),INK,RED,3)
        for i in range(5):d.line((a,o,a+11*math.cos(i*1.26),o+11*math.sin(i*1.26)),RED,2)
    elif kind=='beacon':
        for z in range(42):
            k=round(12+4*math.sin(z/3))
            e(x,y,z,18 if z<9 else k,8 if z<9 else k//2,SLATE if z<13 or z>36 else '#c85930')
        e(x,y,26,9,11,GOLD);e(x,y,29,5,7,IVORY)
        for a in (x-.46,x+.46):l((a,y,8),(a,y,41),BRASS,2)
        p.glow(x,y,27,30,28,'#ff9537',.46)
    elif kind=='pool':
        b(0,0,w,h,11,STEEL)
        b(-.03,-.03,w+.06,h+.06,2,'#d9d2ab',z=10)
        xy(.12,.12,w-.24,h-.24,12,TEAL)
        for j in range(28):e(r.uniform(.22,w-.22),r.uniform(.25,h-.25),12,3,1,r.choice([MINT,STEEL,'#519c9d']))
        for i in range(6):f(0,i*.36,h,.028,9,1,INK)
    elif kind=='mail':
        for u,v,c in [(.33,.27,'#b69765'),(1.13,.22,TEAL),(.74,.56,'#bdac84')]:
            for z in range(21):
                k=round(6+6*math.sin(z/6.3))
                e(u,v,z,k,k//2,WOOD if z==17 else c)
            b(u-.16,v+.13,.27,.08,5,IVORY,z=8)
            e(u,v,21,6,4,c)
    elif kind=='slots':
        b(0,0,w,h,37,SLATE)
        for i in range(6):
            for j in range(4):
                u=i*w/6+.02
                f(0,u,h,w/6-.041,8,j*9+1,TEAL)
                f(0,u+.048,h,.25,2,j*9+5,INK)
                f(0,u+.091,h,.14,1,j*9+2,IVORY)
    elif kind=='velvet':
        for j in range(3):
            a=j*.91
            b(a+.32,.3,.22,.13,9,INK)
            b(a+.07,.07,.78,.68,6,'#ad4135',z=9)
            b(a+.04,.66,.83,.15,18,'#9b3336',z=11)
            f(0,a+.08,.81,.74,2,27,BRASS)
            f(0,a+.32,.81,.25,3,22,INK)
            f(0,a+.41,.81,.08,2,23,IVORY)
            for t in (.07,.81):b(a+t,.06,.07,.56,4,WOOD,z=15)
    elif kind=='stretcher':
        table(12)
        b(0,0,w,h,4,'#e0ddbf',z=12)
        b(.04,.07,.43,h-.14,4,'#f5eacb',z=16)
        b(.9,.02,1.38,h-.03,3,'#63a99e',z=16)
        for a in (.14,w-.14):
            e(a,h,3,4,4,INK)
            l((a,h,6),(a,h,22),STEEL,2)
        l((.14,h,22),(w-.14,h,22),STEEL,2)
    elif kind=='boat':
        for z in range(15):
            k=.26+z*.03
            p.poly([(0,y,z),(.69,y-k,z),(w-.37,y-k,z),(w,y,z),(w-.37,y+k,z),(.69,y+k,z)],
                   '#934536' if z<11 else '#3f7078' if z<14 else BRASS)
        p.poly([(.3,y,15),(.76,y-.54,15),(w-.4,y-.54,15),(w-.18,y,15),(w-.4,y+.54,15),(.76,y+.54,15)],INK)
        for u in (1,1.88,2.76):b(u,y-.6,.32,1.2,2,'#b3794d',z=15)
        l((.39,y-.18,17),(3.49,y+.41,19),IVORY,2)
    else:raise ValueError(kind)


def facade(p,kind,name,w,h,a,design):
    """Different silhouettes at map scale, illustrated signs at street scale."""
    b,f,l,e=p.box,p.face,p.line,p.ellipse
    roof=sum(design.floors)
    def fascia(label,tone,text=IVORY,z=55,size=17,spacing=3,weight=800):
        width=(size+spacing)*len(label)+15
        height=size+11
        img,g=panel(width,height,tone)
        g.rectangle((1,1,width-2,height-2),outline=text)
        letters(g,9,5,label,size,text,weight,spacing)
        p.decal(0,a-width/48,h+.12,z,img)
    def windows(xs,lit=False,width=1.24):
        for i,x in enumerate(xs):p.window(0,x,h,13,width,28,lit and i%2==0)
    def mast(x,y,z,length):
        for i in range(3):
            u=x+i*.55
            l((u,y,z),(x+.55,y,z+length),SLATE,3)
        for j in range(7):
            t=j/7
            u=x+.55*t
            v=x+1.1-.55*(t+1/7)
            l((u,y,z+t*length),(v,y,z+(t+1/7)*length),BRASS,2)
        e(x+.55,y,z+length,4,4,GOLD);p.glow(x+.55,y,z+length,26,26,'#ec6043',.69)
    if kind=='kiln':
        for x,y,m in [(2.03,2.65,105),(4.43,2.52,73)]:
            for z in range(m):
                k=15-int(z/m*6)
                e(x,y,roof+15+z,k,k//2,'#633830' if z%5==0 else '#9f5742' if z<m-9 else STEEL)
            e(x,y,roof+15+m,7,4,INK)
        windows([.72,2.26,7.29,8.61],True,1.14)
        for x in [.6,2.55,4.5,7.12,9.1]:
            l((x,h,78),(x,h+.76,53),SLATE,3)
        b(-.1,h,w+.2,.8,4,STEEL,z=51)
        fascia(name,'#622d25',z=58,size=21,spacing=7)
        p.sign(1,.41,w+.02,25,46,23,'陶 器',WOOD,IVORY,15)
    elif kind=='studio':
        fascia(name,'#402c42',z=56,size=16,spacing=5,weight=450)
        for x in (.51,5.19,6.42):
            board,g=panel(25,33,BRASS)
            g.rectangle((2,2,22,30),fill='#776555')
            g.ellipse((7,6,17,21),fill='#ebbd87')
            g.pieslice((6,4,18,17),180,360,INK)
            g.pieslice((3,20,21,39),180,360,SLATE)
            p.decal(0,x,h+.08,11,board)
        img,g=panel(47,35)
        g.rounded_rectangle((1,5,44,32),radius=4,fill=INK,outline=IVORY,width=2)
        g.rectangle((6,1,19,7),BRASS)
        for size,c in [(11,BRASS),(9,INK),(6,TEAL),(3,SLATE)]:g.ellipse((24-size,19-size,24+size,19+size),c)
        g.ellipse((20,13,23,16),MINT)
        p.decal(1,4.73,w+.13,68,img)
    elif kind=='opera':
        for x in (.43,2.9,4.47,7.16,8.82,11.27):
            b(x,h,.34,.34,94,RED,z=1)
            for z in (1,5,81,90):b(x-.07,h,.48,.4,5,BRASS,z=z)
        for j in range(5):
            b(.17-j*.074,h,w-.34+.148*j,.21+j*.13,3,TEAL,z=91+j*3)
            for u in (0,w):
                l((u,h,91+j*3),(u+(-.9 if u==0 else .9),h+.6,106+j*3),BRASS,3)
        for u in [1.54,3.78,8.1,10.3]:p.lantern(u,h+.71,69)
        for t in (1.13,9.36):
            for j,c in enumerate('楚剧'):
                p.sign(0,t,h+.16,31-j*18,25,19,c,'#6a2423',IVORY,15)
        for i,c in enumerate(name):p.sign(0,3.59+i*1.2,h+.29,54,29,31,c,'#512226',IVORY,23)
        p.glow(5.87,h,62,100,46,'#e47c34',.44)
    elif kind=='bakery':
        windows([.41,1.64,5.05,6.29],True,1.12)
        for j in range(23):
            c='#e8b671' if j%2 else '#94322c'
            b(.08+j*.34,h,.35,.98,4,c,z=52)
            f(0,.08+j*.34,h+.98,.34,6,46,c)
        fascia(name,'#71342b',z=60,size=14,spacing=5)
        img,g=panel(54,29)
        g.ellipse((2,5,51,26),fill='#c47330',outline=IVORY,width=3)
        for i in range(4):g.line((15+7*i,9,11+7*i,18),IVORY,3)
        p.decal(1,4.02,w+.1,48,img)
    elif kind=='press':
        windows([.55,2.04,5.83,7.35,8.69],False,1.05)
        fascia(name,'#e4cca1',INK,58,21,8,900)
        for i in range(3):
            x=2+i*2.44
            p.poly([(x,.64,roof+6),(x+1.68,.64,roof+26),(x+1.68,7.5,roof+26),(x,7.5,roof+6)],'#577282')
            f(1,.64,x+1.68,6.86,20,roof+6,'#243a46')
            for t in range(14):
                l((x,.64+t*.52,roof+6),(x+1.67,.64+t*.52,roof+27),INK,2)
        p.sign(1,.3,w+.1,53,60,18,'夜  报',IVORY,INK,15)
    elif kind=='signal':
        mast(4.08,3.09,roof+5,115)
        for i in range(3):
            for q,dir_ in [(2.52,-1),(6.32,1)]:
                l((4.58,3.09,roof+70+i*11),(q,3.09,roof+70+i*11),STEEL,2)
                if i==2:p.poly([(q,3.09,roof+91),(q+1.25*dir_,3.09,roof+75),(q,3.09,roof+64)],RED if dir_==1 else GOLD)
        windows([.52,1.97,5.67,7.19],True)
        for z in (47,51,84,90):f(0,0,h,w,3,z,'#b5d7cd')
        fascia(name,'#193840',MINT,56,17,7)
        p.sign(1,1.16,w+.06,37,43,31,'07',SLATE,IVORY,24)
        p.glow(4,h,65,77,36,'#69c2eb',.25)
    elif kind=='bath':
        for x in (1.6,7.74):
            for z in range(30):
                e(x,3.56,roof+19+z,26,13,STEEL if z%8 else SLATE)
            e(x,3.56,roof+49,24,12,'#99a097')
            for u in (-.28,.28):l((x+u,3.56,roof+46),(x+u,3.56,roof+63),INK,2)
        for x in (.6,2.06,6.97,8.36):
            p.window(0,x,h,11,1.14,34,False)
            f(0,x,h+.03,1.14,17,14,'#78a3ad')
        fascia(name,'#22475e','#9fe3f4',58,21,9,500)
        for j in range(3):
            pts=[(w+.08,1.58+j*.4+.13*math.sin(9*k/12),24+k*1.72) for k in range(13)]
            for v,u in zip(pts,pts[1:]):l(v,u,MINT,2)
    elif kind=='garden':
        # Green glass greenhouse with a ridge vent and iron rafters.
        for x in [.24,1.63,2.44,5.52,6.66]:
            p.window(0,x,h,9,1.01,36)
        for side,x in enumerate([0,w]):
            p.poly([(x,0,roof+3),(w/2,0,roof+36),(w/2,h,roof+36),(x,h,roof+3)],['#639489','#3d655e'][side])
            for j in range(17):
                l((x,j*.5,roof+3),(w/2,j*.5,roof+36),'#23423f',2)
            for j in range(5):
                u=x+(w/2-x)*j/5
                l((u,0,roof+4+j*6.6),(u,h,roof+4+j*6.6),'#9bbfa3',1)
        for x in (.38,1.61,2.71,5.61,6.65):
            for j in range(9):e(x+j*.11,h+.07,17+math.sin(j/3)*7,3,3,[RED,GOLD,MINT][j%3])
        for j in range(3):p.window(1,.46+j*1.27,w,12,1.12,30)
        fascia(name,'#385536','#dbe7a4',54,16,6,500)
    elif kind=='post':
        for u in [.45,2.55,3.57,6.29,8.24,10.1]:
            b(u,h,.34,.26,95,'#ceb490')
            for z in (0,5,85,90):b(u-.1,h,.53,.31,4,'#dfbc81',z=z)
        p.poly([(1,h,roof+13),(5.5,h,roof+44),(10,h,roof+13)],'#ccaf7d')
        p.poly([(1.8,h,roof+16),(5.5,h,roof+40),(9.2,h,roof+16)],'#936c49')
        img,g=panel(44,25,IVORY)
        g.rectangle((0,0,43,24),outline=TEAL,width=2)
        g.line([(1,1),(22,15),(42,1)],TEAL,2)
        p.decal(0,4.6,h+.12,roof+11,img)
        fascia(name,'#175443','#e5d1a2',54,19,8)
        p.sign(1,3.22,w+.04,56,75,20,'P O S T','#175443',IVORY,14)
    elif kind=='cinema':
        for i in (0,1):
            t=.68+6.74*i
            f(0,t,h,1.73,85,12,INK)
            for j in range(19):
                for u in [t+.04,t+1.48]:f(0,u,h,.16,2,15+j*4,IVORY)
            for j,c in enumerate(['首映','夜场'][i]):
                p.sign(0,t+.35,h+.06,60-j*24,26,24,c,'#632338',IVORY,19)
        b(2.28,h,5.64,1.33,16,'#93403a',z=58)
        for s in (59,71):
            for j in range(27):e(2.4+j*.2,h+1.33,s,2,2,IVORY if j%5 else RED)
        fascia(name,'#532137','#ffc18e',75,19,8,900)
        for u,z in [(2.46,42),(4.88,60),(7.3,42)]:
            b(u-.83,h-.34,1.66,.4,z,'#8b3442',z=roof+4)
            for x in [-.49,-.23,.03,.29,.55]:f(0,u+x,h+.08,.065,z-8,roof+10,'#e5a075')
        p.glow(5,h,85,104,62,'#ee6650',.47)
    elif kind=='clinic':
        windows([.4,1.68,5.52,6.63],True,.98)
        f(1,.08,w,h-.16,11,41,RED)
        fascia(name,'#eae2bc','#8d3732',55,14,5,900)
        for x in (3.93,4.08):l((x,4,roof+14),(x,4,roof+86),INK,2)
        board,g=panel(58,52,'#e0dfbf')
        g.rectangle((2,2,55,49),outline=RED)
        g.rectangle((22,6,36,45),RED);g.rectangle((8,18,49,32),RED)
        p.decal(0,2.88,4,roof+39,board)
        p.glow(4,4,roof+61,48,39,'#e08257',.31)
    elif kind=='yard':
        for u in (.91,9.86):
            for z in range(14,88,11):
                f(0,u,h,1.21,9,z,'#3e5360')
                f(0,u+.03,h,1.14,1,z+7,STEEL)
        for u in (3.46,8.52):
            b(u,h,.22,.29,82,SLATE)
            for j in range(9):l((u,h+.31,j*8),(u+.21,h+.31,j*8+4),GOLD,3)
        fascia(name,'#223342','#edb257',64,23,7)
        for j in range(7):
            f(1,.46+j*1.29,w,1.13,23,60,INK)
            f(1,.51+j*1.29,w,1.04,18,63,'#986142' if j%2 else SLATE)
        # One roof-mounted derrick, including tie cable and a hanging hook.
        mast(7.6,5,roof+30,90)
        for z in [39,48]:l((8.09,5,roof+z),(12.85,5,roof+z+34),GOLD,4)
        for j in range(8):l((8.09+j*.59,5,roof+39+j*4.25),(8.67+j*.59,5,roof+52+j*4.25),BRASS,2)
        l((8.13,5,roof+116),(12.85,5,roof+82),INK,2)
        l((12.85,5,roof+82),(12.85,5,roof+27),INK,2)
        b(12.69,4.91,.32,.19,10,BRASS,z=roof+18)
    else:raise ValueError(kind)


def interior(p,kind,z,w,h,title):
    f,l,b=p.face,p.line,p.box
    if kind=='opera' and not z:
        for u in (2.57,9.77):
            for j in range(12):
                f(0,u+j*.12,0,.13,44,6,RED if j%2 else '#792831')
                f(0,u+j*.12,0,.13,2,13,BRASS)
        p.sign(0,4.51,0,16,65,31,'楚  剧','#692925',IVORY,21)
    elif kind=='cinema' and not z:
        f(0,2.81,0,4.39,46,3,INK)
        f(0,2.94,0,4.13,40,6,'#e8d8af')
        for i in range(8):
            t=3.07+i*.49
            f(0,t,0,.47,8+9*(i%3),6,'#a2917d')
        p.sign(0,4.1,0,23,49,20,'夜 航',SLATE,IVORY,13)
    elif kind in ('bath','clinic'):
        for i in range(h*3):
            for j in range(4):f(1,i/3,.04,.31,4,2+j*5,['#83ad9f','#a0bfb2','#bdbd99'][(i+j)%3])
        if kind=='clinic':
            f(1,1.79,.04,1.28,27,23,IVORY)
            f(1,2.31,.04,.27,21,26,RED)
            f(1,2.06,.04,.78,6,34,RED)
    elif kind=='studio' and z:
        for i in range(9):
            f(0,2.53+i*.49,.06,.41,13,31,INK)
            f(0,2.66+i*.49,.06,.15,7,35,RED)
        p.glow(5,1,36,83,71,'#bc4136',.54)
    elif kind in ('press','yard','kiln'):
        for i in range(h*2):
            l((0,i*.5,14),(0,i*.5+.34,20),GOLD if i%2 else INK,4)
        for u in (2.01,w-2.4):
            l((u,.06,40),(u,.06,13),INK,4)
            l((u,.06,40),(u,.06,13),STEEL,2)
    elif kind=='post':
        p.sign(0,.42,0,21,46,19,'信  件','#175443',IVORY,14)
    elif kind=='signal':
        for u,c in [(1.86,GOLD),(2.57,RED),(3.28,MINT)]:
            p.poly([(.11,u,46),(.11,u+.62,32),(.11,u,23)],c)
    elif kind=='garden':
        for u in (.61,2,3.4,4.7):p.window(1,u,0,15,1.16,30)
    if kind not in ('clinic','signal','garden'):
        p.sign(1,2.47,.07,26,60,19,title,'#3a3735',IVORY,10)
