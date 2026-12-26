"""Original engine loop, tyre wash and short two-reed car horn. Mono 22.05 kHz."""
import wave
import numpy as np
from scipy.signal import butter,sosfilt
rate=22050
rng=np.random.default_rng(1951)
def save(name,signal):
    with wave.open("audio/"+name+".wav","wb") as w:
        w.setparams((1,2,rate,0,'NONE',''))
        w.writeframes((signal*24000/np.max(abs(signal))).astype('<i2').tobytes())
t=np.arange(rate*2)/rate
phase=2*np.pi*42*t+.087*np.sin(3*np.pi*t)+.055*np.sin(13*np.pi*t)
wash=sosfilt(butter(2,[130,1150],fs=rate,btype='band',output='sos'),rng.normal(size=t.size))
wash*=np.minimum(1,np.minimum(t,2-t)*30)
save("motor",sum(np.sin(phase*k+.17*k*k)*amp for k,amp in enumerate([0,.27,.54,.19,.38,.12,.13,.07,.07]))+.57*wash)
t=t[:int(.42*rate)]
save("honk",np.minimum(1,t*42)*np.exp(-np.maximum(t-.26,0)*35)*sum(np.sin(2*np.pi*f*k*t+.11*np.sin(t*46))/k for f in (346,421) for k in (1,2,3,4)))
