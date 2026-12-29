from PIL import Image
from pathlib import Path
import json
plan=json.loads(Path('game/art/scenery.json').read_text())
atlas=plan['door_atlas']
cw,ch=atlas['cell']
px,py=atlas['pivot']
img=Image.open('game/art/doors.png')
n=len(atlas['rows'])*2
assert img.size==(6*cw,n*ch)
cells=[]
for row in range(n):
    for slot in range(6):
        cell=img.crop((slot*cw,row*ch,(slot+1)*cw,(row+1)*ch))
        x0,y0,x1,y1=cell.getbbox()
        assert x0>=px-20 and x1<=px+21 and y0>0 and y1<ch
        def opacity(x,z):
            return cell.getpixel((px+x,py+x//2-z))[3]
        if slot>=3:
            assert all(opacity(x,z)==0 for x in range(-20,21) for z in range(14,49))
        for x in range(-13,14):
            for z in range(4,10 if slot>=3 else 36):
                assert opacity(x,z)==(255 if slot%3==1 else 0),(row,slot,x,z)
        cells.append(cell.tobytes())
assert len(set(cells[1::6]))==n
print('ATLAS',len(cells),'cells,',n,'distinct closed doors. Clipped tops, clear passages and solid panels verified.')
