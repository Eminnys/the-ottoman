# The Ottoman — çalışma notları

- Godot **4.8** Standard, yalnızca GDScript. Statik tip ipuçları kullan (`var x: int`, `-> void`).
- Kullanıcıyla iletişim ve oyun içi metinler **Türkçe**; kod tanımlayıcıları İngilizce, yorumlar Türkçe.
- Doğrulama: `godot --headless --path . --import` ve `godot --headless --path . --quit-after 30`
  hatasız bitmeli.
- `.godot/` commitlenmez; `*.import` ve `*.uid` dosyaları commitlenir.
- Her harici varlık `docs/LISANSLAR.md`'ye eklenir. Tasarım kararları `docs/TASARIM.md`'de.
- Mimari: tüm karakterler tek ortak iskeleti paylaşır (bkz. `docs/TASARIM.md`).
