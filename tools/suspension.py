"""Original 24:12 pixel geometry for the red Yangtze crossing.
A two-tower suspension span with a double-chord steel girder, inspired by
Yangsigang. All coordinates are local metres except heights above the road
in native pixels. Both the map and the streamed layers use this projection.
"""
import random
from PIL import Image, ImageDraw, ImageFont

WEST, EAST = 39, 117
LEFT, RIGHT = -17, 153
SADDLE, SAG = 412, 158
CABLE = 4.15
PIERS = [x for x in range(-117,118,13) if not WEST < x < EAST]
ORIGIN = (3960, 2412)
SIZE = (7920, 4440)
INK, SHADE, RED, SUN, GLINT = '#361f2b','#77262f','#be302e','#e65039','#ff9966'
STEEL, CREAM = '#2a333c','#ffdda3'


def cable_z(x):
    if WEST <= x <= EAST:
        u = (2*x-WEST-EAST)/(EAST-WEST)
        return SAG+(SADDLE-SAG)*u*u
    t = (x-LEFT)/(WEST-LEFT) if x < WEST else (RIGHT-x)/(RIGHT-EAST)
    return 25+(SADDLE-25)*t*(.43+.57*t)


def shadow(sheet,point,deck,wet):
    """Let street paint and the river show through the deck's cast shadow."""
    a,b,y,w,rise,_ = deck
    pen = ImageDraw.Draw(sheet,'RGBA')
    def edge(x,d):
        f=min(1,(x-a)/rise,(b-x)/rise)
        return point(x+f*.93,y+d+f*1.8)
    for width,color in [(w+.8,'#14203535'),(w,'#0c192e80')]:
        border=[edge(x,-width) for x in (a,a+rise,b-rise,b)]
        border.extend(edge(x,width) for x in (b,b-rise,a+rise,a))
        pen.polygon(border,color)
    # Interrupted reflections, only on water. Keep the terrain RNG untouched.
    rng=random.Random(715)
    for _ in range(1350):
        x=rng.uniform(WEST,EAST)
        d=rng.choice((-1,1))*w+rng.uniform(.2,3.9)
        if wet(x,y+d) and wet(x+.7,y+d-.7):
            u,v=point(x,y+d)
            pen.line((u,v,u+rng.randrange(3,28),v),rng.choice(('#b14a394a','#f5874a62','#6396a446','#241f3266')),rng.choice((1,1,2)))


def box(pen,p,x,y,hx,hy,lo,hi,colors,taper=1):
    """Three visible planes of a post, beam or chamfer course."""
    dark,lit,top=colors
    def corners(z,s):
        return [p(x+i*hx*s,y+j*hy*s,z) for i,j in ((-1,-1),(1,-1),(1,1),(-1,1))]
    a,b=corners(lo,1),corners(hi,taper)
    for i,c in ((1,dark),(2,lit)):
        pen.polygon((a[i],a[i+1],b[i+1],b[i]),c)
    pen.polygon(b,top)


def pier(tower):
    im=Image.new('RGBA',(312,238))
    g=ImageDraw.Draw(im)
    def p(x,y,z):
        return round(156+(x-y)*24),round(186+(x+y)*12-z)
    g.ellipse((117,170,195,200),'#0c172692')
    concrete=('#39434c','#697477','#9a9a8e')
    box(g,p,0,0,.55,.92,0,9,concrete)
    box(g,p,0,0,.47,.83,9,46 if tower else 82,concrete,.84)
    for z in (12,21):
        g.line([p(-.45,.82,z),p(.45,.82,z),p(.45,-.82,z)],'#ebad52',3)
    if tower:
        box(g,p,0,0,.53,.97,31,52,concrete,1.6)
        box(g,p,0,0,1.05,5.18,47,62,concrete)
        box(g,p,0,0,1.08,5.25,62,66,('#612431','#9e382d','#ca5944'))
    else:
        box(g,p,0,0,.45,.76,59,88,concrete,1.46)
        box(g,p,0,0,.61,1.08,80,98,concrete,1.14)
        box(g,p,0,0,.72,3.74,96,111,('#414952','#747877','#b1a58c'))
    return im


class Crossing:
    def __init__(self,deck,out):
        self.a,self.b,self.y,self.w,self.rise,self.height=deck
        self.font=ImageFont.truetype(str(out/'han.ttf'),15)
        self.cuts=(self.a,self.a+self.rise,self.b-self.rise,self.b)

    def p(self,x,y,z=0):
        floor=self.height*29.394*min(1,(x-self.a)/self.rise,(self.b-x)/self.rise)
        return round(ORIGIN[0]+24*(x-y)),round(ORIGIN[1]+12*(x+y)-floor-z)

    def line(self,*points,color,width=1):
        self.g.line([self.p(*point) for point in points],color,width,joint='curve')

    def beam(self,a,b,y,z,c,width):
        self.line(*[(x,y,z) for x in [a]+[t for t in self.cuts if a<t<b]+[b]],color=c,width=width)

    def slab(self,a,b,y,d,z,c):
        self.g.polygon((self.p(a,y,z),self.p(b,y,z),self.p(b,d,z),self.p(a,d,z)),c)

    def lamp(self,p,r=2):
        u,v=self.p(*p)
        self.g.ellipse((u-r-1,v-r-1,u+r+1,v+r+1),'#bb5b34')
        self.g.ellipse((u-r,v-r,u+r,v+r),CREAM)
        self.g.line((u-r,v,u+r,v),'#fff7d4')

    def girder(self):
        """Open-sided steel truss, dropping to a solid fascia at each ramp."""
        w=self.w
        for a,b in zip(self.cuts,self.cuts[1:]):
            for z,c in [(0,INK),(-5,RED),(-9,SHADE),(-14,INK)]:
                self.beam(a,b,w,z,c,6)
        start,end=self.cuts[1:3]
        y=w+.04
        for a,b in zip((start,LEFT,EAST),(LEFT,EAST,end)):
            deep=58 if a==LEFT else 42
            # Recessed lower roadway and oblique slivers of light through the far truss.
            if a==LEFT:
                for h,c,width in [(-37,'#202736',41),(-52,'#352d37',8),(-48,'#512f37',2)]:
                    self.beam(a,b,y,h,c,width)
                for j in range(count):
                    x=a+(b-a)*j/count
                    self.beam(x+.22,x+1.26,y,-24,'#734039',2)
                    self.beam(x+.34,x+.66,y,-24,'#d48355',2)
                    self.line((x,y,-43),(x+1.2,y,-17),color='#412b34',width=5)
            # Lower chord, far stringer in shade, thin service rail.
            for dy,z,width,c in [(-.47,-deep+1,7,'#302833'),(-.2,-deep,11,'#50313b'),(0,-deep-3,7,INK),
                                  (0,-deep,6,RED),(0,-deep+3,2,SUN),(0,-deep+10,2,'#9d4340')]:
                self.beam(a,b,y+dy,z,c,width)
            count=round((b-a)/2.6)
            for i in range(count):
                x=a+(b-a)*i/count
                t=a+(b-a)*(i+1)/count
                l,h=-deep,-12
                for distance,col,width in [(-3,INK,7),(0,RED,5),(2,SUN,1)]:
                    self.line((x,y,l+distance),(x,y,h+distance),color=col,width=width)
                    self.line((x,y,(h if i%2 else l)+distance),(t,y,(l if i%2 else h)+distance),color=col,width=width)
                self.line((x,y,h),(x,y,l+4),color='#ff804c',width=1)
                for z in (l,h):
                    u,v=self.p(x,y,z)
                    self.g.rectangle((u-4,v-4,u+4,v+4),'#963139')
                    self.g.line((u-2,v-2,u+1,v-2),GLINT,1)
                if i%2==0:self.lamp((x,y,l+5),1)
        self.beam(self.a,self.b,y,-11,SUN,2)

    def paving(self):
        rng=random.Random(36)
        w=self.w
        for a,b in zip(self.cuts,self.cuts[1:]):
            self.slab(a,b,-w,w,0,'#404d58')
            for sign in (-1,1):
                for l,h,c in [(3.13,w,'#323f4a'),(3.35,w,'#706663'),(3.43,w,'#995142'),
                              (.64,.94,'#3a4753'),(2.62,2.84,'#394652')]:
                    self.slab(a,b,sign*l,sign*h,0,c)
        for _ in range(4600):
            x=rng.uniform(self.a,self.b-.32)
            y=rng.uniform(-3.4,3.4)
            self.line((x,y),(x+rng.uniform(.04,.32),y),color=rng.choice(('#525c62','#313f49','#475560')))
        for sign in (-1,1):
            for y,c in [(.115,'#eabb70'),(3.14,'#d8cfb0')]:
                self.beam(self.a,self.b,y*sign,0,c,2)
            for x in range(self.a,self.b-1,4):
                self.beam(x,x+1.75,sign*1.76,0,'#c2c6bc',2)
            for x in range(-146,153,22):
                d=2.36*sign
                tip=(x+1.62*sign,d)
                self.line((x,d),tip,color='#dad5ba',width=3)
                self.line((x+.93*sign,d-.33),tip,(x+.93*sign,d+.33),color='#dad5ba',width=3)
        for x in [-124,-85,LEFT,WEST,EAST,124]:
            for n,c,width in [(0,'#222e38',4),(.1,'#879092',1)]:
                self.line((x+n,-w),(x+n,w),color=c,width=width)
        # Soft-edged shadows from the portals across all four lanes.
        for x in (WEST,EAST):
            for dx,c in ((2.1,'#394450'),(1.66,'#333f4a')):
                self.slab(x+1,x+dx,-3.12,3.12,0,c)
            for sign in (-1,1):
                self.beam(x+1,x+2.1,sign*.115,0,'#bf985e',2)

    def rail(self,side):
        d=side*self.w
        for h,thick,c in [(1,7,INK),(3,5,RED),(6,1,GLINT),(11,2,'#8b3934')]:
            self.beam(self.a,self.b,d,h,c,thick)
        for x in range(self.a,self.b+1):
            self.line((x,d,3),(x,d,17),color=SHADE,width=3)
            self.line((x,d,3),(x,d,17),color=SUN)
        self.beam(self.a,self.b,d,17,INK,5)
        self.beam(self.a,self.b,d,18,RED,4)
        self.beam(self.a,self.b,d,20,GLINT,1)
        for x in range(self.a,self.b+1,4):
            self.lamp((x,d,17),1)

    def lamps_and_signs(self):
        y=-self.w
        for x in range(-145,152,13):
            if min(abs(x-t) for t in (LEFT,WEST,EAST,RIGHT))<2:continue
            self.line((x,y),(x,y,103),(x,y+.78,112),(x,y+1.52,112),color=STEEL,width=6)
            self.line((x,y),(x,y,103),(x,y+.78,112),(x,y+1.52,112),color='#b1b3a8',width=3)
            self.line((x,y+1.14,112),(x,y+1.74,112),color='#7c6145',width=8)
            self.line((x,y+1.14,111),(x,y+1.74,111),color=CREAM,width=4)
            self.lamp((x,y+1.48,111),2)
        for x,text in [(-131,'武昌  →'),(-33,'长江悬索桥'),(136,'←  硚口')]:
            for dx in (-1.55,1.55):
                self.line((x+dx,y),(x+dx,y,89),color='#abb0a5',width=4)
            # Project each sign along the road, using the game's own type.
            plate=Image.new('RGBA',(102,30),'#153d42')
            g=ImageDraw.Draw(plate)
            g.rectangle((1,1,100,27),'#136161','#cedab9',2)
            g.text((51,13),text,'#f3eccb',font=self.font,anchor='mm')
            u,v=self.p(x,y,81)
            for i in range(plate.width):
                self.img.paste(plate.crop((i,0,i+1,30)),(u+i-51,v-15+round((i-51)*.5)))

    def portal(self,x):
        # Two chamfered crossheads. The upper lintel carries the cable saddles.
        for z,depth in ((SADDLE-5,34),(227,23)):
            box(self.g,self.p,x,0,.44,CABLE,z-depth,z,(SHADE,RED,SUN))
            for offset,width,color in [(2,3,GLINT),(8,3,RED),(depth-3,4,'#561d29')]:
                self.line((x+.44,-CABLE,z-offset),(x+.44,CABLE,z-offset),color=color,width=width)
            for side in (-1,1):
                y=CABLE*side
                for dx,c in [(-.31,INK),(.44,SHADE)]:
                    self.g.polygon([self.p(x+dx,y-side*distance,z-depth+3-drop)
                                    for distance,drop in ((0,0),(1.81,0),(1.17,7),(.76,23),(.45,43),(0,43))],c)
                for n in range(1,4):
                    self.lamp((x+.44,side*n*.88,z-depth+5),1)
        self.line((x,-3.75,SADDLE+3),(x,3.75,SADDLE+3),color=INK,width=3)
        for n in range(-5,6):
            self.line((x,n*.68,SADDLE+3),(x,n*.68,SADDLE+12),color='#ad4232',width=2)
        self.line((x,-3.75,SADDLE+12),(x,3.75,SADDLE+12),color=GLINT,width=2)

    def tower(self,x,y):
        def course(hx,hy,start,end,palette=(SHADE,RED,SUN),taper=1):
            box(self.g,self.p,x,y,hx,hy,start,end,palette,taper)
        # Stepped plinth, softly tapered shaft with recessed panels on each face.
        course(.89,.82,-62,-30,('#391e29','#832b31',SUN))
        course(.94,.89,-30,-25)
        course(.93,.87,-25,8,('#64222e','#a63232','#fa7242'),.93)
        course(.89,.82,8,12,(RED,SUN,GLINT))
        course(.84,.78,12,41,(SHADE,'#c8372c','#f97d4f'),.86)
        course(.76,.7,41,46,(SHADE,RED,SUN))
        for z,h in [(46,199),(206,226),(233,SADDLE-24)]:
            a=1-.23*(z-45)/(SADDLE-21-45)
            b=1-.23*(h-45)/(SADDLE-21-45)
            course(.73*a,.66*a,z,h,('#942833','#d53d2f','#f77747'),b/a)
            course(.73*b+.07,.66*b+.07,h,h+5,('#602332','#a52d2d',SUN))
            course(.73*b+.07,.66*b+.07,h+5,h+7,(RED,SUN,GLINT))
        def face(z,across,lit):
            f=1-.23*(z-45)/(SADDLE-21-45)
            return self.p(x+.73*f*(across if lit else 1),y+.66*f*(1 if lit else across),z)
        for lit in (True,False):
            for k,c,w in [(-.91,GLINT if lit else RED,2),(.92,INK,3),(.8,SUN if lit else '#d04734',2)]:
                self.g.line((face(46,k,lit),face(SADDLE-22,k,lit)),c,w)
            for a,b in [(54,193),(235,SADDLE-32)]:
                for w,c in ((.53,'#ab322f' if lit else '#6e2630'),(.27,'#cb392e' if lit else '#85242b')):
                    self.g.polygon((face(a,-w,lit),face(a,w,lit),face(b,w,lit),face(b,-w,lit)),c)
                self.g.line((face(a,.52,lit),face(b,.52,lit)),SUN if lit else RED)
                for z in range(a+12,b,29):
                    self.g.line((face(z,-.82,lit),face(z,.82,lit)),'#c73b2e' if lit else '#7c212f')
        course(.62,.58,SADDLE-18,SADDLE+10,(SHADE,RED,SUN))
        course(.73,.67,SADDLE+10,SADDLE+16,(SHADE,SUN,GLINT))
        course(.53,.46,SADDLE+16,SADDLE+28,(INK,'#762330',RED),.7)
        self.line((x,y,SADDLE+28),(x,y,SADDLE+38),color=STEEL,width=3)
        self.lamp((x,y,SADDLE+40),3)
        for dx in (-.48,.48):
            self.lamp((x+dx,y+.72,43),2)

    def cables(self,side):
        y=CABLE*side
        for x in (LEFT,RIGHT):
            box(self.g,self.p,x,y,.93,.66,-18,24,('#432737','#7b3330',SUN),.7)
            box(self.g,self.p,x,y,.6,.55,24,32,(SHADE,RED,GLINT))
        bays=[(LEFT,WEST,14),(WEST,EAST,20),(EAST,RIGHT,9)]
        for start,end,count in bays:
            for n in range(1,count):
                x=start+n*(end-start)/count
                z=cable_z(x)
                self.line((x,side*self.w,2),(x,y,-2),(x,y,12),color=SHADE,width=10)
                self.line((x,side*self.w,6),(x,y,3),(x,y,12),color=SUN,width=5)
                self.line((x,y,8),(x,y,z),color=INK,width=5)
                self.line((x,y,9),(x,y,z),color=RED,width=3)
                self.line((x-.04,y,9),(x-.04,y,z),color='#ff8252',width=1)
                for h in (13,z-8):
                    self.line((x,y,h-6),(x,y,h+6),color=SHADE,width=8)
                    self.line((x,y,h-4),(x,y,h+3),color=SUN,width=4)
        # Continuous sweep over both saddles. The underside stays dark at night.
        curve=[self.p(i/8,y,cable_z(i/8)) for i in range(LEFT*8,RIGHT*8+1)]
        for drop,width,c in [(2,14,INK),(0,13,SHADE),(-2,9,RED),(-4,4,SUN),(-6,2,GLINT)]:
            self.g.line([(u,v+drop) for u,v in curve],c,width,joint='curve')
        for start,end,count in bays:
            for k in range(1,count*2):
                x=start+(end-start)*k/(count*2)
                self.collar(x,y,k%2==0)

    def collar(self,x,y,lit):
        z=cable_z(x)
        slope=(cable_z(x+.1)-cable_z(x-.1))/.2
        dx=(12-slope)/24
        u,v=self.p(x,y,z)
        k=7/(1+dx*dx)**.5
        self.g.line((u-k*dx,v+k,u+k*dx,v-k),SHADE,4)
        self.g.line((u-k*dx+1,v+k,u+k*dx+1,v-k),SUN,2)
        if lit:
            self.lamp((x,y,z+8),2)

    def render(self,front):
        self.img=Image.new('RGBA',SIZE)
        self.g=ImageDraw.Draw(self.img)
        if front:
            self.rail(1)
            self.cables(1)
            for x in (WEST,EAST):self.tower(x,CABLE)
        else:
            self.cables(-1)
            for x in (WEST,EAST):
                self.tower(x,-CABLE)
                self.portal(x)
            self.girder()
            self.paving()
            self.rail(-1)
            self.lamps_and_signs()
        return self.img


def bake(out,sheet,pt,deck):
    """Bake once at native resolution. The game draws traffic between layers."""
    span=Crossing(deck,out)
    meta=dict(piers=PIERS,towers=[WEST,EAST],anchors=[LEFT,RIGHT],base=[],rear=[],front=[])
    def save(img,layer,x,y):
        name='span'+layer[0]+'%02d'%len(meta[layer])
        img.save(out/(name+'.png'))
        meta[layer].append([name,x,y,*img.size])
    def stamp(img,u,v):
        half=img.resize((img.width//2,img.height//2),Image.Resampling.LANCZOS)
        sheet.paste(half,(u,v),half)
    for tower in (False,True):
        post=pier(tower)
        save(post,'base',-156,-186)
        for x in PIERS:
            if tower==(x in meta['towers']):
                u,v=pt(x,span.y)
                stamp(post,u-78,v-93)
    x0,y0=ORIGIN
    u,v=pt(0,span.y)
    for layer in ('rear','front'):
        im=span.render(layer=='front')
        l,t,r,b=im.getbbox()
        assert l>0 and t>0 and r<im.width and b<im.height
        stamp(im,u-x0//2,v-y0//2)
        for x in range(0,im.width,384):
            strip=im.crop((x,0,min(x+384,im.width),im.height))
            bounds=strip.getbbox()
            if bounds:
                i,j= x+bounds[0]-x0, bounds[1]-y0
                save(strip.crop(bounds),layer,i-24*span.y,j+12*span.y)
    return meta
