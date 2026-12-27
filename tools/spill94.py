"""Bake ambient occlusion, local bounce and pools of light into a linear RGB atlas.
Run godot --headless -s tools/parcels94.gd first. Pixel centres span 300 m.
"""
import json
import numpy as np
from PIL import Image
with open('out/parcels.json') as file:
    plots, lights = json.load(file)
x = (np.arange(1024, dtype='float32')+.5)*(300/1024)-150
field = np.zeros((1024,1024,3), dtype='float32')
def tile(cx,cz,w,d):
    l,r=np.searchsorted(x,[cx-w,cx+w])
    b,t=np.searchsorted(x,[cz-d,cz+d])
    return np.abs(x[None,l:r]-cx),np.abs(x[b:t,None]-cz),field[b:t,l:r]
for cx,cz,w,d,h in plots:
    u,v,f=tile(cx,cz,w/2+9,d/2+9)
    distance=np.hypot((u-w/2).clip(0),(v-d/2).clip(0))
    f[:,:,2]+=np.exp(-distance*1.52)*.69+.38*np.exp(-distance*4/h)
for cx,cz,channel,w,d in lights:
    u,v,f=tile(cx,cz,w,d)
    f[:,:,channel]+=(1-(u/w)**2-(v/d)**2).clip(0,1)**2
Image.fromarray(np.uint8(255*field.clip(0,1))).save('spill94.png',optimize=True)
