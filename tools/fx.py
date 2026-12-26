import numpy as np
from scipy.signal import butter,sosfilt
from scipy.io.wavfile import write
r=22050
rng=np.random.default_rng(51)
for name,length in [('wind',9),('traffic',12),('slush',.32),('heel',.23)]:
 t=np.arange(int(r*length))/r
 def band(lo,hi):
  a=sosfilt(butter(3,[lo,hi],fs=r,btype='band',output='sos'),rng.normal(size=t.size));return a/np.std(a)
 if name=='wind': a=(band(80,450)+.18*band(600,1500))*(.55+.24*np.sin(2*np.pi*t/3)+.19*np.sin(2*np.pi*t/9))
 elif name=='traffic':
  phase=2*np.pi*np.cumsum(76-10*np.tanh(t-6))/r
  a=(np.sin(phase)+.44*np.sin(phase*2)+.55*band(200,1200))/(1+.25*(t-6)**2)+.23*band(65,235)
 else:
  a=band(60,210)*np.exp(-30*t)+band(500,4500)*np.exp(-15*t)*(.18 if name=='heel' else .7)
  if name=='slush':a+=.38*band(600,3100)*np.sin(29*t)**4*np.exp(-6*t)
 a*=np.minimum(1,np.minimum(t,length-t)*90)
 a=a/max(abs(a))*29000
 if name in ('heel','slush'):
  # Ease into the impact and roll off the sharp crunch without losing the two surfaces.
  rms=np.sqrt(np.mean(a*a))
  cutoff=1250 if name=='heel' else 1850
  a=sosfilt(butter(3,cutoff,fs=r,output='sos'),a)
  a*=np.sin(np.minimum(1,t/.032)*np.pi/2)**2
  a*=min(.85*rms/np.sqrt(np.mean(a*a)),30000/max(abs(a)))
 write('audio/'+name+'.wav',r,a.astype('int16'))
