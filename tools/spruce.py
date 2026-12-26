"""Generate an original snow-laden branch cutout in RGBA."""
from PIL import Image,ImageDraw
from random import Random
r=Random(1951)
im=Image.new("RGBA",(512,512))
draw=ImageDraw.Draw(im)
def spray(x,y,a,b):
    draw.line((x,y,a,b),(46,61,49),5)
    snowy=r.random()<.66
    for j in range(32):
        t=j/32
        u=x+(a-x)*t
        v=y+(b-y)*t
        dx=r.uniform(-18,18)*(1-t*.6)
        dy=r.uniform(9,31)
        draw.line((u,v,u+dx,v+dy),r.choice([(26,53,47),(41,75,63),(57,82,69)]),r.randrange(2,5))
    if snowy:
        for j in range(15):
            t=j/17
            u=x+(a-x)*t
            v=y+(b-y)*t
            w=r.uniform(5,14)
            draw.ellipse((u-w,v-w*.5,u+w,v+w*.8),(141,164,188))
            draw.ellipse((u-w,v-w*.7,u+w,v+w*.34),(205,219,232))
draw.line((256,0,256,468),(70,53,40),9)
for i in range(26):
    for side in (-1,1):
        x=256
        y=i*16
        end=x+side*(1-i/31)*r.uniform(146,238)
        v=y+r.uniform(64,120)*(1-i/59)
        draw.line((x,y,end,v),(43,66,46),5)
        for k in range(8):
            t=k/8
            u=x+(end-x)*t
            z=y+(v-y)*t
            spray(u,z,u+side*r.uniform(18,70)*(1-i/33),z+r.uniform(-13,57))
im.resize((256,256),Image.Resampling.LANCZOS).save('spruce.png')
