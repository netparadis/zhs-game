#!/bin/bash
# Sets mipmaps + VRAM compression on downloaded textures, then forces a re-import.
set -e
cd "$(dirname "$0")/.."
shopt -s nullglob
for f in assets/ph/tex/*.import; do
  sed -i 's/^compress\/mode=.*/compress\/mode=2/; s/^mipmaps\/generate=.*/mipmaps\/generate=true/' "$f"
  case "$f" in *_nor.jpg.import) sed -i 's/^compress\/normal_map=.*/compress\/normal_map=1/' "$f";; esac
done
for f in assets/ph/hdri/*.import; do
  sed -i 's/^mipmaps\/generate=.*/mipmaps\/generate=true/' "$f"
done
rm -rf .godot/imported
