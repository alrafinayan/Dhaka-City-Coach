"""Generate the offline voice pack for personal noncommercial play.
Use transformers 4.46.3 and PyTorch 2.6 with facebook/mms-tts-ben (CC BY-NC 4.0).
Pass a directory containing the downloaded safetensors, config and tokenizer.
"""
from pathlib import Path
import sys, wave
import numpy as np
import torch
from transformers import VitsModel, AutoTokenizer
dest=Path(__file__).resolve().parents[1]/'game/voices'
dest.mkdir(exist_ok=True)
torch.set_num_threads(2)
torch.manual_seed(242)
model=VitsModel.from_pretrained(sys.argv[1],local_files_only=True).eval()
tokenizer=AutoTokenizer.from_pretrained(sys.argv[1],local_files_only=True)
rate=model.config.sampling_rate

@torch.inference_mode()
def say(text,pace=1.03,pitch=1.0):
    model.speaking_rate=pace
    wav=model(**tokenizer(text,return_tensors='pt')).waveform[0].numpy()
    wav=np.interp(np.arange(0,len(wav),pitch),np.arange(len(wav)),wav)
    wav-=wav.mean()
    wav=np.tanh(wav/(np.std(wav)*4+0.00001))
    assert np.isfinite(wav).all() and len(wav)>rate*.35
    return wav

def save(name,x):
    with wave.open(str(dest/(name+'.wav')),'wb') as w:
        w.setparams((1,2,rate,0,'NONE',''))
        w.writeframes((x*27500/np.max(abs(x))).astype('<i2').tobytes())
    print(name,round(len(x)/rate,2),flush=True)
if '--coast' in sys.argv:
    names="যাত্রাবাড়ী,কাঁচপুর,মেঘনা,দাউদকান্দি,কুমিল্লা,চৌদ্দগ্রাম,ফেনী,মিরসরাই,সীতাকুণ্ড,চট্টগ্রাম,শাহ আমানত সেতু,পটিয়া,কেরানীহাট,চকরিয়া,ঈদগাঁও,কক্সবাজার,কলাতলী,হিমছড়ি,ইনানী সমুদ্র সৈকত".split(',')
    for i,name in enumerate(names):
        save('coast%02d'%i,say('সামনে '+name+'। যারা নামবেন প্রস্তুত থাকুন।',1.06,0.97))
    sys.exit()
names='মিরপুর দশ,কাজীপাড়া,শেওড়াপাড়া,আগারগাঁও,ফার্মগেট,কারওয়ান বাজার,বাংলামোটর,শাহবাগ,গুলিস্তান,মতিঝিল,সায়েদাবাদ,যাত্রাবাড়ী'.split(',')
for i,name in enumerate(names):
    save('stop%02d'%i,say('সামনে '+name+'। যারা নামবেন প্রস্তুত থাকুন।',1.06,0.97))
if "--city" in sys.argv: sys.exit()
for i,line in enumerate(['ভাই, একটু জায়গা দিবেন?', 'আস্তে উঠেন। ভেতরে যান।', 'মামা, সামনে নামবো।', 'ভাড়া রাখেন ভাই।', 'আমার ব্যাগটা একটু ধরেন।', 'সিট খালি আছে?']):
    save('rider%d'%i,say(line,0.97+i*0.024,[1.1,0.91,1.02][i%3]))
save('go',say('ওস্তাদ, গাড়ি ছাড়েন।',1.12,0.96))

intercity="গাবতলী,সাভার,নবীনগর,চন্দ্রা,মির্জাপুর,টাঙ্গাইল,এলেঙ্গা,যমুনা সেতু পূর্ব,হাটিকুমরুল,বনপাড়া,নাটোর,রাজশাহী,গোদাগাড়ী,চাঁপাইনবাবগঞ্জ".split(',')
for i,name in enumerate(intercity):
    save('west%02d'%i,say('সামনে '+name+'। যারা নামবেন প্রস্তুত থাকুন।',1.06,0.97))
