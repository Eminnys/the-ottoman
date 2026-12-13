# Eşya tanımlarını (.tres) üretir. Çalıştır: python3 tools/make_items.py (repo kökünden)
# KayKit parçaları + renk varyantları + Tripo ile üretilmiş Türk başlık/silahları.
import glob
import os

K = "res://assets/kaykit/characters/"
W = "res://assets/kaykit/weapons/"
T = "res://assets/kaykit/textures/"
E = "res://assets/equipment/"
HEAD, BODY, BACK, LEGS, FEET, MAIN, OFF = 0, 1, 2, 3, 4, 5, 6
NONE, ONE, TWO = 0, 1, 2
ARMS = ["Body", "ArmLeft", "ArmRight"]
LEG = ["LegLeft", "LegRight"]

# Sağ el silahı KayKit'te 180° dönük, saptan tutulur. Sol el kalkanı öne kaymış.
R_HAND = dict(bone="handslot.r", pos="0, 0.033, 0", rot="0, 180, 0")
L_SHIELD = dict(bone="handslot.l", pos="0, 0.017, 0.156", rot="0, 0, 0")
HAT = dict(bone="head", pos="0, 0.6, 0.02", rot="0, 0, 0")

ITEMS = [
    # --- Başlıklar ---
    dict(id="bork", name="Börk", slot=HEAD, scene=E + "head/bork.glb", armor=3, value=15, scale=3.6, **HAT,
         desc="Kürk kenarlı keçe börk. Göçebe alplerin başlığı."),
    dict(id="sarik", name="Sarık", slot=HEAD, scene=E + "head/sarik.glb", armor=4, value=25, scale=4.2, **HAT,
         desc="Kırmızı keçe külah üstüne sarılmış beyaz sarık."),
    dict(id="migfer", name="Demir Miğfer", slot=HEAD, scene=E + "head/migfer.glb", armor=15, value=120, scale=4.5, **HAT,
         desc="Perçinli demir dilimlerden sivri uçlu bozkır miğferi."),
    dict(id="bizans_migferi", name="Bizans Miğferi", slot=HEAD, scene=K + "Knight.glb", node="Knight_Helmet",
         bone="head", armor=22, value=160, desc="Tekfur askerlerinin kapalı demir miğferi."),
    dict(id="ayi_postu", name="Ayı Postu", slot=HEAD, scene=K + "Barbarian.glb", node="Barbarian_Hat",
         bone="head", armor=6, value=40, desc="Avcıların sevdiği ayı postundan başlık."),
    dict(id="kapuson", name="Kara Kapüşon", slot=HEAD, scene=K + "Rogue_Hooded.glb", parts=["Head"],
         tex="haydut", armor=4, value=12, desc="Haydutların yüz saklayan kapüşonu."),
    # --- Üst beden ---
    dict(id="kaftan", name="Kırmızı Kaftan", slot=BODY, scene=K + "Mage.glb", parts=ARMS, tex="kaftan_kirmizi",
         armor=8, value=45, desc="Altın düğmeli, kuşaklı kırmızı yün kaftan."),
    dict(id="kaftan_mavi", name="Mavi Kaftan", slot=BODY, scene=K + "Mage.glb", parts=ARMS, tex="kaftan_mavi",
         armor=8, value=70, desc="Bey kaftanı: koyu mavi yün, altın düğmeler."),
    dict(id="kaftan_yesil", name="Yeşil Kaftan", slot=BODY, scene=K + "Mage.glb", parts=ARMS, tex="kaftan_yesil",
         armor=9, value=40, desc="Zeytin yeşili yolculuk kaftanı."),
    dict(id="kaftan_kara", name="Kara Kaftan", slot=BODY, scene=K + "Mage.glb", parts=ARMS, tex="kaftan_kara",
         armor=10, value=60, desc="Haydut başlarının giydiği kara kaftan."),
    dict(id="kaftan_kirmizi_kadin", name="Kırmızı Entari", slot=BODY, scene=K + "Rogue.glb", parts=ARMS, tex="akinci",
         armor=6, value=40, desc="Kızıl yün entari."),
    dict(id="gomlek", name="Keten Gömlek", slot=BODY, scene=K + "Rogue.glb", parts=ARMS, tex="gomlek",
         armor=3, value=10, desc="Sade keten gömlek ve deri kemer."),
    dict(id="deri_yelek", name="Deri Yelek", slot=BODY, scene=K + "Rogue.glb", parts=ARMS, tex="deri_yelek",
         armor=14, value=55, desc="Sertleştirilmiş deriden yelek."),
    dict(id="akinci_tunigi", name="Akıncı Tuniği", slot=BODY, scene=K + "Rogue.glb", parts=ARMS, tex="akinci",
         armor=14, value=65, desc="Uç beylerinin akıncılarına yakışır kızıl tunik."),
    dict(id="kurk_yelek", name="Kürk Yelek", slot=BODY, scene=K + "Barbarian.glb", parts=ARMS,
         armor=11, value=45, desc="Kürk yakalı, kayışlı yelek."),
    dict(id="kurk_yelek_kizil", name="Kızıl Kürk Yelek", slot=BODY, scene=K + "Barbarian.glb", parts=ARMS,
         tex="barbar_kirmizi", armor=11, value=50, desc="Kızıl gömlek üstüne kürk yelek."),
    dict(id="demir_zirh", name="Demir Zırh", slot=BODY, scene=K + "Knight.glb", parts=ARMS,
         armor=35, value=200, desc="Bizans işi levha zırh. Ağır ama sağlam."),
    # --- Alt beden ---
    dict(id="salvar", name="Şalvar ve Çizme", slot=LEGS, scene=K + "Mage.glb", parts=LEG,
         armor=3, value=15, desc="Koyu şalvar ve deri çizme."),
    dict(id="deri_cizme", name="Deri Çizme", slot=LEGS, scene=K + "Rogue.glb", parts=LEG,
         armor=4, value=20, desc="Binici çizmesi."),
    dict(id="kurklu_cizme", name="Kürklü Çizme", slot=LEGS, scene=K + "Barbarian.glb", parts=LEG,
         armor=5, value=25, desc="Kışlık kürklü çizme."),
    dict(id="demir_dizlik", name="Demir Dizlik", slot=LEGS, scene=K + "Knight.glb", parts=LEG,
         armor=14, value=90, desc="Demir dizlik ve çizme."),
    # --- Pelerin ---
    dict(id="pelerin_kizil", name="Kızıl Pelerin", slot=BACK, scene=K + "Rogue.glb", node="Rogue_Cape",
         bone="chest", tex="akinci", armor=2, value=30, desc="Rüzgârda dalgalanan kızıl pelerin."),
    dict(id="pelerin_kara", name="Kara Pelerin", slot=BACK, scene=K + "Rogue.glb", node="Rogue_Cape",
         bone="chest", tex="haydut", armor=2, value=20, desc="Haydutların kara pelerini."),
    dict(id="sovalye_pelerini", name="Tekfur Pelerini", slot=BACK, scene=K + "Knight.glb", node="Knight_Cape",
         bone="chest", armor=3, value=60, desc="Bizans tekfurlarının kırmızı pelerini."),
    dict(id="kurk_pelerin", name="Kürk Pelerin", slot=BACK, scene=K + "Barbarian.glb", node="Barbarian_Cape",
         bone="chest", armor=4, value=40, desc="Kalın kürk pelerin."),
    # --- Silahlar ---
    dict(id="kilic", name="Türk Kılıcı", slot=MAIN, scene=E + "weapons/kilic.glb", kind=ONE, damage=34, value=80,
         scale=1.75, **R_HAND, desc="Hafif kavisli tek ağızlı kılıç."),
    dict(id="balta", name="Savaş Baltası", slot=MAIN, scene=E + "weapons/balta.glb", kind=ONE, damage=40, value=60,
         scale=1.7, **R_HAND, desc="Ağır ama yıkıcı tek elli balta."),
    dict(id="duz_kilic", name="Düz Kılıç", slot=MAIN, scene=W + "sword_1handed.gltf", kind=ONE, damage=30, value=55,
         **R_HAND, desc="Bizans işi düz kılıç."),
    dict(id="kara_balta", name="Kara Balta", slot=MAIN, scene=W + "axe_1handed.gltf", kind=ONE, damage=37, value=50,
         **R_HAND, desc="Haydutların sevdiği kaba balta."),
    dict(id="hancer", name="Hançer", slot=MAIN, scene=W + "dagger.gltf", kind=ONE, damage=20, value=30,
         **R_HAND, desc="Kısa ve hızlı."),
    dict(id="iki_elli_kilic", name="İki Elli Kılıç", slot=MAIN, scene=W + "sword_2handed.gltf", kind=TWO, damage=58,
         value=140, **R_HAND, desc="Kalkanla kullanılmaz; geniş ve güçlü vuruşlar."),
    dict(id="teber", name="Teber", slot=MAIN, scene=W + "axe_2handed.gltf", kind=TWO, damage=64, value=130,
         **R_HAND, desc="Uzun saplı savaş baltası. Kalkanla kullanılmaz."),
    # --- Kalkanlar ---
    dict(id="kalkan", name="Hasır Kalkan", slot=OFF, scene=E + "weapons/kalkan.glb", armor=12, value=50,
         scale=1.3, **L_SHIELD, desc="Hasır ve deriden yuvarlak süvari kalkanı."),
    dict(id="yuvarlak_kalkan", name="Yuvarlak Kalkan", slot=OFF, scene=W + "shield_round.gltf", armor=10, value=35,
         **L_SHIELD, desc="Tahta yuvarlak kalkan."),
    dict(id="arma_kalkani", name="Arma Kalkanı", slot=OFF, scene=W + "shield_badge_color.gltf", armor=16, value=90,
         **L_SHIELD, desc="Tekfur askerlerinin armalı kalkanı."),
    dict(id="dikenli_kalkan", name="Dikenli Kalkan", slot=OFF, scene=W + "shield_spikes_color.gltf", armor=18,
         value=110, **L_SHIELD, desc="Dikenli demir kalkan."),
]


def tres(it: dict) -> str:
    ext = [f'[ext_resource type="Script" path="res://scripts/characters/equipment_item.gd" id="1_item"]',
           f'[ext_resource type="PackedScene" path="{it["scene"]}" id="2_scene"]']
    if it.get("tex"):
        ext.append(f'[ext_resource type="Texture2D" path="{T}{it["tex"]}.png" id="3_tex"]')
    lines = [f'[gd_resource type="Resource" script_class="EquipmentItem" load_steps={len(ext) + 1} format=3]', ""]
    lines += ext + ["", "[resource]", 'script = ExtResource("1_item")', f'id = &"{it["id"]}"',
                    f'display_name = "{it["name"]}"', f'description = "{it["desc"]}"', f'slot = {it["slot"]}',
                    'scene = ExtResource("2_scene")', f'armor = {float(it.get("armor", 0))}',
                    f'damage = {float(it.get("damage", 0))}', f'weapon_kind = {it.get("kind", NONE)}',
                    f'value = {it["value"]}']
    if it.get("tex"):
        lines.append('texture = ExtResource("3_tex")')
    if it.get("parts"):
        lines.append("parts = PackedStringArray(%s)" % ", ".join(f'"{p}"' for p in it["parts"]))
    if it.get("bone"):
        lines.append(f'attach_bone = &"{it["bone"]}"')
        if it.get("node"):
            lines.append(f'node_name = &"{it["node"]}"')
        else:
            lines.append(f'attach_position = Vector3({it.get("pos", "0, 0, 0")})')
            lines.append(f'attach_rotation_degrees = Vector3({it.get("rot", "0, 0, 0")})')
            lines.append(f'attach_scale = {float(it.get("scale", 1.0))}')
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    out = "assets/equipment/items"
    for f in glob.glob(f"{out}/*.tres"):
        os.remove(f)
    for it in ITEMS:
        open(f"{out}/{it['id']}.tres", "w", encoding="utf-8").write(tres(it))
    print(len(ITEMS), "eşya yazıldı")
