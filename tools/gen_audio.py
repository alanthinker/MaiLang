#!/usr/bin/env python3
"""生成可无缝循环的风声素材（FFT 整形噪声，天然首尾相接）。

用法： python tools/gen_audio.py
输出： audio/wind_bed.wav      风声底噪（低沉的风声 + 中频气流）
       audio/wheat_rustle.wav  麦叶沙沙声（高频，音量由程序随阵风强度调制）
"""
import os
import numpy as np
from scipy.io import wavfile

SR = 44100
DUR = 24.0
N = int(SR * DUR)


def shaped_noise(n, shape, seed):
    rng = np.random.default_rng(seed)
    spec = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1.0 / SR)
    spec *= shape(f)
    x = np.fft.irfft(spec, n)
    return x / (np.max(np.abs(x)) + 1e-9)


def envelope(n, rate_hz, seed):
    """周期性平滑随机包络，范围 0..1"""
    rng = np.random.default_rng(seed)
    spec = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1.0 / SR)
    spec *= np.exp(-(f / rate_hz) ** 2)
    e = np.fft.irfft(spec, n)
    e = (e - e.min()) / (e.max() - e.min() + 1e-9)
    return e


def band(f, lo, hi, soft=0.35):
    """对数频率上的平滑带通"""
    lf = np.log2(np.maximum(f, 1.0))
    a = 1.0 / (1.0 + np.exp(-(lf - np.log2(lo)) / soft))
    b = 1.0 / (1.0 + np.exp((lf - np.log2(hi)) / soft))
    return a * b


def stereo(make, peak=0.8):
    left = make(0)
    right = make(1)
    m = max(np.max(np.abs(left)), np.max(np.abs(right)))
    return np.stack([left, right], axis=1) * (peak / m)


def wind_bed(ch):
    low = shaped_noise(N, lambda f: band(f, 70, 520), 100 + ch)
    mid = shaped_noise(N, lambda f: band(f, 500, 1900), 200 + ch)
    e1 = envelope(N, 0.22, 300 + ch)
    e2 = envelope(N, 0.7, 400 + ch)
    return low * (0.55 + 0.45 * e1) + 0.55 * mid * (0.35 + 0.65 * e2) * (0.5 + 0.5 * e1)


def wheat_rustle(ch):
    hiss = shaped_noise(N, lambda f: band(f, 2400, 9000, 0.3), 500 + ch)
    swish = shaped_noise(N, lambda f: band(f, 900, 3200), 600 + ch)
    fast = envelope(N, 9.0, 700 + ch) ** 2.2
    slow = envelope(N, 0.6, 800 + ch)
    fine = envelope(N, 26.0, 900 + ch)
    return hiss * (0.25 + 0.75 * fast) * (0.45 + 0.55 * slow) + 0.5 * swish * (0.3 + 0.7 * fine) * (0.4 + 0.6 * slow)


def main():
    out_dir = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
    os.makedirs(out_dir, exist_ok=True)
    for name, fn in (("wind_bed", wind_bed), ("wheat_rustle", wheat_rustle)):
        data = stereo(fn)
        wavfile.write(os.path.join(out_dir, name + ".wav"), SR, (data * 32767).astype(np.int16))
        print("wrote", name + ".wav", data.shape)


if __name__ == "__main__":
    main()
