#!/bin/bash
set -euo pipefail
base=https://raw.githubusercontent.com/makehumancommunity/makehuman/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data
curl -fsSL "$base/3dobjs/base.obj" -o /tmp/base.obj
for f in caucasian-male-young african-male-young universal-male-young-maxmuscle-averageweight; do
  curl -fsSL "$base/targets/macrodetails/$f.target" -o "/tmp/$f.target"
done
curl -fsSL https://files.makehumancommunity.org/asset_packs/skins02/skins02_cc0.zip -o /tmp/skins.zip
unzip -jo /tmp/skins.zip '*Aksel_Skin_NRM.png' '*Bronze.png' -d /tmp
blender -b --python-exit-code 1 --python tools/hero.py
