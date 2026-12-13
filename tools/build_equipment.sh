#!/bin/bash
# NOT: Eski gerçekçi (Quaternius) hat. Oyun artık KayKit kullanıyor; bkz. tools/make_textures.sh ve make_items.py
# Temel vücudu ve giysileri yeniden üretir. Gereken:
#   UBC   : Quaternius "Universal Base Characters[Standard]" klasörü
#   WORK  : ara dosyalar için klasör
#   TEX   : Tripo'dan dokulu dönen giysilerin klasörü (adı_dokulu.glb); yoksa dokusuz şekil kullanılır
#   PY    : bpy kurulu Python (ör. /opt/bpyenv/bin/python)
#   GLTF_TRANSFORM : gltf-transform yolu
set -euo pipefail
cd "$(dirname "$0")/.."
: "${UBC:?UBC klasörünü ver}" "${WORK:=/tmp/ottoman_work}" "${TEX:=$WORK}" "${PY:=python}"
mkdir -p "$WORK"
B=assets/characters/base/erkek_temel.glb
OUT=assets/equipment/clothing

"$PY" tools/build_base_character.py -- "$UBC" "$B"

# ad | bölgeler | ek şekil ayarları | etek karışımı
# Kalınlık sırası katmanları belirler: şalvar < çizme < kaftan < zırh
build() {
  local name=$1 regions=$2 shape_opts=$3 blend=$4
  "$PY" tools/garment_shell.py -- shape "$B" "$WORK/${name}_shape.glb" --regions "$regions" $shape_opts
  local src="$WORK/${name}_shape.glb"
  [ -f "$TEX/${name}_dokulu.glb" ] && src="$TEX/${name}_dokulu.glb"
  "$PY" tools/garment_shell.py -- skin "$B" "$src" "$OUT/${name}.glb" \
    --reference "$WORK/${name}_shape.glb" --skirt-blend "$blend"
}
build salvar      Torso,Hips,Thighs,Calves          "--thickness 0.012 --leg-end midcalf --waist-top"                         0
build cizme       Calves,Feet                       "--thickness 0.022 --leg-top knee --smooth 30 --hull-feet"               0
build kaftan      Torso,Hips,UpperArms,Forearms     "--thickness 0.03 --skirt knee --sleeve-end wrist --slit 0.6"            0.3
build zincir_zirh Torso,Hips,UpperArms,Forearms     "--thickness 0.045 --skirt thigh --skirt-flare 1.1 --sleeve-end elbow --smooth 50" 0.45
echo "Tamam."

# Sert eşyalar (Tripo'dan ham gelen modeller RAW klasöründe):
#   "$PY" tools/prepare_prop.py -- $RAW/kilic2.glb assets/equipment/weapons/kilic.glb --length 0.95 --grip 0.09
#   "$PY" tools/prepare_prop.py -- $RAW/yay.glb    assets/equipment/weapons/yay.glb   --length 1.15 --grip 0.5
#   "$PY" tools/prepare_prop.py -- $RAW/bork.glb   assets/equipment/head/bork.glb     --length 0.27 --grip 0.0
