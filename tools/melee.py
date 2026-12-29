"""Bake weapon-specific step, twist, extension and recovery with skeletal poses."""
import os,json,subprocess
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[1]
art=root/'game/art'
exe=root/'build/sprites/melee'
exe.parent.mkdir(exist_ok=True,parents=True)
subprocess.run([os.getenv('CXX','c++'),'-std=c++17','-O3',str(root/'tools/melee.cpp'),'-o',str(exe)],check=True)
styles=['','push','bar','wrench','scissors','club']
turns=[]
with subprocess.Popen([str(exe)],stdout=subprocess.PIPE) as actor:
    for move in range(3):
        sprites=[]
        sheet=Image.new('RGBA',(2048,3072))
        for i in range(len(styles)*16*16):
            raw=Image.frombytes('RGBA',(168,164),actor.stdout.read(168*164*4))
            a,b,c,d=raw.getbbox()
            assert min(a,b,168-c,164-d)>0
            sprites.append((raw.crop((a,b,c,d)),a-84,b-110))
        frames=[None]*len(sprites)
        x=y=h=2
        for i in sorted(range(len(sprites)),key=lambda i:-sprites[i][0].height):
            image,dx,dy=sprites[i]
            if x+image.width+2>sheet.width:x,y,h=2,y+h+3,0
            sheet.paste(image,(x,y))
            frames[i]=[x,y,image.width,image.height,dx,dy]
            x+=image.width+3
            h=max(h,image.height)
        assert y+h+2<=sheet.height
        sheet.crop((0,0,2048,4*((y+h+5)//4))).save(art/f'melee{move}.png')
        turns.append(frames)
    assert actor.wait()==0
(art/'melee.json').write_text(json.dumps(dict(styles=styles,turns=turns),separators=(',',':')))
