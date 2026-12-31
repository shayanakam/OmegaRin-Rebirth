from pathlib import Path as P
import numpy as np
from PIL import Image
rng=np.random.default_rng(7633)
y,x=np.indices((256,256)); noise=rng.normal(0,0.12,size=x.shape)
weave=.5+.24*np.cos(x*np.pi/3.2)*np.sign(np.sin(y*np.pi/3.2))+.13*np.sin(y*np.pi/1.6)+noise*.48
brush=rng.uniform(.13,.87,(256,1))+noise*.4
grain=.5+noise+.08*np.sin((x+y)*np.pi/16)
Image.fromarray(np.uint8(np.clip(np.dstack((weave,brush,grain)),0,1)*255)).save(P(__file__).resolve().parents[1]/'models/fiber.png')
