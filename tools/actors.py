"""Bake the cast and street vehicles, then generate the icon and original audio."""
from sprites import bake, out
from PIL import Image, ImageDraw
import math, wave
import numpy as np

cells,layout=bake()
icon=Image.new('RGB',(128,128),'#142936')
d=ImageDraw.Draw(icon)
for j in range(128):
    d.line((0,j,128,j),(20+j//7,32+j//5,44+j//4))
d.ellipse((20,14,106,100),'#f99040')
for i in range(7):
    x=16*i
    d.rectangle([x,68+(i%3)*3,x+18,120],'#141d27')
d.rectangle([72,41,94,75],'#212c39')
d.polygon([(67,43),(83,26),(98,43)],'#202633')
d.ellipse((76,45,90,59),'#ffd579')
d.line((83,47,83,52,87,56),'#2a2829',2)
for j in range(7):
    d.line((0,94+5*j,128,94+5*j),'#294557',2)
hero_index=layout['directions']*7//8*layout['poses']+layout['idle']+layout['cycle']+2
hero=cells[hero_index].resize((160,160),Image.Resampling.NEAREST)
icon.paste(hero,(-29,-18),hero)
icon.resize((1024,1024),0).save(out/'icon.png')
sr=22050
rng=np.random.default_rng(7924)
def sample(name,dur,f,fall,noise=0.6,mod=0,attack=.002):
    t=np.arange(round(dur*sr))/sr
    n=rng.normal(0,.34,len(t))
    tone=np.sin(math.tau*(t*f+mod*t*t))
    sound=(noise*n+(1-noise)*tone)*np.minimum(1,t/attack)*np.exp(-t*fall)
    if name=='rain':
        sound=.12*n+.37*np.convolve(n,np.ones(32)/32,'same')
        for k in range(330):
            i=rng.integers(0,len(t)-250)
            sound[i:i+180]+=.06*np.sin(t[:180]*rng.uniform(3800,14500))*np.exp(-t[:180]*440)
    with wave.open(str(out/(name+'.wav')),'wb') as w:
        w.setparams((1,2,sr,len(t),'NONE',''))
        w.writeframes((np.clip(sound,-1,1)*26000).astype('<i2').tobytes())
for args in [('rain',7,0,0),('knock',.31,108,19,.57,-138),('door',.35,211,17,.74,-253),('step',.155,85,36,.83),('vault',.35,228,12,.97),('alert',.78,109,4,.27,-37,.09),('safe',1.5,662,3,.02,0,.018),('caught',1.2,80,2,.32,-21,.01)]:
    sample(*args)
