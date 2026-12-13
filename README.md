# The Ottoman

Osmanlı döneminde geçen, **yönet ve fethet** temalı bir aksiyon-strateji oyunu.
Kampanya haritasında ordunu yönet, şehir ve kaleleri fethet, savaşlara bizzat katıl.

- **Motor:** Godot 4.8 (Standard, GDScript)
- **Durum:** Erken geliştirme — oba, görev, envanter ve savaş prototipi

## Nasıl açılır?

1. [Godot 4.8 Standard](https://godotengine.org/download) indir (.NET sürümü değil).
2. Bu repoyu GitHub Desktop ile bilgisayarına klonla.
3. Godot'yu aç → **Import** → repo klasöründeki `project.godot` dosyasını seç.
4. Sağ üstteki ▶ (F5) ile çalıştır. **Kayı obasında** başlarsın.

### Ne var?
- **Oba:** otağlar, ocak ateşi, koyun sürüsü, atlar; konuşulabilen obadaşlar (Ertuğrul Bey, demirci, çoban, yaşlı alp).
- **Görev:** Ertuğrul Bey ile konuş → kuzeydeki haydut kampını temizle → ödülünü al. Arada haydutlar obaya baskın yapar.
- **Savaş:** saldırı, blok, yuvarlanma; obanın alpleri seninle savaşır (F ile peşinden gelirler).
- **Envanter:** 16 eşya (kaftanlar, gömlek, zırhlar, şalvarlar, çizme, başlıklar, kılıç, balta, kalkan, yay).
  Ölen düşmanlar ganimet torbası bırakır; eşyaların zırh/hasar değerleri savaşı etkiler.

### Kontroller

| Tuş | Eylem |
|---|---|
| WASD / Fare | Hareket / kamera |
| Sol tık | Saldır |
| Sağ tık (basılı) | Blok (önden gelen darbeyi büyük ölçüde keser) |
| Boşluk | Yuvarlan (yuvarlanırken darbe almazsın) |
| Shift / Alt | Koş / yürü |
| E | Konuş, ganimet al |
| I veya Tab | Envanter (eşyaya tıkla: kuşan, yuvaya tıkla: çıkar) |
| F | Obanın alpleri peşimden gelsin / beklesin |
| R | Yeniden başla |
| Esc | Fareyi serbest bırak |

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
