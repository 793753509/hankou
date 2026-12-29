"""Park furniture, lake edges and the exposed strata along the hill roads."""
import random,math
from math import cos,sin,hypot,pi
from PIL import Image, ImageDraw

def shore(sheet,pt,waters,hills,polygon,stroke,wet,height,art):
    rand=random.Random(61047)
    pen=ImageDraw.Draw(sheet)
    # Curved towpaths take their bearing from the bank. Discontinuous sections
    # between reed beds leave the river distinct from the manicured lakes.
    for idx,outline in enumerate(waters):
        ring=outline+[outline[0]]
        for a,b in zip(ring,ring[1:]):
            dx,dy=b[0]-a[0],b[1]-a[1]
            size=hypot(dx,dy)
            if size<.08:continue
            nx,ny=dy/size,-dx/size
            if wet((b[0]+a[0])*.5+nx*.48,(b[1]+a[1])*.5+ny*.48):nx,ny=-nx,-ny
            def bank(t,p):return (a[0]+t*dx+p*nx,a[1]+t*dy+p*ny)
            steps=math.ceil(size*4)
            for i in range(steps):
                t=i/steps
                x,y=bank(t,0)
                if abs(y-76)<4 and x>0:continue
                if idx<3:
                    for d1,d2,col in [(.52,2.61,'#414633'),(.65,2.49,'#776f59'),(.72,2.43,rand.choice(['#938369','#897d64','#96876c','#91856c']))]:
                        polygon([bank(t,d1),bank((i+1)/steps,d1),bank((i+1)/steps,d2),bank(t,d2)],col)
                    if i%4==1:stroke([bank(t,.8),bank(t,2.37)],'#675e50')
                    if i%29==0:
                        u,v=pt(*bank(t,.52))
                        pen.rectangle((u-1,v-8,u+1,v),'#4e443e')
                        pen.rectangle((u-1,v-9,u+1,v-7),'#ead99a')
                # Riprap, clumps of reeds, flower heads and short reflections.
                if rand.random()<.62:
                    u,v=pt(*bank(t,rand.uniform(-.38,.34)))
                    r=rand.randint(1,4)
                    pen.ellipse((u-r,v-r*.55,u+r,v+r*.6),rand.choice(['#555c50','#595e50','#86846a','#77705f']))
                    pen.line((u-r+1,v-r*.44,u,v-r*.44),'#b2a387')
                if sin(x*.59+y*.38)+sin(y*.95-x*.18)>.19:
                    u,v=pt(*bank(t,rand.uniform(-.8,-.05)))
                    for j in range(6):
                        aa=u+rand.randrange(-6,7)
                        hh=rand.randrange(4,13)
                        pen.line((aa,v,aa+3,v+hh*.42),'#355655')
                        pen.line((aa,v,aa+rand.randrange(-4,5),v-hh),rand.choice(['#556743','#708045','#bea15b','#98a358']))
                if rand.random()<.42:
                    u,v=pt(*bank(t,rand.uniform(-4.5,-.4)))
                    for j in range(rand.randrange(2,5)):
                        ox=u+rand.randrange(-7,7)
                        pen.line((ox,v+j*2,ox+rand.randrange(3,14),v+j*2),rand.choice(['#377180','#2d606c','#54828b']))
    for x,y,w,h,peak in hills:
        # Light on the upper ledges, shadow on the down-slope face. Shrubs and
        # scree cluster at these ledges, leaving the road surface unobstructed.
        for j in range(int(w*h*.36)):
            theta=rand.random()*2*pi
            r=.23+.71*rand.random()
            a=x+cos(theta)*w*r;b=y+sin(theta)*h*r
            if wet(a,b):continue
            u,v=pt(a,b)
            rad=rand.randrange(2,9)
            pen.ellipse((u-rad,v-1,u+rad+1,v+rad*.56),'#334a39')
            if abs(r-.55+sin(theta*6)*.11)<.047 or abs(r-.87+cos(theta*3)*.06)<.023:
                for k in range(6):
                    z=u+rand.randrange(-12,13);y0=v+rand.randrange(-3,4)
                    m=rand.randrange(4,16);l=rand.randrange(4,15)
                    pen.polygon([(z-m,y0),(z-m+2,y0-l),(z+3,y0-l-3),(z+m,y0-4),(z+m-3,y0+1),(z-2,y0+4)],'#39433e')
                    pen.polygon([(z-m,y0-2),(z-m+2,y0-l),(z+3,y0-l-3),(z-1,y0+2)],'#6d7060')
                    pen.polygon([(z-m+2,y0-l),(z+2,y0-l-3),(z+m-3,y0-6),(z-4,y0-7)],'#a09977')
                    pen.line((z-1,y0+1,z+2,y0-l),'#585b57')
            else:
                for _ in range(12):
                    aa,bb=u+rand.randint(-rad,rad),v+rand.randrange(-3,3)
                    pen.line((aa,bb,aa+1,bb-rand.randrange(1,6)),rand.choice(['#657032','#436144','#8b8a4d','#72854c','#4c713a']))
    # The hulls sit in the water, outside all walkable and road surfaces.
    hull=Image.open(art/'sampan.png').convert('RGBA')
    for x,y,yaw in [(-198,-92,1),(-108,-119,-1),(-176,-59,-1),(-140,-130,1),
                    (-76,178,-1),(163,-8,1),(74,57,-1),(99,-111,1),(-122,111,-1)]:
        u,v=pt(x,y)
        spr=hull.resize((hull.width//2,hull.height//2),Image.Resampling.LANCZOS)
        if yaw<0:spr=spr.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        for j in range(43):
            a=u+rand.randrange(-38,36);b=v+rand.randrange(2,19)
            pen.line((a,b,a+rand.randrange(4,10),b),'#41646c')
        sheet.paste(spr,(u-spr.width//2,v-spr.height//2),spr)

def urban(buildings,amenities,shapes,fp,polygon,stroke):
    rand=random.Random(64092)
    for a,b,key,w,h in amenities:
        if key not in ('bandstand','fountain','sundial','well','tramstop','stalls','kiosk'):continue
        x,y=a+w/2,b+h/2
        pad=max(w,h)*.7
        polygon(fp(x,y,0,pad,pad),'#7f7664')
        polygon(fp(x,y,0,pad-.12,pad-.12),'#645f53')
        for j in range(-int(pad*3),int(pad*3)):
            stroke([(x-pad,y+j*.32),(x+pad,y+j*.32)],'#847b6a')
    for k,x,y,t,_,v in buildings:
        w,h=shapes[k][3:5]
        def local(a,b):return (x+cos(t)*a-sin(t)*b,y+sin(t)*a+cos(t)*b)
        for sg in [-1,1]:
            for j in range(round(w+2)):
                a=-w/2-1+j
                for level in range(3):
                    b=sg*(h/2+.44+level*.71)
                    polygon([local(a,b),local(a+.967,b),local(a+.967,b+sg*.67),local(a,b+sg*.67)],
                            rand.choice(['#887c6b','#877966','#817464','#998875'] if k not in [2,3] else ['#767574','#706d68','#6b6b6b']))
            stroke([local(-w/2-1,sg*(h/2+2.57)),local(w/2+1,sg*(h/2+2.57))],'#ae9c7e',2)
            if k in [2,3]:
                for n in range(16):
                    stripe=-1.94+n*.24
                    stroke([local(stripe,sg*(h/2+.67)),local(stripe+.27,sg*(h/2+1.1))],'#c3a35a' if n%2==0 else '#443833',3)

def embankment(sheet,point,scene,art,rand):
    """Stepped quay. The rails are interrupted at landings and at the bridge."""
    pen=ImageDraw.Draw(sheet)
    def rect(x,y,w,h,color):
        pen.polygon([point(x,y),point(x+w,y),point(x+w,y+h),point(x,y+h)],color)
    def rail(a,b,high,tint,width=2):
        pen.line([(u,v-high) for u,v in [point(*a),point(*b)]],tint,width)
    for i in range(-52,81):
        if 6<=i<14:continue
        rect(61.58,i,.74,1,'#907d62' if i%3 else '#ad9370')
        rect(62.27,i,.18,1,'#504d43')
        if i in (-42,-41,-16,-15,18,19,45,46,60,61):
            if i%2==0:
                for j in range(23):
                    rect(62.27+j*.24,i,.226,1.5,rand.choice(['#674f3f','#836451','#886e58']))
                rail((62.27,i),(67.72,i),18,'#ba9865',3)
                for k in range(5):rail((62.34+k*1.23,i),(62.34+k*1.23,i+.02),15,'#483b36',7)
            continue
        for z,tint in [(8,'#414844'),(14,'#273642'),(18,'#b1ad91')]:
            rail((62.14,i),(62.14,i+1),z,tint)
        if i%2==0:
            u,v=point(62.14,i)
            pen.rectangle((u-3,v-22,u+3,v),'#394448','#827b68')
            pen.rectangle((u-4,v-23,u+4,v-20),'#ddb878')
    for y,key in [(-39,'ferryboat'),(-13,'launch'),(21,'launch'),(48,'ferryboat'),(63,'launch')]:
        u,v=point(64.5,y)
        dx,dy=scene['offsets'][key]
        boat=Image.open(art/(key+'.png')).convert('RGBA')
        sheet.paste(boat,(u+dx,v+dy),boat)

def details(sheet,point,scene,addresses,sites,rand):
    """Contact shadows, entrance lights and rain on all streets."""
    from PIL import ImageColor
    pen=ImageDraw.Draw(sheet)
    lights={}
    def light(x,y,cool=False,lamp=False):
        u,v=point(x,y)
        color='#39bbc0' if cool else '#ff973f'
        if (cool,lamp) not in lights:
            img=Image.new('RGBA',(216,136))
            d=ImageDraw.Draw(img)
            for r in range(108,0,-2):
                alpha=int((91 if lamp else 113)*(1-r/108)**1.72)
                d.ellipse((108-r,68-.6*r,108+r,68+.6*r),ImageColor.getrgb(color)+(alpha,))
            lights[cool,lamp]=img
        l=lights[cool,lamp]
        sheet.paste(l,(u-108,v-68),l)
        for i in range(36):
            dy=rand.randint(3,59)
            a=rand.randrange(-15,16)+u
            col=rand.choice(['#436a6c','#477375','#608685'] if cool else ['#755442','#906244','#956440','#654d46'])
            pen.line((a,v+dy,a+rand.randrange(4,16),v+dy),col)
    for _ in range(260000):
        a=rand.randrange(sheet.width);b=rand.randrange(sheet.height)
        pen.line((a,b,a+rand.randrange(1,6),b),rand.choice(['#313e43','#515754','#36494d','#404b51']))
    for _ in range(21100):
        x,y=rand.uniform(-276,198),rand.uniform(-186,211)
        u,v=point(x,y)
        for j in range(rand.randrange(2,6)):
            a,b=u+rand.randrange(-13,12),v+rand.randrange(-5,5)
            pen.line((a,b,a+rand.randrange(4,22),b),rand.choice(['#334549','#415358','#2d3e44','#40595b']))
    for a in scene['addresses']+addresses:
        x,y=a['doors'][0]
        x1,y1=a['doors'][1]
        vx,vy=x-x1,y-y1
        d=hypot(vx,vy)
        cool=a['id'] in ('pharmacy','market','river','fish','ferry','grocer','signal') or a.get('style') in (1,3,4,5)
        light(x+.46*vx/d,y+.46*vy/d,cool)
        light(x1-.32*vx/d,y1-.32*vy/d,cool,True)
    for key,x,y,*_ in scene['street']:
        if key in ('lamp','bundpost','oldpost','p9','kiosk','tramstop'):light(x,y,key=='bundpost',True)
    for x,y,key,*_ in sites:
        if key in ('lamp','tramstop','kiosk','stalls'):light(x,y,False,True)
