"""Synchronise footfalls and motors to recorded game events (16 fps)."""
import array
import wave
from pathlib import Path
from math import floor

rate = 22050
mix = [0.] * (25*rate)
samples = {}
for key in ('heel.wav','slush.wav'):
    with wave.open('audio/'+key,'rb') as src:
        assert (src.getframerate(),src.getnchannels(),src.getsampwidth()) == (rate,1,2)
        samples[key] = array.array('h',src.readframes(src.getnframes()))
events = [s.split() for s in Path('out/render.log').read_text().splitlines() if s.startswith('STEP ')]
assert events
for _,frame,key,pitch,db in events:
    offset=round(int(frame)*rate/16)
    clip=samples[key]
    scale=float(pitch)
    gain=10**(float(db)/20)
    for i in range(min(floor((len(clip)-1)/scale),len(mix)-offset)):
        pos=i*scale
        j=int(pos)
        mix[offset+i]+=gain*(clip[j]+(clip[j+1]-clip[j])*(pos-j))
# Recreate motor gain and pitch from the same spatial sources in the running scene.
# Smooth the gain between snapshots to avoid clicks, even on camera cuts.
vehicles={}
for row in Path('out/render.log').read_text().splitlines():
    if not row.startswith('MOTOR '):
        continue
    _,frame,key,pitch,db,dist=row.split()
    d=float(dist)
    gain=10**(float(db)/20)*min(1.,5/max(.01,d))*max(0.,1.-d/30)
    vehicles.setdefault(key,{})[int(frame)]=(float(pitch),gain)
assert vehicles
for key,timeline in vehicles.items():
    name={'16':'six','17':'skid'}.get(key,'motor')
    with wave.open('audio/'+name+'.wav','rb') as src:
        assert (src.getframerate(),src.getnchannels(),src.getsampwidth())==(rate,1,2)
        motor=array.array('h',src.readframes(src.getnframes()))
    phase=int(key)*.12*rate
    prev=0.
    speed=.9
    for i in range(240):
        start,end=round(i*rate/16),round((i+1)*rate/16)
        speed,gain=timeline.get(i,(speed,0.))
        if i==239:gain=0.
        if gain+prev>0:
            for j in range(start,end):
                phase=(phase+speed)%len(motor)
                k=int(phase)
                v=motor[k]+(motor[(k+1)%len(motor)]-motor[k])*(phase-k)
                mix[j]+=v*(prev+(gain-prev)*(j-start)/(end-start))
        prev=gain
with wave.open('out/steps.wav','wb') as dst:
    dst.setparams((1,2,rate,0,'NONE','not compressed'))
    dst.writeframes(array.array('h',(round(max(-32768,min(32767,v))) for v in mix)).tobytes())
