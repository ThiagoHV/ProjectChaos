"""Bake the game's original synth samples. Python 3 standard library only."""
from pathlib import Path
import array, ast, math, re, wave
root=Path(__file__).resolve().parents[1]
source=(root/'scripts/audio.gd').read_text(encoding='utf-8')
motifs=ast.literal_eval(re.search(r'const MOTIFS=(.*)',source).group(1))
samples={}
def add(freq,duration,kind=0):
    key=(round(freq*100),round(duration*1000),kind)
    samples[key]=(freq,duration,kind)
for boss in range(15):
 for moment in range(5):
  chapter=min(3,boss//3)
  base=110*2**((boss%5+[0,0,3,-5,7][moment])/12)
  for harmony in [0,5,3,7]:
   for note in motifs[boss]:
    add(base*2**((note+harmony)/12),[.22,.34,.16,.28][chapter],[2,0,2,1][chapter])
    add(base*2**((note+12)/12),.2,0)
    if moment in [2,4]: add(base*2**((note+19)/12),.16,0)
   add(base*2**(harmony/12)/2,.4,2)
  add(base*.5,1.5,2)
  add(base*4,.09,2)
  if moment==3: add(base*.25,.7,0)
for notes in [[0,4,7,12,11,7,4,2],[0,7,14,16,12,9,7,4],[0,3,7,10,14,10,7,3]]:
 for note in notes: add(164.81*2**(note/12),.8,2)
add(82.405,1.5,0)
for freq,duration,kind in [(48,.18,1),(190,.12,3),(2800,.035,3),(160,.07,3),(620,.06,1),(180,.18,3),(420,.12,1),(95,.2,3),(260,.09,0),(660,.16,2),(1100,.35,2),(65,.9,1),(660,.9,2),(110,1,2),(700,.08,2),(220,.7,1),(440,.32,2),(150,.055,2),(85,.04,3),(880,.28,0),(1320,.38,2),(720,.18,0),(523.25,.8,2),(783.99,.9,2),(130.81,.65,1),(196,.55,1)]: add(freq,duration,kind)
for boss in range(15): add(340+boss*13,.45,2)
for index,freq in enumerate([620,460,700,720,330,880,90,1100,220,540,980,150]):
 add(freq,.14 if index in [6,8,11] else .065,2 if index in [1,5,9,10] else 1)
output=root/'audio/synth'
output.mkdir(parents=True,exist_ok=True)
for key,(freq,duration,kind) in samples.items():
 dest=output/('tone_%d_%d_%d.wav'%key)
 if dest.exists(): continue
 count=int(duration*22050)
 data=array.array('h')
 for i in range(count):
  t=i/22050;env=min(t*100,1)*(1-i/count)**2
  f=freq*(1+(1-t/duration)*1.5) if kind==1 else freq
  value=math.sin(t*f*math.tau)
  if kind==2: value=value*.65+math.sin(t*f*math.tau*2)*.2
  elif kind==3: value=math.sin(i*127.1)*math.sin(i*311.7)
  data.append(int(value*env*15000))
 with wave.open(str(dest),'wb') as stream:
  stream.setnchannels(1);stream.setsampwidth(2);stream.setframerate(22050);stream.writeframes(data.tobytes())
print(f'{len(samples)} original samples baked; {sum(p.stat().st_size for p in output.glob("*.wav"))/1048576:.1f} MiB.')
