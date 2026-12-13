# Tasarım Belgesi

## Vizyon
Mount & Blade türünde (kampanya haritası + gerçek zamanlı savaş), Osmanlı döneminde geçen,
cilalı ve temiz bir yönet-ve-fethet oyunu. Tüm içerik özgündür.

## Kararlar
- **Dönem:** Kuruluş — Ertuğrul Gazi dönemi (yaklaşık 1230–1281), Söğüt ve çevresi, Selçuklu uç bölgesi.
  Oyun tarihi temel alır; herhangi bir dizi veya filmin karakter, kostüm ve görünümü kopyalanmaz.
- **Görsel tarz (güncel):** Sevimli low-poly (KayKit). Gerçekçi yetişkin oranları (Quaternius) denendi;
  oynanabilirlik ve animasyon zenginliği için KayKit'e geçildi (76 animasyon: kombo, blok, kaçınma, yan adım).
- **Karakter temeli:** KayKit Adventurers (CC0). Ortak iskelet "Rig"; beden parçaları Head, Body, ArmLeft,
  ArmRight, LegLeft, LegRight. Karakterler 0,8 ölçekle ~1,75 m.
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

## Teknik temel: modüler karakter ve ekipman (KayKit)
- `Humanoid` (`scripts/characters/humanoid.gd`): bir KayKit karakterini beden/yüz olarak yükler, paketle gelen
  silah/şapkaları kaldırır, ekipmanı takar, döngülü animasyonları düzeltir.
- Giysi = başka bir KayKit karakterinin parçaları (`EquipmentItem.parts`) + isteğe bağlı renk dokusu
  (`texture`). Örn. büyücünün ceketi kırmızı dokuyla "Kırmızı Kaftan" olur. Kapanan beden parçaları gizlenir.
- Sert eşya = kemiğe takılır (`attach_bone`: handslot.r / handslot.l / head / chest). KayKit şapka ve
  pelerinleri `node_name` ile kaynak karakterden alınır. Tripo eşyaları ölçeklenerek takılır.
- Renk varyantları: `tools/make_textures.sh` (palet dokusunda ton kaydırma, deri tonları korunur).
- Eşyalar: `tools/make_items.py` (36 eşya). Sınıflar: `scripts/core/game_state.gd` (`CLASSES`).
- Eski gerçekçi hat (Quaternius + vücuttan giysi kabuğu: `tools/garment_shell.py`, `build_equipment.sh`)
  araç olarak duruyor ama varlıkları projeden çıkarıldı.

## Oyun (`scenes/game/oba.tscn`)
- **Oba** (`scripts/world/oba.gd`): sahne parçaları kodla yerleştirilir; görev durum makinesi
  (Bey ile konuş → kampı temizle → dön), 75. saniyede haydut baskını.
- **Savaş** (`scripts/game/fighter.gd`): 3 vuruşluk kombo (3. vuruş ×1,35), iki elli silahta geniş/dönerek
  vuruş; blok (kalkanla %95, silahla %80; dayanıklılık biterse kırılır); yöne göre kaçınma (dokunulmazlık);
  hedefe dönük hareket (yan/geri adım animasyonları); kısa sendeleme + sendelememe süresi;
  dayanıklılık (saldırı/kaçınma/blok harcar). Zırh: hasar × 100/(100+zırh).
  Yapay zekâ hasar çarpanı: haydut 0,45, müttefik 0,6.
- **Yapay zekâ** (`scripts/game/ai_fighter.gd`): bir hedefe aynı anda en fazla 2 kişi saldırır, diğerleri
  yan adımlarla çevresinde bekler; saldırıya blok ya da kaçınmayla tepki verir; kombo yapar; evinden
  uzaklaşınca döner; "peşimden gel" emri.
- **Ana menü** (`scenes/ui/main_menu.tscn`): ocak başında 4 sınıf, seçilen sınıf `GameState`'e yazılır.
- **Envanter** (`scripts/characters/inventory.gd`, `scripts/ui/inventory_screen.gd`): çanta (24) + 7 yuva,
  ikonlar oyun içinde eşyanın modelinden render edilir (`scripts/ui/icon_renderer.gd`).
- **Etkileşim**: `Interactable` (ganimet torbası, obadaşlar), E ile.
- **Canlılık**: rüzgârda sallanan çimen (MultiMesh + shader), ocak ateşi (parçacık + titreyen ışık),
  dolaşan koyunlar, darbe parçacıkları, kısa duraksama (hit-stop), kamera sarsıntısı.
- Eşyalar `tools/make_items.py` ile üretilir (zırh, hasar, değer, açıklama).
- Doğrulama: `tools/playtest.tscn` oyunu otomatik oynar (görev, envanter, savaş, ganimet) ve görüntü alır.

## Bilinen sorunlar / sıradaki işler
- Ses yok (efekt ve ortam sesi gerekiyor).
- Menzilli savaş yok (yay/arbalet animasyonları pakette var, sistem kurulmadı).
- At binme, kampanya haritası, ticaret henüz yok.
- Bazı haydutların kapüşonu kadın yüzlü KayKit kafasını kullanıyor.
