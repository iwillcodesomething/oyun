#!/usr/bin/env python3
"""A7-G: game/assets/cc0/tex altındaki PBR dokuların .import ayarları.
Çalışma anında oluşturulan malzemeler Godot'un "3D algılama"sını tetiklemez; bu yüzden
mipmap, VRAM sıkıştırma (ASTC/ETC2 telefonda) ve normal map ayarı elle yazılır.
Kullanım: python3 scripts/cc0_import_ayar.py  (sonra godot --import)"""
import pathlib, re, sys

kok = pathlib.Path(__file__).resolve().parent.parent / "game/assets/cc0/tex"
n = 0
for f in sorted(kok.rglob("*.jpg.import")):
    s = f.read_text()
    ayar = {"compress/mode": "2", "mipmaps/generate": "true", "detect_3d/compress_to": "0",
            "compress/normal_map": "1" if "_nor_gl_" in f.name else "2"}
    for k, v in ayar.items():
        s = re.sub(r"^%s=.*$" % re.escape(k), "%s=%s" % (k, v), s, flags=re.M)
    f.write_text(s)
    n += 1
print(f"{n} doku ayarlandı")
sys.exit(0 if n else 1)
