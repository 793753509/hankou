"""Street addresses and public space in metres, independent of the camera."""
import json, random
from pathlib import Path
from math import radians, cos, sin, hypot
from boulevard import Frontage, side, breadth
from fleet import specs, out

# Single-storey outbuildings are real, traversable addresses. Local XY is
# transformed into world space for the model, doors, walls and search spots.
PLAN=[
 ('小院','boards','茶铺',8.8,7.6,['tea','desk','sofa','cot'],['tea','rice water']),
 ('商行','stone','百货',10,7.2,['case','till','sacks','files'],['bread water','cloth tea']),
 ('仓库','concrete','仓储',14.6,10,['cargo','box','tools','sacks'],['parts','bar wire']),
 ('修理铺','tile','修车',10.8,8.4,['bench','tools','files','box'],['wrench','parts wire']),
 ('卫生所','tile','诊室',9.2,7.6,['meds','desk','stretcher','locker'],['med','bandage water']),
 ('湖亭','wood','水榭',8.6,7.2,['chair','tea','plant','bench'],['tea','water']),
 ('食堂','concrete','饭馆',10.6,7.8,['tea','stove','fridge','till'],['rice bread','water']),
 ('休息站','stone','驿站',9.4,7.3,['cot','desk','chair','case'],['bread','med cloth'])]

# Extensions use the exact same oriented shop, door, window and furniture system
# as shops in the rest of the city. Numbers are append-only for save games.
INFILL=[
    (3,-43.75,-34,8,'利济车行',3),
    (1,22.5,-36,0,'汉报书店',1),
    (7,52,-34,0,'船员旅社',2),
    (6,-10,41,-4,'三民早点',0),
    (0,22.25,40.75,-8,'青石茶园',4),
    (6,4,61,6,'车站饭庄',2),
    (7,52.75,-70.75,0,'港口驿站',4),
    (1,-46,-69.5,0,'车站商行',1),
    (0,39.25,88.25,-24,'江景茶栈',3)]
def footprints(addresses):
    for a in addresses:
        x,y,w,h=a['rect']
        yield (x+w/2,y+h/2,w/2,h/2,0)

def covered(x,y,rectangles,margin):
    for a,b,u,v,t in rectangles:
        if abs(x-a)>u+v+margin or abs(y-b)>u+v+margin:continue
        if abs((x-a)*cos(t)+(y-b)*sin(t))<u+margin and abs((y-b)*cos(t)-(x-a)*sin(t))<v+margin:
            return True
    return False

def arrange_props(props,addresses,network):
    roads=Frontage(network)
    lots=list(footprints(addresses))
    for k,x,y,yaw,*_ in INFILL:
        w,h=PLAN[k][3:5]
        lots.append((x,y,w/2,h/2,radians(yaw)))
    result=[]
    for key,x,y,w,h in props:
        if y< -19 or y>27 or x< -45 or x>57:
            a,b=x+w*.5,y+h*.5
            if covered(a,b,lots,max(w,h)/2+.38):continue
            if roads.clearance(a,b)<min(.14,max(w,h)*.4):continue
        result.append([key,x,y,w,h])
    return result

def develop(scene,roads,wet):
    data=json.loads(Path(__file__).with_name('plots.json').read_text())
    buildings=data['lots']
    cars=data['parking']
    # Keep lots and initial parking as authored landmarks, independently of
    # how finely a curve is sampled or how many lamp posts were placed earlier.
    buildings.extend([k,x,y,radians(yaw),title,v] for k,x,y,yaw,title,v in INFILL)
    obstacles=list(footprints(scene['addresses']))
    for k,x,y,t,*_ in buildings:
        w,h=PLAN[k][3:5]
        obstacles.append((x,y,w/2+.42,h/2+.6,t))
        # Keep a full approach clear on both sides of each rotated doorway.
        for sign in (-1,1):
            step=sign*(h/2+1.06)
            obstacles.append((x-step*sin(t),y+step*cos(t),.85,1.15,t))
            step=sign*(w/2+.84)
            obstacles.append((x+step*cos(t),y+step*sin(t),.71,.74,t))
    for k,x,y,yaw in cars+json.loads((out/'parking.json').read_text()):
        l,w=specs[k][1:3]
        obstacles.append((x,y,l/2+.22,w/2+.22,radians(yaw)))
    for x,y in data['patrols']+scene['patrols']:
        obstacles.append((x,y,.49,.49,0))
    for key,x,y,w,h in scene['street']:
        obstacles.append((x+w/2,y+h/2,w/2,h/2,0))
    for lot in scene['addresses']:
        for (x,y),sg in zip(lot['doors'],[1,-1]):
            obstacles.append((x,y+sg,.9,1.19,0))
        x,y=lot['window']
        obstacles.append((x+.75,y,.84,.89,0))
    index=Frontage(roads)
    def usable(x,y,r):
        if abs(y-76)<5 and abs(x)<158:return False
        if wet(x,y) or index.clearance(x,y)<r+.15:return False
        return not covered(x,y,obstacles,r+.23)
    sites=[]
    lights=[(x,y) for key,x,y,w,h in scene['street'] if key in ('lamp','p9')]
    def place(x,y,k,w,h):
        if k=='lamp' and any(hypot(x-u,y-v)<7.8 for u,v in lights):return
        if usable(x+w/2,y+h/2,max(w,h)/2):
            if k=='lamp':lights.append((x,y))
            sites.append([round(x,2),round(y,2),k,w,h])
            obstacles.append((x+w/2,y+h/2,w/2,h/2,0))
    for item in data['sites']:place(*item)
    # Pocket parks, a northern bus court, flower market and the loading bays.
    for x,y,k,w,h in [
        (-62,-31,'tramstop',3.03,.89),(-26,-38,'kiosk',1.97,1.1),
        (-25,-36,'stalls',2.79,1.63),(-28,-35,'presscart',2.07,1.09),
        (-69,1,'flower',2.62,.82),(-58,15,'well',1.8,1.7),
        (-44,55,'tramstop',3.03,.89),(-40,57,'kiosk',1.97,1.1),
        (-43,60,'stalls',2.79,1.63),(-47,57,'stalls',2.79,1.63),
        (33,-60,'tramstop',3.03,.89),(35,-58,'hedge',2.14,.95),
        (39,-61,'flower',2.62,.82),(48,35,'stalls',2.79,1.63),
        (52,36,'presscart',2.07,1.09),(47,60,'rope',1.13,1.25),
        (-1,56,'oldpost',.28,.29),(12,59,'postbox',.66,.64)]:
        place(x,y,k,w,h)
    trees=[]
    def tree(x,y,t):
        if any(hypot(x-u,y-v)<2.19 for u,v in lights):return
        if usable(x+.22,y+.22,.62):
            trees.append([round(x,2),round(y,2),t])
            obstacles.append((x+.22,y+.22,.53,.53,0))
    for x,y,t in data['orchards']:tree(x,y,t)
    rand=random.Random(31167)
    for name,w,path in roads:
        if '山' in name and name!='中山大道':continue
        target=rand.uniform(4,10)
        for p in path:
            x,y,n,m,s=p
            if s<target:continue
            target+=rand.uniform(6.3,9.6)
            for sg in (-1,1):
                bank=breadth(name,w,x,y)/2
                a,b=side(p,sg*(bank+rand.uniform(1.6,2.5)))
                if not (-265<a<190 and -179<b<204) or wet(a,b):continue
                if rand.random()<.47:
                    tree(a,b,rand.choice([0,1,3,4,5]))
                elif rand.random()<.46 and w>=4.2:
                    a,b=side(p,sg*(bank+.91))
                    place(a-.16,b-.18,'lamp',.37,.4)
    return buildings,trees,cars,data['patrols'],sites


def check_alignment(scene,shops,roads):
    """Catch a road through a rotated wall before baking any terrain chunks."""
    lots=list(footprints(scene['addresses']))
    for k,x,y,t,*_ in shops:
        w,h=PLAN[k][3:5]
        lots.append((x,y,w/2,h/2,t))
    for name,width,path in roads:
        for x,y,*_ in path:
            radius=breadth(name,width,x,y)*.5
            for i,(a,b,u,v,t) in enumerate(lots):
                if abs(x-a)>u+v+radius or abs(y-b)>u+v+radius:continue
                dx=abs((x-a)*cos(t)+(y-b)*sin(t))-u
                dy=abs((y-b)*cos(t)-(x-a)*sin(t))-v
                if hypot(max(dx,0),max(dy,0))<radius:
                    raise ValueError(f'{name} overlaps lot {i} at {x:.2f},{y:.2f}')
