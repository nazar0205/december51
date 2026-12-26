"""Generate tileable twill normal/roughness/AO in RGBA, no external samples."""
import numpy as np
from PIL import Image
rng=np.random.default_rng(430)
y,x=np.indices((256,256))
warp=np.where((x//32)%2==0,x,-x)
rib=np.sin((warp+y)*np.pi/4)
fibres=np.sin(x*np.pi/2)*np.cos(y*np.pi/2)
nap=rng.normal(0,1,x.shape)
height=.19*rib+.06*fibres+.055*nap
def slope(axis):
    return .5+.35*(np.roll(height,1,axis)-np.roll(height,-1,axis))
pixels=np.dstack((slope(1),slope(0),.82+.042*nap-.081*rib,.78+.16*rib+.06*nap))
Image.fromarray(np.uint8(255*pixels.clip(0,1))).save('hero/twill.png')
