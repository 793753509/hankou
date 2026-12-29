"""Short original transients for combat and looting."""
from pathlib import Path
import wave
import numpy as np

def bake():
    rng=np.random.default_rng(713)
    sr=22050
    for name,dur in (('shot',.55),('swing',.28),('pick',.31),('impact',.34),('signal',.76),('scrap',.97),('rattle',.42)):
        t=np.arange(int(sr*dur))/sr
        white=rng.normal(0,.36,len(t))
        low=np.convolve(white,np.ones(14)/6,mode='same')
        if name=='shot':
            bang=(white*1.6+low*1.9+np.sin(650*t)*.55)*np.exp(-21*t)
            s=bang+np.roll(bang,2270)*.26+np.roll(bang,3960)*.12+low*np.exp(-6*t)
        elif name=='swing':s=low*np.sin(np.pi*t/dur)**3
        elif name=='pick':
            a=np.sin(4190*t)*np.exp(-27*t)
            s=.38*(a+np.roll(np.sin(6290*t)*np.exp(-29*t),1820))
        elif name=='signal':
            s=.14*low
            for start,span,pitch in [(.05,.09,730),(.19,.09,730),(.34,.27,880)]:
                u=t-start
                env=np.minimum(np.clip(110*u,0,1),np.clip((span-u)*90,0,1))
                s+=env*(.34*np.sin(2*np.pi*pitch*u)+.05*white)
        elif name in ('scrap','rattle'):
            s=np.zeros_like(t)
            for i,start in enumerate([.02,.32,.39,.75] if name=='scrap' else [.01,.065,.15,.28]):
                u=np.maximum(0,t-start)
                hz=(815 if name=='scrap' else 1660)*(1+.19*(i%2))
                s+=(t>start)*(.32*np.sin(2*np.pi*hz*u)+.58*white+.25*low)*np.exp(-u*(21+6*i))
        else:s=(np.sin(t*740-1500*t*t)*.8+white*.67+low)*np.exp(-19*t)
        with wave.open(str(Path(__file__).resolve().parents[1]/'game/art'/(name+'.wav')),'wb') as f:
            f.setparams((1,2,sr,0,'NONE',''))
            f.writeframes((np.tanh(s)*29000).astype('<i2').tobytes())
if __name__=='__main__':bake()

def motors():
    rng=np.random.default_rng(317)
    sr=22050
    for name,span in [('motor',1.),('horn',.54),('ignition',.58),('crash',.56)]:
        t=np.arange(round(sr*span))/sr
        phase=t*2*np.pi
        white=rng.normal(0,.36,len(t))
        if name=='motor':
            u=phase*49+.053*np.sin(phase*7)
            s=.57*np.sin(u)+.22*np.sin(2*u)+.2*np.sin(3*u)+.05*np.sin(7*u)+.042*white
        elif name=='horn':
            s=(.35*np.sin(phase*370)+.4*np.sin(phase*490)+.08*np.sin(phase*980))*np.minimum(1,170*t)*np.minimum(1,20*(span-t))
        elif name=='ignition':
            s=(.43*np.sin(phase*(35+56*t))+.16*white)*(.5+.45*np.cos(phase*11))*np.minimum(1,9*(span-t))
        else:
            s=(np.sin(phase*(118-175*t))+.6*white)*np.exp(-10*t)+.26*white*np.exp(-6*t)
        with wave.open(str(Path(__file__).resolve().parents[1]/'game/art'/(name+'.wav')),'wb') as f:
            f.setparams((1,2,sr,0,'NONE',''))
            f.writeframes((np.tanh(s)*26000).astype('<i2').tobytes())
if __name__=='__main__':motors()
