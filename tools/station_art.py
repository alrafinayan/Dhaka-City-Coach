"""Bengali shop fascias and service boards for the stop mesh."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
root=Path(__file__).resolve().parents[1]/'game/art'
im=Image.new('RGB',(1024,1024))
d=ImageDraw.Draw(im)
rows=[
('আন্তঃজেলা বাস কাউন্টার','INTERCITY   •   TICKET OFFICE','#005644'),
('নগর পরিবহন কাউন্টার','CITY COACH   •   TICKET OFFICE','#12496a'),
('টিকিট ঘর   ০১','TICKETS     /     CASH','#992c25'),
('যাত্রী ছাউনি','WAITING AREA','#13534a'),
('ভাড়ার তালিকা','FARE CHART   •   Tk','#174565'),
('সারি ধরে দাঁড়ান','PLEASE QUEUE HERE','#8b3621'),
('চা ও নাশতা','TEA   •   SNACKS','#ad411d'),
('পানীয় জল','DRINKING WATER','#156083'),
('টিকিট কাউন্টার','BUS TICKETS','#08664c'),
('পুলিশ','POLICE','#144574'),
('অ্যাম্বুলেন্স','AMBULANCE','#b42323'),
('আন্তঃজেলা বাস টার্মিনাল','INTERCITY  BUS  TERMINAL','#174565'),
('সর্বনিম্ন ৩০ টাকা','MINIMUM   •   Tk 30','#124865'),
('সর্বনিম্ন ১৫ টাকা','MINIMUM   •   Tk 15','#943021'),
('প্রতি কিমি ৩ টাকা','Tk 3.00   /   KM','#075745'),
('প্রতি কিমি ২.৩০ টাকা','Tk 2.30   /   KM','#245267')]
for i,(bn,en,c) in enumerate(rows):
    x,y=i%2*512,i//2*128
    d.rectangle((x,y,x+511,y+127),fill=c)
    d.rounded_rectangle((x+5,y+5,x+506,y+122),8,outline='#e6e2ce',width=3)
    for font,text,size,h,col in [('bangla',bn,55,44,'#fffbed'),('display',en,25,94,'#ffd988')]:
        while True:
            f=ImageFont.truetype(str(root/(font+'.ttf')),size)
            if f.getlength(text)<472: break
            size-=1
        d.text((x+256,y+h),text,font=f,fill=col,anchor='mm')
im.save(root/'station.png')
