from pathlib import Path
import re,zipfile,base64,json
z=zipfile.ZipFile('../fo_art.zip')
pal=bytes(int(a,16) for a in re.findall(r'0x([a-f0-9]{2})',Path('Engine/Source/Tools/ImageBaker-Frm.cpp').read_text().split('FoPalette[] {')[1].split('};')[0]))
data={'palette':base64.b64encode(pal).decode()}
for name in ('STDARROW','ACTARROW','MSEF000','HAND','LOOKN','CROSSUSE'):
 b=z.read('art/intrface/'+name+'.FRM')
 Path('Gallery/art/intrface/'+name.lower()+'.frm').write_bytes(b)
 data[name]=base64.b64encode(b).decode()
Path('cursor.json').write_text(json.dumps(data))
