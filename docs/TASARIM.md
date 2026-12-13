# Tasarım Belgesi

## Vizyon
Mount & Blade türünde (kampanya haritası + gerçek zamanlı savaş), Osmanlı döneminde geçen,
cilalı ve temiz bir yönet-ve-fethet oyunu. Tüm içerik özgündür.

## Kararlar
- **Dönem:** Kuruluş — Ertuğrul Gazi dönemi (yaklaşık 1230–1281), Söğüt ve çevresi, Selçuklu uç bölgesi.
  Oyun tarihi temel alır; herhangi bir dizi veya filmin karakter, kostüm ve görünümü kopyalanmaz.
- **Görsel tarz:** Yetişkin oranlarında, sade low-poly. Chibi (KayKit) tarzı denendi ve Mount & Blade
  havasına uymadığı için bırakıldı.
- **Karakter temeli:** Quaternius Universal Base Characters + Universal Animation Library (CC0).
  Tek iskelet (Unreal mannequin düzeni, 65 kemik), tüm animasyonlar bu iskelet için.
- **İlk aşama:** Ekipman sistemi prototipi.

## Dönemin dünyası (taslak)
- **Taraflar:** Kayı obası ve diğer Türkmen obaları, Anadolu Selçuklu Devleti, Bizans tekfurları
  (Bilecik, İnegöl, Karacahisar vb.), Moğol (İlhanlı) birlikleri, eşkıya ve haydutlar.
- **Asker tipleri:** Alpler, Türkmen atlı okçuları, oba yayaları; Bizans piyadesi, mızraklı süvari ve
  okçu; Moğol atlı okçusu. (Yeniçeri bu dönemde henüz yok.)
- **Yönet:** Oba yönetimi — sürüler, yaylak/kışlak göçü, dokuma ve demircilik, obalar arası ittifak.
- **Fethet:** Tekfur kalelerini kuşatma, uç bölgesinde toprak kazanma, Selçuklu'dan beylik onayı.

## Yol haritası
1. **Ekipman sistemi prototipi** — tek ortak iskelet, modüler karakter, silah/zırh kuşanma
2. **Kampanya haritası** — ordu hareketi, şehirler, asker toplama, ekonomi
3. **Savaş sahnesi** — yaya/atlı dövüş, asker yapay zekâsı, birlik emirleri
4. **Yönet ve fethet** — kuşatma, tımar/sancak yönetimi, ilişkiler
5. **Cila** — ses, efekt, kayıt, denge

## Teknik temel: modüler karakter ve ekipman
- Tüm insan karakterler **tek bir temel vücut ve tek bir iskelet** paylaşır.
- Temel vücut 9 bölgeye ayrılmıştır: Head, Torso, Hips, UpperArms, Forearms, Hands, Thighs, Calves, Feet.
  Her eşya altında kalıp taşabilecek bölgeleri `hides_regions` ile gizler.
- **Sert eşyalar** (silah, yay, başlık): `EquipmentItem.attach_bone` kemiğine `BoneAttachment3D` ile takılır.
  Tutuş açısı el kemiklerinden hesaplanır: sap, serçe parmaktan işaret parmağına uzanan eklem hizasında.
- **Giysiler**: Tripo'nun sıfırdan ürettiği giysiler vücuda oturtulamadı (oranlar tutmuyor). Bunun yerine:
  1. Şekil, temel vücudun ilgili bölgelerinden türetilir (şişirme, yumuşatma, temiz kesimler, etek, çizme burnu).
  2. Bu şekil Tripo'ya yüklenir (`skip_normalization`, `use_original_uv`) ve `texture_model` ile dokulanır.
  3. Dokulu model vücudun ağırlıklarıyla iskelete bağlanır; eteklerde ağırlık pelvis'e karıştırılır.
  Katman sırası kalınlıkla sağlanır: şalvar < çizme < kaftan < zırh.
- Kod: `scripts/characters/humanoid.gd` (karakter), `scripts/characters/equipment_item.gd` (eşya).
- Varlık araçları: `tools/` (Blender `bpy` + glTF-Transform). Hepsi `tools/build_equipment.sh` içinde.

## Oyun (`scenes/game/oba.tscn`)
- **Oba** (`scripts/world/oba.gd`): sahne parçaları kodla yerleştirilir; görev durum makinesi
  (Bey ile konuş → kampı temizle → dön), 75. saniyede haydut baskını.
- **Savaş** (`scripts/game/fighter.gd`): saldırı animasyonun %42'sinde isabet, vuruş başına en fazla 2 hedef,
  blok (önden %85 azaltma), kısa sendeleme (0,45 sn) + 1,4 sn sendelememe süresi (üst üste dayak yok),
  zırh: hasar × 100/(100+zırh). Yapay zekâ hasar çarpanı: haydut 0,45, müttefik 0,6.
- **Yapay zekâ** (`scripts/game/ai_fighter.gd`): bir hedefe aynı anda en fazla 2 kişi saldırır, diğerleri
  çevresinde bekler; darbe sonrası bazen blok; evinden uzaklaşınca döner; "peşimden gel" emri.
- **Envanter** (`scripts/characters/inventory.gd`, `scripts/ui/inventory_screen.gd`): çanta (24) + 7 yuva,
  ikonlar oyun içinde eşyanın modelinden render edilir (`scripts/ui/icon_renderer.gd`).
- **Etkileşim**: `Interactable` (ganimet torbası, obadaşlar), E ile.
- **Canlılık**: rüzgârda sallanan çimen (MultiMesh + shader), ocak ateşi (parçacık + titreyen ışık),
  dolaşan koyunlar, darbe parçacıkları, kısa duraksama (hit-stop), kamera sarsıntısı.
- Eşyalar `tools/make_items.py` ile üretilir (zırh, hasar, değer, açıklama).
- Doğrulama: `tools/playtest.tscn` oyunu otomatik oynar (görev, envanter, savaş, ganimet) ve görüntü alır.

## Bilinen sorunlar / sıradaki işler
- Ses yok (efekt ve ortam sesi gerekiyor).
- Kırmızı kaftanın arkasında açık renkli bir doku lekesi var; şalvar dar.
- Tek saldırı animasyonu; blok için ayrı animasyon yok (kılıç duruşu kullanılıyor). Ek animasyon kaynağı gerekli.
- Yay süs; menzilli savaş yok. Kalkanın koldaki açısı kaba ayarlı.
- Kadın karakter, at binme, kampanya haritası henüz yok.
