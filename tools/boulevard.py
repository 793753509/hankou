"""Variable width alignments shared by tyre contact, route finding and paint."""
from math import cos, sin, pi, hypot, floor
from collections import defaultdict

def side(p,d):
    x,y,n,m,_=p
    return (x+n*d,y+m*d)

def transition(value,begin,end):
    t=min(1,max(0,(value-begin)/(end-begin)))
    return t*t*(3-2*t)

def breadth(name,width,x,y):
    # Each constriction begins on the approach, not at a district threshold.
    if name=='解放大道':
        return 4.6+3*transition(x,-43,-69)+1.9*transition(x,43,61)
    if name=='发展大道':return 5.1+1.3*transition(x,-31,-62)
    if name=='粮店后巷':return 2.75+.65*transition(x,-24,-68)
    if name=='西直街':return 5.4-.9*transition(x,-40,-71)
    if name=='中山大道':
        return 3.42+2.78*transition(y,-18,-62)+1.98*transition(y,22,70)+.9*transition(y,97,130)
    if name=='花园路':return 3.58+1.32*transition(y,-24,-61)+.63*transition(y,43,68)
    if name=='民生南路':return 3.62+.55*transition(y,44,71)
    if name=='江滩大道':return 3.16+1.44*transition(y,-28,-72)+1.32*transition(y,45,82)
    if name=='崇仁横街':return 3.05+.65*transition(x,-33,-75)
    return width

def street_label(name,x,y):
    if name=='解放大道' and x>-56:return '江汉路'
    if name=='发展大道' and x>-57:return '南部花市'
    if name=='西直街' and x>-73:return '北部电车道'
    if name=='中山大道' and y>-30:return '西栈路' if y<44 else '江汉南路'
    if name=='花园路' and y>-48:return '民生路'
    if name=='青岛路' and y>-45:return '钟楼街' if y<50 else '桥东引道'
    return name

ISLAND=(30.03,-23.37)
def ring(radius):
    return [(ISLAND[0]+radius*cos(i*pi/48),ISLAND[1]+radius*sin(i*pi/48)) for i in range(97)]

def export(roads):
    # Leave a hole in both crossed roads so the graph goes round the island.
    rows=[]
    for name,width,path in roads:
        row=None
        for x,y,*_ in path:
            if hypot(x-ISLAND[0],y-ISLAND[1])<3.36:
                row=None
                continue
            label=street_label(name,x,y)
            if row is None or row['name']!=label:
                row=dict(name=label,points=[])
                rows.append(row)
            row['points'].append([round(x,3),round(y,3),round(breadth(name,width,x,y),3)])
    rows.append(dict(name='环岛',points=[[round(x,3),round(y,3),3.0] for x,y in ring(3.49)]))
    return rows

class Frontage:
    """A small spatial index for junction markings, trees and streetside furniture."""
    def __init__(self,roads):
        self.cells=defaultdict(list)
        for name,w,path in roads:
            for x,y,*_ in path:
                self.cells[floor(x/8),floor(y/8)].append((x,y,breadth(name,w,x,y)*.5,name))

    def clearance(self,x,y,ignore=''):
        a,b=floor(x/8),floor(y/8)
        best=8
        for i in range(a-1,a+2):
            for j in range(b-1,b+2):
                for u,v,r,name in self.cells.get((i,j),()):
                    if name!=ignore:best=min(best,hypot(x-u,y-v)-r)
        return best

def surface(pen,point,roads,rand):
    """Draw curbs and paving first, then union the carriageways before marking."""
    def fill(points,c):
        pen.polygon([point(*p) for p in points],c)
    def stroke(points,c,k=1):
        pen.line([point(*p) for p in points],c,k,joint='curve')
    def strip(a,b,u,v,s,t,col):
        fill([side(a,u),side(a,v),side(b,t),side(b,s)],col)

    index=Frontage(roads)
    lanes=[]
    for name,width,path in roads:
        half=[breadth(name,width,*p[:2])*.5 for p in path]
        lanes.append((name,path,half))
        # Each set of flags follows the tangent of its own road.
        for i in range(0,len(path)-1,2):
            j=min(i+2,len(path)-1)
            a,b=path[i],path[j]
            lo,hi=half[i],half[j]
            if name in ('龟山盘山路','蛇山路','西北湖岸','东郊环山公路'):continue
            for sg in (-1,1):
                apron=min(1.56,lo*.57)
                if name=='江滩大道' and sg==-1 and -56<a[1]<83:apron=.48
                start,end=lo+apron,hi+apron
                strip(a,b,sg*lo,sg*start,sg*hi,sg*end,
                      rand.choice(['#62605a','#646360','#666560','#62625f','#60615d']))
                stroke([side(a,sg*start),side(b,sg*end)],'#898372',2)
                stroke([side(a,sg*(lo+.36)),side(a,sg*start)],'#505352')
                if apron>1.16:
                    stroke([side(a,sg*(lo+.79)),side(b,sg*(hi+.79))],'#505452')
    for edge,color in [(.4,'#333d42'),(.32,'#978e7d'),(.21,'#676560'),(.11,'#182630'),(0,'#293740')]:
        for name,path,half in lanes:
            for j in range(0,len(path)-1,36):
                section=list(zip(path[j:j+37],half[j:j+37]))
                fill([side(p,r+edge) for p,r in section]+[side(p,-r-edge) for p,r in reversed(section)],color)
        fill(ring(4.92+edge),color)
    for name,path,half in lanes:
        next_zebra=0
        approaching=False
        for i,(a,b) in enumerate(zip(path,path[1:])):
            x,y,n,m,dist=a
            r,s=half[i],half[i+1]
            gap=index.clearance(x,y,name)
            radius=hypot(x-ISLAND[0],y-ISLAND[1])
            meeting=gap<.42 or radius<5.18
            if meeting:
                approaching=True
                continue
            if gap>.9:
                for sg in [-1,1]:
                    if r>1.89 and gap>r-.11:
                        strip(a,b,sg*(r-.22),sg*(r-.15),sg*(s-.22),sg*(s-.15),'#899590')
                    strip(a,b,sg*r*.56,sg*r*.61,sg*s*.56,sg*s*.61,'#25323b')
                    if i%19==1 and i+1<len(path) and gap>r:
                        v=sg*(r-.14)
                        strip(a,b,v-.12,v+.12,v-.12,v+.12,'#16252f')
                        for f in (-.08,0,.08):stroke([side(a,v+f),side(b,v+f)],'#606d6a')
            if approaching and gap>.86 and radius>6:
                approaching=False
                if r>2.24 and dist>next_zebra and i+3<len(path) and index.clearance(*path[i+3][:2],name)>1:
                    count=round((2*r-.7)/.46)
                    for j in range(count):
                        off=(j-count/2)*.46+.08
                        strip(a,path[i+3],off,off+.244,off,off+.244,'#9ba39a')
                    next_zebra=dist+11
            if name=='西直街' and x>-84 and x<24.5:
                for sg in [-1,1]:
                    for w,color in [(.12,'#1b2630'),(.044,'#929897')]:
                        v=.73*sg
                        strip(a,b,v-w,v+w,v-w,v+w,color)
                continue
            if dist<next_zebra-9.1:continue
            if r>3.02:
                for sg in [-1,1]:
                    strip(a,b,.062*sg,.142*sg,.062*sg,.142*sg,'#c29d60')
                    if dist%4.0<1.87:
                        strip(a,b,sg*r*.5,sg*(r*.5+.073),sg*s*.5,sg*(s*.5+.073),'#a3aca3')
            elif r>1.7 and dist%3.65<1.43:
                strip(a,b,-.05,.05,-.05,.05,'#bfa66d' if r>2.04 else '#808c8b')
            if i%69==11 and gap>2.6:
                u,v=point(*side(a,r*.63))
                pen.ellipse((u-11,v-5,u+11,v+5),'#192830','#6a7168')
                for z in range(-6,8,4):pen.line((u+z-4,v-2,u+z+3,v+2),'#4a585d',2)
    for r,c in [(1.98,'#141f2a'),(1.86,'#d1b482'),(1.67,'#4b564e'),(1.54,'#274739')]:
        fill(ring(r),c)
    dashes=ring(3.45)
    for i,p in enumerate(dashes[:-1]):
        if i%6<3:stroke([p,dashes[i+1]],'#c69957',2)
        t=i*pi/48
        r=rand.uniform(.18,1.51)
        u,v=point(ISLAND[0]+r*cos(t),ISLAND[1]+r*sin(t))
        pen.line((u,v,u+4,v-2),rand.choice(['#577451','#839247','#df934a','#b94f37']),2)
