"""Build the moonlit district light probe and two seamless tangent normal maps.
Run offline with Python, NumPy and Pillow. No source artwork is required.
"""
from pathlib import Path
import numpy as np
from PIL import Image

out=Path(__file__).resolve().parents[1]/"models"
rng=np.random.default_rng(390)
y,x=np.indices((256,256))
u,v=x*2*np.pi/256,y*2*np.pi/256

def relief(name,h):
    dx=np.roll(h,1,1)-np.roll(h,-1,1)
    dy=np.roll(h,-1,0)-np.roll(h,1,0)
    n=np.stack((dx,dy,np.ones_like(h)),axis=2)
    n/=np.linalg.norm(n,axis=2,keepdims=True)
    Image.fromarray(np.uint8(127.5+127.5*n)).save(out/(name+"_normal.png"))

relief("cedar",.19*np.sin(v*18+1.6*np.sin(u*2)+np.sin(v*3))+.09*np.sin(v*46+np.sin(5*u))+.027*rng.normal(size=x.shape))
relief("silk",.14*np.cos(48*u)*np.cos(24*v)+.095*np.cos(48*v)+.03*np.sin(54*u-43*v))

# Analytic equirectangular radiance. Warm kitchen windows on one side,
# cool sky and a concentrated moon on the other. Preserve energy above 1.
y,x=np.indices((256,512))
az=x*np.pi/256
el=(128-y)*np.pi/256
radiance=np.zeros((256,512,3))
radiance[:]=[.045,.027,.049]
radiance+=np.maximum(0,np.sin(el))[:,:,None]*[.13,.23,.47]
radiance+=np.exp(-(el/.25)**2)[:,:,None]*[.12,.14,.26]
for i in range(92):
    a=2*np.pi*i/92
    warm=(i%7)<4
    h=rng.uniform(-.17,.23)
    dx=np.arctan2(np.sin(az-a),np.cos(az-a))
    w=np.exp(-((dx/.019)**4+((el-h)/.043)**4))
    radiance+=w[:,:,None]*([2.4,.62,.22] if warm else [.17,.71,1.9])
for a,b,r,dye in [(1.1,.69,.08,[23,29,39]),(4.53,.4,.32,[3.2,1.15,.45]),(3.2,.3,.11,[.31,1.1,2.4])]:
    c=np.cos(el)*np.cos(b)*np.cos(az-a)+np.sin(el)*np.sin(b)
    radiance+=np.exp((c-1)*2/r**2)[:,:,None]*dye
_,exponent=np.frexp(np.max(radiance,axis=2))
rgbe=np.concatenate([radiance*np.exp2(8-exponent)[:,:,None],(exponent+128)[:,:,None]],axis=2).astype(np.uint8)
with (out/"night_district.hdr").open("wb") as stream:
    stream.write(b"#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n\n-Y 256 +X 512\n")
    for row in rgbe:
        stream.write(bytes([2,2,2,0]))
        for band in row.T:
            for start in range(0,512,128):
                stream.write(bytes([128])+band[start:start+128].tobytes())
