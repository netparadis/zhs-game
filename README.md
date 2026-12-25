# SON İZ

Android için 3B macera oyunu (Godot 4.3). Her `main` push'unda GitHub Actions APK üretir:
**Releases → "SON İZ - son sürüm" → son-iz.apk**

- `scripts/city.gd`, `stage1.gd` — şehir kurucu ve Bölüm 1 (İstanbul)
- `scripts/comic.gd`, `comic_stage.gd` — çizgi roman açılışı
- `tools/fetch_audio.py` — OpenGameArt'tan ücretsiz müzik/ses indirir (CC0 / CC-BY); krediler oyunda Ayarlar ekranında
- `scripts/menu.gd`, `settings.gd`, `skin.gd`, `ui.gd`, `minimap.gd` — arayüz
- `scripts/duel.gd` — patron düellosu
- `tools/fetch_assets.py` — Poly Haven'dan ücretsiz CC0 doku/model/HDRI indirir (derleme sırasında)
- `tools/fix_ear.py` — avatar GLB onarımı

Dokular ve modeller: [Poly Haven](https://polyhaven.com) (CC0). Yazı tipi: Vazirmatn (OFL).
