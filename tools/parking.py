"""Stable parking IDs. Keep pavements, spawn, windows and entrances free."""
from math import cos,sin,radians
import json
from fleet import out
# model, tentative centre, heading in degrees, clockwise in world space
spots=[
 (0,-.12,9.33,0),(12,6.32,6.9,-11),(3,8.34,13.11,191),(20,.9,-1.24,160),
 (6,-12.6,8.21,0),(5,19.42,12.85,168),(10,2.44,-4.7,180),(15,19.71,-7.27,12),
 (13,-8.26,12.32,180),(16,3.28,16.67,147),(17,-8.47,22.1,158),(4,-9.03,-2.68,190),
 (8,-44.8,-5.5,180),(2,-28.23,8.14,0),(7,-28.36,-16.93,35),(1,-44.3,12.88,180),
 (14,-42,7.73,0),(18,-23.67,6.91,169),(23,-30.5,14,102),(19,-42.36,-16.3,4),
 (11,35.54,14.9,10),(9,50.53,12.8,180),(2,54.36,-5.87,14),(10,39.84,-7.1,0),
 (21,34.58,7.91,-13),(22,54.76,7.84,0),(13,37.64,24.72,8),(20,51.83,-6.16,156),
 (8,-40.64,-27.61,8),(1,-25.8,-22.88,-23),(7,-8.86,-28.03,0),(5,5.48,-26.82,33),
 (6,23.44,-28.55,-15),(4,51.63,-25.3,-14),(14,-29.78,-32.07,169),(16,-12.06,-29.22,0),
 (19,7,-28.12,21),(21,46,-30.68,83),(0,-42.17,28.46,23),(3,-28.86,35.6,-15),
 (10,-10.2,33.96,15),(9,22.95,31.93,12),(11,50.8,36.17,152),
 (12,-40.43,35.81,-8),(23,-12.68,35.49,0),(18,3.63,39.25,0),(17,26.86,35.22,164),
 (15,47.54,38.3,172)]
def bake():
    world=json.loads((out/'scenery.json').read_text())
    models=json.loads((out/'fleet.json').read_text())['models']
    blocks=[]
    def add(x,y,w,h):blocks.append((x+w/2,y+h/2,w/2,h/2))
    def circle(x,y,r):blocks.append((x,y,r,r))
    for a in world['addresses']:
        add(*a['rect'])
        x,y=a['window'];circle(x+.86,y,.63)
        for i,(x,y) in enumerate(a['doors']):circle(x,y+(-.9 if i else .9),.97)
    for floor,kind,*rect in world['objects']:
        if not floor and kind not in ['car','bike']:add(*rect)
    for key,*rect in world['street']:
        if key not in ['p8','p14','p10','p19']:add(*rect)
    for x,y in world['patrols']+[[.43,11.02],[13.45,-5.4],[-9.4,-1.25],[20.1,10],[-9,17],[9.6,19.1],[4,8.16],[3,8.1],[9.4,-3.16]]:
        circle(x,y,.59)
    circle(30.03,-23.37,1.55)
    result=[]
    for k,x,y,a in spots:
        c,s=cos(radians(a)),sin(radians(a))
        h,v=models[k]['half'];u=abs(c)*h+abs(s)*v;w=abs(s)*h+abs(c)*v
        def valid(i,j):
            if i-u< -49.6 or i+u>61.7 or j-w< -46.7 or j+w>55.55:return False
            for bx,by,r,t in blocks:
                r+=.16;t+=.16
                dx=i-bx;dy=j-by
                if abs(dx)>r+u or abs(dy)>t+w:continue
                if abs(dx*c+dy*s)<h+abs(c)*r+abs(s)*t and abs(dy*c-dx*s)<v+abs(s)*r+abs(c)*t:return False
            return True
        offsets=sorted(((i,j) for i in range(-26,27) for j in range(-26,27)),key=lambda d:d[0]**2+d[1]**2)
        for i,j in offsets:
            xx,yy=round(x+i*.2,3),round(y+j*.2,3)
            if valid(xx,yy):break
        else:raise ValueError((k,x,y))
        if abs(i)+abs(j)>6:print(k,x,y,'=>',xx,yy)
        blocks.append((xx,yy,u+.22,w+.22))
        result.append([k,xx,yy,a])
    assert len(set(r[0] for r in result))==len(models)
    (out/'parking.json').write_text(json.dumps(result,separators=(',',':')))
if __name__=='__main__':bake()
