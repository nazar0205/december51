"""Static direct spill in Ashford, linear data. Texel centres span 128 metres."""
import numpy as np
from PIL import Image
z,x=np.mgrid[0:512,0:512]*.25-63.875
lamp=np.zeros_like(x)
store=np.zeros_like(x)
def falloff(cx,cz,rx,rz):
    return np.maximum(0,1-((x-cx)/rx)**2-((z-cz)/rz)**2)**3
for side in [-1,1]:
    for j in range(10):
        p=j*9-40
        if abs(p)<8:continue
        lamp+=falloff(side*4.98,p+3,5.25,5.25)
        for k in [-1,1]:store+=falloff(side*8.15,p+k*2.35,4.42,3.83)
    for k in [-1,1]:
        for i in range(3):lamp+=falloff(side*(12+i*13),k*5.42,5.6,5.6)
    lamp+=falloff(-30+side*3.64,-13.5,5.2,5.2)
    store+=falloff(-30+side*6.73,-18.52,5,4.4)
    for j in range(3):store+=falloff(21.57+8.41*j+side*2,11.8+j%2*1.62,3.1,3.6)
store+=falloff(-30,-18.6,3.65,5.8)
# B: low-frequency occlusion around the tower and the shop foundations.
ao=np.exp(-np.maximum(0,8.5-np.abs(x))*1.6)*(np.abs(x)<9)*(np.abs(z)>9)*(np.abs(z)<45)
ao+=np.exp(-np.maximum(0,np.maximum(abs(x+30)-10.6,abs(z+21.5)-2.65))*1.65)
Image.fromarray((255*np.stack((lamp,store,ao),axis=-1).clip(0,1)).astype('uint8')).save('dusk.png')
