from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
p=Path(__file__).resolve().parents[1]/'game/art'
im=Image.new('RGB',(1024,1024))
d=ImageDraw.Draw(im)
for i,(bn,en,bg) in enumerate([
 ('হযরত শাহজালাল আন্তর্জাতিক বিমানবন্দর','HAZRAT SHAHJALAL INTERNATIONAL AIRPORT','#123954'),
 ('বিমানবন্দর রেলওয়ে স্টেশন','DHAKA AIRPORT   •   BANGLADESH RAILWAY','#184d3e'),
 ('বিমানবন্দর','TERMINAL   1   •   2   •   3    /    DEPARTURES','#154777'),
 ('বাংলাদেশ রেলওয়ে','BANGLADESH    RAILWAY','#00624e'),
 ('রেল ক্রসিং','STOP   •   LOOK   •   LISTEN','#a72c21'),
 ('আন্তর্জাতিক আগমনী','INTERNATIONAL ARRIVALS','#12556c'),
 ('ঢাকা   •   চট্টগ্রাম','INTERCITY    EXPRESS','#80292c'),
 ('কুড়িল বিশ্বরোড','KURIL    •    FLYOVER','#00664a')]):
 y=i*128
 d.rectangle((0,y,1023,y+127),bg,outline='#e7e7c9',width=4)
 for text,font,size,h,color in [(bn,'bangla',62,45,'white'),(en,'display',31,97,'#ffdd88')]:
  f=ImageFont.truetype(str(p/(font+'.ttf')),size)
  if f.getlength(text)>970:f=ImageFont.truetype(str(p/(font+'.ttf')),int(size*970/f.getlength(text)))
  d.text((512,y+h),text,font=f,fill=color,anchor='mm')
d.line([(734,342),(802,274),(802,314),(802,274),(762,274)],fill='white',width=10)
im.save(p/'airport.png')
