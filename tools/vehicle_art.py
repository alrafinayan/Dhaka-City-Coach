"""Original sign painting and fictional plates for the Dhaka vehicles."""
from pathlib import Path
from PIL import Image,ImageFont,ImageDraw
import math
art=Path(__file__).resolve().parents[1]/"game/art"
im=Image.new('RGB',(1024,512))
d=ImageDraw.Draw(im)
for j,(label,bg) in enumerate([('শুভ যাত্রা','#144756'),('মা-বাবার দোয়া','#982b24'),('বাংলার পথ','#096547'),('ঢাকা','#404696'),('POLICE','#f6f2e0'),('ঢাকা মেট্রো  ৫২-৮৪১৬','#166348'),('ঢাকা মেট্রো  ৫৪-৭২৩৮','#1b2636'),('লোকাল সার্ভিস','#a21e24')]):
    x=j%2*512
    y=j//2*128
    ink='#0e2854' if j==4 else '#ffead0'
    d.rectangle((x,y,x+511,y+127),bg)
    d.rounded_rectangle((x+6,y+5,x+505,y+122),10,outline=ink,width=4)
    if j<4:
        for side in [-1,1]:
            cx=x+256+side*198
            for i in range(9):
                a=i*math.tau/9
                px=cx+math.cos(a)*22
                py=y+64+math.sin(a)*22
                d.ellipse((px-12,py-12,px+12,py+12),fill=['#ecc733','#ef6c49','#fff8ba'][i%3],outline='white')
            d.ellipse((cx-14,y+50,cx+14,y+78),fill='#bd152c',outline='white',width=2)
            for k in range(7):
                xx=x+256+side*(14+19*k)
                for row in (17,110):d.polygon([(xx-7,y+row),(xx,y+row-7),(xx+7,y+row),(xx,y+row+7)],'#ffd153')
    size=84
    while True:
        f=ImageFont.truetype(str(art/('display.ttf' if j==4 else 'bangla.ttf')),size)
        if f.getlength(label)<(274 if j<4 else 453):break
        size-=1
    d.text((x+256,y+65),label,font=f,fill=ink,anchor='mm',stroke_width=1)
im.save(art/'ornaments.png')
