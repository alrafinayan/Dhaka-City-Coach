"""Bake the touch controls and daylight sky. Requires Pillow and NumPy."""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageOps

DEST = Path(__file__).resolve().parents[1] / "game/art"
rng = np.random.default_rng(203)


def layer(size, value, alpha):
    rgb = np.broadcast_to(value, (size[1], size[0], 3))
    return Image.fromarray(np.clip(np.dstack((rgb, alpha)), 0, 255).astype("uint8"))


def shadow(img):
    out = Image.new("RGBA", img.size)
    out.paste((3, 10, 17, 209), (0, 8, img.width, img.height+8),
              img.getchannel("A").filter(ImageFilter.GaussianBlur(7)))
    return Image.alpha_composite(out, img)


def wheel():
    img = Image.new("RGBA", (512, 512))
    d = ImageDraw.Draw(img)
    y, x = np.mgrid[-256:256, -256:256]
    r = np.hypot(x, y)
    ang = np.arctan2(x, -y)
    noise = rng.normal(0, 5.2, r.shape)
    for side in [1, -1]:
        def spoke(points, color):
            d.polygon([(256+side*a, 256+b) for a, b in points], color)
        spoke([(72,-54),(224,-82),(228,-16),(67,28)], "#0f181f")
        spoke([(82,-47),(211,-75),(211,-63),(82,-26)], "#687780")
        spoke([(78,1),(205,-45),(205,-24),(81,27)], "#92a1a6")
        spoke([(83,2),(202,-42),(202,-36),(85,8)], "#e3e9e9")
        spoke([(72,38),(23,226),(54,224),(96,32)], "#12181d")
        spoke([(72,68),(35,209),(43,207),(94,51)], "#a1b0b7")
        for i in range(3):
            ix = 256 + side*(126+i*23)
            iy = 229-i*6
            d.rounded_rectangle((ix-8,iy-11,ix+8,iy+9),4,"#303d46","#0f171e",2)
            d.line((ix-4,iy-1,ix+4,iy-1),"#e0ecef",3)
    v = (r-219)/23
    base = 18+np.sqrt(np.maximum(0,1-v*v))*10 + noise
    spec = 44*np.exp(-((v+.55*np.cos(ang))/.32)**2)+12*np.cos(ang)
    leather = (base+spec)[:,:,None] + [-5,1,6]
    seam = (r>198)&(r<201)&(np.cos(ang*117)>-.32)
    leather[seam] = [145, 149, 143]
    center = abs(ang)<.073
    leather[center]=(base+spec)[center,None]*[1,.86,.43]+[190,137,0]
    leather[abs(v)>.94]*=.52
    img.alpha_composite(layer(img.size, leather, np.where(abs(v)<1,255,0)))
    d=ImageDraw.Draw(img)
    for rad,color in [(107,"#070b11"),(104,"#56636c"),(100,"#18202a"),(95,"#39444c"),(92,"#1a2126")]:
        d.ellipse((256-rad,256-rad,256+rad,256+rad),color)
    fill = 37 + noise*.65 - y*.13 - r*.057
    img.alpha_composite(layer(img.size, fill[:,:,None]+[-4,2,8],np.where(r<91,255,0)))
    d=ImageDraw.Draw(img)
    for rad,color in [(52,"#111923"),(46,"#dde6e5"),(42,"#76898d"),(38,"#005648"),(35,"#008062")]:
        d.ellipse((256-rad,256-rad,256+rad,256+rad),color)
    d.ellipse((234,237,272,275),"#ef334d")
    d.arc((221,221,291,291),213,336,"#50cfa9",3)
    shadow(img).save(DEST/"wheel.png")


def pedal(width, height, rows, tint, name):
    img = Image.new("RGBA",(width,height))
    d = ImageDraw.Draw(img)
    for i,c in [(13,"#0e1319"),(16,"#616c73"),(19,"#161f28"),(25,"#36434a")]:
        d.rounded_rectangle((i,i,width-i,height-i),42-i//2,c)
    mask = Image.new("L", img.size)
    ImageDraw.Draw(mask).rounded_rectangle((30,30,width-30,height-34),20,255)
    y,x = np.mgrid[:height,:width]
    metal = 110+65*np.sin(x*.023+y*.006)+rng.normal(0,7,(height,1))+rng.normal(0,5,x.shape)
    img.alpha_composite(layer(img.size,metal[:,:,None]+[-4,4,8],np.asarray(mask)))
    d=ImageDraw.Draw(img)
    for row in range(rows):
        t=64+row*37
        d.rounded_rectangle((44,t-4,width-44,t+24),12,"#c9d3d7")
        d.rounded_rectangle((44,t-5,width-44,t+21),12,"#0d161c")
        d.rounded_rectangle((49,t-1,width-49,t+18),8,"#29343c")
        d.line((55,t+3,width-55,t+3),"#475763",2)
    for x in [49,width-49]:
        d.ellipse((x-6,40,x+6,52),"#1c252c")
        d.line((x-4,46,x+4,46),"#959fa7",2)
    d.rounded_rectangle((38,height-106,width-38,height-40),14,"#101b22")
    d.rounded_rectangle((64,height-52,width-64,height-46),3,tint)
    shadow(img).save(DEST/(name+".png"))


def sky():
    w,h = 1024,512
    y,x = np.mgrid[:h,:w]
    up = np.maximum(0, 1-2*y/h)
    gradient = up[:,:,None]**.44
    colors = [212,227,231]*(1-gradient) + [28,105,174]*gradient
    colors += (np.cos(x*2*math.pi/w-3.9)**9 * 20)[:,:,None]
    cloud=np.zeros((h,w))
    for i in range(6):
        a=rng.standard_normal((9<<i,8<<i)).astype('f')
        field=Image.fromarray(np.tile(a,(1,3))).resize((3*w,h),Image.Resampling.BICUBIC)
        cloud+=np.asarray(field)[:,w:w*2]*.59**i
    a = np.clip((cloud-.14)*.55,0,.86)*np.clip(up*9,0,1)
    a *= np.clip((1-up)*3,0,1)
    rgb = colors*(1-a[:,:,None])+[251,250,246]*a[:,:,None]
    Image.fromarray(np.clip(rgb,0,255).astype('uint8')).save(DEST/"sky.png")


if __name__ == "__main__":
    wheel()
    pedal(216,400,6,"#54e7b4","gas")
    pedal(252,326,4,"#ff7866","brake")
    sky()
