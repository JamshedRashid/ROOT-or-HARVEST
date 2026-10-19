"""Produce manual desktop ZIPs. Never installs updates or touches player saves."""
from pathlib import Path
import argparse, subprocess, zipfile, hashlib, json, re, shutil

parser=argparse.ArgumentParser()
parser.add_argument('--godot',required=True)
parser.add_argument('--platforms',nargs='+',choices=['Windows','macOS','Android','iOS'],default=['Windows','macOS'])
parser.add_argument('--output',type=Path)
args=parser.parse_args()
root=Path(__file__).resolve().parents[2]
output=(args.output or root/'builds').resolve()
source=(root/'Scripts/Multiplayer/valley_network.gd').read_text(encoding='utf-8-sig')
version=re.search(r'const GAME_VERSION := "([^"]+)"',source).group(1)
protocol=re.search(r'const PROTOCOL := "([^"]+)"',source).group(1)
failed=[]
for platform in args.platforms:
 folder=output/platform.lower();folder.mkdir(parents=True,exist_ok=True)
 target=folder/({'Windows':'FriendsValley.exe','macOS':'FriendsValley.zip','Android':'FriendsValley.apk','iOS':'FriendsValley.zip'}[platform])
 log=folder/'export.log'
 with log.open('w',encoding='utf-8') as stream:
  result=subprocess.run([args.godot,'--headless','--path',str(root),'--export-release',platform,str(target)],stdout=stream,stderr=subprocess.STDOUT)
 text=log.read_text(encoding='utf-8',errors='replace')
 if result.returncode or not target.exists() or any(x in text for x in ['ERROR:','SCRIPT ERROR','C++ BACKTRACE']):
  print(f'{platform}: BLOCKED; see {log}',flush=True);failed.append(platform);continue
 licenses=folder/'Licenses'
 licenses.mkdir(exist_ok=True)
 for name in ['LICENSE.txt','THIRD_PARTY_NOTICES.txt','PROVENANCE.md']:
  shutil.copy2(root/'addons/opus'/name,licenses/('Opus-'+name))
 (folder/'README.txt').write_text('Friends Valley '+version+'\nExtract the whole ZIP before running the game. Keep all accompanying files together.\nInstall the same version on every device. Updates are manual ZIP replacements; user saves are stored separately.\nLAN or authorized Tailscale: join the host address on UDP 24777.\nMicrophone defaults OFF; click the mic to speak and the speaker for local mute/volume controls.\nmacOS builds are unsigned and require normal macOS approval before opening.\n',encoding='utf-8')
 manifest={'game_version':version,'protocol':protocol,'platform':platform,'distribution':'manual ZIP','files':{}}
 for path in folder.rglob('*'):
  if path.is_file() and path.name not in ['export.log','manifest.json'] and not (platform=='macOS' and path==target):
   manifest['files'][path.relative_to(folder).as_posix()]=hashlib.sha256(path.read_bytes()).hexdigest()
 if platform=='macOS':
  with zipfile.ZipFile(target) as native:
   for info in native.infolist():
    if not info.is_dir(): manifest['files'][info.filename]=hashlib.sha256(native.read(info)).hexdigest()
 (folder/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n',encoding='utf-8')
 archive=output/f'FriendsValley-{version}-{platform}.zip'
 with zipfile.ZipFile(archive,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=6) as z:
  for path in folder.rglob('*'):
   if path.is_file() and path.name!='export.log' and not (platform=='macOS' and path==target): z.write(path,path.relative_to(folder))
  if platform=='macOS':
   with zipfile.ZipFile(target) as native:
    for info in native.infolist(): z.writestr(info,native.read(info))
 print(f'{platform}: {archive}',flush=True)
raise SystemExit(1 if failed else 0)
