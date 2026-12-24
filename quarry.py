from pathlib import Path
import random,struct,zipfile,math,json,base64
rng=random.Random(22)
name='Quarry'
out=['[ProtoMap]','$Name = Quarry','$Text engl = "Dry quarry"','$Text russ = "Карьер"','Size = 76 76','WorkHex = 41 41']
serial=0
def put(x,y,obj):
 global serial
 serial+=1
 out.extend(['','[Quarry/Item]',f'$Id = {serial}',f'$Proto = Yard{obj}',f'Hex = {x} {y}'])
for x in range(0,76,2):
 for y in range(0,76,2):
  put(x,y,rng.choice(['foot000','foot003','foot004','foot005','foot006','foot007']))
for i in range(240):
 x,y=rng.randrange(8,68),rng.randrange(8,68)
 if abs(x-41)+abs(y-41)>13:put(x,y,rng.choice(['rock01','weed03','weed01','tree2','weed06','rock01']))
for x,y,obj in [(31,30,'truck3'),(37,32,'boxes1'),(38,32,'barrel'),(49,40,'tree1'),(50,40,'rock01'),(48,39,'rock01'),(33,45,'rock01'),(34,46,'rock01'),(35,47,'rock01'),(34,47,'tree2'),(40,48,'junk1'),(41,49,'barrel2'),(42,49,'sign03'),(42,34,'rock01'),(43,34,'tree2'),(44,35,'rock01'),(37,38,'weed04'),(45,43,'weed06'),(38,47,'weed02'),(46,44,'weed07')]:put(x,y,obj)
Path('Maps/Quarry.fomap').write_text('\n'.join(out)+'\n')
# Single-pose critter resources. Use the uploaded palette and tail for the prototype.
def frm(name,w,h,pixels):
 b=struct.pack('>IHHH',4,8,0,2)+bytes(48)+struct.pack('>I',2*(12+w*h))+2*(struct.pack('>HHIhh',w,h,w*h,0,0)+bytes(pixels))
 Path('Gallery/art/critters/'+name+'.frm').write_bytes(b)
z=zipfile.ZipFile('../fo_art_critters_h.zip')
b=z.read('art/critters/HMMETLBA.FR0')
p=62
for i in range(b[9]):
 w,h,n=struct.unpack_from('>HHI',b,p)
 data=b[p+12:p+12+n];p+=12+n
frm('fallen',w,h,data)
pal=base64.b64decode(json.loads(Path('cursor.json').read_text())['palette'])
def color(r,g,b):
 return min(range(1,228),key=lambda i:sum((a-b)**2 for a,b in zip(pal[4*i:4*i+3],(r,g,b))))
ink=color(18,13,14);edge=color(128,91,68);rust=color(75,48,40);glint=color(202,152,84)
tail=zipfile.ZipFile('../fo_art.zip').read('art/items/SCORPTAL.FRM')[74:]
frm('sting',54,27,tail)
buf=bytearray(80*49)
def ellipse(x,y,w,h,c):
 for j in range(max(0,y-h),min(49,y+h+1)):
  for i in range(max(0,x-w),min(80,x+w+1)):
   if ((i-x)/w)**2+((j-y)/h)**2<=1:buf[80*j+i]=c
def joint(x,y,a,b,r):
 for i in range(17):
  u=x+(a-x)*i//16;v=y+(b-y)*i//16
  ellipse(u,v,r,r,ink);ellipse(u,v-1,max(1,r-1),1,rust if i%8 else edge)
for s in (-1,1):
 for j in range(4):
  x=40+s*(17+j*3);y=19+j*5
  joint(40+s*7,23+j*3,x,y,3);joint(x,y,x+s*7,y+7,2)
 joint(40+s*8,31,40+s*17,40,4)
 x=40+s*20
 ellipse(x,41,9,6,ink);ellipse(x,40,8,5,rust);ellipse(x,38,6,2,edge)
 joint(x,42,x-s*9,48,3);joint(x+s*5,42,x,48,2)
for j in range(5):
 ellipse(40,20+j*3,9+j,6,ink);ellipse(40,19+j*3,8+j,5,rust);ellipse(38,17+j*3,6+j,2,edge)
for y in range(27):
 for x in range(54):
  if tail[y*54+x]:buf[y*80+x+3]=tail[y*54+x]
for x in (37,43):ellipse(x,34,1,1,glint)
frm('stalker',80,49,buf)
