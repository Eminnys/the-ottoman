# The Ottoman

Osmanlı döneminde geçen, **yönet ve fethet** temalı bir aksiyon-strateji oyunu.
Kampanya haritasında ordunu yönet, şehir ve kaleleri fethet, savaşlara bizzat katıl.

- **Motor:** Godot 4.8 (Standard, GDScript)
- **Durum:** Erken geliştirme — oynanabilir savaş prototipi

## Nasıl açılır?

1. [Godot 4.8 Standard](https://godotengine.org/download) indir (.NET sürümü değil).
2. Bu repoyu GitHub Desktop ile bilgisayarına klonla.
3. Godot'yu aç → **Import** → repo klasöründeki `project.godot` dosyasını seç.
4. Sağ üstteki ▶ (F5) ile çalıştır. **Savaş prototipi** açılır: üç haydutu yen!

### Kontroller

| Tuş | Eylem |
|---|---|
| WASD | Hareket |
| Fare | Kamerayı çevir |
| Sol tık | Kılıçla saldır |
| Shift / Alt | Koş / yürü |
| Boşluk | Yuvarlan (yuvarlanırken darbe almazsın) |
| I | Ekipman paneli (giy/çıkar) |
| R | Yeniden başla |
| Esc | Fareyi serbest bırak |

Ekipman test sahnesi: `scenes/test/equipment_test.tscn` (sahneyi açıp F6).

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
