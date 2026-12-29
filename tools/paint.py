"""Original pixel scenery. All distances are in floor-plan units, heights in pixels."""
from pathlib import Path
import json, math, random, re
from PIL import Image, ImageDraw, ImageFont, ImageColor
import numpy as np
from fontTools import subset
from sprites import vehicles
import shopfronts as shops
import canopy
import architecture, district, fittings, doorways, cityart, boroughs, quarters, townscape, sys
artist=sys.modules[__name__]
from fontTools.ttLib import TTFont

base = Path(__file__).resolve().parents[1]
out = base/'game/art'
out.mkdir(exist_ok=True)
fontfile = base/'build/source.ttf'
if fontfile.exists():
    font = TTFont(fontfile,recalcTimestamp=False)
    ss=subset.Subsetter()
    text=''.join(f.read_text() for f in (base/'game').rglob('*.gd'))
    text+=''.join(Path(mod.__file__).read_text() for mod in (cityart,boroughs,quarters,townscape))
    text+=''.join((base/'tools'/f).read_text() for f in ['metro.py','suspension.py','boulevard.py','parcels.py','plots.json'] if (base/'tools'/f).exists())
    text+=''.join((out/name).read_text() for name in ['fleet.json'] if (out/name).exists())
    ss.populate(text=text+Path(district.__file__).read_text()+Path(__file__).read_text()+Path(shops.__file__).read_text()+''.join(chr(c) for c in range(32,127)))
    ss.subset(font)
    font.save(out/'han.ttf')
# Always render lettering with the shipped subset, even on the artist's machine.
fontfile=out/'han.ttf'
def ink(size):
    f=ImageFont.truetype(str(fontfile),size)
    try:f.set_variation_by_axes([865])
    except (ValueError,OSError):pass
    return f
R=random.Random(1806)
C=R.choice
W,H=1728,1152
O=(848,568)
def start():
    global im,d
    im=Image.new("RGBA",(W,H))
    d=ImageDraw.Draw(im)
def P(x,y,z=0):
    return (round(O[0]+24*(x-y)),round(O[1]+12*(x+y)-z))
def poly(points,c):
    d.polygon([P(*p) for p in points],fill=c)
def line(a,b,c,n=1):
    d.line([P(*a),P(*b)],fill=c,width=n)
def tint(c,v):
    return tuple(max(0,min(255,k+v)) for k in (ImageColor.getrgb(c) if isinstance(c,str) else c))
def xy(x,y,w,h,z,col):
    poly([(x,y,z),(x+w,y,z),(x+w,y+h,z),(x,y+h,z)],col)
def box(x,y,w,h,r,top,left=None,right=None,z=0):
    a,b=x+w,y+h
    poly([(x,b,z),(a,b,z),(a,b,z+r),(x,b,z+r)],left or tint(top,-24))
    poly([(a,y,z),(a,b,z),(a,b,z+r),(a,y,z+r)],right or tint(top,-42))
    xy(x,y,w,h,z+r,top)
def face(side,t,k,w,h,z,c):
    if side: poly([(k,t,z),(k,t+w,z),(k,t+w,z+h),(k,t,z+h)],c)
    else: poly([(t,k,z),(t+w,k,z),(t+w,k,z+h),(t,k,z+h)],c)
def decal(side,t,k,z,img):
    # Slant each pixel column along the building face.
    x,y=P(k,t,z) if side else P(t,k,z)
    w,h=img.size
    for i in range(w):
        sx= w-1-i if side else i
        col=img.crop((sx,0,sx+1,h))
        im.alpha_composite(col,(x-i if side else x+i, y-h+i//2))
def sign(side,t,k,z,w,h,text,bg,fg,sz):
    a=Image.new('RGBA',(w,h),bg)
    g=ImageDraw.Draw(a)
    g.rectangle((1,1,w-2,h-2),outline=fg)
    g.text((w//2,h//2-1),text,font=ink(sz),anchor='mm',fill=fg)
    decal(side,t,k,z,a)
def ellipse(x,y,z,rx,ry,c):
    u,v=P(x,y,z)
    d.ellipse([u-rx,v-ry,u+rx,v+ry],c)
def glow(x,y,z,r,r2,c,power):
    u,v=P(x,y,z)
    l,b=max(0,u-r),max(0,v-r2)
    a,e=min(W,u+r+1),min(H,v+r2+1)
    if l>=a or b>=e:return
    q=np.array(im.crop((l,b,a,e)))
    Y,X=np.mgrid[b:e,l:a]
    strength=np.maximum(0,1-np.sqrt(((Y-v)/r2)**2+((X-u)/r)**2))**2
    q[:,:,:3]=np.minimum(255,q[:,:,:3]+strength[:,:,None]*np.array(ImageColor.getrgb(c))*power).astype('uint8')
    im.paste(Image.fromarray(q),(l,b))
def save(name):
    im.save(out/(name+'.png'),compress_level=5)
def reflect(x,y,spread,height,cols):
    u,v=P(x,y)
    for _ in range(height*3):
        n=R.randrange(height)
        j=int(R.gauss(u,spread*.45))
        d.line((j,v+n,j+R.randint(1,6),v+n),C(cols))
def window(side,t,k,z,w=1.3,h=30,lit=False):
    face(side,t-.1,k,w+.2,h+5,z-2,'#18202b')
    face(side,t,k,w,h,z,'#814531' if lit else '#1b3442')
    for j in range(4):
        face(side,t+w*j/4,k,w/4-.07,h-4,z+2,C(['#e89953','#fec378','#df9455','#aa5736']) if lit else C(['#355060','#233945','#304253']))
    face(side,t,k,w,2,z+h-9,'#14232c')
    face(side,t-.08,k,w+.16,2,z,'#76818a')
    face(side,t+w/2-.04,k,.08,h,z,'#1b2734')
    if lit: glow(k if side else t+w/2,t+w/2 if side else k,z+h//2,42,45,'#fb7e32',.22)
def original_stream(word):
    # Stable MT19937 stream positions from the shipped 0.1.2 scenery.
    # Replacing the architecture must not reshuffle trees, props or meals.
    R.seed(1806)
    R.getrandbits(word*32)


def curb(x,y,n):
    for i in range(n):
        box(x+i,y,.98,.2,2,'#899396' if i%3 else '#5c696e','#414c52')
W,H=1024,816
O=(512,440)
# The full facade is replaced by a cutaway when it would cover the player.
def lantern(x,y,z):
    line((x,y,z+15),(x,y,z-17),'#e9ab51')
    ellipse(x,y,z,8,11,'#521f24')
    ellipse(x,y,z,7,10,'#e74223')
    ellipse(x,y,z,4,10,'#ff7428')
    ellipse(x,y,z+1,2,7,'#ffb244')
    for s in [-10,10]:
        u,v=P(x,y,z+s); d.rectangle((u-4,v,u+4,v+1),'#f5ab48')
    glow(x,y,z,29,33,'#fc5b1c',.53)

def opening(x,y,style):
    # Recess behind the moving leaf. Daylight or counter light falls on
    # the side reveals, not across the solid threshold of a closed door.
    kind,base,edge,light=style
    face(0,x-.85,y,1.7,48,0,'#111b21')
    for j in range(4):
        face(0,x-.83+j*.08,y,.08,46,0,tint(base,-17-j*10))
    face(0,x+.63,y,.2,45,0,tint(base,-41))
    face(0,x-.73,y,1.46,2,44,tint(edge,-27))
    if kind=='lattice':
        for j in range(5):
            u=x-.76+j*.31
            face(0,u,y,.28,9+j%2,37,base)
            face(0,u+.06,y,.15,1,39,edge)
            face(0,u+.115,y,.04,4,40,light)
    if kind=='roll':
        for u in (x-1.07,x+.88):
            face(0,u,y,.19,48,0,'#29343b')
            for z in range(2,46,7):
                line((u,y,z),(u+.15,y,z+5),'#e5a23a',2)
    if kind in ('glass','frost'):
        for u in (x-1.23,x+.88):
            face(0,u,y,.35,45,0,'#203e4d')
            face(0,u+.02,y,.04,43,1,edge)
            line((u+.06,y,23),(u+.3,y,36),'#41848a',2)
            for z in (18,21):face(0,u,y,.35,2,z,edge)
    if kind=='salon':
        for u in (x-1.03,x+.9):
            face(0,u,y,.13,44,0,'#d4b896')
            for z in range(2,40,6):
                line((u,y,z),(u+.11,y,z+3),'#ad3d35' if z%12==2 else '#376887',2)
    if kind in ('stud','fan','brass','plank'):
        for u in (x-1.13,x+.89):
            face(0,u,y,.23,47,0,base)
            for z in range(5,44,5):face(0,u+.065,y,.1,2,z,edge)
            for z in (1,42):face(0,u-.04,y,.31,2,z,edge)
            if kind=='plank':
                face(0,u+.14,y,.05,40,3,tint(base,-32))

def passage(b):
    # Remove precisely the opening in the rear elevation. The doorway
    # atlas supplies the jamb, lintel and leaf in either direction.
    u,v=P(b,0)
    for dx in range(-20,21):
        d.line((u+dx,v+dx//2-47,u+dx,v+dx//2-1),fill=(0,0,0,0))

def store():
    architecture.Builder(d,P,decal,box).house(architecture.NOODLES,0,0,8,6)
    for x in (3.15,6.7):
        glow(x,6,114,39,42,'#ed802c',.19)
    opening(3,6,doorways.TYPES['noodle'][0])
    box(.21,6,7.58,.18,3,'#92603e','#422029','#271920',91)
    decal(0,.22,6.18,58,shops.noodle_house())
    for i in range(23):
        box(.25+.325*i,6.19,.32,.23,4,'#883128' if i%2 else '#be5032','#5e2023' if i%2 else '#822424','#58222a',56)
        face(0,.25+.325*i,6.42,.32,1,56,'#f1ad5a')
    for x in [2.05,4.85,7.4]:
        lantern(x,6.5,45)
    # Green enamel address plate and vertical breakfast sign.
    sign(1,3.77,8.05,45,23,11,'118','#18465e','#cef5e2',8)
    decal(1,2.89,8.03,10,shops.menu())
    box(7.99,5.55,1.12,.17,3,'#415052',z=109)
    line((8.09,5.6,96),(8.8,5.6,109),'#222832',2)
    line((8.65,5.7,103),(8.65,5.7,110),'#382a26',2)
    decal(0,8.13,5.78,49,shops.breakfast())
    glow(8.65,5.8,78,35,48,'#26c79e',.39)
    for x in (1,3,5,7):glow(x,6,30,60,65,'#ff8423',.28)
    cityart.access(artist,'noodle',8)
    cityart.number(artist,3,6,0)
def cutaway(second):
    # Back walls, kitchen tilework and room floor.
    for i in range(8):
        for j in range(6):
            if second:
                for k in range(4):xy(i,j+k/4,.99,.24,0,tint('#956a4f',R.randint(-12,10)))
            else:
                for a in range(2):
                    for b in range(2):xy(i+a*.5,j+b*.5,.48,.48,0,tint('#908876' if (a+b)%2 else '#aaa08a',R.randint(-9,9)))
    for s,t,L in [(0,0,8),(1,0,6)]:
        face(s,0,t,L,50,0,'#596863' if s else '#818775')
        face(s,0,t,L,21,0,'#1e4c49' if s else '#2c6661')
        for j in range(1,5):face(s,0,t,L,1,j*5,'#456e65')
        for j in range(L*3):face(s,j/3,t,.025,21,0,'#274740')
        face(s,0,t,L,4,0,'#202c31')
        face(s,0,t,L,3,20,'#977a5b')
        face(s,0,t,L,3,47,'#b2a18d')
    window(0,2.4,0,18,1.8,23,False)
    if second:window(0,5.45,0,15,1.6,25,False)
    else:passage(6)
    sign(1,2.7,0,24,60,20,'江城夜行' if second else '早 点 过 早','#7b2922','#ffce8f',10)
    sign(0,.37,0,25,35,16,'2F' if second else '1F','#2b393e','#ffee9e',13)
    # The second floor looks down into a stairwell instead of a third storey.
    if second:
        xy(.42,.48,1.88,1.49,1,'#30282a')
        for j in range(6):
            x=2.05-j*.22
            xy(x,.54,.2,1.35,1,tint('#a3754e',-14*j))
            line((x+.2,.53,1),(x+.2,1.9,1),tint('#f1b975',-20*j))
        for y in (.51,1.95):
            for j in range(4):
                box(.44+j*.55,y,.066,.066,17,'#7f5438')
            line((.44,y,17),(2.2,y,17),'#613d32',3)
            line((.44,y,19),(2.2,y,19),'#b27c4a')
    else:
        for j in reversed(range(8)):
            x=2.05-j*.22
            height=j*4+3
            box(x,.5,.22,1.45,height,'#c89662','#604232','#735242')
            line((x+.2,.53,height),(x+.2,1.9,height),'#f1b975')
        line((.44,1.95,43),(2.3,1.95,10),'#503d33',3)
        for j in range(4):line((.5+j*.53,1.95,42-j*9),(.5+j*.53,1.95,30-j*9),'#544033',2)
    if not second:
        # Rear door threshold and window.
        xy(5.2,0,1.6,.3,1,'#9a7c52')
        xy(2.3,5.65,1.4,.35,1,'#ad6332')
        xy(7.65,1.32,.35,1.36,1,'#78a69e')
    for x,y in [(2.8,3.9),(4,.35),(5,4.4)]:
        glow(x,y,7,75,48,'#ffb65c',.32)
    for x,y in [(1.5,3.4),(5.35,4.4)]:
        if second:xy(x,y,.93,.61,1,'#b69574')
def rails():
    for u,v in [(0,2.14),(3.86,4.14)]:
        box(u,5.98,v,.1,10,'#a69d84','#674e42')
    for u,v in [(0,1.23),(2.77,3.23)]:box(8,u,.12,v,10,'#96968a')
    box(8,1.24,.1,1.52,5,'#6fb7ac')
    for j in (1.24,2.76):box(8,j,.1,.08,30,'#39504f')
    line((8,1.24,30),(8,2.76,30),'#75978d',2)
def fragment(name,x,y,base_z=0):
    region=im.getbbox()
    ox,oy=P(x,y,base_z)
    im.crop(region).save(out/(name+'.png'))
    offsets[name]=[region[0]-ox,region[1]-oy]
offsets={}
start();store();fragment('house',0,0)
original_stream(268113)
for i in (0,1):
    start();cutaway(i);fragment('inside'+str(i),0,0)
start();rails();fragment('sill',0,0)
start()
box(0,5.98,8,.1,10,'#a69d84','#674e42')
box(8,0,.12,6,10,'#96968a')
fragment('upstairs',0,0)
door_atlas=doorways.bake(district.BLOCK,out)
# Furnishings and street objects. Each also supplies its floor footprint.
def furniture(kind,w,h):
    if kind=='table':
        for x in (.06,w-.23):
            for y in (.04,h-.2):box(x,y,.15,.15,11,'#51352a')
        box(0,0,w,h,3,'#de9c62','#90573e','#6b4335',11)
        for j in range(3):
            a=R.uniform(.25,w-.23);b=R.uniform(.2,h-.21)
            ellipse(a,b,17,5,3,'#f6e6bc');ellipse(a,b,18,3,1,'#a44825')
        box(.15,.59,.17,.2,5,'#af3b21',z=14)
    elif kind=='kitchen':
        box(0,0,w,h,20,'#9c9990','#587171','#2d4b4d')
        for p in (.3,1.2):
            ellipse(p,h*.5,21,9,5,'#424a46');ellipse(p,h*.5,23,8,4,'#c5cab6')
            ellipse(p,h*.5,24,7,3,'#653720')
        for j in range(2):face(0,.2+j*.94,h,.7,12,3,'#456260')
    elif kind=='bed':
        box(0,0,w,h,8,'#654237');box(.03,.04,w-.06,h-.08,4,'#dccba2',z=8)
        box(.1,.34,.43,1.1,3,'#fff3cf',z=12)
        box(.7,.02,w-.75,h-.03,3,'#548792','#426670','#20485a',12)
        for a in (1,1.8):line((a,.05,15),(a,h,15),'#94bab0',2)
    elif kind=='shelf':
        box(0,0,w,h,28,'#926443','#774b33','#523c36')
        for k in (.5,10,19):
            face(0,.07,h,w-.14,7,k,'#36292a')
            for j in range(int(w*6-1)):face(0,j/6+.12,h,.12,R.randint(3,7),k,C(['#947056','#a65442','#d7bd80','#5d8076']))
    elif kind=='crate':
        box(0,0,w,h,12,'#bc8653','#805538','#5e3c2a')
        for j in range(3):face(0,0,h,w,1,2+j*3,'#583525')
        line((.2,0,13),(.2,h,13),'#594a37',2);line((w-.2,0,13),(w-.2,h,13),'#594a37',2)
    elif kind=='pole':
        box(0,0,w,h,72,'#626971','#39414c','#1d2a37')
        for i in range(5):box(0,0,w,h,3,'#dd9435' if i%2==0 else '#222733',z=i*3)
        line((.2,.2,71),(.3,1.06,79),'#19252f',4)
        ellipse(.3,1.06,78,11,4,'#23323b')
        ellipse(.3,1.06,76,8,2,'#ffeec5')
    elif kind=='barricade':
        box(0,0,w,h,15,'#868983','#394752','#3f4248')
        for j in range(5):face(0,j*w/5+.02,h,w/10,9,4,'#e9a043')
    elif kind=='bin':
        box(0,0,w,h,19,'#336365','#1b494f','#1c3b42')
        box(-.06,-.06,w+.12,h+.12,2,'#608d87',z=19)
        face(0,.16,h,.47,4,11,'#9caa8b')
    elif kind=='bench':
        for x in (.19,w-.25):
            box(x,0,.08,h,9,'#2c3940')
            box(x,.02,.08,.08,21,'#2c3940')
        for z in [12,16,20]:box(0,0,w,.1,3,'#aa7352','#7a4a3e',z=z)
        for i in range(4):box(0,.14+i*.15,w,.126,2,'#b88454',z=8)
things=[
(1,'table',1,3.3,1.5,.92),(1,'table',4.4,3.95,1.49,.95),(1,'kitchen',3.04,.23,1.94,.82),(1,'shelf',5.45,2.75,1.19,.65),
(2,'bed',4.85,.6,2.45,1.8),(2,'shelf',1.2,4,1.47,.62),(2,'table',4.15,3.8,1.55,.95),(2,'crate',6.55,4.59,.8,.67),
(0,'car',-1.91,8.57,3.56,1.55),(0,'pole',-.8,7.25,.21,.21),(0,'bike',5.55,6.5,1.51,.47),(0,'crate',.1,6.28,.86,.68),(0,'bin',8.36,4.61,.8,.73),(0,'tree',10.5,6.54,.42,.42),
(0,'car',6.55,10.68,3.54,1.52),(0,'barricade',9.12,7.36,1.64,.48),
(0,'bin',2.93,-1.18,.85,.68),(0,'crate',3.95,-1.25,.86,.81),(0,'pole',10.95,-3.14,.18,.2),(0,'bike',.12,-1.48,1.64,.54),
(0,'barricade',9.12,2.5,1.15,.55),(0,'barricade',9.12,3.37,1.15,.55),(0,'tree',-2.15,2.8,.43,.4)]
things.extend([(0,'bench',17.4,18.18,2.12,.75),(0,'bench',-4.47,14.65,2.12,.75),
               (0,'bench',5.77,-15.82,2.12,.75),(0,'bench',22.91,22.58,2.12,.75)])
for j,(floor,kind,x,y,w,h) in enumerate(things):
    if kind=="tree":continue
    if kind in ('car','bike'):
        key='p'+str(j)
        _,offsets[key],expected=vehicles[key]
        assert kind==expected
        continue
    start()
    xy(-.08,-.07,w+.2,h+.26,0,(12,20,26,135))
    furniture(kind,w,h)
    fragment('p'+str(j),0,0)
def facade(spec):
    id_,name,_,_,w,h,a,b,design,signage,rooms=spec
    if id_=='customs':cityart.customs(artist)
    else:architecture.Builder(d,P,decal,box).house(design,0,0,w,h)
    if signage:
        # Raise the sign while keeping glass and shutters down at pavement level.
        shop=signage()
        lower=shop.crop((0,shop.height-17,shop.width,shop.height))
        decal(0,a-2.25,h+.01,0,lower)
        decal(0,a-2.25,h+.01,17,shop)
        if id_ in ('pharmacy','clock','barber','garage'):
            # Keep the side fascia above the escape window, with no painted false door.
            decal(1,(h-4.5)*.5,w+.05,48,shop.crop((0,0,shop.width,21)))
        if id_=='market':
            for z in (65,42):line((w-.65,h,z),(w-.65,h+.95,z),'#112330',2)
            decal(1,h,w-.65,41,shops.blade())
        if id_=='barber':
            decal(1,h-.63,w+.42,12,shops.pole())
            line((w,h-.03,48),(w+.42,h-.03,48),'#14202b',3)
    elif id_=='home':
        sign(0,a-.78,h+.05,49,38,12,'同 福 里','#314144','#fff4c1',9)
    elif id_ in quarters.WINDOWS:townscape.facade(artist,id_,name,w,h,a,design)
    else:cityart.signature(artist,id_,w,h,a)
    cool=id_ in ('pharmacy','market','grocer','fish','ferry','post','garden','signal','bath','clinic')
    warm='#76eecf' if cool else '#ffc870'
    opening(a,h,doorways.TYPES[id_][0])
    glow(a,h,48,51,44,warm,.24)
    cityart.number(artist,a,h,[e[0] for e in district.BLOCK].index(id_))
    if id_=='home':
        for x in (a-1.25,a+1.58):lantern(x,h+.2,33)
    cityart.access(artist,id_,w)

def steps(y,up):
    xy(.4,y-.74,1.88,1.46,1,'#26242b')
    for j in reversed(range(8)):
        x=2.05-j*.22
        height=j*4+3 if up else 1
        if up:box(x,y-.72,.22,1.42,height,'#ca955c','#654036','#765337')
        else:xy(x,y-.72,.21,1.4,1,tint('#a7744c',-12*j))
        line((x+.2,y-.7,height),(x+.2,y+.69,height),tint('#ffd28b',0 if up else -16*j))
    a,b=(42,11) if up else (19,19)
    for j in range(4):
        u=.48+j*.54
        line((u,y+.7,a+(b-a)*j/3),(u,y+.7,29-j*9 if up else 1),'#493527',2)
    line((.44,y+.7,a),(2.26,y+.7,b),'#482f24',4)
    line((.44,y+.7,a+1),(2.26,y+.7,b+1),'#b2824f',1)

def interior(spec,z):
    id_,name,_,_,w,h,a,b,design,signage,rooms=spec
    title,material,trim,_=rooms[z]
    tone={'jade':'#336660','moss':'#546446','mint':'#428576','red':'#88433b','steel':'#384d5b',
          'ochre':'#885834','plum':'#633d47'}[trim]
    floor={'tile':'#97a5a0','stone':'#887e71','mosaic':'#b4a18b','boards':'#85634b','wood':'#aa7852','concrete':'#6b7274'}[material]
    plank=material in ('boards','wood')
    xy(0,0,w,h,0,tint(floor,-36))
    for i in range(w):
        for j in range(h):
            if plank:
                for k in range(4):xy(i,j+k*.25,.98,.235,0,tint(floor,R.randint(-10,8)))
            else:
                for u in range(2):
                    for v in range(2):
                        shade=R.randint(-6,6)-(37 if material=='mosaic' and u==v else 0)
                        xy(i+.5*u,j+.5*v,.475,.475,0,tint(floor,shade))
    if z>0 and trim in ('red','plum','ochre'):
        for inset,col in [(0,'#5d3635'),(.11,'#be8c5d'),(.18,'#763439'),(.4,'#914143')]:
            xy(2.62+inset,2.79+inset,w-4-2*inset,h-3.8-2*inset,1,col)
        for j in range(8):xy(3.12+j*.36,3.15,.16,.17,1,'#dfad6b')
    if id_=='garage':
        for j in range(8):xy(3.35+j*.42,4.77,.24,.14,1,'#e2b04e')
        for x in (3.27,6.64):xy(x,2.82,.08,2,1,'#ede4bb')
    for side,length in enumerate((w,h)):
        face(side,0,0,length,52,0,'#9b9881' if side==0 else '#757d76')
        face(side,0,0,length,23,0,tint(tone,-side*12))
        for i in range(length*4):
            face(side,i*.25,0,.027,22,0,tint(tone,-22))
        for top,col in ((0,'#282c2c'),(21,'#cca77d'),(49,'#debd8d')):
            face(side,0,0,length,3,top,col)
        for q in range(25):
            face(side,R.uniform(0,length-.24),0,.19,1,R.randrange(25,49),'#757765')
    window(0,2.73,0,23,1.65,20,False)
    window(1,h-2.63,0,21,1.72,23,z%2==0)
    if z==0:
        passage(b)
        xy(b-.8,0,1.6,.25,1,'#ae8753')
        xy(a-.87,h-.48,1.74,.5,1,'#c19464')
    else:window(0,w-2.51,0,19,1.77,25,z%2==1)
    sign(0,.47,0,26,40,17,str(z+1)+' F','#273b40','#ffe79f',12)
    if id_=='barber':
        for x in (.45,2.55):face(0,x,0,1.63,37,9,'#66473a')
    if id_=='pharmacy':
        face(1,2.64,0,.76,18,26,'#195c4a')
        face(1,2.72,0,.56,4,33,'#99e7bb')
        face(1,2.94,0,.14,14,28,'#99e7bb')
    # Period calendars, tiled skirting, shop-specific wall decoration.
    if id_ in quarters.WINDOWS:
        townscape.interior(artist,id_,z,w,h,title)
    elif id_ not in ('garage','barber') and (z>0 or id_!='pharmacy'):
        x=w-1.08 if z==0 else w-3.33
        face(0,x,.015,.64,17,24,'#49382e')
        face(0,x+.05,.015,.55,14,25,'#dbc59d')
        face(0,x+.05,.015,.55,4,36,'#942f2a')
        for a1 in range(4):
            for b1 in range(3):face(0,x+.11+.11*a1,.015,.06,1,27+3*b1,'#796453')
    if id_ in ('rice','river','home') and z==0:
        sign(1,1.96,0,25,48,18,{'rice':'米 面 油','river':'绸 布 庄','home':'家 和'}[id_],tone,'#ffdf97',10)
    if id_=='clock' and z==0:
        for i in range(3):
            u,v=P(0,2.18+.67*i,33)
            d.ellipse((u-7,v-7,u+7,v+7),'#d8b875','#5e3526',2)
            d.line([(u-3,v+i),(u,v),(u+2,v-3)],'#412c2f',1)
    cityart.rooms(artist,id_,z)
    for run in range(len(rooms)-1):
        if z in (run,run+1):steps(1.32+2.22*(run%2),z==run)
    for x,y in [(w*.44,.76),(w-.8,h-1.2),(2,h-.65)]:glow(x,y,10,81,65,'#faca7d',.31)
    # Cut at knee height so the entrance stays readable.
    for u,span in ([(0,a-.85),(a+.85,w-a-.85)] if z==0 else [(0,w)]):
        box(u,h-.04,span,.1,9,'#c0aa8c',tone)
    box(w,0,.1,h,9,'#ad987d',tone,tint(tone,-23))
    if z==0:cityart.sill(artist,id_,w)

# Isolate interior decoration from the former random tree generator.
original_stream(274347)
for spec in district.BLOCK[1:]:
    start();facade(spec);fragment('ext_'+spec[0],0,0)
    for z in range(len(spec[-1])):
        start();interior(spec,z);fragment('room_'+spec[0]+str(z),0,0)
for kind,(w,h) in district.SIZES.items():
    start()
    xy(-.08,-.08,w+.21,h+.21,0,(12,20,26,142))
    if kind in quarters.SIZES:townscape.fixture(artist,kind,w,h)
    else:fittings.paint(artist,kind,w,h)
    fragment('obj_'+kind,0,0)
for building in district.addresses():
    doorways.reveal(building,things,offsets,out)
canopy.bake(out,offsets)
for kind,(w,h,_) in boroughs.SPECIAL.items():
    if kind in canopy.SPEC:continue
    start()
    if kind in townscape.PROPS:townscape.street(artist,kind,w,h)
    else:cityart.streetside(artist,kind,w,h)
    fragment(kind,0,0)
# Keep the boats as independent sprites. The bank follows the river in metro.
for key,small in [('ferryboat',False),('launch',True)]:
    start();cityart.ship(artist,0,0,small);fragment(key,0,0)
# Extra objects reuse the same atlas cells, so collision and draw positions agree.
street=[]
for key,positions in [
 ('p13',[(-4.18,15.15),(-3.22,20.48),(-5.53,-12.22),(7,-16),(-9,24),(18,15),(23,17),(24,23),(26,1),(-12,12.7),(16.8,-8.4),(1,15),(10,23.6),(28.7,-6.25),(16,19)]),
 ('p9',[(-12.55,7.18),(18,7.37),(-4.65,-5.78),(19,-7.65),(10.65,13.5),(-12.5,22.1),(4,17.4)]),
 ('p8',[(-13.23,9),(18.36,10.64),(1.12,-4.55)]),
 ('p14',[(21,19.85),(-9.48,-3.35)]),('p19',[(18.74,-7.48),(-13.77,21.22)]),
 ('p10',[(-11.11,7.31),(2.1,16.54)]),('p12',[(26.41,-7.42),(-4.77,1.6),(14.88,-5.98),(-13.8,21.42)]),
 ('p11',[(9.92,-5.65),(8.93,-5.72),(-2.5,-6.73),(-1.54,-6.74),(24.31,7.14)]),
 ('p15',[(10.4,21.1),(-16.87,6.5),(25.45,7.42),(-15.35,12.84)])]:
    w,h=things[int(key[1:])][-2:]
    street.extend([key,x,y,w,h] for x,y in positions)
street.extend(boroughs.extra_props(things))
from parcels import arrange_props
from metro import ROADS,wet,height
street=arrange_props(street,district.addresses(),ROADS)
nursery=canopy.Planting(ROADS,wet,height)
nursery.remember(dict(objects=things,street=[]))
street=nursery.streets(street)
sizes={}
for name in offsets:
    with Image.open(out/(name+'.png')) as tex:
        sizes[name]=tex.size
(out/'scenery.json').write_text(json.dumps(dict(offsets=offsets,sizes=sizes,previous=quarters.PREVIOUS,patrols=boroughs.PATROLS,regions=boroughs.REGIONS,door_atlas=door_atlas,objects=things,addresses=district.addresses(),
    street=street,supplies=district.SUPPLIES),ensure_ascii=False,indent=1))
