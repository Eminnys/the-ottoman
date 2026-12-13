# Tasarım Belgesi

## Vizyon
Mount & Blade türünde (kampanya haritası + gerçek zamanlı savaş), Osmanlı döneminde geçen,
cilalı ve temiz bir yönet-ve-fethet oyunu. Tüm içerik özgündür.

## Bekleyen kararlar
- [ ] Dönem (Kuruluş / Fatih / Kanuni / diğer)
- [ ] Görsel tarz (stilize / gerçekçiye yakın)
- [ ] İlk aşama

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
