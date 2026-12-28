"""Bake periodic tangent XY + roughness + cavity information for mobile PBR."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

art=Path(__file__).resolve().parents[1]/'game/art'
rng=np.random.default_rng(4812)

def field(w,h,n,m):
    src=Image.fromarray(np.tile(rng.standard_normal((m,n)).astype('f'),(3,3)))
    return np.asarray(src.resize((w*3,h*3),Image.Resampling.BICUBIC))[h:2*h,w:2*w]

def bake(name,height,rough,ao):
    a=np.roll(height,1,1)-np.roll(height,-1,1)
    b=np.roll(height,-1,0)-np.roll(height,1,0)
    inv=0.5/np.sqrt(a*a+b*b+1)
    pix=np.stack([a*inv+0.5,b*inv+0.5,rough,ao],axis=-1)
    Image.fromarray((255*pix.clip(0,1)).astype('uint8')).save(art/(name+'.png'))

# The aggregate matches the procedural asphalt, including hairline cracks.
src=np.asarray(Image.open(art/'tarmac.png'),dtype='f').mean(2)/255
h,w=src.shape
pits=(0.45-src).clip(0,0.35)
wear=field(w,h,8,20)
bake('grit',src*2.05-pits*2.1,0.69+src*0.28+wear*0.04,1-pits*1.18)
w=h=256
y,x=np.indices((h,w))
gravel=field(w,h,93,93)
joints=np.minimum((x+y//16*16)%32,y%16)
height=0.72*np.clip(joints*0.6,0,1)+gravel*0.12+field(w,h,14,16)*0.12
bake('mortar',height,0.77+gravel*0.075,0.95-(joints<2)*0.34+field(w,h,7,4)*0.06)
scratches=Image.new('L',(w,h))
ink=ImageDraw.Draw(scratches)
for i in range(65):
    u,v=rng.integers(0,w,2)
    ink.line((int(u),int(v),int(u+rng.integers(3,35)),int(v+rng.integers(-6,6))),int(rng.integers(50,170)))
scratch=np.asarray(scratches,dtype='f')/255
dust=field(w,h,22,18)*0.21+gravel*0.08
bake('lacquer',dust*0.12-scratch*0.57,0.32+dust*0.31+scratch,0.89+dust*0.35-scratch*0.42)
