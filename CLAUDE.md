# The Ottoman — çalışma notları

- Godot **4.8** Standard, yalnızca GDScript. Statik tip ipuçları kullan (`var x: int`, `-> void`).
- Kullanıcıyla iletişim ve oyun içi metinler **Türkçe**; kod tanımlayıcıları İngilizce, yorumlar Türkçe.
- Doğrulama: `godot --headless --path . --import` ve `godot --headless --path . --quit-after 30`
  hatasız bitmeli.
- `.godot/` commitlenmez; `*.import` ve `*.uid` dosyaları commitlenir.
- Her harici varlık `docs/LISANSLAR.md`'ye eklenir. Tasarım kararları `docs/TASARIM.md`'de.
- Mimari: tüm karakterler tek ortak iskeleti paylaşır (bkz. `docs/TASARIM.md`).
- Otomatik oyun testi (görev + envanter + savaş + ganimet, ekran görüntüleriyle):
  `PLAYTEST_OUT=/tmp/pt xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tools/playtest.tscn`
  (Autoload'lar yalnızca sahne olarak çalıştırınca yüklenir; `--script` ile çalışmaz.)
- Görsel doğrulama (sanal ekran):
  `SHOT_SCENE=res://scenes/test/equipment_test.tscn SHOT_OUT=/tmp/x.png xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --script tools/screenshot.gd`
- Varlık araçları Blender'ın `bpy` modülüyle çalışır (`tools/*.py`, kullanım her dosyanın başında).
  Tripo çıktıları meshopt sıkıştırmalıdır; önce `gltf-transform copy` ile açılmalı.
