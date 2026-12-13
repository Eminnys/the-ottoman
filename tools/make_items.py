# Eşya tanımlarını (.tres) üretir. Çalıştır: python3 tools/make_items.py (repo kökünden)
import os
ITEMS = [
 # id, ad, slot, sahne, gizlenen, kemik, konum, dönüş, zırh, hasar, değer, açıklama
 ("bork","Börk",0,"head/bork.glb",[],"Head","0, 0.1, -0.01","-1.66, 0, 0",3,0,15,"Kürk kenarlı keçe börk. Göçebe alplerin başlığı."),
 ("sarik","Sarık",0,"head/sarik.glb",[],"Head","0, 0.09, -0.01","-1.66, 0, 0",4,0,25,"Kırmızı keçe külah üstüne sarılmış beyaz sarık."),
 ("migfer","Demir Miğfer",0,"head/migfer.glb",[],"Head","0, 0.07, -0.01","-1.66, 0, 0",15,0,120,"Perçinli demir dilimlerden sivri uçlu bozkır miğferi."),
 ("gomlek","Keten Gömlek",1,"clothing/gomlek.glb",["Hips","UpperArms","Forearms"],"","","",2,0,10,"Kalçaya inen sade keten gömlek."),
 ("kaftan","Kırmızı Kaftan",1,"clothing/kaftan.glb",["Hips","Thighs","UpperArms","Forearms"],"","","",6,0,45,"Altın sırmalı, yırtmaçlı kırmızı yün kaftan."),
 ("kaftan_mavi","Mavi Kaftan",1,"clothing/kaftan_mavi.glb",["Hips","Thighs","UpperArms","Forearms"],"","","",6,0,70,"Bey kaftanı: koyu mavi yün, altın sırma, kırmızı kuşak."),
 ("kaftan_yesil","Yeşil Kaftan",1,"clothing/kaftan_yesil.glb",["Hips","Thighs","UpperArms","Forearms"],"","","",7,0,40,"Deri kenarlı zeytin yeşili yolculuk kaftanı."),
 ("zincir_zirh","Zincir Zırh",2,"clothing/zincir_zirh.glb",["Hips","UpperArms"],"","","",35,0,160,"Demir halkalardan örülmüş, uyluğa inen zırh gömleği."),
 ("deri_zirh","Deri Lamel Zırh",2,"clothing/deri_zirh.glb",["Hips","UpperArms"],"","","",22,0,90,"Kırmızı iple bağlanmış sertleştirilmiş deri plakalar."),
 ("salvar","Keten Şalvar",3,"clothing/salvar.glb",["Hips","Thighs"],"","","",3,0,10,"Açık renkli keten şalvar."),
 ("salvar_koyu","Yün Şalvar",3,"clothing/salvar_koyu.glb",["Hips","Thighs"],"","","",4,0,18,"Koyu kahve yün şalvar."),
 ("cizme","Deri Çizme",4,"clothing/cizme.glb",["Calves","Feet"],"","","",4,0,25,"Dize kadar uzanan binici çizmesi."),
 ("kilic","Kılıç",5,"weapons/kilic.glb",[],"hand_r","-0.032, 0.106, 0.003","-2.29, 89.72, 75.92",0,34,80,"Hafif kavisli tek ağızlı Türk kılıcı."),
 ("balta","Savaş Baltası",5,"weapons/balta.glb",[],"hand_r","-0.032, 0.106, 0.003","-2.29, 89.72, 75.92",0,42,60,"Ağır ama yıkıcı tek elli balta."),
 ("kalkan","Kalkan",6,"weapons/kalkan.glb",[],"lowerarm_l","0, 0.16, -0.07","0, 0, 0",12,0,50,"Hasır ve deriden yuvarlak süvari kalkanı."),
 ("yay","Yay",6,"weapons/yay.glb",[],"hand_l","-0.022, 0.064, 0.008","2.29, 90.28, 75.92",0,0,70,"Kompozit Türk yayı (şimdilik süs)."),
]
for (iid,name,slot,scene,hides,bone,pos,rot,armor,dmg,val,desc) in ITEMS:
    lines = ['[gd_resource type="Resource" script_class="EquipmentItem" load_steps=3 format=3]','',
      '[ext_resource type="Script" path="res://scripts/characters/equipment_item.gd" id="1_item"]',
      f'[ext_resource type="PackedScene" path="res://assets/equipment/{scene}" id="2_scene"]','','[resource]',
      'script = ExtResource("1_item")', f'id = &"{iid}"', f'display_name = "{name}"', f'description = "{desc}"',
      f'slot = {slot}', 'scene = ExtResource("2_scene")',
      'hides_regions = PackedStringArray(%s)' % ", ".join(f'"{h}"' for h in hides),
      f'armor = {float(armor)}', f'damage = {float(dmg)}', f'value = {val}']
    if bone:
        lines += [f'attach_bone = &"{bone}"', f'attach_position = Vector3({pos})', f'attach_rotation_degrees = Vector3({rot})']
    open(f"assets/equipment/items/{iid}.tres","w",encoding="utf-8").write("\n".join(lines)+"\n")
print(len(ITEMS), "eşya yazıldı")
