"""Bake CC0 field recordings with ffmpeg and NumPy. See game/audio/CREDITS.txt.
Pass the folder containing the four numbered source MP3s as first argument.
"""
from pathlib import Path
import subprocess,sys,wave
import numpy as np

root=Path(__file__).resolve().parents[1]/"game/audio"
def take(key,begin,duration):
    raw=subprocess.check_output(['ffmpeg','-loglevel','error','-i',str(Path(sys.argv[1])/f'{key}.mp3'),'-ar','32000','-ac','1','-f','f32le','-'])
    start=round(begin*32000)
    a=np.frombuffer(raw,'<f4')[start:start+round(duration*32000)].copy()
    assert len(a)==round(duration*32000)
    return a-a.mean()

def save(name,x):
    with wave.open(str(root/(name+'.wav')),'wb') as f:
        f.setparams((1,2,32000,0,'NONE',''))
        f.writeframes((x*(28100/np.max(abs(x)))).astype('<i2').tobytes())

# Keep the original attack and crossfade the sustained note back into itself.
horn=take(451697,3.689,2)
n=1600
i=round(.48*32000)
scores=[np.corrcoef(horn[-n:],horn[j-n:j])[0,1] for j in range(i-100,i+101)]
j=i-100+int(np.argmax(scores))
horn[-n:]+=np.linspace(0,1,n)*(horn[j-n:j]-horn[-n:])
horn[:96]*=np.linspace(0,1,96)
print('Loop start',j)
save('trumpets',horn)
for name,key,at,duration,attack,tail in [('charge',454420,.808,.83,.115,.31),('exhaust',263116,2.18,1.13,.022,.31),('cutoff',451697,6.029,.25,.009,.15),('rival',406888,20.945,.59,.02,.17)]:
    a=take(key,at,duration)
    t=np.arange(len(a))/32000
    a*=np.clip(t/attack,0,1)*np.clip((duration-t)/tail,0,1)
    save(name,a)
