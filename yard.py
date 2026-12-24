from pathlib import Path
import zipfile, random
random.seed(76)
src=Path('Engine/Examples/MinimalMultiplayer')
chars=zipfile.ZipFile('../fo_art_critters_h.zip')
art=zipfile.ZipFile('../fo_art.zip')
assets={a.lower():(z,a) for z in [chars,art] for a in z.namelist()}
def load(folder,name):
 key='art/'+folder+'/'+name.lower()+'.frm'
 z,a=assets[key]
 path=Path('Gallery')/key
 path.parent.mkdir(exist_ok=True,parents=True)
 path.write_bytes(z.read(a))
 return key
for who in ['hmjmps','hmlthr']:
 for mode in ['aa','ab']:load('critters',who+mode)
load('intrface','iface')
proto=(src/'Content/StarterContent.fopro').read_text().replace('$Name = TutorialPlayer','$Name = TutorialPlayer\nLookDistance = 45\nModelName = art/critters/hmjmpsaa.frm').replace('$Name = TutorialGuide','$Name = TutorialGuide\nLookDistance = 45\nModelName = art/critters/hmlthraa.frm').replace('$Name = TutorialSupply','$Name = TutorialSupply\nPicMap = '+load('scenery','crate1'))
layout=(src/'Maps/TutorialMap.fomap').read_text().replace('50 50','82 82').replace('25 25','41 41')
types=set()
serial=1
def put(x,y,name,folder='scenery',passable=False,offs=None):
 global proto,layout,serial
 key='Yard'+name
 if key not in types:
  types.add(key)
  proto+=f'\n[ProtoItem]\n$Name = {key}\nStatic = True\nPicMap = {load(folder,name)}\nNoLightInfluence = False\n'
  if folder=='tiles':proto+='IsTile = True\n'
  if folder=='walls':proto+='IsWall = True\n'
  if folder=='tiles' or passable:proto+='NoBlock = True\nShootThru = True\nLightThru = True\n'
 layout+=f'\n[TutorialMap/Item]\n$Id = {serial}\n$Proto = {key}\nHex = {x+16} {y+16}\n'
 if offs:layout+=f'Offset = {offs[0]} {offs[1]}\n'
 serial+=1
for x in range(-16,66,2):
 for y in range(-16,66,2):
  name=random.choice(['foot000','foot003','foot004','foot005','foot006','foot007'])
  if 22<=x<=28:name={22:'road04',24:'road02',26:'road01',28:'road02'}[x]
  if 30<=x<=42 and 8<=y<=20 or 8<=x<=18 and 14<=y<=24:name=random.choice(['cmt1000','cmt2000','cmt3000','cmt4000'])
  put(x,y,name,'tiles')
for l,r,y,end in [(30,42,8,20),(8,18,14,24),(32,44,33,42)]:
 for x in range(l,r+1):put(x,y,random.choice(['stb027','stb029','stb031']),'walls')
 for j in range(y+1,end+1):put(r,j,random.choice(['stb036','stb037','stb038']),'walls')
 for j in [y+1,y+2,y+3,end-2,end-1,end]:put(l,j,'stb036','walls')
 for x in [l+1,l+2,l+3,r-2,r-1]:put(x,end,'stb029','walls')
 put(r-2,y+3,'boxes1');put(l+2,y+2,'barrel2');put(l+3,y+5,'table1');put(l+5,y+6,'chair2')
for x,y,n in [(34,28,'car1'),(30,27,'junk1'),(32,22,'barrel'),(33,22,'barrel2'),(30,21,'sign03'),(20,25,'junklit1'),(19,27,'boxes3'),(17,26,'barrel3'),(13,32,'truck3'),(13,36,'junk4'),(12,30,'tree2'),(28,17,'firehy'),(24,12,'car4'),(36,26,'tree1'),(36,29,'rock01'),(29,35,'junklit1'),(24,39,'car2'),(32,30,'boxes4'),(31,5,'junk2'),(20,20,'trashcn'),(15,22,'barrel6'),(21,32,'weed05'),(23,31,'junk14'),(35,14,'table2'),(41,17,'boxes2'),(38,12,'barrel7'),(32,15,'chair1'),(16,18,'table7')]:
 put(x,y,n)
for x,y in [(21,22),(29,23),(30,31),(20,33),(22,36),(34,24),(16,27),(26,15),(23,18),(35,31),(41,26),(11,27),(18,32)]:
 put(x,y,random.choice(['weed01','weed02','weed03','trash1','trash3']),passable=True)
for i in range(110):
 x,y=random.randint(3,46),random.randint(4,46)
 if 8<=x<=44 and 7<=y<=40:continue
 put(x,y,random.choice(['weed01','weed02','weed03','weed04','weed06','weed07','trash1','trash3','trash4']),passable=True)
Path('Maps/TutorialMap.fomap').write_text(layout)
Path('Content/StarterContent.fopro').write_text(proto)
print(len(types),serial)
