# SON İZ

Android için 3B macera oyunu (Godot 4.3). Her `main` push'unda GitHub Actions APK üretir:
**Releases → "SON İZ - son sürüm" → son-iz.apk**

- `scripts/gfx.gd` — İstanbul sokağı (menü arka planı + serbest dolaşma)
- `scripts/menu.gd`, `settings.gd`, `skin.gd`, `ui.gd`, `minimap.gd` — arayüz
- `scripts/level1.gd`, `intro.gd`, `duel.gd` — oynanış prototipi (geçici görseller)
- `tools/fetch_assets.py` — Poly Haven'dan ücretsiz CC0 doku/model/HDRI indirir (derleme sırasında)
- `tools/fix_ear.py` — avatar GLB onarımı

Dokular ve modeller: [Poly Haven](https://polyhaven.com) (CC0). Yazı tipi: Vazirmatn (OFL).
