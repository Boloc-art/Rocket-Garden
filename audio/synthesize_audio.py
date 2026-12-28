from pathlib import Path
import numpy as np,wave
rng=np.random.default_rng(59174);sr=24000
out=Path(__file__).resolve().parent
def smooth(x,n): return np.convolve(x,np.ones(n)/n,mode='same')
def make(name,duration,mode):
 n=int(sr*duration);t=np.arange(n)/sr;u=t/duration
 noise=rng.uniform(-1,1,n);low=smooth(noise,55);mid=noise-smooth(noise,9)
 attack=np.minimum(t/.008,1);decay=(1-u)**1.5
 if mode=='rocket':
  x=(smooth(noise,13)*3.2+np.sin(2*np.pi*(105*t-70*t*t))*.18)*attack*np.exp(-u*3.0)
 elif mode=='heavy':
  x=(smooth(noise,26)*3.5+np.sin(2*np.pi*(65*t-35*t*t))*.30)*attack*(1-u)**1.2
 elif mode=='frost':
  x=(smooth(noise,3)*.40+np.sin(2*np.pi*(1450*t+340*t*t))*.16+np.sin(2*np.pi*2440*t)*.08)*attack*decay
 elif mode=='laser':
  phase=np.cumsum(1800*np.exp(-u*2.6)+240)/sr
  x=(np.sin(2*np.pi*phase)*.36+np.sin(4*np.pi*phase)*.08+mid*.08)*attack*np.exp(-u*4.2)
 elif mode=='meteor':
  x=(smooth(noise,8)*1.3+np.sin(2*np.pi*(95*t+110*t*t))*.19)*attack*(.25+u*.6)*(1-u)**.4
 elif mode=='tesla':
  envelope=np.zeros(n)
  for start in [.008,.032,.066,.102,.145]:
   envelope+=np.exp(-np.maximum(t-start,0)*90)*(t>=start)
  x=(mid*.45+np.sin(2*np.pi*125*t)*.08)*envelope*decay
 elif mode=='charge':
  x=(np.sin(2*np.pi*(160*t+650*t*t))*.25+smooth(noise,3)*.22)*(np.sin(np.pi*u)**.7)
 elif mode=='impact':
  x=(smooth(noise,18)*2.1+np.sin(2*np.pi*(62*t-24*t*t))*.35)*attack*np.exp(-u*5)
  x+=mid*.10*np.exp(-u*10)
 elif mode=='orbital':
  x=(np.sin(2*np.pi*(48*t-12*t*t))*.42+smooth(noise,10)*1.3+np.sin(2*np.pi*385*t)*.10)*attack*np.exp(-u*4)
  delay=int(sr*.12);x[delay:]+=x[:-delay]*.28
 elif mode=='shell':x=(mid*.38+smooth(noise,15)*1.5)*attack*np.exp(-u*6)
 else:x=(np.sin(2*np.pi*660*t)*.18+np.sin(2*np.pi*990*t)*.10)*attack*np.exp(-u*6)
 x=np.tanh(x*1.3)*.82
 pcm=np.round(x*32767).astype('<i2')
 with wave.open(str(out/(name+'.wav')),'wb') as f:f.setnchannels(1);f.setsampwidth(2);f.setframerate(sr);f.writeframes(pcm.tobytes())
for spec in [('saturn',.18,'rocket'),('ariane',.30,'heavy'),('shuttle',.27,'frost'),('laser',.22,'laser'),('meteor',.56,'meteor'),('tesla',.24,'tesla'),('orbital_charge',.65,'charge'),('explosion',.48,'impact'),('meteor_impact',.72,'impact'),('orbital_impact',.70,'orbital'),('shell_break',.26,'shell'),('ui',.10,'ui')]:make(*spec)
(out/'LICENSE.txt').write_text('Original procedural sound effects created for Rocket Garden. No third-party recordings or sound libraries used.\nSynthesis source: synthesize_audio.py in project archive.\n')
print('Created 12 distinct mono PCM sound effects at 24 kHz')
