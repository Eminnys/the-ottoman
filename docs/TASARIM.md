# Tasarım Belgesi

## Vizyon
Mount & Blade türünde (kampanya haritası + gerçek zamanlı savaş), Osmanlı döneminde geçen,
cilalı ve temiz bir yönet-ve-fethet oyunu. Tüm içerik özgündür.

## Kararlar
- **Dönem:** Kuruluş — Ertuğrul Gazi dönemi (yaklaşık 1230–1281), Söğüt ve çevresi, Selçuklu uç bölgesi.
  Oyun tarihi temel alır; herhangi bir dizi veya filmin karakter, kostüm ve görünümü kopyalanmaz.
- **Görsel tarz:** Stilize low-poly. Ücretsiz (CC0) low-poly paketlerle uyumlu, düşük donanımda akıcı.
  Tripo3D üretimleri de aynı stile uyacak şekilde düşük poligon ve sade dokuyla yapılır.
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
- Tüm insan karakterler **tek bir temel vücut ve tek bir iskelet** paylaşır; tüm animasyonlar bu iskelet için.
- **Sert eşyalar** (silah, kalkan, miğfer, sadak): ayrı model, `BoneAttachment3D` ile ilgili kemiğe takılır.
- **Giysiler/zırhlar**: bölgelere ayrılmış (gövde, bacak, ayak, eldiven, kafa) skinned mesh'ler;
  aynı iskelete bağlanır, temel vücudun ağırlıkları Blender otomasyonuyla aktarılır,
  kapanan vücut bölgeleri gizlenir.
- 3D varlıklar Tripo3D ile üretilir veya CC0/uyumlu lisanslı kaynaklardan alınır.
