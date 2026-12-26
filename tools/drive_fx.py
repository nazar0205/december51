"""Original engine, gearbox, ice slide, door and impact effects, mono PCM."""
from pathlib import Path
import numpy as np
from scipy.signal import butter,sosfilt
from scipy.io.wavfile import write
r=22050
rng=np.random.default_rng(48)
t=np.arange(r*2)/r
def band(lo,hi):
    a=sosfilt(butter(3,[lo,hi],fs=r,btype='band',output='sos'),rng.normal(size=t.size))
    return a/np.std(a)
def sound(name,x,duration=2):
    y=x[:int(r*duration)].copy()
    y*=np.minimum(1,np.minimum(t[:len(y)],duration-t[:len(y)])*122)
    write(Path('audio')/(name+'.wav'),r,(y*26000/max(abs(y))).astype('<i2'))
p=2*np.pi*36*t+.065*np.sin(7*np.pi*t)+.18*np.sin(2*np.pi*t)
sound('six',sum(np.sin(k*p+k*k*.08)*a for k,a in enumerate([0,.6,.71,.37,.45,.26,.23,.17,.13,.06]))+.22*band(69,320))
sound('skid',band(410,1840)*(.54+.11*np.sin(8*np.pi*t))+.17*band(80,190)+.16*np.sin(3840*t+np.sin(75*t)*2))
sound('crunch',band(40,158)*np.exp(-7*t)+.7*band(611,5300)*np.exp(-19*t)+.47*np.sin(t*1120)*np.exp(-7*t),.78)
sound('shift',band(70,300)*np.exp(-27*t)+.43*band(1100,2600)*np.exp(-42*abs(t-.1)),.27)
sound('latch',.77*band(640,3500)*np.exp(-49*t)+band(58,220)*np.exp(-29*abs(t-.105)),.4)
