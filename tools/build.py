#!/usr/bin/env python3
"""Build standalone and modular entry points from typed component installers."""
import argparse
import json
import re
from pathlib import Path
import sys

root=Path(__file__).resolve().parents[1]
engine=root/'engine'
manifest=json.loads((engine/'manifest.json').read_text())
components=manifest['components']
header='--!strict\n--!optimize 2\n--!native\n'
types=(engine/'Types.luau').read_text()
assert types.startswith(header) and types.endswith('return {}\n')
types=types[:-len('return {}\n')]
bootstrap=(engine/'Bootstrap.luau').read_text()
assert bootstrap.startswith(header)
boot=bootstrap[len(header):]; boot=boot[:boot.rindex('\nreturn {')]
bundle=[types,boot+'\n']
slots={k:k for k in manifest['bootstrap']}
main=[header,'local Types = require("./Types")\n','\n'.join('export type '+t+' = Types.'+t for t in manifest['types'])+'\n','local bootstrap = require("./Bootstrap")\n']
sources={k:'bootstrap' for k in manifest['bootstrap']}
names=set()
for idx,c in enumerate(components):
 p=c['file']
 assert Path(p).name==p and p not in names
 names.add(p)
 name=f'component{idx+1:02d}' if c['exports'] else f'_component{idx+1:02d}'
 for k,producer in c['imports'].items():
  assert sources.get(k)==('bootstrap' if producer<0 else f'component{producer+1:02d}'),(p,k)
 imports='{'+', '.join(k+' = '+sources[k]+'.'+k for k in c['imports'])+'}'
 data=(engine/p).read_text()
 marker='-- Component installer\nreturn '
 assert data.count(marker)==1
 payload=data.split(marker,1)[1].rstrip()
 assert payload.startswith('function(') and payload.endswith('end')
 # The standalone is a lexical link of the same installer body. This
 # avoids one layer of runtime initialization tables and lets native
 # codegen retain the original immutable built-in bindings.
 sig=re.match(r'function\(imports: \{.*?\}\): (\{\}|\{\n.*?\n\})\n',payload,re.S)
 assert sig,p
 exp=sig[1]
 body=payload[sig.end():].removesuffix('\nend')
 ret=re.search(r'\n\treturn \{([^\n]*)\}$',body)
 assert ret,p
 returns=dict(re.findall(r'(\w+)\s*=\s*(\w+)',ret[1]))
 assert set(returns)==set(c['exports']),p
 body=body[:ret.start()]
 declarations={}
 for line in exp.splitlines()[1:-1]:
  key,typ=line.strip().rstrip(',').split(': ',1)
  declarations[key]=typ
 assert set(declarations)==set(returns),p
 def link(match):
  alias,key=match.group(1),match.group(2)
  assert key in c['imports'] and key in slots,(p,key)
  return '' if alias==slots[key] else '\tlocal '+alias+' = '+slots[key]+'\n'
 body=re.sub(r'^\tlocal (\w+) = imports\.(\w+)\n',link,body,flags=re.M)
 assert 'imports.' not in body,p
 declared='\n'.join('local slot_'+k+': '+declarations[k] for k in sorted(declarations))
 assigned='\n'.join('\tslot_'+k+' = '+v for k,v in sorted(returns.items()))
 bundle.append('\n-- '+c['name']+'\n'+(declared+'\n' if declared else '')+'do\n'+body+'\n'+assigned+'\nend\n')
 for key in returns: slots[key]='slot_'+key
 main.append('local '+name+' = require("./'+p.removesuffix('.luau')+'")('+imports+')\n')
 for k in c['exports']:
  assert k not in sources,(p,k)
  sources[k]=name
bundle.append('\nreturn (ApexNum :: any) :: API\n')
main.append('\nreturn (bootstrap.ApexNum :: any) :: Types.API\n')
outputs={root/'ApexNum.luau':''.join(bundle).encode(),engine/'Main.luau':''.join(main).encode()}
parser=argparse.ArgumentParser()
parser.add_argument('--check',action='store_true')
args=parser.parse_args()
for path,data in outputs.items():
 if args.check:
  if not path.exists() or path.read_bytes()!=data:
   sys.exit(f'{path.name} is out of date')
 else:path.write_bytes(data)
 print(('Verified' if args.check else 'Built'),path.name,len(data),'bytes')
