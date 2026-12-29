"""Pixel elevations and projected roofs for the Hankou block.

Elevations use the storefront grid, 24 px per plan unit. Masonry is drawn in
local face coordinates. Roofs, chimneys and balconies use the world projection.
"""
from dataclasses import dataclass
from random import Random
from PIL import Image, ImageColor, ImageDraw


@dataclass(frozen=True)
class House:
    kind: str
    floors: tuple        # floor-to-floor heights in screen pixels
    wall: str
    roof: str
    rise: int = 0
    across: bool = False # ridge along +Y, e.g. the garage gable faces +Y


NOODLES = House('noodles', (93, 57), 'cinnabar', 'clay', 37)
RICE = House('shutters', (81, 51, 48), 'slate', 'clay', 29)
REPAIR = House('works', (85,), 'soot', 'grey', 34, True)
MARKET = House('gallery', (82, 66), 'wine', 'parapet')
RIVER = House('arcade', (85, 57, 61, 47), 'sand', 'terrace')
CHEMIST = House('steel', (81, 46, 48), 'lime', 'parapet')
CLOCK = House('mansion', (86, 64, 58), 'wine', 'clay', 32, True)
BARBER = House('attic', (82,), 'lime', 'grey', 38, True)
GATE = House('gate', (80, 51), 'slate', 'clay', 29, True)
TENEMENT = House('laundry', (60, 54), 'slate', 'grey', 26)

# Every address is fixed. A low gable opens a view of the taller party wall next door.
NORTH = (CHEMIST, TENEMENT, CLOCK, RICE, REPAIR, MARKET, RIVER, CHEMIST, TENEMENT)
WEST = (GATE, CHEMIST, BARBER, CLOCK, RIVER)

# Face, shaded return, weathered stone, wet stone. Cool shadows make the lit
# rooms stand out without adding a bloom pass or any extra textures at runtime.
WALLS = {
    'cinnabar': ('#914d3e','#673737','#d0ac85','#88715e'),
    'wine':     ('#773d38','#54333a','#bf9d7b','#887061'),
    'soot':     ('#5a504d','#42414a','#928373','#686161'),
    'slate':    ('#505560','#393f4b','#a49d88','#766f67'),
    'sand':     ('#988167','#716356','#dcc39a','#98856d'),
    'rust':     ('#a0573e','#673833','#d1885f','#714538'),
    'marine':   ('#427080','#374c5e','#c1c8b1','#718691'),
    'indigo':   ('#585576','#383650','#bda18c','#776c66'),
    'fern':     ('#597453','#40554c','#acaf80','#798657'),
    'honey':    ('#ab7149','#80503c','#ebbc75','#a67656'),
    'lime':     ('#81857b','#606762','#b0ad95','#82826e'),
}
DARK = '#17202b'


def shift(color, offset):
    return tuple(min(255, max(0, v+offset)) for v in ImageColor.getrgb(color))


class Elevation:
    def __init__(self, house, span, side, rng):
        self.house, self.side, self.rng = house, side, rng
        self.w = round(span*24)+1
        self.h = sum(house.floors)
        palette = WALLS[house.wall]
        self.brick, self.stone = palette[side], palette[2+side]
        self.image = Image.new('RGBA', (self.w,self.h), shift(self.brick,-17))
        self.g = ImageDraw.Draw(self.image)
        self.masonry()
        self.decorate()

    def band(self, z, height, color):
        self.g.rectangle((0,self.h-z-height,self.w-1,self.h-z-1),color)

    def masonry(self):
        g,w,h,r = self.g,self.w,self.h,self.rng
        render = self.house.wall in ('lime','sand')
        if render:
            g.rectangle((0,0,w,h),self.brick)
            for _ in range(w*h//41):
                x,y = r.randrange(w),r.randrange(h)
                g.rectangle((x,y,x+r.randint(1,6),y+r.randint(0,2)),shift(self.brick,r.randint(-6,5)))
            # Damp streaks, exposed courses and chips at the foot of a limewashed wall.
            for _ in range(14):
                x,y = r.randrange(w),r.randrange(h)
                g.line((x,y,x,y+r.randint(3,19)),shift(self.brick,-11))
            for x,y in [(6,h-13),(w-15,h-9),(w-24,16)]:
                for i in range(4):
                    a,b=x+r.randrange(-7,7),y+4*i
                    g.rectangle((a,b,a+8,b+2),r.choice(('#594b44','#795948','#63534b')))
        else:
            for y in range(0,h,4):
                for x in range(-5 if y%8 else 0,w,10):
                    g.rectangle((x,y,x+8,y+2),shift(self.brick,r.randrange(-9,9)))
                    if r.random()<.2:
                        g.line((x+1,y,x+6,y),shift(self.brick,11))
        self.band(0,5,'#252934')
        self.band(5,2,shift(self.stone,-27))
        base = 0
        for height in self.house.floors:
            base += height
            self.band(base-6,6,shift(self.brick,-29))
            self.band(base-3,3,self.stone)
            self.band(base-1,1,shift(self.stone,16))
        if self.house.kind in ('gallery','mansion','arcade','noodles'):
            for i in range(4,w-3,7):
                g.rectangle((i,3,i+3,6),shift(self.stone,-21))
            for y in range(7,h-6,7):
                for x in (0,w-5):
                    g.rectangle((x,y,x+4,y+5),shift(self.stone,-16 if y%2 else -28))
        # Some houses have an exposed zinc downpipe with straps.
        if self.house.kind in ('shutters','works','noodles','laundry','steel'):
            x = w-6 if self.side else 5
            g.line((x+1,4,x+1,h-3),DARK,4)
            g.line((x,4,x,h-3),'#59645e',2)
            g.line((x,5,x,h-3),'#899088')
            for y in range(10,h-4,22):
                g.rectangle((x-1,y,x+3,y+1),'#313036')

    def window(self, cx, sill, w, h, kind='sash', light=False, shutters=False):
        g,r = self.g,self.rng
        l,b = round(cx-w/2),self.h-sill
        a,t = l+w,b-h
        arch = kind in ('arch','fan')
        rim = self.stone
        frame = '#223639' if shutters else '#25222a'
        if kind=='steel': frame='#192633'
        spring = t+w//2 if arch else t
        # Three nested profiles give the aperture a deep underside and a lit sill.
        for pad,color in [(4,shift(self.brick,-29)),(3,rim),(0,frame)]:
            if arch:
                g.pieslice((l-pad,t-pad,a+pad,t+w+pad),180,360,color)
                g.rectangle((l-pad,spring,a+pad,b),color)
            else:
                g.rectangle((l-pad,t-pad,a+pad,b),color)
        if arch:
            g.polygon([(cx-3,t-5),(cx+3,t-5),(cx+2,t+1),(cx-1,t+1)],shift(rim,22))
            for x in (l-4,a+1):
                g.rectangle((x,spring-2,x+3,spring),shift(rim,19))
        else:
            g.rectangle((l-5,t-4,a+5,t-3),shift(rim,9))
            if kind=='lintel':
                g.polygon([(cx-4,t-6),(cx+4,t-6),(cx+2,t),(cx-2,t)],shift(rim,23))
        g.rectangle((l+2,spring+1,a-2,b-2),'#402b30' if light else '#192733')
        cols = ('#ffca7b','#cc7941','#9b5132','#ed984b') if light else (
            '#37505b','#304452','#253947','#1e303f')
        if arch:
            g.pieslice((l+2,t+2,a-2,t+w-2),180,360,cols[1])
            for x in (l+4,cx,a-4):
                g.line((cx,spring,x,t+2 if x==cx else t+w//4),frame)
            g.line((l,spring,a,spring),frame,2)
            if kind=='fan':
                for u in (-1,1):
                    g.line((cx,spring,cx+u*w//5,t+2),frame)
        n = {'steel':5,'sash':3,'fan':3,'shop':4}.get(kind,2)
        for i in range(n):
            x = l+2+round((w-3)*i/n)
            end = l+round((w-3)*(i+1)/n)
            g.rectangle((x,spring+2,end,b-2),r.choice(cols))
            g.rectangle((x,spring+2,end,spring+4),cols[2])
            if end-x>3:
                g.line((x+1,spring+6,x+1,b-4),cols[0])
        if light and kind in ('arch','sash','fan'):
            # A curtain leaves a triangular slit of lamplight beside the stile.
            for x,s in [(l+1,1),(a-1,-1)]:
                g.polygon([(x,spring+2),(x+s*6,spring+2),(x+s*2,b-9),(x+s*4,b-2),(x,b-2)],'#9e4f36')
                g.line((x+s,spring+3,x+s,b-5),'#653935')
        rows = 4 if kind=='steel' else (2 if kind in ('arch','sash') else 1)
        for i in range(rows):
            y = spring+round((i+1)*(b-spring)/(rows+1))
            g.line((l,y,a,y),frame)
        g.line((l-5,b+2,a+5,b+2),shift(self.brick,-32),3)
        g.line((l-4,b,a+4,b),rim,3)
        g.line((l-4,b-1,a+4,b-1),shift(rim,21))
        if shutters:
            for x in (l-10,a+3):
                g.rectangle((x,spring,x+7,b-2),'#172c31')
                g.rectangle((x+1,spring+1,x+6,b-4),'#27504e')
                for y in range(spring+3,b-3,3):
                    g.line((x+1,y,x+5,y),'#528076')

    def compressor(self,x,z):
        # Wall-mounted units were added long after the brickwork.
        g,y=self.g,self.h-z
        g.rectangle((x-1,y-12,x+23,y+3),'#302f33')
        g.rectangle((x,y-12,x+21,y),'#827e70')
        g.line((x,y-12,x+20,y-12),'#c0b294')
        g.ellipse((x+2,y-11,x+11,y-2),'#41464a','#6e766f')
        for j in range(4):
            g.line((x+3,y-9+2*j,x+10,y-9+2*j),'#555c59')
            g.line((x+14,y-10+2*j,x+19,y-10+2*j),'#46494b')
        g.line([(x+21,y-6),(x+26,y-6),(x+26,y-16),(x+29,y-19)],'#31353a',2)

    def moon_gate(self):
        g,c,b = self.g,self.w//2,self.h
        for r,color in [(36,DARK),(34,'#968670'),(31,'#c0ab8a'),(28,'#65584e'),(26,'#13202a')]:
            g.ellipse((c-r,b-27-r,c+r,b-27+r),color)
        for x in range(c-20,c+21,4):
            y = b-27-round((25**2-(x-c)**2)**.5)
            g.line((x,y,x,min(b,b-27+(b-27-y))), '#4f3030',3)
        g.rectangle((c-2,b-52,c+2,b),'#261e25')
        for x in (c-6,c+6):
            g.ellipse((x-2,b-27,x+2,b-23),outline='#ba8a4b')
        g.rectangle((c-16,b-73,c+16,b-60),DARK,outline=self.stone)
        for x in (c-8,c,c+8):
            g.polygon([(x-2,b-66),(x,b-69),(x+3,b-66),(x,b-63)],'#e6ba75')

    def decorate(self):
        kind = self.house.kind
        g,w = self.g,self.w
        if kind=='noodles':
            if not self.side:
                self.window(29,102,22,32,'lintel',False,True)
                self.window(76,98,28,40,'arch',True)
                self.window(116,98,28,40,'arch',False)
                self.window(163,102,22,32,'lintel',True,True)
                for c in (30,115,163): self.window(c,7,32,26,'shop',True)
            else:
                self.window(30,99,21,34,'fan')
                self.window(71,99,21,34,'fan',True)
                self.window(111,104,22,28,'sash',False,True)
                self.window(96,11,32,28,'shop',True)
                self.window(35,11,28,26,'sash')
                self.compressor(86,76)
                g.line([(5,59),(44,62),(90,60),(140,55)],'#29262d')
                for x,y in [(13,60),(41,62),(113,57)]:
                    g.rectangle((x-1,y-2,x+1,y+2),'#51453d')
            return
        if kind=='gate' and self.side:
            self.moon_gate()
        elif kind in ('arcade','mansion','steel','gate','laundry','shutters'):
            # Side walls carry windows, never a false entrance.
            for c in (w//5,4*w//5):
                self.window(c,15,21,30,'sash')
            if self.side:self.window(w//2,15,26,30,'sash')
        elif kind in ('works','attic'):
            if not self.side:
                self.band(77,2,shift(self.stone,8))
        elif kind=='arcade':
            for x in (5,w-10):
                g.rectangle((x,4,x+5,self.h-3),self.stone)
        base = self.house.floors[0]
        for index,height in enumerate(self.house.floors[1:]):
            lit=(index+int(self.side))%2
            if kind in ('shutters','laundry','gate'):
                for i,c in enumerate((w//4,w*3//4)):
                    self.window(c,base+10,22,height-21,'lintel',i==lit and not index,True)
            elif kind=='steel':
                self.window(w//2,base+9,w-41,height-20,'steel',index==1)
            elif kind=='gallery':
                for i,c in enumerate((w//5,w//2,w*4//5)):
                    self.window(c,base+7,24,46,'fan',i==1)
            elif kind=='arcade':
                for i,c in enumerate((w//4,w*3//4)):
                    if index==0:
                        self.window(c,base+8,24,36,'lintel',i==1,True)
                    elif index==1:
                        self.window(c,base+9,30,height-19,'arch',i==lit)
                    else:
                        self.window(c,base+11,31,height-20,'sash')
            elif kind=='mansion':
                for i,c in enumerate((w//5,w//2,w*4//5)):
                    self.window(c,base+12,22,height-24,'arch' if not index else 'lintel',i==0 and not index)
            base+=height
        if kind=='steel':
            self.compressor(13,78)
        elif kind=='shutters':
            self.compressor(43,122)


def gable(house, depth, rng):
    """Masonry between the eaves and ridge, with a cast or timber vent."""
    w,h = round(depth*24),house.rise
    c = w//2
    color = WALLS[house.wall][0 if house.across else 1]
    stone = WALLS[house.wall][2 if house.across else 3]
    image = Image.new('RGBA',(w+1,h+2))
    g = ImageDraw.Draw(image)
    g.polygon([(0,h+1),(c,0),(w,h+1)],shift(color,-21))
    for y in range(0,h+2,4):
        edge = round(c*(1-y/h))
        for x in range(edge,w-edge,10):
            g.rectangle((x,y,min(x+8,w-edge),y+2),shift(color,rng.randrange(-9,10)))
    g.line([(2,h),(c,1),(w-2,h)],stone,3)
    g.line([(11,h),(c,6),(w-11,h)],shift(color,-30),2)
    if house.kind=='works':
        g.pieslice((c-30,h-20,c+30,h+21),180,360,stone)
        g.pieslice((c-26,h-17,c+26,h+18),180,360,'#1e303a')
        for x in range(-20,22,6):
            y = round(16*(1-(x/26)**2)**.5)
            g.line((c+x,h-y,c+x,h),'#566878',4)
        g.line((c-24,h-6,c+24,h-6),DARK,2)
    else:
        cy=h*2//3
        for rad,fill in [(11,shift(color,-31)),(10,stone),(7,DARK),(5,'#32414a')]:
            g.ellipse((c-rad,cy-rad,c+rad,cy+rad),fill)
        for j in (-3,0,3): g.line((c-5,cy+j,c+5,cy+j),'#111e2b')
        g.rectangle((c-2,cy-12,c+2,cy-8),shift(stone,19))
    return image


class Builder:
    def __init__(self, draw, project, decal, box):
        self.d,self.p,self.decal,self.box = draw,project,decal,box

    def line(self, a,b,color,width=1):
        self.d.line((self.p(*a),self.p(*b)),color,width)

    def balcony(self,x,y,length,z,side=False):
        # Iron balusters sit on a projecting stone slab with two corbels.
        def pt(u,v,dz):
            return (x+v,y+u,z+dz) if side else (x+u,y+v,z+dz)
        def edge(a,b,color,weight=1):
            self.line(pt(*a),pt(*b),color,weight)
        self.box(x,y,.43 if side else length,length if side else .43,3,
                 '#96806d','#5c5047','#474043',z-3)
        for u in (.25,length-.25):
            edge((u,0,-8),(u,.34,-2),'#695647',4)
        for u in (0,length):
            edge((u,0,14),(u,.44,14),DARK,2)
            edge((u,.44,0),(u,.44,15),DARK,2)
        n = round(length*5)
        for i in range(1,n):
            u = length*i/n
            edge((u,.43,1),(u,.43,13),DARK)
            if i%2:
                edge((u-.08,.43,7),(u,.43,10),'#3a3736')
                edge((u,.43,10),(u+.08,.43,7),DARK)
        for h,color in [(2,DARK),(12,DARK),(14,DARK),(15,'#847261')]:
            edge((0,.44,h),(length,.44,h),color)
        for u in (.15,length-.49):
            a,b = pt(u,.09,0)[:2]
            self.box(a,b,.28,.22,5,'#9d533b','#6f3731','#592e2a',z)
            for i in (-2,0,2):
                cx,cy=self.p(a+.14,b+.1,z+7)
                self.d.ellipse((cx+i-2,cy-3+abs(i),cx+i+3,cy+2), '#527153' if i else '#324c3c')

    def clothes(self,x,y,z):
        # A bowed clothesline, short and local to the masonry.
        def pt(u,height=0):
            return self.p(x+u,y+.17,z+height-2.3*(1-((u-2.4)/1.8)**2))
        self.d.line([pt(i/10) for i in range(6,43)],'#252631')
        for u,w,h,c in [(1,.57,11,'#977363'),(1.78,.83,14,'#a09e89'),(2.86,.52,13,'#3d5965')]:
            self.d.polygon([pt(u),pt(u+w),pt(u+w-.04,-h),pt(u+.04,-h+1)],c)
            self.d.line((pt(u+.1),pt(u+.14,-h+2)),shift(c,-21))
            for t in (u+.08,u+w-.08): self.d.line((pt(t,-2),pt(t,1)),'#d0a067')

    def chimney(self,x,y,z,height):
        self.box(x,y,.45,.42,height,'#83544b','#743d36','#482e33',z)
        for k in range(3,height,4):
            self.line((x,y+.42,z+k),(x+.45,y+.42,z+k),'#583634')
        self.box(x-.07,y-.06,.59,.54,3,'#9b8977','#6d615b','#564849',z+height)
        self.box(x+.06,y+.06,.32,.31,1,'#231f28',z=z+height+3)

    def terrace(self,x,y,w,d,h,kind):
        # Raised parapet walls frame a damp flat roof.
        self.box(x-.06,y-.06,w+.12,d+.12,4,'#424a54','#554e49','#39373a',h)
        for i in range(1,round(w*2)):
            self.line((x+i*.5,y,h+4),(x+i*.5,y+d,h+4),'#39434d')
        for j in range(1,round(d)):
            self.line((x,y+j,h+4),(x+w,y+j,h+4),'#49535d')
        for dx,dy,sx,sy in [(0,0,w,.12),(0,0,.12,d),(0,d-.12,w,.12),(w-.12,0,.12,d)]:
            self.box(x+dx,y+dy,sx,sy,8,'#9c9184','#6b5953','#50464a',h+4)
        if kind=='gallery':
            for i in range(3):
                self.box(x+.72+i*.45,y+d-.22,w-1.44-.9*i,.25,6,
                         '#c0a389','#8a5445','#69514e',h+10+5*i)
            self.clothes(x,y+1.6,h+33)
            for u in (.59,4.21):
                self.line((x+u,y+1.78,h+4),(x+u,y+1.78,h+36),'#282f39',2)
            for i in range(3):
                self.box(x+.35+i*.53,y+d-.85,.4,.36,6,'#465843','#794739','#503032',h+4)
            # Inset stone medallion at the crest of the stepped parapet.
            a,b = self.p(x+w/2,y+d,h+17)
            self.d.ellipse((a-6,b-6,a+6,b+6),'#cfb195',DARK)
            self.d.polygon([(a-4,b),(a,b-4),(a+4,b),(a,b+4)],'#7c493d')
        else:
            self.box(x+.65,y+.45,2.05,1.72,25,'#646765','#615d55','#494849',h+4)
            self.box(x+.55,y+.37,2.25,1.88,3,'#868273','#54483e','#3a3636',h+28)
            self.box(x+1.25,y+2.17,.8,.06,21,'#756757','#373337','#373337',h+4)
            for k in (0,1):
                self.box(x+2.45+k*.66,y+3,.48,.51,11,'#798381','#555c5b','#465558',h+4)
            self.line((x+3,y+1,h+4),(x+3,y+1,h+51),DARK,2)
            for j in range(3):
                self.line((x+2.54,y+.9,h+51-j*4),(x+3.46,y+1.1,h+51-j*4),'#908879')

    def pitched(self,house,x,y,w,d,rng):
        swap = house.across
        span,depth = (d,w) if swap else (w,d)
        h = sum(house.floors)
        ridge = h+house.rise
        mid = depth/2
        def p(u,v,z):
            return self.p(x+v,y+u,z) if swap else self.p(x+u,y+v,z)
        g=self.d
        if swap: self.decal(0,x,y+d,-2+h,gable(house,depth,rng))
        else: self.decal(1,y,x+w,-2+h,gable(house,depth,rng))
        def height(v):
            return ridge-house.rise*abs(v-mid)/(mid+.15)
        def roof(u,v):
            return p(u,v,height(v))
        def edge(a,b,color,width=1):
            g.line([roof(*a),roof(*b)],color,width)
        end=depth+.15
        right=span+.15
        clay = house.roof=='clay'
        tile = ('#87483a' if not swap else '#733c35') if clay else '#3e4e5a'
        shade = '#46292c' if clay else '#1e2a37'
        lip = '#b67857' if clay else '#788793'
        # Back plane, then the courses of overlapping pressed tiles on the near slope.
        g.polygon([roof(-.15,-.15),roof(right,-.15),roof(right,mid),roof(-.15,mid)],shade)
        for i in range(round(span*4)+1):
            u=i/4
            edge((u,-.15),(u,mid),shift(shade,rng.randrange(-8,9)))
        for i in range(1,round(mid*4)):
            v=i/4
            edge((-.15,v),(right,v),shift(shade,-7))
        edge((-.15,end),(right,end),DARK,8)
        edge((-.15,end),(right,end),'#54433d',4)
        for i in range(round(span*4)):
            u=i/4
            g.line([p(u,end,h-3),p(u,end,h-6)],'#322630',2)
        g.polygon([roof(-.15,mid),roof(right,mid),roof(right,end),roof(-.15,end)],shade)
        rows=round((end-mid)*4)
        cols=round((right+.15)*4)
        for i in range(cols):
            u=-.15+i*(right+.15)/cols
            u1=u+(right+.15)/cols
            streak=rng.randint(-7,6)
            for j in range(rows):
                v=mid+j*(end-mid)/rows
                v1=v+(end-mid)/rows
                base=streak+rng.randint(-8,7)
                g.polygon([roof(u,v),roof(u1,v),roof(u1,v1),roof(u,v1)],shift(tile,base))
                edge((u,v),(u1,v),shift(tile,base-19))
                edge((u+.07,v+.055),(u1-.04,v+.055),shift(tile,base+7))
                edge((u,v),(u,v1),shift(tile,base-17))
                edge((u+.05,v),(u+.05,v1-.04),shift(tile,base+rng.randint(9,26)))
        if house.kind=='attic':
            # A patched-in roof light over the barber, with a lead flashing.
            u,v=2.54,mid+1.21
            g.polygon([roof(u,v),roof(u+1.32,v),roof(u+1.32,v+1),roof(u,v+1)],DARK)
            for i in range(3):
                for j in range(2):
                    a,b=u+.08+i*.41,v+.08+j*.45
                    g.polygon([roof(a,b),roof(a+.34,b),roof(a+.34,b+.37),roof(a,b+.37)],
                              '#675248' if i==0 else '#3e454a')
                    edge((a,b),(a+.34,b),'#82796b')
            edge((u,v+1),(u+1.32,v+1),'#827e6e',2)
        # Rain gutter, coping tiles, verge on the exposed gable.
        edge((-.15,end),(right,end),'#292433',3)
        edge((-.15,end),(right,end),'#786962')
        for v in (-.15,end):
            edge((right,mid),(right,v),'#2e2630',6)
            edge((right,mid),(right,v),'#958478',3)
        edge((-.15,mid),(right,mid),shade,6)
        edge((-.15,mid),(right,mid),lip,3)
        for i in range(cols):
            u=-.15+i*(right+.15)/cols
            g.line([p(u,mid,ridge+2),p(u,mid,ridge-2)],shade)
        if house.kind=='noodles':
            self.chimney(x+1.23,y+mid-.15,ridge-12,29)
            self.dormer(x+4.47,y+mid+1.88, height(mid+1.88))
        elif house.kind=='attic':
            self.chimney(x+mid-.1,y+.54,ridge-6,20)

    def dormer(self,x,y,z):
        # Triangular attic light. Flashing and cheeks extend into the roof.
        p,g=self.p,self.d
        a,b=1.39,1.17
        g.polygon([p(x,y,z),p(x+a,y,z),p(x+a+.46,y,z-1),p(x+a+.1,y-b,z+12)],'#49292c')
        g.polygon([p(x+a,y,z),p(x+a,y,z+14),p(x+a,y-b,z+14)],'#553330')
        g.polygon([p(x,y,z),p(x,y,z+14),p(x+a/2,y,z+26),p(x+a,y,z+14),p(x+a,y,z)],'#a5896b')
        self.line((x,y,z),(x+a,y,z),DARK,3)
        for i in range(4):
            u=x+.17+i*.28
            g.polygon([p(u,y,z+2),p(u,y,z+13),p(u+.23,y,z+13),p(u+.23,y,z+2)],'#273847',outline=DARK)
            self.line((u+.08,y,z+4),(u+.08,y,z+11),'#49626b')
        for u in (x-.12,x+a+.12):
            lo=(u,y+.08,z+13)
            hi=(x+a/2,y+.08,z+27)
            g.polygon([p(*lo),p(*hi),p(x+a/2,y-b,z+27),p(u,y-b,z+13)],'#36414b')
            for k in range(1,5):
                m=1-k/5
                rib=x+a/2+(u-x-a/2)*m
                self.line((rib,y,z+27-14*m),(rib,y-b,z+27-14*m),'#24303d')
            self.line(lo,hi,'#2a2531',4)
            self.line(lo,hi,'#b69874',2)
        self.line((x+a/2,y+.08,z+27),(x+a/2,y-b,z+27),'#747879',2)

    def house(self,design,x,y,w,d):
        rng=Random(round((x+21)*41+(y+14)*487))
        if design.wall in ('rust','marine','indigo','fern','honey'):
            rng.seed(str(design))
        for side,t,k,span in [(0,x,y+d,w),(1,y,x+w,d)]:
            elevation=Elevation(design,span,side,rng)
            self.decal(side,t,k,0,elevation.image)
        kind=design.kind
        if kind=='noodles':
            self.balcony(x+2.38,y+d,3.17,design.floors[0]+5)
        if kind in ('gallery','arcade'):
            self.balcony(x+.45,y+d,w-.9,design.floors[0]+6)
        if kind=='mansion':
            self.balcony(x+w,y+.39,d-.78,design.floors[0]+10,True)
        if kind=='shutters':
            self.clothes(x,y+d,design.floors[0]+37)
        if design.rise:
            self.pitched(design,x,y,w,d,rng)
        else:
            self.terrace(x,y,w,d,sum(design.floors),kind)

    def distant_row(self):
        # Through the breaks above the low roofs, show the far side of a
        # service lane. Keep distant windows darker than the occupied street.
        for side,span in [(0,26),(1,20)]:
            w=span*24
            image=Image.new('RGBA',(w,214),'#24323f')
            g=ImageDraw.Draw(image)
            for j in range(4):
                y=j*53
                g.rectangle((0,y,w,y+3),'#182532')
                g.line((0,y+4,w,y+4),'#384651')
                for i in range(0,w,41):
                    g.rectangle((i+4,y+12,i+27,y+43),'#15222d')
                    for pane in range(3):
                        x=i+6+pane*7
                        color='#795442' if (i+7*j+side)%13==1 else '#30424c'
                        g.rectangle((x,y+15,x+5,y+39),color)
                    g.line((i+4,y+22,i+27,y+22),'#15222d',2)
                    g.line((i+2,y+44,i+29,y+44),'#47515a')
            for x in range(33,w,123):
                g.line((x,0,x,214),'#172531',4)
                g.line((x-1,0,x-1,214),'#42505a')
            self.decal(side,-9,-11,0,image)

    def block(self):
        self.distant_row()
        for i,design in enumerate(NORTH):
            self.house(design,-18+5*i,-10,5,5)
        for i,design in enumerate(WEST):
            self.house(design,-10,-5+5*i,6.89,5)
        # Service lines are fastened high on the gables, above the shop signs.
        for left,right,z0,z1 in [(1.76,7.24,119,107),(1.76,7.24,122,111)]:
            path=[]
            for j in range(33):
                t=j/32
                sag=(54 if z0==119 else 75)*t*(1-t)
                path.append(self.p(left+(right-left)*t,-4.77,z0+(z1-z0)*t-sag))
            self.d.line(path,'#20242d')
        for u,h in [(1.76,119),(7.24,107)]:
            self.line((u,-5,h),(u,-4.77,h),'#191e2a',3)
            self.line((u,-4.77,h),(u,-4.77,h+5),'#6b6459',2)
