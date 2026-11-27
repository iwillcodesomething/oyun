#!/usr/bin/env python3
"""ÖFKE prototipi için yerel ve ücretsiz ses sentezi (model yok, GPU yok): çığlık, ateş çıtırtısı, patlama.
Kullanım: python3 tools/ses_sentez.py <çıkış_klasörü>   (wav üretir, ffmpeg ile ogg'a çevirir)
Tohumlu: aynı komut aynı sesleri üretir."""
import os
import subprocess
import sys
import wave

import numpy as np

SR = 44100
rng = np.random.default_rng(7)


def kaydet(ad: str, x: np.ndarray, klasor: str) -> None:
    x = x / (np.max(np.abs(x)) + 1e-9) * 0.9
    wav = os.path.join(klasor, ad + ".wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4",
                    os.path.join(klasor, ad + ".ogg")], check=True)
    os.remove(wav)


def rezonans(x: np.ndarray, f: float, bw: float) -> np.ndarray:
    """İki kutuplu rezonans filtresi (formant)."""
    r = np.exp(-np.pi * bw / SR)
    a1 = -2 * r * np.cos(2 * np.pi * f / SR)
    a2 = r * r
    y = np.zeros_like(x)
    y1 = y2 = 0.0
    for i in range(len(x)):
        v = x[i] - a1 * y1 - a2 * y2
        y[i] = v
        y2, y1 = y1, v
    return y


def ciglik(sure: float, f0: float, kadin: bool) -> np.ndarray:
    n = int(sure * SR)
    t = np.arange(n) / SR
    # perde: hızla yükselir, titrer, sonda düşer (panik)
    egri = f0 * (1.0 + 0.35 * np.minimum(t / 0.15, 1.0)) * (1.0 - 0.25 * np.maximum(0, t - sure * 0.7) / (sure * 0.3))
    vib = 1.0 + 0.04 * np.sin(2 * np.pi * rng.uniform(5.5, 8.0) * t) + 0.015 * rng.standard_normal(n).cumsum() / np.sqrt(n)
    faz = 2 * np.pi * np.cumsum(egri * vib) / SR
    # testere dişi kaynak (gırtlak) + nefes gürültüsü
    kaynak = 2 * ((faz / (2 * np.pi)) % 1.0) - 1.0
    kaynak += 0.35 * rng.standard_normal(n)
    # "AAA" ünlüsü formantları; kadında daha yüksek
    k = 1.18 if kadin else 1.0
    y = rezonans(kaynak, 850 * k, 110) * 1.0 + rezonans(kaynak, 1250 * k, 130) * 0.7 + rezonans(kaynak, 2900 * k, 220) * 0.35
    # sert kırılma (bağırma çatlaması)
    y = np.tanh(y / (np.std(y) + 1e-9) * 1.8)
    zarf = np.minimum(t / 0.04, 1.0) * np.minimum((sure - t) / 0.25, 1.0)
    return y * np.clip(zarf, 0, 1)


def ates(sure: float) -> np.ndarray:
    n = int(sure * SR)
    gur = rng.standard_normal(n)
    # alçak uğultu (yanma) + yüksek tıslama
    ugul = np.convolve(gur, np.ones(400) / 400, mode="same") * 6.0
    tis = gur - np.convolve(gur, np.ones(8) / 8, mode="same")
    x = ugul + 0.15 * tis
    # çıtırtılar: rastgele kısa tıklamalar
    for _ in range(int(sure * 38)):
        i = rng.integers(0, n - 800)
        L = rng.integers(60, 700)
        x[i:i + L] += rng.uniform(1.5, 4.0) * rng.standard_normal(L) * np.exp(-np.arange(L) / (L / 4))
    # döngü için uçları yumuşat
    f = int(0.05 * SR)
    x[:f] *= np.linspace(0, 1, f)
    x[-f:] *= np.linspace(1, 0, f)
    return x


def patlama(sure: float, derin: float) -> np.ndarray:
    n = int(sure * SR)
    t = np.arange(n) / SR
    gur = rng.standard_normal(n)
    alcak = np.convolve(gur, np.ones(int(60 * derin)) / (60 * derin), mode="same") * 10
    gumbur = np.sin(2 * np.pi * (55 / derin) * t * (1 - 0.4 * t / sure)) * 1.5
    x = np.tanh((alcak + gumbur + 0.4 * gur) * 1.2)
    x *= np.exp(-t / (0.22 * sure)) * 0.9 + 0.1 * np.exp(-t / (0.6 * sure))   # sönümleme doyumdan SONRA
    x[: int(0.004 * SR)] *= np.linspace(0, 1, int(0.004 * SR))
    return x


def main() -> None:
    klasor = sys.argv[1] if len(sys.argv) > 1 else "assets/sfx"
    os.makedirs(klasor, exist_ok=True)
    tanim = [("ciglik_1", 1.3, 380, False), ("ciglik_2", 1.6, 300, False), ("ciglik_3", 1.1, 520, True),
             ("ciglik_4", 1.8, 460, True), ("ciglik_5", 0.9, 330, False), ("ciglik_6", 1.4, 600, True)]
    for ad, s, f0, kadin in tanim:
        kaydet(ad, ciglik(s, f0, kadin), klasor)
    kaydet("ates_1", ates(4.0), klasor)
    kaydet("ates_2", ates(3.0), klasor)
    kaydet("patlama_1", patlama(2.2, 1.0), klasor)
    kaydet("patlama_2", patlama(3.0, 1.6), klasor)
    print("sesler hazır:", sorted(f for f in os.listdir(klasor) if f.startswith(("ciglik_", "ates_", "patlama_"))))


if __name__ == "__main__":
    main()
