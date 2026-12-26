"""Synchronise the two in-game WAV effects to recorded footfall signals (16 fps)."""
import array
import wave
from pathlib import Path
from math import floor

rate = 22050
mix = [0.] * (15*rate)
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
with wave.open('out/steps.wav','wb') as dst:
    dst.setparams((1,2,rate,0,'NONE','not compressed'))
    dst.writeframes(array.array('h',(round(max(-32768,min(32767,v))) for v in mix)).tobytes())
