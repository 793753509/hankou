"""Bake the original orthographic models, retaining a foot pivot per packed frame."""
from io import BytesIO
import json
from pathlib import Path
import os
import subprocess
from PIL import Image

root = Path(__file__).resolve().parents[1]
out = root/'game/art'
work = root/'build/sprites'
# File stem, world-pixel dimensions, negative pivot, collision geometry in scenery.json.
vehicles = {
    'p8':  ((176, 140), (-68, -59), 'car'),
    'p14': ((176, 140), (-68, -59), 'car'),
    'p10': ((108, 100), (-36, -58), 'bike'),
    'p19': ((108, 100), (-36, -58), 'bike'),
}

def bake():
    work.mkdir(parents=True, exist_ok=True)
    exe = work/'render'
    subprocess.run([os.getenv('CXX', 'c++'), '-std=c++17', '-O3',
                    str(root/'tools/bake.cpp'), '-o', str(exe)], check=True)
    stream = BytesIO(subprocess.check_output([str(exe)]))

    spec=stream.readline().split()
    directions,idle,cycle,special,settle=map(int,spec[:5])
    poses=idle+2*cycle+special+2*settle
    layout=dict(directions=directions,poses=poses,idle=idle,cycle=cycle,
                special=special,settle=settle,strides=list(map(float,spec[5:])))

    def read(size):
        sprite=Image.frombytes('RGBA',size,stream.read(size[0]*size[1]*4))
        a,b,c,d=sprite.getbbox()
        if min(a,b,size[0]-c,size[1]-d)<1:
            raise ValueError(f'Clipped sprite at byte {stream.tell()}')
        return sprite

    for name,(size,_,_) in vehicles.items():
        read(size).save(out/(name+'.png'))
    cells=[read((80,80)) for _ in range(2*directions*poses)]
    fighting=[read((112,112)) for _ in range(7*directions*10)]
    assert not stream.read(1)
    combat=Image.new('RGBA',(2048,2048))
    regions=[None]*len(fighting)
    x=y=row=2
    for j in sorted(range(len(fighting)),key=lambda j:fighting[j].getbbox()[1]-fighting[j].getbbox()[3]):
        a,b,c,d=fighting[j].getbbox()
        w,h=c-a,d-b
        if x+w+2>combat.width:
            x,y,row=2,y+row+4,0
        assert y+h+2<=combat.height
        combat.paste(fighting[j].crop((a,b,c,d)),(x,y))
        regions[j]=[x,y,w,h,a-56,b-78]
        x+=w+4
        row=max(row,h)
    combat.crop((0,0,2048,(y+row+5)//4*4)).save(out/'combat.png')
    layout.update(combat=regions,styles=['','gun','push','bar','wrench','scissors','fall'])
    # Sort the silhouettes by height to avoid uploading the transparent part
    # of the 80 x 80 pose cells. Store the unmodified shoe origin separately.
    atlas=Image.new('RGBA',(2048,3072))
    frames=[None]*len(cells)
    x=y=row=2
    for i in sorted(range(len(cells)),key=lambda k: -cells[k].getbbox()[3]+cells[k].getbbox()[1]):
        a,b,c,d=cells[i].getbbox()
        w,h=c-a,d-b
        if x+w+2>atlas.width:
            x,y,row=2,y+row+4,0
        assert y+h+2<=atlas.height
        atlas.paste(cells[i].crop((a,b,c,d)),(x,y))
        frames[i]=[x,y,w,h,a-40,b-60]
        x+=w+4
        row=max(row,h)
    atlas=atlas.crop((0,0,atlas.width,(y+row+5)//4*4))
    atlas.save(out/'walk.png')
    (out/'motion.json').write_text(json.dumps(dict(frames=frames,vehicles=list(vehicles),**layout),separators=(',',':')))
    print(f'{len(cells)} poses at {directions} headings, atlas {atlas.size}, {4*atlas.width*atlas.height/1048576:.1f} MiB')
    return cells,layout

if __name__=='__main__':
    bake()
