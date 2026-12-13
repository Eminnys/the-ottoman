# The Ottoman

Osmanlı döneminde geçen, **yönet ve fethet** temalı bir aksiyon-strateji oyunu.
Kampanya haritasında ordunu yönet, şehir ve kaleleri fethet, savaşlara bizzat katıl.

- **Motor:** Godot 4.8 (Standard, GDScript)
- **Durum:** Oynanabilir prototip — low-poly (KayKit) karakterler, oba, görev, envanter, dövüş

## Nasıl açılır?

1. [Godot 4.8 Standard](https://godotengine.org/download) indir (.NET sürümü değil).
2. Bu repoyu GitHub Desktop ile bilgisayarına klonla.
3. Godot'yu aç → **Import** → repo klasöründeki `project.godot` dosyasını seç.
4. Sağ üstteki ▶ (F5) ile çalıştır. Ana menüde savaşçını seç, **Obaya Gir**.

### Ne var?
- **4 sınıf:** Alp (kılıç-kalkan), Akıncı (balta, hızlı), Gazi (iki elli teber), Bacı (hançer, çok çevik).
- **Oba:** otağlar, ocak ateşi, koyun sürüsü, atlar; konuşulabilen obadaşlar (Ertuğrul Bey, demirci, çoban,
  yaşlı alp, Ayşe Hatun, Halime Ana).
- **Görev:** Ertuğrul Bey ile konuş → kuzeydeki haydut kampını temizle → ödülünü al. Arada haydut baskını.
- **Dövüş:** 3 vuruşluk kombo, blok, dört yöne kaçınma, hedef kilitleme, dayanıklılık; müttefik alpler.
- **Envanter:** 36 eşya (kaftanlar, tunikler, zırhlar, başlıklar, pelerinler, kılıç/balta/teber/hançer,
  kalkanlar). Ganimetten eşya ve akçe düşer; zırh/hasar değerleri savaşı etkiler.

### Kontroller

| Tuş | Eylem |
|---|---|
| WASD / Fare | Hareket / kamera |
| Sol tık (art arda) | Saldır, kombo |
| Sağ tık (basılı) | Blok (kalkanla neredeyse tüm hasarı keser) |
| Boşluk | Kaçın (yöne göre; sırasında darbe almazsın) |
| Q veya orta tık | Hedefe kilitlen / bırak |
| Shift / Alt | Koş / yürü |
| E | Konuş, ganimet al |
| I veya Tab | Envanter |
| F | Alpler peşimden gelsin / beklesin |
| R / M | Yeniden başla / ana menü |

Saldırı, kaçınma ve blokladığın her darbe **dayanıklılık** (sarı bar) harcar.

## Klasör yapısı

| Klasör | İçerik |
|---|---|
| `assets/models/` | 3D modeller (karakter, silah, zırh, yapı, dekor) |
| `assets/animations/` | Ortak iskelet animasyonları |
| `assets/textures/`, `audio/`, `fonts/` | Doku, ses, yazı tipi |
| `scenes/` | Godot sahneleri (`main`, `campaign`, `battle`, `characters`, `ui`, `test`) |
| `scripts/` | GDScript kodu, sahnelerle aynı düzende |
| `tools/` | Varlık işleme otomasyonları (Blender vb.) |
| `docs/` | Tasarım belgeleri |

## Varlık lisansları

Harici kaynaklı her varlık `docs/LISANSLAR.md` dosyasına kaynağı ve lisansıyla birlikte yazılır.
