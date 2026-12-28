"""Bengali destination and operator boards. Original lettering, no operator logos."""
from PIL import Image, ImageFont, ImageDraw
from pathlib import Path
art=Path(__file__).resolve().parents[1]/'game/art'
tiles=[
 ('দেশ ট্রাভেলস','DESH TRAVELS','#731624'),
 ('ন্যাশনাল ট্রাভেলস','NATIONAL TRAVELS','#123866'),
 ('গ্রামীণ ট্রাভেলস','GRAMEEN TRAVELS','#076754'),
 ('ঢাকা - চাঁপাইনবাবগঞ্জ','VIA   NATORE    •    RAJSHAHI','#121a24'),
 ('সাভার','SAVAR'),('টাঙ্গাইল','TANGAIL'),('যমুনা সেতু','JAMUNA BRIDGE'),('হাটিকুমরুল','HATIKUMRUL'),('বনপাড়া','BONPARA'),('নাটোর','NATORE'),('রাজশাহী','RAJSHAHI'),('চাঁপাইনবাবগঞ্জ','CHAPAINAWABGANJ'),
 ('টোল প্লাজা','TOLL PLAZA   •   30 KM/H','#124581'),('বিরতি','HIGHWAY REST STOP','#8d422a'),('গাবতলী','GABTOLI TERMINAL'),('নিরাপদ দূরত্ব','KEEP DISTANCE','#87221e')]
import sys
coast='--coast' in sys.argv
if coast:
    tiles[3:12]=[('ঢাকা - কক্সবাজার','VIA   CUMILLA    •    CHATTOGRAM','#0c3443'),
        ('কুমিল্লা','CUMILLA'),('ফেনী','FENI'),('চট্টগ্রাম','CHATTOGRAM'),('শাহ আমানত সেতু','SHAH AMANAT BRIDGE'),('চকরিয়া','CHAKARIA'),('কক্সবাজার',"COX'S BAZAR"),('হিমছড়ি','HIMCHARI'),('ইনানী সমুদ্র সৈকত','INANI BEACH')]
    tiles[12]=('মেরিন ড্রাইভ','MARINE DRIVE  •  40 KM/H','#106275')
    tiles[14]=('যাত্রাবাড়ী','JATRABARI')
tiles[13]=('হোটেল বিরতি','HIGHWAY RESTAURANT','#99291f')
tiles[14]=('ডিজেল পাম্প','DIESEL   •   OPEN 24 HOURS','#045357')
if '--home' in sys.argv:
    tiles[3]=('কক্সবাজার - ঢাকা','VIA CHATTOGRAM  •  CUMILLA','#0c3443') if coast else ('চাঁপাইনবাবগঞ্জ - ঢাকা','VIA RAJSHAHI  •  NATORE','#121a24')
    order=[8,7,6,5,4] if coast else [10,9,8,7,6,5,4]
    tiles[4:12]=[tiles[i] for i in order]+([('দাউদকান্দি','DAUDKANDI'),('কাঁচপুর','KANCHPUR'),('ঢাকা','DHAKA  •  JATRABARI')] if coast else [('ঢাকা','DHAKA  •  GABTOLI')])
img=Image.new('RGB',(1024,1024))
d=ImageDraw.Draw(img)
for i,(bn,en,*bg) in enumerate(tiles):
    x=i%2*512;y=i//2*128
    d.rectangle((x,y,x+511,y+127),bg[0] if bg else '#026348')
    d.rounded_rectangle((x+5,y+5,x+506,y+122),8,outline='#f4efdf',width=3)
    for name,t,size,dy in [('bangla',bn,58,46),('display',en,26,96)]:
        while True:
            f=ImageFont.truetype(str(art/(name+'.ttf')),size)
            if f.getlength(t)<464:break
            size-=1
        d.text((x+256,y+dy),t,font=f,anchor='mm',fill='white' if name=='bangla' else '#ffcf60')
if '--home' in sys.argv:
    img.save(art/('cox_home.png' if coast else 'chapai_home.png'))
    sys.exit()
img.save(art/('coast.png' if coast else 'intercity.png'))
if coast: sys.exit()

import numpy as np
rng=np.random.default_rng(102)
y,x=np.mgrid[:256,:256]
field=190+19*np.cos((x+1.3*np.sin(y*0.06))*np.pi/6)+rng.normal(0,19,x.shape)
Image.fromarray(np.clip(field,0,255).astype('uint8')).convert("RGB").save(art/'crops.png')
