"""Original cheerful C-major game loop: marimba, light chords, bass and soft drums.
Requires Python and NumPy only. Notes and audio are created for Rocket Garden.
"""
from pathlib import Path
import json, wave
import numpy as np

RATE=32000
BPM=108
BEATS=64
N=round(RATE*BEATS*60/BPM)
BEAT=N/RATE/BEATS
rng=np.random.default_rng(710108)
mix=np.zeros((N,2),dtype=np.float64)

def hz(note): return 440*2**((note-69)/12)
def add(signal,beat,gain=1.0,pan=0.0):
    start=round(beat*BEAT*RATE)
    indices=(start+np.arange(len(signal)))%N
    angle=(np.clip(pan,-1,1)+1)*np.pi/4
    mix[indices,0]+=signal*gain*np.cos(angle)
    mix[indices,1]+=signal*gain*np.sin(angle)

def tone(note,length,kind='marimba'):
    t=np.arange(round(length*RATE))/RATE
    f=hz(note)
    attack=1-np.exp(-t/0.004)
    release=np.clip((length-t)/0.07,0,1)**2
    if kind=='marimba':
        s=np.sin(2*np.pi*f*t)*np.exp(-t*4.4)
        s+=.30*np.sin(2*np.pi*f*2*t)*np.exp(-t*10)
        s+=.09*np.sin(2*np.pi*f*3.98*t)*np.exp(-t*19)
    elif kind=='chord':
        s=(np.sin(2*np.pi*f*t)+.18*np.sin(2*np.pi*f*2*t)+.055*np.sin(2*np.pi*f*3*t))*np.exp(-t*6.5)
    else:
        s=(np.sin(2*np.pi*f*t)+.25*np.sin(2*np.pi*f*2*t))*np.exp(-t*3.8)
    return s*attack*release

# Warm major voicings. The A-minor bar is a brief passing color inside C major.
chords=[([60,64,67,69],48),([60,64,67,69],48),([60,65,69,72],41),([60,65,69,72],41),
        ([59,62,67,69],43),([59,62,67,69],43),([60,64,67,69],48),([60,64,67,69],48),
        ([60,64,67,69],45),([60,65,69,72],41),([60,64,67,69],48),([59,62,67,69],43),
        ([60,65,69,72],41),([59,62,67,69],43),([60,64,67,69],48),([60,64,67,69],48)]
for bar,(notes,root) in enumerate(chords):
    for offset in [.5,1.5,2.5,3.5]:
        for k,note in enumerate(notes):
            add(tone(note,.38,'chord'),bar*4+offset+k*.018,.034,(-.23 if bar%2==0 else .23))
    for offset,note,level in [(0,root,.105),(1.5,root+7,.075),(2,root+12,.075),(3.25,root+7,.060)]:
        add(tone(note,.33 if offset!=0 else .46,'bass'),bar*4+offset,level,0)

# A short, spacious pentatonic melody, answered by variations rather than constant arpeggios.
phrases=[[(0,72),(1.5,76),(2.5,79),(3,76)],
         [(.5,74),(2,72)],
         [(0,77),(1,79),(2.5,81),(3.5,79)],
         [(1,76),(2.5,72)],
         [(0,74),(1.5,79),(2.5,76),(3.5,74)],
         [(.5,71),(2,74)],
         [(0,72),(1.5,76),(2.5,79)],
         [(0,76),(2,72)],
         [(.5,76),(1.5,79),(3,81)],
         [(0,79),(1.5,77),(3,76)],
         [(.5,76),(1.5,79),(2.5,76)],
         [(0,74),(2,71)],
         [(0,77),(1.5,81),(2.5,79),(3.5,77)],
         [(.5,74),(2,79),(3,74)],
         [(0,76),(1.5,74),(2.5,72)],
         [(0,79),(1.5,76),(3,72)]]
for bar,phrase in enumerate(phrases):
    for j,(offset,note) in enumerate(phrase):
        add(tone(note,1.20),bar*4+offset,.115 if j==0 else .09,-.07)

for beat in range(BEATS):
    if beat%4 in [0,2]:
        t=np.arange(round(.24*RATE))/RATE
        phase=2*np.pi*(53*t+30*.027*(1-np.exp(-t/.027)))
        kick=np.sin(phase)*(1-np.exp(-t/.0015))*np.exp(-t*23)
        add(kick,beat,.060,0)
    if beat%4 in [1,3]:
        t=np.arange(round(.09*RATE))/RATE
        noise=rng.normal(0,1,len(t));noise=np.convolve(noise,[.25,.5,.25],mode='same')
        stick=(.45*noise+np.sin(2*np.pi*880*t)*.35)*np.exp(-t*78)*(1-np.exp(-t/.0008))
        add(stick,beat,.045,-.20)
    for sub in [0,.54]:
        t=np.arange(round(.065*RATE))/RATE
        noise=rng.normal(0,1,len(t));noise=np.concatenate([[0],np.diff(noise)])*.35
        shaker=noise*np.exp(-t*62)*(1-np.exp(-t/.0018))*np.clip((.065-t)/.015,0,1)
        add(shaker,beat+sub,.017 if sub==0 else .011,.30)

# Small circular room reflections preserve a seamless loop, including note tails.
dry=mix.copy()
for delay,level in [(.063,.045),(.101,.032),(.157,.022),(.233,.014)]:
    mix+=np.roll(dry,round(delay*RATE),axis=0)[:,::-1]*level
mix-=mix.mean(axis=0)
mix=np.tanh(mix*1.35)
mix*=.76/np.max(np.abs(mix))
pcm=np.round(mix*32767).astype('<i2')
output=Path(__file__).resolve().parent/'ambient_loop.wav'
with wave.open(str(output),'wb') as out:
    out.setnchannels(2);out.setsampwidth(2);out.setframerate(RATE);out.writeframes(pcm.tobytes())
report={'key':'C major','tempo_bpm':BPM,'bars':16,'seconds':N/RATE,'rate':RATE,'channels':2,
        'peak':float(np.max(np.abs(mix))),'rms':float(np.sqrt(np.mean(mix**2))),
        'loop_boundary_delta':float(np.max(np.abs(mix[0]-mix[-1]))),
        'clipped_samples':int(np.sum(np.abs(pcm)>=32767))}
print(json.dumps(report,indent=2))
