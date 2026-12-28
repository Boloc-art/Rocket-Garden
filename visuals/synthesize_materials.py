"""Original seamless PBR textures and cutout foliage. Python, Pillow and NumPy only."""
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
P=Path(__file__).parent/'textures';P.mkdir(exist_ok=True)
rng=np.random.default_rng(7050);N=512

def noise(grid):
 a=rng.random((grid,grid)).astype('float32');a=np.pad(a,((0,1),(0,1)),mode='wrap')
 im=Image.fromarray(a,mode='F').resize((N+N//grid,N+N//grid),Image.Resampling.BICUBIC)
 return np.asarray(im)[:N,:N]
def fbm():
 a=sum(noise(g)*w for g,w in [(4,.4),(8,.25),(16,.18),(32,.1),(64,.05),(128,.02)])
 return np.clip(a,0,1)
def save_surface(name,base,h,strength=3):
 color=np.clip(np.array(base)[None,None,:]*(.72+.52*h[:,:,None])+rng.normal(0,2,(N,N,1)),0,255)
 Image.fromarray(color.astype('uint8')).save(P/f'{name}.png')
 dx=(np.roll(h,-1,1)-np.roll(h,1,1))*strength;dy=(np.roll(h,-1,0)-np.roll(h,1,0))*strength
 normals=np.stack([-dx,-dy,np.ones_like(h)],-1);normals/=np.linalg.norm(normals,axis=-1)[:,:,None]
 Image.fromarray(((normals*.5+.5)*255).astype('uint8')).save(P/f'{name}_normal.png')
 Image.fromarray(np.uint8(np.clip(210+h*35,0,255))).save(P/f'{name}_rough.png')
h=fbm();fine=fbm()
save_surface('soil',(102,91,67),h*.7+fine*.3,4)
save_surface('stone',(125,126,118),h*.85+fine*.15,8)
save_surface('concrete',(142,146,141),h*.6+fine*.4,2)
save_surface('grass',(83,100,57),np.clip(h*.7+fine*.4,0,1),3)
save_surface('sand',(173,143,103),h*.7+fine*.3,3)
save_surface('snow',(220,230,229),h*.6+fine*.4,1.2)
# Brushed metal with fine seams, occasional wear and scattered machining marks.
x,y=np.meshgrid(np.arange(N),np.arange(N));h=.5+noise(64)*.13+rng.normal(0,.025,(N,N))
h+=.03*np.sin(y*2.7);h[np.mod(y,128)<2]=.34
save_surface('metal',(203,210,212),h,1.3)
h=fbm()*.5+.35;h[np.mod(x,32)<2]=.07;h[np.mod(y,24)<2]=.07
save_surface('tiles',(60,66,69),h,2.4)
# Organic carapace: fine pores, irregular cellular ridges and striated keratin.
h=fbm();h+=.035*np.sin(x*.31+noise(16)*7)*np.sin(y*.29+noise(16)*4)
save_surface('chitin',(142,153,124),np.clip(h,0,1),6)
# A leaf card has genuine transparent gaps, branches and individually shaped leaves.
im=Image.new('RGBA',(512,512));d=ImageDraw.Draw(im)
for i in range(120):
 cx,cy=rng.integers(30,482,2);r=((cx-256)/244)**2+((cy-256)/228)**2
 if r>1:continue
 tone=int(rng.integers(-20,25));color=(max(20,66+tone),max(40,98+tone),max(10,48+tone),255)
 d.line((256,410,int(cx),int(cy)),fill=(61,57,38,255),width=2)
 for j in range(3):
  px=int(cx+rng.integers(-18,18));py=int(cy+rng.integers(-15,15));w=int(rng.integers(9,18));hh=int(rng.integers(4,9))
  d.ellipse((px-w,py-hh,px+w,py+hh),fill=color)
  d.line((px-w+2,py,px+w-2,py),fill=(92+tone,116+tone,62+tone,255),width=1)
im.save(P/'leaves.png')
# Soft, textured smoke; alpha is zero along every edge.
z=np.linspace(-1,1,N);xx,yy=np.meshgrid(z,z);cloud=np.zeros((N,N))
for i in range(16):
 cx,cy=rng.uniform(-.45,.45,2);s=rng.uniform(.14,.37)
 cloud+=np.exp(-((xx-cx)**2+(yy-cy)**2)/(2*s*s))*rng.uniform(.1,.5)
cloud=np.clip(cloud,0,1)*np.clip(1-np.maximum(abs(xx),abs(yy)),0,1)**.7*(.7+fbm()*.6)
rgba=np.zeros((N,N,4),dtype='uint8');rgba[:,:,:3]=220;rgba[:,:,3]=np.uint8(np.clip(cloud,0,1)*230)
Image.fromarray(rgba).save(P/'smoke.png')
# Dust-ring and exhaust flare sprite, without a solid geometric outline.
r=np.sqrt(xx**2+yy**2);alpha=np.exp(-r*r*5)*np.clip(1-r,0,1)
rgba[:,:,:3]=255;rgba[:,:,3]=np.uint8(alpha*255);Image.fromarray(rgba).save(P/'flare.png')
print('Created',len(list(P.glob('*.png'))),'original texture maps and cutout sprites')
# Detailed grass fibers and a track with irregular cutout shoulders.
rng=np.random.default_rng(9070)
h=fbm()*.65+.16
fibers=Image.new('L',(N,N));fd=ImageDraw.Draw(fibers)
for i in range(9000):
 px,py=rng.integers(0,N,2);length=int(rng.integers(3,14));lean=int(rng.integers(-4,5))
 fd.line((int(px),int(py),int(px+lean),int(py-length)),fill=int(rng.integers(15,100)),width=1)
h=np.clip(h+np.asarray(fibers)/255*.25,0,1)
save_surface('grass',(75,94,53),h,4)
soil=np.asarray(Image.open(P/'soil.png')).astype(float)
u,v=np.meshgrid(np.linspace(-1,1,N),np.arange(N))
edge=.90+np.sin(v*.12)*.024+np.sin(v*.039)*.025
alpha=np.clip((edge-np.abs(u))*23,0,1)
tracks=np.exp(-((np.abs(u)-.35)/.035)**2)
soil*=1-tracks[:,:,None]*.17
rgba=np.zeros((N,N,4),dtype='uint8');rgba[:,:,:3]=np.uint8(np.clip(soil,0,255));rgba[:,:,3]=np.uint8(alpha*255)
Image.fromarray(rgba).save(P/'track.png')
print('Added detailed grass fibers and weathered tracks')
# Crossed, alpha-cutout needle canopies for snow-covered conifers.
rng=np.random.default_rng(18071)
pine=Image.new('RGBA',(512,768));draw=ImageDraw.Draw(pine)
draw.line((256,746,256,32),fill=(71,69,55,255),width=10)
for row in range(34):
 yy=62+row*19;width=24+row*5.7
 for side in [-1,1]:
  ex=256+side*width;ey=yy+24
  draw.line((256,yy,ex,ey),fill=(69,79,61,255),width=5)
  for needle in range(30):
   t=needle/30;px=256+(ex-256)*t;py=yy+(ey-yy)*t
   length=float(rng.uniform(8,21))
   c=(int(rng.integers(43,77)),int(rng.integers(66,99)),int(rng.integers(55,81)),255)
   draw.line((px,py,px+side*length*.65,py+length),fill=c,width=2)
   draw.line((px,py,px+side*length,py-length*.6),fill=c,width=2)
  for clump in range(9):
   t=(clump+.15)/9;px=256+(ex-256)*t;py=yy+(ey-yy)*t-3
   r=float(rng.uniform(3,8));draw.ellipse((px-r*1.6,py-r*.65,px+r*1.6,py+r*.65),fill=(202+row%5,217+row%5,220+row%5,255))
pine.save(P/'conifer.png')
print('Added original snowy needle canopy')
# Cooling lava crust with connected molten fissures and a separate emissive map.
rng=np.random.default_rng(74621)
h=fbm();ridge=np.exp(-np.abs(h-.51)*34)
save_surface('lava',(58,49,44),np.clip(h*.75+.18,0,1),6)
emit=np.zeros((N,N,3));emit[:,:,0]=ridge*255;emit[:,:,1]=ridge**1.9*117;emit[:,:,2]=ridge**3*23
albedo=np.array([35,31,29])[None,None,:]*(.6+h[:,:,None]*.7)+emit*.72
Image.fromarray(np.uint8(np.clip(albedo,0,255))).save(P/'lava.png')
Image.fromarray(np.uint8(np.clip(emit,0,255))).save(P/'lava_emission.png')
print('Added original molten-fissure PBR material')
