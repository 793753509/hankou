"""Original 24:12 pixel trees. Paint each silhouette once at native resolution.
A single library feeds the street, the hills and the city map. Heights are
pixels above the root, which is centred in the existing trunk collider.
"""
from collections import defaultdict
from math import cos, sin, hypot, pi, floor
from random import Random
from PIL import Image, ImageDraw, ImageColor
from boulevard import Frontage

# Shadow, reflected light, middle greens, sunlit branch ends. A common blue
# shadow and warm key light keep autumn colours in the same dusk as the shops.
RAMPS = {
    'plane': '1b3036 253f3d 355447 48664b 627e4c 80934d 9fa358 c2b96b',
    'camphor':'172e35 1c3c3d 254d44 325e4a 456f4c 5d8356 799658 a3ad68',
    'willow':'1b3538 27473f 365b48 486e50 648651 819b55 a0ad66 c5c47e',
    'cypress':'1a3036 243f40 2e5047 3d6552 507958 6a8b56 91a458 b4ae64',
    'pine':'162b33 1c393b 244641 315949 436e54 5c835f 779863 9fac6d',
    'ginkgo':'342f2b 514732 746035 947937 b09540 ccae50 dac361 e8d986',
    'tallow':'302b31 533432 754137 965337 ae693e c48045 d39955 e1b775',
    'elm':'212e32 343e35 48523c 606745 7a7943 948949 ab9c52 c2ae64',
}
NAMES=dict(plane='法桐',camphor='香樟',willow='垂柳',cypress='水杉',pine='山松',
           ginkgo='银杏',tallow='乌桕',elm='疏枝榆树')
# Base cells are still referenced by the two original properties and prop lists.
ORIGINAL = {('plane',0):'p13',('elm',0):'p22',('camphor',0):'camphor',('ginkgo',0):'gingko'}
COUNT=6
KEYS={kind:[ORIGINAL.get((kind,i),f'leaf_{kind}{i}') for i in range(COUNT)] for kind in NAMES}
SPEC={key:(kind,i) for kind in KEYS for i,key in enumerate(KEYS[kind])}
SCALES=(.86,1.03,.94,1.13,.78,1.0)
ROOT=(124,248)
BARK=('#20272a','#443936','#665145','#8a6c51','#ae8b61')
PLANE=('#272c2c','#544b3c','#796d56','#a69670','#baaf8e')


def palette(kind,i):
    # Temperature changes are strongest in the middle values.
    other={'ginkgo':'plane','cypress':'tallow','elm':'plane','plane':'elm',
           'pine':'camphor','willow':'camphor','tallow':'elm','camphor':'plane'}[kind]
    amount=(.03,.18,.33,.10,.24,.05)[i]
    if kind=='cypress' and i==2:amount=.72
    bias=(0,-3,2,-4,4,0)[i]
    def colors(k):return [ImageColor.getrgb('#'+c) for c in RAMPS[k].split()]
    return [tuple(round(u+(v-u)*amount+bias) for u,v in zip(a,b))
            for a,b in zip(colors(kind),colors(other))]


class Tree:
    def __init__(self,kind,i):
        self.kind=kind
        self.i=i
        self.r=Random(f'jiang-{kind}-{i}')
        self.s=SCALES[i]
        self.w=self.s*self.r.uniform(.91,1.1)
        self.mirror=(-1)**i
        self.ink=palette(kind,i)
        self.wood=PLANE if kind=='plane' else BARK
        self.img=Image.new('RGBA',(248,272))
        self.g=ImageDraw.Draw(self.img)

    def point(self,x,z):
        return round(ROOT[0]+x*self.w*self.mirror),round(ROOT[1]-z*self.s)

    def limb(self,points,width,tip=.7):
        """Taper the fork and step the lit bark edge along each bend."""
        wood=self.wood
        path=[self.point(x,z) for x,z in points]
        count=len(path)-1
        for n,(a,b) in enumerate(zip(path,path[1:])):
            w=round((width+(tip-width)*(n+.25)/count)*self.s)
            self.g.line((a,b),wood[0],max(1,w+1))
        for n,((x,y),(u,v)) in enumerate(zip(path,path[1:])):
            a=width+(tip-width)*n/count
            b=width+(tip-width)*(n+1)/count
            length=max(hypot(u-x,v-y),.1)
            dx,dy=(v-y)/length,(x-u)/length
            if dx+.65*dy>0:dx,dy=-dx,-dy
            def offset(d):return round(d*dx),round(d*dy)
            for j in range(int(length)+1):
                q=j/length
                xx,yy=round(x+(u-x)*q),round(y+(v-y)*q)
                rad=max(0,round(((1-q)*a+q*b)*self.s*.5-.32))
                if rad==0:
                    self.g.point((xx,yy),wood[1])
                    continue

                for k in range(1-rad,rad+1):
                    ex,ey=offset(k)
                    tone=1+int(k>=0)+int(k>=rad-.5)
                    if rad>=2 and (j//4+abs(k*3)+n)%7==0:tone+=1
                    self.g.point((xx+ex,yy+ey),wood[tone])

    def twig(self,x,z,side,h,depth=2):
        r=self.r
        dx=h*side*r.uniform(.44,1.06)
        zz=z+h*r.uniform(.6,1.15)
        xx=x+dx
        self.limb([(x,z),(x+dx*.63,z+h*.28),(xx,zz)],depth+.2)
        if depth:
            for d in (-1,1):self.twig(xx,zz,side*.35+d*.72,h*r.uniform(.42,.62),depth-1)

    def bunch(self,x,z,rx,rz,light=0,flat=False):
        """Build a broken contour from overlapping sprays of leaves. Darks
        beneath the sprays are continuous, with gaps between larger boughs."""
        r=self.r
        colors=self.ink
        u,v=self.point(x,z)
        rx*=self.w
        rz*=self.s
        tilt=r.uniform(-.21,.21) if not flat else r.uniform(-.09,.09)
        # Shade the core. Only the leaf tips use the top two values.
        sprays=[]
        for j in range(max(12,int(rx*rz*.11))):
            angle=r.random()*2*pi
            dist=r.random()**.48
            a,b=cos(angle)*dist,sin(angle)*dist
            xx,yy=round(u+rx*a),round(v+rz*b+tilt*rx*a)
            tone=2.42+light-1.34*b-.7*a-.78*dist+r.uniform(-.65,.65)
            sprays.append((yy,xx,tone))
        self.g.polygon([(round(u+rx*.86*cos(j*pi/7)),round(v+rz*.85*sin(j*pi/7)+tilt*rx*cos(j*pi/7)))
                       for j in range(14)],colors[max(0,round(light+.7))])
        for y,x,base in sorted(sprays,reverse=True):
            wide=r.randint(4,8) if flat else r.randint(3,6)
            high=r.randint(1,3) if flat else r.randint(2,5)
            mid=min(5,max(0,round(base)))
            self.g.polygon([(x-wide,y),(x-2,y-high),(x+wide-1,y-high+1),
                            (x+wide,y+1),(x+1,y+high),(x-wide+1,y+high-1)],colors[mid])
            for _ in range(7):
                a=r.randint(-wide,wide)
                b=r.randrange(-high-1,high+1)
                k=min(7,max(0,mid+(1 if b<=0 else -1)+r.choice([0,0,0,1])))
                w=r.randint(1,4) if flat else r.randint(1,3)
                self.g.line((x+a,y+b,x+a+w,y+b-r.randint(0,1)),colors[k],1 if flat or r.random()<.68 else 2)
            if mid>2:
                for _ in range(2):
                    a=r.randint(-wide,wide)
                    b=r.randint(-high-2,1)
                    self.g.line((x+a,y+b,x+a+1,y+b-1),colors[mid+2])

    def trunk(self,path,width):
        r=self.r
        for side in (-1,1):
            self.limb([(0,8),(side*3,2),(side*r.uniform(7,12),r.uniform(-2,2))],width*.56)
        self.limb(path,width,2)
        if self.kind=='plane':
            # Irregular patches characteristic of plane bark and a weathered
            # line of whitewash on municipal street trees.
            for n in range(18):
                z=r.randrange(3,34)
                x=path[1][0]*min(z/path[1][1],1)+r.uniform(-2,2)
                a,b=self.point(x,z)
                self.g.line((a,b,a+1,b-r.randint(1,4)),r.choice(PLANE[1:]),2)
            if self.i in (0,1,3,5):
                for k,c in enumerate(('#726f64','#aba791','#c8bda1','#b4af98','#908d7d','#767569')):
                    self.g.line([self.point(k-3,3),self.point(k-3+path[1][0]*.5,r.randint(12,14))],c,1)

    def broad(self):
        r=self.r
        kind=self.kind
        # Each fork has its own reach. Positions are not mirrored radially.
        dx=r.uniform(-9,9)
        low={'camphor':30,'elm':25,'plane':42,'tallow':32,'ginkgo':34}[kind]
        high={'camphor':108,'elm':93,'plane':125,'tallow':106,'ginkgo':133}[kind]
        spread={'camphor':49,'elm':37,'plane':46,'tallow':38,'ginkgo':32}[kind]
        sparse=kind=='elm'
        self.trunk([(0,0),(dx*.38,low*.57),(dx,low),(dx-3,high*.53),(dx+4,high*.79),(dx+3,high)],9 if not sparse else 7)
        groups=[]
        for side in (-1,1):
            reach=r.uniform(.84,1.14)
            if self.i in (2,5) and side==-1:reach*=.71
            for j in range(3):
                z=low+j*(high-low)*.163+r.uniform(-3,3)
                length=spread*(1-.18*j)*reach*r.uniform(.85,1.03)
                tip=high-(2-j)*(high-low)*.22+r.uniform(-7,6)
                if kind=='ginkgo':
                    length*=1-.13*j
                    tip-=7
                elif kind=='camphor':
                    tip-=r.uniform(1,10)
                x=dx+side*length
                knuckle=dx+side*length*r.uniform(.34,.65),z+(tip-z)*.37
                self.limb([(dx,z),(dx+(knuckle[0]-dx)*.5,z+r.uniform(0,10)),knuckle,
                           (x-side*r.uniform(1,9),tip-r.uniform(8,14)),(x,tip)],5-j*.6)
                self.twig(*knuckle,side,9 if sparse else 7,2 if sparse else 1)
                self.twig(x-side*2,tip-10,-side,8,1)
                scale=r.uniform(.8,1.1)*(.61 if sparse else .89 if self.i in (1,2) else 1)
                groups.append((x,tip,16*scale,15*scale,(j-1)*.49))
                if not sparse or j==1:
                    groups.append((x-side*length*.44,tip-8,17*scale,13*scale,-.42+j*.42))
        for j in range(4):
            z=high-36+j*14
            x=dx+r.uniform(-9,9)
            self.twig(x,z,1,7)
            groups.append((x,z,14 if sparse else 18,13 if sparse else 17,j*.43-.4))
        if sparse and self.i in (0,3):
            groups=[g for g in groups if r.random()<.52]
        for args in sorted(groups,key=lambda g:g[1]+g[0]*.15+r.uniform(-8,8)):
            self.bunch(*args)

    def willow(self):
        r=self.r
        lean=(5,9,2,15,5,9)[self.i]
        self.trunk([(0,0),(-3,19),(3,36),(lean,55),(lean-2,85),(lean+3,103)],11)
        branches=[]
        for side in (-1,1):
            spread=r.uniform(.79,1.03)*(.68 if side<0 and self.i in (2,3,4) else 1)
            for j in range(4):
                if j==0 and self.i==5 and side>0:continue
                f=(1-j*.23)*spread
                x=side*r.uniform(40,56)*f+lean*.8
                z=79+j*10+r.uniform(-9,7)+(side*9 if self.i in (2,4) else 0)
                self.limb([(3,36+j*4),(x*.48,55+j*8),(x-side*13,z-4),(x,z)],6-j*.8)
                branches.append((x,z,side,f))
        for x,z,side,f in branches:
            self.bunch(x*.67,z-7,19,13,-.6)
            self.bunch(x,z,16,12,.2)
            for i in range(24):
                xx=x+r.uniform(-15,14)
                length=r.uniform(19,46)+18*f+(9 if side>0 and self.i in (1,4) else -3)
                zz=z+r.uniform(-7,7)
                wave=r.uniform(1.2,3.7)
                drift=r.uniform(2,7)+(10 if self.i==1 else 0)
                last=self.point(xx,zz)
                shade=r.choice([1,2,2,3,4,5])
                for j in range(int(length)):
                    t=j/length
                    pt=self.point(xx+side*(9*t+sin(t*4)*wave)+t*t*drift,zz-j)
                    colour=min(6,max(0,round(shade+.9-1.6*t+sin(t*9)*.5)))
                    if t<.76 or r.random()>.4:
                        self.g.line((last,pt),self.ink[colour],2 if t<.72 else 1)
                    if r.random()<.38:
                        u,v=pt
                        self.g.line((u,v,u+r.choice((-2,1,2)),v+3),self.ink[colour+1])
                    last=pt
        self.bunch(lean,105,22,14,1.05)

    def pine(self):
        r=self.r
        dx=r.choice((7,11,16))
        self.trunk([(0,0),(-2,26),(dx,51),(dx-4,72),(dx+6,96),(dx,124)],9)
        for i in range(9):
            side=(-1)**i
            if (self.i+i)%6==3:continue
            z=34+i*9.7
            x=dx+side*(49-i*4)*r.uniform(.8,1.12)
            h=z+r.uniform(4,17)
            self.limb([(dx-2 if i else dx*.42,z),((dx+x)*.5,z+1),(x,h)],5-i*.33)
            self.twig(x,h-2,-side,6,1)
            self.bunch(x,h,16-i*.4,6+r.random()*3,.08*i-.4,True)
            self.bunch((dx+x)*.5,h+6,16,7,.1*i,True)
        self.bunch(dx,127,20,10,1.1,True)

    def cypress(self):
        r=self.r
        dx=r.uniform(-8,8)
        high=r.randint(139,163)
        self.trunk([(0,0),(dx*.3,52),(dx*.76,116),(dx,high)],8)
        for i in range(18):
            f=i/18
            side=(-1)**i
            h=36+f*(high-35)
            a=dx*h/high
            x=a+side*(35-30*f)*r.uniform(.78,1.18)
            self.limb([(a,h),(x*.8+a*.2,h+3),(x,h+10)],3-f*2)
            self.bunch((x+a)*.5,h+9,abs(x-a)*.58+2,r.uniform(5,9),f-.5,True)
            self.bunch(a,h+8,10-6*f,10,f-.33)
        self.bunch(dx,high,4,12,1)

    def render(self):
        {'willow':self.willow,'pine':self.pine,'cypress':self.cypress}.get(self.kind,self.broad)()
        a,b,c,d=self.img.getbbox()
        assert a>1 and b>1 and c<self.img.width-2 and d<self.img.height-2
        # Every sprite shares the same collision-centred origin and pixel scale.
        return self.img.crop((a-1,b-1,c+1,d+1)),[a-1-ROOT[0],b-1-ROOT[1]+5]


def bake(out,offsets):
    for key,(kind,i) in SPEC.items():
        sprite,offsets[key]=Tree(kind,i).render()
        sprite.save(out/(key+'.png'))


class Planting:
    """Prefer families of related trees on a street but never repeat a nearby sprite."""
    def __init__(self,roads,wet,height):
        self.roads=Frontage(roads)
        self.wet=wet
        self.height=height
        self.used=defaultdict(list)

    def bank(self,x,y,radii=(2.7,5.5,9.4)):
        return any(self.wet(x+u*r,y+v*r) for r in radii
                   for u,v in ((1,0),(-1,0),(0,1),(0,-1),(.71,.71),(-.71,.71),(.71,-.71),(-.71,-.71)))

    def pick(self,x,y,old=False):
        r=Random(f'plot:{x:.2f}/{y:.2f}')
        dist=self.roads.clearance(x,y)
        ix,iy=floor(x/15),floor(y/15)
        neighbours=[(hypot(x-a,y-b),k) for u in range(ix-1,ix+2) for v in range(iy-1,iy+2)
                    for a,b,k in self.used[u,v] if hypot(x-a,y-b)<15]
        if self.bank(x,y,(3.9,)) and dist>2:
            group=['willow']*5+['cypress']
        elif self.bank(x,y):
            group=['willow']*5+['cypress']*4+['camphor','plane','tallow']
        elif self.height(x,y)>.3 or (y>142 and dist>3):
            group=['pine']*5+['camphor']*3+['elm','tallow','cypress']
        elif old or dist<2.5:
            row=sin(.093*x+.024*y)+cos(.109*y-.019*x)
            dominant='plane' if row<-.4 else 'ginkgo' if row>1.1 else 'camphor'
            group=[dominant]*5+['plane','camphor','elm','ginkgo','tallow']
        else:
            group=['camphor']*3+['elm']*2+['plane','ginkgo','tallow','pine']
        # Keep alleys and close pairs smaller. Warm crowns are occasional accents.
        tight=old or dist<1 or any(d<3.6 for d,_ in neighbours)
        candidates=[]
        for kind in group:
            for n,k in enumerate(KEYS[kind]):
                if tight and n==3:continue
                if any(o==k or (d<4 and SPEC[o][0]==kind) for d,o in neighbours):continue
                if kind in ('ginkgo','tallow') and any(d<7 and SPEC[o][0] in ('ginkgo','tallow') for d,o in neighbours):continue
                candidates.extend([k]*(3 if tight and n in (0,4) else 1))
        # Even in dense copses select an unseen silhouette.
        choice=r.choice(candidates or [k for k in SPEC if all(k!=o for _,o in neighbours)])
        self.used[ix,iy].append((x,y,choice))
        return choice

    def streets(self,street):
        result=[]
        for key,x,y,w,h in street:
            if key in SPEC:
                # A number of former side lanes have become through roads.
                # Remove both the sprite and its old obstacle from the carriageway.
                if self.roads.clearance(x+w*.5,y+h*.5)<max(w,h)*.5+.08:continue
                key=self.pick(x,y,True)
            result.append([key,x,y,w,h])
        return result

    def remember(self,scene):
        for x,y,k in local_trees(scene):
            self.used[floor(x/15),floor(y/15)].append((x,y,k))

    def district(self,trees,scene):
        self.remember(scene)
        keys=list(SPEC)
        for t in trees:
            t[2]=keys.index(self.pick(*t[:2]))
        return keys


def local_trees(scene):
    for i,(floor_,name,x,y,*_) in enumerate(scene['objects']):
        if not floor_ and name=='tree':yield x,y,'p'+str(i)
    for key,x,y,*_ in scene['street']:
        if key in SPEC:yield x,y,key


def crown_shadow(kind,i):
    """Project the native alpha mask along the same vector as street.gd's actor."""
    im,(dx,dy)=Tree(kind,i).render()
    # Screen-space (+.39,-.18) per vertical source pixel. Render four rows
    # per output row to retain the gaps between leaves on the pavement.
    mask=im.getchannel('A').transform((208,256),Image.Transform.AFFINE,
        (1,.39/.72,-128-.39*12/.18-dx,0,-1/.72,12/.18+5-dy),
        resample=Image.Resampling.BILINEAR).reduce((1,4))
    return mask.point(lambda c:c*82//255)


def planting_bed(pen,u,v,r,park,ink):
    if park:
        # Beneath the canopy, patches of clover, moss and low grasses.
        for j in range(46):
            a=r.uniform(-pi,pi)
            s=r.uniform(5,36)
            x,y=u+cos(a)*s,v+sin(a)*s*.43
            scale=r.randint(3,10)
            pen.ellipse((x-scale,y-scale*.5,x+scale,y+scale*.5),r.choice(
                ('#44583d31','#65753c25','#364d3942','#303f3161','#78654131')))
        for j in range(r.randint(8,14)):
            x,y=u+r.randint(-32,32),v+r.randint(-12,12)
            for _ in range(r.randint(3,8)):
                a=x+r.randint(-6,6)
                h=r.randint(2,9)
                pen.line((a,y,a+r.randint(-3,3),y-h),r.choice(('#344b38','#445e3e','#667342','#738451')),r.choice((1,2)))
    else:
        # Small diamond tree well set flush with the isometric paving.
        for w,z,c in [(21,2,'#252d30'),(21,0,'#797871'),(19,0,'#5e6059'),(16,0,'#393b32')]:
            pen.polygon([(u-w,v+z),(u,v+z-w*.5),(u+w,v+z),(u,v+z+w*.5)],c)
        for k in range(4,17,4):
            pen.line((u-16+k,v-k/2,u+k,v+8-k/2),'#4f5040')
    # Wind-blown litter and a contact shadow that fades into the soil.
    for _ in range(r.randint(14,34)):
        x,y=round(u+r.gauss(-6,17)),round(v+r.gauss(2,7))
        c=r.choice(ink[2:6])
        pen.line((x,y,x+r.randint(1,3),y+r.choice((-1,0,1))),c+(r.randint(118,219),),r.choice((1,1,2)))
    for size in (14,10,7,4):
        pen.ellipse((u-size,v-size*.42,u+size,v+size*.42),'#101e2890' if size==4 else '#101e2846')


def ground(sheet,point,scene,trees,plan,keys):
    """The ground layers stay put even when a tree fades in front of the player."""
    pen=ImageDraw.Draw(sheet,'RGBA')
    masks={}
    all_trees=list(local_trees(scene))+[(x,y,keys[k]) for x,y,k in trees]
    for x,y,key in all_trees:
        u,v=point(x,y)
        v+=5
        kind,i=SPEC[key]
        clearance=plan.roads.clearance(x,y)
        park=plan.height(x,y)>.2 or clearance>2.65 or plan.bank(x,y) or (x< -82 and y< -44)
        r=Random(f'bed:{x}/{y}')
        if park and clearance>1.45:
            undergrowth(pen,u,v,r,clearance)
        planting_bed(pen,u,v,r,park,palette(kind,i))
        if key not in masks:masks[key]=crown_shadow(kind,i)
        sheet.paste((6,20,29),(u-128,v-12,u+80,v+52),masks[key])


def foliage():
    """Choose a real leaf from the outer edge of each deciduous crown."""
    locations={}
    for key,(kind,i) in SPEC.items():
        locations[key]=[]
        if kind in ('pine','cypress','camphor'):continue
        pic,_=Tree(kind,i).render()
        y=round(pic.height*(.26+.05*(i%4)))
        edge=[x for x in range(pic.width) if pic.getpixel((x,y))[3]]
        if edge:
            color=palette(kind,i)[6]
            locations[key]=[edge[0]+1,y,'#%02x%02x%02x'%color]
    return locations


def undergrowth(pen,u,v,r,clearance):
    """Irregular islands of leaf mould, low shrubs and grass on the soft bank.
    All detail is low ground cover. Keep the adjacent pavement and paths clear.
    """
    reach=min(67,round(20*clearance)-9)
    side=r.choice((-1,1))
    for n in range(r.randint(1,3)):
        angle=r.uniform(-1.4,1.4)
        extent=r.uniform(.45,.95)*reach
        x,y=round(u+side*cos(angle)*extent),round(v+sin(angle)*extent*.48)
        for j in range(34):
            a,b=round(r.gauss(x,16)),round(r.gauss(y,8))
            w=r.randint(3,15)
            pen.ellipse((a-w,b-w*.38,a+w,b+w*.38),r.choice(('#69744028','#31483736','#354c3726','#6a593537')))
        for j in range(r.randint(8,18)):
            a,b=round(r.gauss(x,16)),round(r.gauss(y,7))
            col=r.choice(('#879058','#747b45','#416246','#555f3c'))
            for i in range(r.randint(2,6)):
                dx=r.randint(-6,6)
                pen.line((a+dx,b,a+dx+r.randint(-2,3),b-r.randint(2,7)),col)
        if clearance<2.25 or r.random()>.72:continue
        # Short, asymmetric sprays against a cool, darker understory.
        colors=r.choice([('#243e39','#365441','#4d6943','#76834e','#9b9c5c'),
                         ('#293d34','#465538','#5a6a38','#8a884a','#ae9c5d')])
        for j in range(4):
            x0=x+r.randint(-16,16)
            h=r.randint(7,17)
            pen.ellipse((x0-14,y-4,x0+14,y+3),'#1727295a')
            for k in range(22):
                d=r.randint(-12,12)
                a,b=x0+d,round(y-r.uniform(.4,1)*h+abs(d)*.41)
                pen.line((x0,y,a,b),colors[r.choice((0,0,1,2))],2)
                c=r.randint(1,3)
                pen.line((a-3,b+2,a+3,b),colors[c],3)
                pen.line((a-2,b+1,a,b-1),colors[c+1])
        side=-side
