"""Procedural multi-layered WAV sound generator for Umbrakar: Hollow (v0.60.0).

Uses /usr/bin/python3 + numpy + stdlib wave (no scipy required).
Generates 80 realistic 16-bit PCM Mono 44100 Hz WAV files under assets/audio/:
  - footsteps/ (24 files: earth, grass, stone, sand, wood, water x4 variations)
  - animals/   (22 files: pig, cow, sheep, chicken, rooster, chick, bear, dog, snake, parrot, rabbit, insect)
  - harvest/   (34 files: earth, wood, stone, ore, crystal hit/break + plant pick + blocked)

Also generates:
  - /tmp/umbrakar_v060_hoerprobe.mp3 (concatenated preview via ffmpeg)
  - blue Umbrakar waveform overview PNG at OUT_PNG (optional argv[1])
"""

import math
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

SR = 44100
REPO_ROOT = Path(__file__).resolve().parent.parent
AUDIO_ROOT = REPO_ROOT / "assets" / "audio"


# --- DSP helpers (pure NumPy, zero scipy dependency) ---
def _t(dur: float) -> np.ndarray:
    return np.linspace(0.0, dur, max(1, int(SR * dur)), endpoint=False, dtype=np.float64)


def _one_pole_lp(x: np.ndarray, cutoff_hz: float) -> np.ndarray:
    rc = 1.0 / (2.0 * math.pi * max(20.0, cutoff_hz))
    dt = 1.0 / SR
    a = dt / (rc + dt)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(x.shape[0]):
        acc += a * (x[i] - acc)
        y[i] = acc
    return y


def _one_pole_hp(x: np.ndarray, cutoff_hz: float) -> np.ndarray:
    return x - _one_pole_lp(x, cutoff_hz)


def _bandpass(x: np.ndarray, low_hz: float, high_hz: float) -> np.ndarray:
    return _one_pole_lp(_one_pole_hp(x, low_hz), high_hz)


def _biquad_bp(x: np.ndarray, f0: float, q: float = 2.0) -> np.ndarray:
    f0 = max(30.0, min(SR * 0.45, f0))
    w0 = 2.0 * math.pi * f0 / SR
    alpha = math.sin(w0) / (2.0 * max(0.2, q))
    b0 = alpha
    b1 = 0.0
    b2 = -alpha
    a0 = 1.0 + alpha
    a1 = -2.0 * math.cos(w0)
    a2 = 1.0 - alpha
    b0, b1, b2, a1, a2 = b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0
    y = np.empty_like(x)
    x1 = x2 = y1 = y2 = 0.0
    for i in range(x.shape[0]):
        xi = x[i]
        yi = b0 * xi + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1 = x1, xi
        y2, y1 = y1, yi
        y[i] = yi
    return y


def _pink_noise(n: int, rng: np.random.Generator) -> np.ndarray:
    # Fast spectral-shaped pink noise via FFT (1/sqrt(f))
    w = rng.standard_normal(n)
    spec = np.fft.rfft(w)
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)
    scale = 1.0 / np.sqrt(np.maximum(freqs, 20.0))
    scale[0] = 0.0
    p = np.fft.irfft(spec * scale, n=n)
    m = np.max(np.abs(p)) or 1.0
    return p / m


def _sine_sweep(t: np.ndarray, f_start: float, f_end: float) -> np.ndarray:
    phase = 2.0 * math.pi * (f_start * t + (f_end - f_start) * 0.5 * (t ** 2) / max(1e-6, t[-1]))
    return np.sin(phase)


def _env_ad(t: np.ndarray, attack: float, decay_rate: float) -> np.ndarray:
    a = np.clip(t / max(1e-4, attack), 0.0, 1.0)
    d = np.exp(-np.maximum(0.0, t - attack) * decay_rate)
    return a * d


def _fade_edges(x: np.ndarray, fade_ms: float = 4.0) -> np.ndarray:
    k = min(x.shape[0] // 4, max(8, int(SR * fade_ms / 1000.0)))
    y = x.copy()
    y[:k] *= np.linspace(0.0, 1.0, k)
    y[-k:] *= np.linspace(1.0, 0.0, k)
    return y


def _normalize(x: np.ndarray, target_db: float = -2.5) -> np.ndarray:
    x = np.nan_to_num(x, nan=0.0, posinf=0.0, neginf=0.0)
    x = _fade_edges(x, 4.0)
    peak = float(np.max(np.abs(x)))
    if peak < 1e-6:
        return x
    gain = (10.0 ** (target_db / 20.0)) / peak
    return np.clip(x * gain, -0.98, 0.98)


def _write_wav(path: Path, x: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = (np.clip(x, -1.0, 1.0) * 32767.0).astype("<i2")
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


# --- 1) Footsteps (24 WAVs) ---
def gen_footsteps(rng: np.random.Generator) -> dict:
    d = AUDIO_ROOT / "footsteps"
    out = {}
    for i in range(4):
        dur = 0.24 + rng.uniform(-0.02, 0.04)
        t = _t(dur)
        w = rng.standard_normal(t.shape[0])
        p = _pink_noise(t.shape[0], rng)

        # earth: light natural heel + soil crunch (no heavy sub-bass boom)
        thud = _bandpass(p, 160, 420) * _env_ad(t, 0.008, 30.0)
        grit = _bandpass(w, 900, 3600) * _env_ad(t, 0.012, 22.0)
        toe = _bandpass(p, 520, 1800) * np.exp(-((t - 0.10) / 0.036) ** 2)
        out[d / f"step_earth_0{i+1}.wav"] = _normalize(thud * 0.28 + grit * 0.52 + toe * 0.30, target_db=-11.0)

        # grass: gentle soft brush + crisp rustle
        thump_g = _bandpass(p, 180, 440) * _env_ad(t, 0.010, 32.0)
        rustle = _bandpass(w, 2200, 6200) * _env_ad(t, 0.016, 18.0)
        out[d / f"step_grass_0{i+1}.wav"] = _normalize(thump_g * 0.22 + rustle * 0.68, target_db=-11.5)

        # stone: crisp subtle sole tap
        clack = _biquad_bp(w, 1750 + rng.uniform(-160, 160), 4.0) * _env_ad(t, 0.002, 54.0)
        heel = _bandpass(p, 260, 720) * _env_ad(t, 0.003, 48.0)
        taps = _bandpass(w, 3200, 7000) * _env_ad(t, 0.002, 68.0)
        out[d / f"step_stone_0{i+1}.wav"] = _normalize(clack * 0.68 + heel * 0.28 + taps * 0.32, target_db=-11.0)

        # sand: soft dry granular hiss/crunch
        sand_c = _bandpass(w, 1350, 5200) * _env_ad(t, 0.022, 15.0)
        sand_l = _bandpass(p, 280, 900) * _env_ad(t, 0.016, 20.0)
        out[d / f"step_sand_0{i+1}.wav"] = _normalize(sand_c * 0.72 + sand_l * 0.24, target_db=-12.0)

        # wood: warm hollow plank tap (reduced low boom)
        wood_r1 = _biquad_bp(w, 260 + rng.uniform(-25, 25), 5.0) * _env_ad(t, 0.003, 36.0)
        wood_r2 = _bandpass(p, 190, 520) * _env_ad(t, 0.003, 32.0)
        wood_t = _bandpass(w, 950, 2600) * _env_ad(t, 0.002, 46.0)
        out[d / f"step_wood_0{i+1}.wav"] = _normalize(wood_r1 * 0.48 + wood_r2 * 0.30 + wood_t * 0.34, target_db=-11.0)

        # water: soft splashy bandpass bursts
        tw = _t(0.30)
        ww = rng.standard_normal(tw.shape[0])
        splash = _bandpass(ww, 750, 4800) * _env_ad(tw, 0.014, 12.5)
        bloop = _sine_sweep(tw, 340 + rng.uniform(-30, 40), 660) * np.exp(-((tw - 0.09) / 0.032) ** 2)
        out[d / f"step_water_0{i+1}.wav"] = _normalize(splash * 0.72 + bloop * 0.14, target_db=-10.5)
    return out


# --- 2) Animals (22 WAVs) ---
def gen_animals(rng: np.random.Generator) -> dict:
    d = AUDIO_ROOT / "animals"
    out = {}

    # Pig (grunt / oink x3)
    for i in range(3):
        t = _t(0.36 + i * 0.06)
        f0 = 115 + rng.uniform(-10, 14) + 55 * np.sin(np.pi * t / t[-1])
        saw = 2.0 * (np.cumsum(f0 / SR) % 1.0) - 1.0
        flutter = 0.65 + 0.35 * np.sin(2.0 * math.pi * (28 + i * 5) * t)
        grunt = (_biquad_bp(saw, 440.0 + i * 45.0, 2.8) + 0.45 * _biquad_bp(saw, 980.0, 3.2)) * flutter
        env = np.sin(np.pi * t / t[-1]) ** 0.7
        out[d / f"animal_pig_0{i+1}.wav"] = _normalize(grunt * env + 0.12 * _bandpass(rng.standard_normal(t.shape[0]), 250, 1100) * env)

    # Cow (resonant moo x3)
    for i in range(3):
        dur = 0.95 + i * 0.12
        t = _t(dur)
        u = t / dur
        f0 = 108.0 + 34.0 * np.sin(np.pi * u) - 16.0 * u + rng.uniform(-6, 6)
        ph = 2.0 * math.pi * np.cumsum(f0 / SR)
        src = np.sin(ph) + 0.55 * np.sin(2 * ph) + 0.30 * np.sin(3 * ph) + 0.16 * np.sin(4 * ph)
        moo = _biquad_bp(src, 380.0 + i * 30.0, 1.8) + 0.4 * _biquad_bp(src, 780.0, 2.2)
        env = np.clip(u / 0.14, 0.0, 1.0) * np.clip((1.0 - u) / 0.25, 0.0, 1.0)
        out[d / f"animal_cow_0{i+1}.wav"] = _normalize(moo * env)

    # Sheep (vibrato bleat x3)
    for i in range(3):
        dur = 0.65 + i * 0.08
        t = _t(dur)
        u = t / dur
        f0 = 260 + rng.uniform(-18, 22) + 28 * np.sin(2 * math.pi * 22 * t)
        ph = 2.0 * math.pi * np.cumsum(f0 / SR)
        src = np.sin(ph) + 0.6 * np.sin(2 * ph) + 0.35 * np.sin(3 * ph)
        vib = 0.58 + 0.42 * np.sin(2 * math.pi * 22 * t)
        bleat = (_biquad_bp(src, 820, 2.6) + 0.45 * _biquad_bp(src, 1650, 3.0)) * vib
        env = np.clip(u / 0.08, 0.0, 1.0) * np.clip((1.0 - u) / 0.22, 0.0, 1.0)
        out[d / f"animal_sheep_0{i+1}.wav"] = _normalize(bleat * env)

    # Chicken (cluck x3)
    for i in range(3):
        t = _t(0.42)
        sig = np.zeros_like(t)
        for k in range(2 + (i % 2)):
            st = k * 0.13 + rng.uniform(0.0, 0.02)
            loc = np.maximum(0.0, t - st)
            mask = (t >= st) & (t < st + 0.09)
            f0 = 580 + 260 * np.exp(-loc * 38.0) + rng.uniform(-40, 40)
            ph = 2 * math.pi * np.cumsum(f0 / SR)
            sig += mask * (np.sin(ph) + 0.4 * np.sin(2 * ph)) * _env_ad(loc, 0.004, 34.0)
        out[d / f"animal_chicken_0{i+1}.wav"] = _normalize(_biquad_bp(sig, 1150, 2.2))

    # Rooster crow
    t = _t(1.15)
    u = t / 1.15
    f0 = np.interp(u, [0.0, 0.12, 0.24, 0.45, 0.65, 1.0], [520, 740, 680, 960, 880, 560])
    ph = 2 * math.pi * np.cumsum(f0 / SR)
    src = np.sin(ph) + 0.55 * np.sin(2 * ph) + 0.3 * np.sin(3 * ph)
    env = np.clip(u / 0.06, 0.0, 1.0) * np.clip((1.0 - u) / 0.18, 0.0, 1.0)
    out[d / "animal_rooster_01.wav"] = _normalize(_biquad_bp(src, 1450, 2.0) * env)

    # Chick peep x2
    for i in range(2):
        t = _t(0.28)
        sig = np.zeros_like(t)
        for st in (0.01, 0.14):
            loc = np.maximum(0.0, t - st)
            mask = (t >= st) & (t < st + 0.09)
            sig += mask * _sine_sweep(loc, 2900 + i * 200, 3900 + i * 180) * _env_ad(loc, 0.005, 34.0)
        out[d / f"animal_chick_0{i+1}.wav"] = _normalize(sig)

    # Bear growl x2
    for i in range(2):
        t = _t(0.72 + i * 0.16)
        u = t / t[-1]
        f0 = 72 + rng.uniform(-6, 8) + 22 * np.sin(np.pi * u)
        saw = 2.0 * (np.cumsum(f0 / SR) % 1.0) - 1.0
        rasp = _bandpass(rng.standard_normal(t.shape[0]), 160, 780)
        env = np.clip(u / 0.12, 0.0, 1.0) * np.clip((1.0 - u) / 0.28, 0.0, 1.0)
        out[d / f"animal_bear_0{i+1}.wav"] = _normalize((_one_pole_lp(saw, 420) * 0.72 + rasp * 0.45) * env)

    # Dog / husky / fox bark x2
    for i in range(2):
        t = _t(0.28)
        u = t / 0.28
        f0 = 360 + 210 * np.exp(-t * 16.0) + i * 70
        ph = 2 * math.pi * np.cumsum(f0 / SR)
        src = np.sin(ph) + 0.55 * np.sin(2 * ph) + 0.35 * _bandpass(rng.standard_normal(t.shape[0]), 700, 2600)
        env = _env_ad(t, 0.008, 12.5) * np.clip((1.0 - u) / 0.2, 0.0, 1.0)
        out[d / f"animal_dog_0{i+1}.wav"] = _normalize(_biquad_bp(src, 860, 1.8) * env)

    # Snake hiss x2
    for i in range(2):
        t = _t(0.55 + i * 0.15)
        u = t / t[-1]
        hiss = _bandpass(rng.standard_normal(t.shape[0]), 3800, 8200)
        env = np.clip(u / 0.10, 0.0, 1.0) * np.clip((1.0 - u) / 0.35, 0.0, 1.0)
        out[d / f"animal_snake_0{i+1}.wav"] = _normalize(hiss * env)

    # Parrot squawk x2
    for i in range(2):
        t = _t(0.32)
        u = t / 0.32
        f0 = 1350 + 620 * np.sin(np.pi * u) + 120 * np.sin(2 * math.pi * 24 * t) + i * 180
        ph = 2 * math.pi * np.cumsum(f0 / SR)
        out[d / f"animal_parrot_0{i+1}.wav"] = _normalize((np.sin(ph) + 0.4 * np.sin(2 * ph)) * _env_ad(t, 0.012, 9.0))

    # Rabbit soft squeak/rustle x2
    for i in range(2):
        t = _t(0.22)
        sq = _sine_sweep(t, 1650 + i * 240, 2350 + i * 180) * _env_ad(t, 0.008, 22.0)
        ru = _bandpass(rng.standard_normal(t.shape[0]), 1800, 4800) * _env_ad(t, 0.01, 18.0)
        out[d / f"animal_rabbit_0{i+1}.wav"] = _normalize(sq * 0.55 + ru * 0.45)

    # Insect buzz
    t = _t(0.45)
    u = t / 0.45
    ph = 2 * math.pi * np.cumsum((185 + 22 * np.sin(2 * math.pi * 7 * t)) / SR)
    buzz = (np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.3 * np.sin(3 * ph)) * np.sin(np.pi * u)
    out[d / "animal_insect_01.wav"] = _normalize(_biquad_bp(buzz, 540, 1.8))

    return out


# --- 3) Element Harvesting (34 WAVs) ---
def gen_harvest(rng: np.random.Generator) -> dict:
    d = AUDIO_ROOT / "harvest"
    out = {}

    # earth (dig hit x3, break x2)
    for i in range(3):
        t = _t(0.28)
        w = rng.standard_normal(t.shape[0])
        thud = _sine_sweep(t, 145 + rng.uniform(-12, 12), 52) * _env_ad(t, 0.005, 24.0)
        scrape = _bandpass(w, 600, 2800) * _env_ad(t, 0.016, 15.0)
        out[d / f"harvest_earth_hit_0{i+1}.wav"] = _normalize(thud * 0.72 + scrape * 0.52)
    for i in range(2):
        t = _t(0.44)
        w = rng.standard_normal(t.shape[0])
        crumble = _bandpass(w, 420, 3200) * _env_ad(t, 0.012, 8.5)
        thud = _sine_sweep(t, 120, 44) * _env_ad(t, 0.008, 16.0)
        out[d / f"harvest_earth_break_0{i+1}.wav"] = _normalize(crumble * 0.75 + thud * 0.55)

    # wood (chop hit x3, break/fell x2)
    for i in range(3):
        t = _t(0.24)
        w = rng.standard_normal(t.shape[0])
        knock = _biquad_bp(w, 340 + rng.uniform(-40, 40), 4.5) * _env_ad(t, 0.002, 28.0)
        body = _sine_sweep(t, 210 + rng.uniform(-18, 18), 96) * _env_ad(t, 0.002, 32.0)
        snap = _bandpass(w, 1200, 3800) * _env_ad(t, 0.002, 48.0)
        out[d / f"harvest_wood_hit_0{i+1}.wav"] = _normalize(knock * 0.75 + body * 0.65 + snap * 0.35)
    for i in range(2):
        t = _t(0.75)
        w = rng.standard_normal(t.shape[0])
        crack = _bandpass(w, 700, 4200) * _env_ad(t, 0.004, 14.0)
        fall = _sine_sweep(t, 130, 42) * np.exp(-((t - 0.34) / 0.14) ** 2)
        splinter = _bandpass(w, 1100, 3600) * np.exp(-((t - 0.18) / 0.08) ** 2)
        out[d / f"harvest_wood_break_0{i+1}.wav"] = _normalize(crack * 0.65 + splinter * 0.45 + fall * 0.80)

    # stone (pickaxe hit x3, break x2)
    for i in range(3):
        t = _t(0.26)
        w = rng.standard_normal(t.shape[0])
        clink = _sine_sweep(t, 2450 + rng.uniform(-180, 180), 2100) * _env_ad(t, 0.001, 34.0)
        chip = _bandpass(w, 1400, 5800) * _env_ad(t, 0.003, 38.0)
        thud = _sine_sweep(t, 190, 75) * _env_ad(t, 0.002, 36.0)
        out[d / f"harvest_stone_hit_0{i+1}.wav"] = _normalize(clink * 0.48 + chip * 0.62 + thud * 0.55)
    for i in range(2):
        t = _t(0.55)
        w = rng.standard_normal(t.shape[0])
        shatter = _bandpass(w, 900, 6200) * _env_ad(t, 0.004, 9.5)
        rumble = _one_pole_lp(w, 260) * _env_ad(t, 0.008, 12.0)
        out[d / f"harvest_stone_break_0{i+1}.wav"] = _normalize(shatter * 0.72 + rumble * 0.62)

    # ore (metallic ring hit x3, break x2)
    for i in range(3):
        t = _t(0.38)
        w = rng.standard_normal(t.shape[0])
        ring = (np.sin(2 * math.pi * (1620 + i * 90) * t) + 0.6 * np.sin(2 * math.pi * (2430 + i * 110) * t)) * _env_ad(t, 0.001, 14.0)
        hit = _bandpass(w, 900, 4800) * _env_ad(t, 0.002, 40.0)
        out[d / f"harvest_ore_hit_0{i+1}.wav"] = _normalize(ring * 0.62 + hit * 0.52)
    for i in range(2):
        t = _t(0.62)
        w = rng.standard_normal(t.shape[0])
        ring = (np.sin(2 * math.pi * (1380 + i * 120) * t) + 0.7 * np.sin(2 * math.pi * 2070 * t) + 0.4 * np.sin(2 * math.pi * 3100 * t)) * _env_ad(t, 0.002, 7.5)
        shat = _bandpass(w, 1200, 6400) * _env_ad(t, 0.004, 10.5)
        out[d / f"harvest_ore_break_0{i+1}.wav"] = _normalize(ring * 0.68 + shat * 0.58)

    # crystal (chime hit x3, break x2)
    for i in range(3):
        t = _t(0.45)
        f = 2200 + i * 260
        chime = (np.sin(2 * math.pi * f * t) + 0.5 * np.sin(2 * math.pi * f * 1.5 * t) + 0.3 * np.sin(2 * math.pi * f * 2.2 * t)) * _env_ad(t, 0.002, 11.0)
        out[d / f"harvest_crystal_hit_0{i+1}.wav"] = _normalize(chime)
    for i in range(2):
        t = _t(0.72)
        sig = np.zeros_like(t)
        for k in range(5):
            st = k * 0.055 + rng.uniform(0.0, 0.02)
            loc = np.maximum(0.0, t - st)
            f = 2100 + k * 420 + i * 180
            sig += (t >= st) * np.sin(2 * math.pi * f * loc) * _env_ad(loc, 0.002, 10.5)
        sp = _bandpass(rng.standard_normal(t.shape[0]), 3400, 8800) * _env_ad(t, 0.005, 8.0)
        out[d / f"harvest_crystal_break_0{i+1}.wav"] = _normalize(sig * 0.65 + sp * 0.38)

    # plant pick x3
    for i in range(3):
        t = _t(0.20)
        w = rng.standard_normal(t.shape[0])
        snap = _bandpass(w, 1800, 5600) * _env_ad(t, 0.004, 28.0)
        pop = _sine_sweep(t, 520 + i * 40, 220) * _env_ad(t, 0.002, 48.0)
        out[d / f"harvest_plant_pick_0{i+1}.wav"] = _normalize(snap * 0.65 + pop * 0.38)

    # blocked (Vorgrath monolith / protected building)
    t = _t(0.26)
    dull = (np.sin(2 * math.pi * 320 * t) + 0.45 * np.sin(2 * math.pi * 485 * t)) * _env_ad(t, 0.002, 22.0)
    out[d / "harvest_blocked_01.wav"] = _normalize(dull)

    return out


def _render_waveform_png(samples_map: dict, out_png: Path) -> None:
    from PIL import Image, ImageDraw

    keys = [
        ("Erde Schritt", AUDIO_ROOT / "footsteps" / "step_earth_01.wav"),
        ("Gras Schritt", AUDIO_ROOT / "footsteps" / "step_grass_01.wav"),
        ("Stein Schritt", AUDIO_ROOT / "footsteps" / "step_stone_01.wav"),
        ("Schwein (Grunzen)", AUDIO_ROOT / "animals" / "animal_pig_01.wav"),
        ("Kuh (Muhen)", AUDIO_ROOT / "animals" / "animal_cow_01.wav"),
        ("Schaf (Bloecken)", AUDIO_ROOT / "animals" / "animal_sheep_01.wav"),
        ("Huhn (Gackern)", AUDIO_ROOT / "animals" / "animal_chicken_01.wav"),
        ("Baer (Knurren)", AUDIO_ROOT / "animals" / "animal_bear_01.wav"),
        ("Erde abbauen", AUDIO_ROOT / "harvest" / "harvest_earth_hit_01.wav"),
        ("Holz hacken", AUDIO_ROOT / "harvest" / "harvest_wood_hit_01.wav"),
        ("Stein abbauen", AUDIO_ROOT / "harvest" / "harvest_stone_hit_01.wav"),
        ("Kristall abbauen", AUDIO_ROOT / "harvest" / "harvest_crystal_break_01.wav"),
    ]
    W, H = 1280, 720
    img = Image.new("RGB", (W, H), (11, 37, 69))  # Deep Navy #0B2545
    dr = ImageDraw.Draw(img)
    dr.rectangle([0, 0, W, 52], fill=(22, 58, 95))
    dr.text((24, 18), "Umbrakar: Hollow v0.60.0 - Audio-Wellenformen (80 WAV-Dateien, 44.1 kHz Mono 16-bit)", fill=(230, 244, 255))

    cols, rows = 3, 4
    cw, ch = (W - 60) // cols, (H - 80) // rows
    for idx, (label, p) in enumerate(keys):
        x_arr = samples_map.get(p)
        if x_arr is None:
            continue
        r, c = divmod(idx, cols)
        x0 = 24 + c * (cw + 6)
        y0 = 66 + r * (ch + 6)
        x1, y1 = x0 + cw - 8, y0 + ch - 10
        dr.rounded_rectangle([x0, y0, x1, y1], radius=6, fill=(22, 58, 95), outline=(46, 134, 222), width=2)
        dr.text((x0 + 10, y0 + 8), f"{label} ({x_arr.shape[0]/SR:.2f}s)", fill=(230, 244, 255))
        mid_y = (y0 + 30 + y1 - 8) // 2
        amp = max(12, (y1 - y0 - 44) // 2)
        pw = max(10, x1 - x0 - 20)
        for px in range(pw):
            a = int(px * x_arr.shape[0] / pw)
            b = max(a + 1, int((px + 1) * x_arr.shape[0] / pw))
            seg = x_arr[a:b]
            hi = int(np.max(seg) * amp)
            lo = int(np.min(seg) * amp)
            dr.line([(x0 + 10 + px, mid_y - hi), (x0 + 10 + px, mid_y - lo)], fill=(46, 134, 222), width=1)
    out_png.parent.mkdir(parents=True, exist_ok=True)
    img.save(str(out_png))
    print(f"[WAVEFORM] Saved {out_png}")


def _build_mp3_preview(out_mp3: Path) -> None:
    order = [
        AUDIO_ROOT / "footsteps" / "step_earth_01.wav",
        AUDIO_ROOT / "footsteps" / "step_earth_02.wav",
        AUDIO_ROOT / "footsteps" / "step_grass_01.wav",
        AUDIO_ROOT / "footsteps" / "step_stone_01.wav",
        AUDIO_ROOT / "footsteps" / "step_sand_01.wav",
        AUDIO_ROOT / "footsteps" / "step_wood_01.wav",
        AUDIO_ROOT / "footsteps" / "step_water_01.wav",
        AUDIO_ROOT / "animals" / "animal_pig_01.wav",
        AUDIO_ROOT / "animals" / "animal_cow_01.wav",
        AUDIO_ROOT / "animals" / "animal_sheep_01.wav",
        AUDIO_ROOT / "animals" / "animal_chicken_01.wav",
        AUDIO_ROOT / "animals" / "animal_rooster_01.wav",
        AUDIO_ROOT / "animals" / "animal_chick_01.wav",
        AUDIO_ROOT / "animals" / "animal_bear_01.wav",
        AUDIO_ROOT / "animals" / "animal_dog_01.wav",
        AUDIO_ROOT / "animals" / "animal_snake_01.wav",
        AUDIO_ROOT / "animals" / "animal_parrot_01.wav",
        AUDIO_ROOT / "harvest" / "harvest_earth_hit_01.wav",
        AUDIO_ROOT / "harvest" / "harvest_earth_break_01.wav",
        AUDIO_ROOT / "harvest" / "harvest_wood_hit_01.wav",
        AUDIO_ROOT / "harvest" / "harvest_wood_break_01.wav",
        AUDIO_ROOT / "harvest" / "harvest_stone_hit_01.wav",
        AUDIO_ROOT / "harvest" / "harvest_stone_break_01.wav",
        AUDIO_ROOT / "harvest" / "harvest_ore_hit_01.wav",
        AUDIO_ROOT / "harvest" / "harvest_crystal_break_01.wav",
        AUDIO_ROOT / "harvest" / "harvest_plant_pick_01.wav",
    ]
    gap = np.zeros(int(SR * 0.28), dtype=np.float64)
    chunks = []
    for p in order:
        with wave.open(str(p), "rb") as wf:
            raw = np.frombuffer(wf.readframes(wf.getnframes()), dtype="<i2").astype(np.float64) / 32767.0
        chunks.append(raw)
        chunks.append(gap)
    full = np.concatenate(chunks)
    tmp_wav = Path("/tmp/umbrakar_v060_hoerprobe.wav")
    _write_wav(tmp_wav, full)
    subprocess.run(["ffmpeg", "-y", "-i", str(tmp_wav), "-b:a", "128k", str(out_mp3)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print(f"[MP3] Saved {out_mp3} ({out_mp3.stat().st_size} B, {full.shape[0]/SR:.1f}s)")


def main() -> None:
    rng = np.random.default_rng(20261228)
    all_samples = {}
    all_samples.update(gen_footsteps(rng))
    all_samples.update(gen_animals(rng))
    all_samples.update(gen_harvest(rng))
    for path, arr in sorted(all_samples.items()):
        _write_wav(path, arr)
    print(f"[DONE] Generated {len(all_samples)} WAV files under {AUDIO_ROOT}")
    _build_mp3_preview(Path("/tmp/umbrakar_v060_hoerprobe.mp3"))
    if len(sys.argv) > 1:
        _render_waveform_png(all_samples, Path(sys.argv[1]))


if __name__ == "__main__":
    main()
