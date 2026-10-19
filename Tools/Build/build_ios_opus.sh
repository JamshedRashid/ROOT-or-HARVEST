#!/usr/bin/env bash
# Manual native dependency preparation on a Mac with Xcode, CMake and SCons.
# This does not install or update the game, and never accesses game saves.
set -euo pipefail
if [[ "$(uname -s)" != Darwin ]]; then echo "iOS Opus compilation requires macOS + Xcode." >&2; exit 2; fi
command -v cmake >/dev/null
command -v scons >/dev/null
xcrun --sdk iphoneos --show-sdk-path >/dev/null
project_root="$(cd "$(dirname "$0")/../.." && pwd)"
build_root="${1:-$project_root/build-staging/ios-opus}"
mkdir -p "$build_root"
if [[ ! -d "$build_root/source/.git" ]]; then
 git clone --branch v1.0.0 --depth 1 --recurse-submodules https://github.com/Godot-Opus/libopus-gdnative.git "$build_root/source"
fi
source_root="$build_root/source"
actual="$(git -C "$source_root" rev-parse HEAD)"
if [[ "$actual" != 7bc95a9dae751eaa4095bc715ea6b232a9da63af ]]; then echo "Unexpected Opus wrapper revision; leaving existing files intact." >&2; exit 3; fi
git -C "$source_root" submodule update --init --recursive
cmake -S "$source_root/thirdparty/opus" -B "$source_root/thirdparty/opus/build/ios.arm64" \
 -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_SYSROOT=iphoneos -DCMAKE_OSX_ARCHITECTURES=arm64 \
 -DCMAKE_OSX_DEPLOYMENT_TARGET=13.0 -DCMAKE_TRY_COMPILE_TARGET_TYPE=STATIC_LIBRARY \
 -DCMAKE_BUILD_TYPE=Release -DOPUS_BUILD_PROGRAMS=OFF -DOPUS_BUILD_TESTING=OFF \
 -DBUILD_SHARED_LIBS=OFF
cmake --build "$source_root/thirdparty/opus/build/ios.arm64" --config Release --parallel
mkdir -p "$project_root/addons/opus/bin/ios"
for target in template_debug template_release; do
 (cd "$source_root" && scons platform=ios arch=arm64 target="$target" ios_min_version=13.0)
done
python3 - "$project_root" "$source_root" <<'PY'
from pathlib import Path
import shutil,sys
root,source=map(Path,sys.argv[1:])
config=root/'addons/opus/opus.gdextension'
text=config.read_text()
entries=[]
for target,feature in [('template_debug','debug'),('template_release','release')]:
 candidates=list((source/'bin').glob('libgodotopus.ios.'+target+'*.dylib'))+list((source/'bin').glob('libgodotopus.ios.'+target+'*.a'))
 if len(candidates)!=1: raise SystemExit('Expected exactly one '+target+' iOS library; inspect build output before exporting.')
 library=candidates[0]
 dest=root/'addons/opus/bin/ios'/library.name
 shutil.copy2(library,dest)
 entries.append('ios.'+feature+'.arm64 = "res://addons/opus/bin/ios/'+library.name+'"')
head,icons=text.split('[icons]',1)
head='\n'.join(line for line in head.splitlines() if not line.startswith('ios.'))
config.write_text(head+'\n'+'\n'.join(entries)+'\n\n[icons]'+icons)
print('iOS native codec staged. Export with your Apple team/signing settings, then verify on a physical iPhone.')
PY
