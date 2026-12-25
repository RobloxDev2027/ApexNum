#!/usr/bin/env python3
"""Create Roblox standalone and modular model files with identical engine code."""
import json,re,xml.etree.ElementTree as ET
from pathlib import Path
root=Path(__file__).resolve().parents[1]
version=re.search(r'ApexNum.VERSION = "([^"]+)"',(root/'ApexNum.luau').read_text())[1]
def module(parent,name,source,ref):
 item=ET.SubElement(parent,'Item',{'class':'ModuleScript','referent':ref})
 p=ET.SubElement(item,'Properties')
 ET.SubElement(p,'string',{'name':'Name'}).text=name
 ET.SubElement(p,'ProtectedString',{'name':'Source'}).text=source
 return item
def roblox_source(text,main):
 # Each component has only a Types require; Main requires its child components.
 prefix='script' if main else 'script.Parent'
 return re.sub(r'require\("\./([\w-]+)"\)',lambda m:'require('+prefix+'["'+m.group(1)+'"])',text)
stand=ET.Element('roblox',{'version':'4'})
single=(root/'ApexNum.luau').read_text()
module(stand,'ApexNum',single,'RBX0')
p=root/f'ApexNum-v{version}.rbxmx'
ET.ElementTree(stand).write(p,encoding='utf-8',xml_declaration=True)
assert ET.parse(p).find('.//ProtectedString[@name="Source"]').text==single
mod=ET.Element('roblox',{'version':'4'})
entry=roblox_source((root/'engine/Main.luau').read_text(),True)
main=module(mod,'ApexNum',entry,'RBX0')
manifest=json.loads((root/'engine/manifest.json').read_text())
files=['Types.luau','Bootstrap.luau']+[c['file'] for c in manifest['components']]
for i,name in enumerate(files,1):
 source=roblox_source((root/'engine'/name).read_text(),False)
 module(main,Path(name).stem,source,'RBX'+str(i))
p2=root/f'ApexNum-v{version}-Modular.rbxmx'
ET.ElementTree(mod).write(p2,encoding='utf-8',xml_declaration=True)
tree=ET.parse(p2)
children=tree.findall('./Item/Item')
assert len(children)==len(files)
for item,name in zip(children,files):
 assert item.find('./Properties/string[@name="Name"]').text==Path(name).stem
 assert item.find('./Properties/ProtectedString[@name="Source"]').text==roblox_source((root/'engine'/name).read_text(),False)
assert tree.find('./Item/Properties/ProtectedString[@name="Source"]').text==entry
print("Standalone model and",len(children),"modular child ModuleScripts verified")
