#!/bin/bash
# KayKit palet dokularından kıyafet renk varyantlarını üretir (tools/recolor_texture.py).
set -euo pipefail
cd "$(dirname "$0")/.."
PY=${PY:-python}
C=assets/kaykit/characters
T=assets/kaykit/textures
mkdir -p $T
r() { $PY tools/recolor_texture.py -- "$C/$1_texture.png" "$T/$2.png" "${@:3}"; }
# Büyücü ceketi (mor ~245°) -> kaftanlar; şapka bandı (~330°) -> altın
r mage kaftan_kirmizi --rule 245,30,356,1.9,0.85 --rule 330,15,45,1.0,1.15
r mage kaftan_mavi    --rule 245,30,212,1.15,1.15 --rule 330,15,45,1.0,1.15
r mage kaftan_yesil   --rule 245,30,92,0.85,1.0  --rule 330,15,30,0.8,0.9
r mage kaftan_kara    --rule 245,30,250,0.25,0.55 --rule 330,15,0,0.6,0.6
# Haydut tuniği (yeşil ~160°) -> keten gömlek, deri yelek, koyu haydut kıyafeti, kızıl akıncı
r rogue gomlek       --rule 160,35,38,0.22,1.25
r rogue deri_yelek   --rule 160,35,24,0.75,0.75
r rogue haydut       --rule 160,35,30,0.12,0.5
r rogue akinci       --rule 160,35,2,1.1,0.95
# Barbar gömleği (mavi ~200°) -> kırmızı
r barbarian barbar_kirmizi --rule 200,25,358,1.2,1.0
