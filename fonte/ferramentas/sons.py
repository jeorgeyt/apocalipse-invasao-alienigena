"""Sintetiza todos os sons e musicas do jogo (originais).  python sons.py [nome ...]"""
import numpy as np, subprocess, sys, os
from concurrent.futures import ThreadPoolExecutor
OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/audio")); SR = 44100
S = {}
def som(f): S[f.__name__] = f; return f
def tempo(d): return np.arange(int(d * SR)) / SR
def R(s): return np.random.default_rng(s)
def banda(n, lo, hi, seed, beta=0., x=None):
    """ruido filtrado periodico (emenda perfeita em loop)"""
    x = R(seed).standard_normal(n) if x is None else x; f = np.fft.rfftfreq(n, 1 / SR); f[0] = 1
    a = f**(-beta) / (1 + (lo / f)**4) / (1 + (f / hi)**4); y = np.fft.irfft(np.fft.rfft(x) * a, n); return y / (np.abs(y).std() * 3 + 1e-9)
def env(t, a, d): return np.minimum(t / a, 1) * np.exp(-np.maximum(t - a, 0) / d)
def poe(y, x, i, g=1.):
    i = int(i); m = min(len(x), len(y) - i)
    if m > 0: y[i:i + m] += x[:m] * g
def poe_loop(y, x, i, g=1.): np.add.at(y, (int(i) + np.arange(len(x))) % len(y), x * g)
def eco(x, seg, fb=.5, seed=0, hi=3500):
    n = len(x) + int(seg * SR); t = np.arange(int(seg * SR)) / SR; ir = R(seed).standard_normal(len(t)) * np.exp(-t * 6 / seg); ir = np.fft.irfft(np.fft.rfft(ir) / (1 + (np.fft.rfftfreq(len(t), 1 / SR) / hi)**2), len(t)); ir /= np.sqrt((ir**2).sum())
    N = 2**int(np.ceil(np.log2(n))); w = np.fft.irfft(np.fft.rfft(x, N) * np.fft.rfft(ir, N), N)[:n]; w[:len(x)] = x + w[:len(x)] * fb if fb < 9 else w[:len(x)]; w[len(x):] *= fb; return w
def grava(nome, y, pico=.9):
    y = np.asarray(y, np.float32); y = y / (np.abs(y).max() + 1e-9) * pico; c = 1 if y.ndim == 1 else 2
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(c), "-i", "-", "-c:a", "libvorbis", "-q:a", "5", os.path.join(OUT, nome + ".ogg")], input=y.tobytes(), check=True)

def gotas(y, n, seed, f0, f1, d, g):
    r = R(seed)
    for _ in range(n): t = tempo(d * 4); f = r.uniform(f0, f1); poe_loop(y, np.sin(2 * np.pi * f * t * (1 + t * 3)) * np.exp(-t / d) * r.uniform(.1, 1)**2, r.integers(len(y)), g)
@som
def chuva_fora():
    n = 12 * SR; y = np.stack([banda(n, 500, 9000, s, .35) * .5 + banda(n, 120, 700, s + 5, .5) * .25 for s in (1, 2)], 1)
    for c in (0, 1): z = np.zeros(n); gotas(z, 2600, 10 + c, 900, 5000, .004, .5); y[:, c] += z
    grava("chuva_fora", y, .6)
@som
def chuva_telhado():
    n = 12 * SR; y = np.stack([banda(n, 90, 1500, s, .6) * .6 for s in (3, 4)], 1)
    for c in (0, 1): z = np.zeros(n); gotas(z, 1500, 20 + c, 250, 900, .012, .55); y[:, c] += z
    grava("chuva_telhado", y, .6)
@som
def vento():
    n = 16 * SR; t = np.arange(n) / n * 2 * np.pi; y = []
    for s in (5, 6): a = banda(n, 90, 420, s, .3); b = banda(n, 500, 900, s + 9, 0); y.append(a * (.55 + .3 * np.sin(t * 2 + s) + .15 * np.sin(t * 5)) + b * .25 * np.clip(np.sin(t * 3 + s), 0, 1)**2)
    grava("vento", np.stack(y, 1), .6)
def trovao(k):
    n = 7 * SR; t = tempo(7); r = R(30 + k); e = sum(np.exp(-((t - c) / w)**2) * g for c, w, g in [(r.uniform(.1, 3.5), r.uniform(.12, .6), r.uniform(.3, 1)) for _ in range(9)]) * np.exp(-t / 2.6)
    y = banda(n, 24, 130, 40 + k, .5) * e + banda(n, 150, 2500, 50 + k, .6) * np.exp(-t / .35) * (.8 if k == 1 else .15) * (t > .05); return np.tanh(y * 1.4) * np.minimum(1, (7 - t) * 2)
@som
def trovoes(): [grava(f"trovao{k}", trovao(k)) for k in (1, 2, 3)]
@som
def goteiras():
    for k in (1, 2, 3): t = tempo(.4); f = 750 + k * 170; y = np.sin(2 * np.pi * (f * t + 900 * t**2)) * env(t, .002, .035) + .4 * np.sin(2 * np.pi * (f * 1.9) * t) * env(np.maximum(t - .05, 0), .003, .02); grava(f"goteira{k}", eco(y, .5, .3, k), .7)
@som
def passos():
    for k in range(1, 5):
        r = R(60 + k); t = tempo(.35); n = len(t)
        y = np.sin(2 * np.pi * r.uniform(75, 100) * t * np.exp(-t * 3)) * env(t, .003, .04) + banda(n, 200, 1400, 70 + k, .3) * env(t, .002, .02) * .5 + banda(n, 300, 1200, 75 + k, .3) * env(np.maximum(t - .09, 0), .01, .025) * .25; grava(f"passo_madeira{k}", eco(y, .3, .25, k), .7)
        y = np.sin(2 * np.pi * r.uniform(110, 140) * t) * env(t, .002, .02) + banda(n, 900, 5000, 80 + k) * env(t, .001, .012) * .6 + banda(n, 1500, 5000, 85 + k) * env(np.maximum(t - .08, 0), .005, .02) * .25; grava(f"passo_piso{k}", eco(y, .4, .3, k), .7)
        t = tempo(.5); n = len(t); y = banda(n, 150, 900, 90 + k, .4) * env(t, .02, .07) + banda(n, 900, 4000, 95 + k, .3) * env(np.maximum(t - .12, 0), .05, .06) * .8 * (1 + .8 * np.sin(2 * np.pi * r.uniform(25, 40) * t)); grava(f"passo_lama{k}", y, .7)
def rangido(d, f0, f1, seed):
    t = tempo(d); f = (f0 + (f1 - f0) * t / d) * (1 + .06 * banda(len(t), 1, 9, seed)); ph = np.cumsum(f) / SR; p = (ph % 1 < .12) * 1.; y = sum(banda(len(t), c * .9, c * 1.1, 0, 0, p) * g for c, g in ((620, 1), (1150, .7), (2300, .35))); return y * np.sin(np.pi * t / d)**.6
def baque(f, seed, d=.09): t = tempo(.6); return np.sin(2 * np.pi * f * t * np.exp(-t * 2)) * env(t, .002, d) + banda(len(t), 150, 1800, seed, .4) * env(t, .001, .03) * .8
@som
def portas():
    y = np.zeros(int(1.7 * SR)); poe(y, rangido(1.3, 38, 60, 1), .15 * SR, .35); poe(y, baque(420, 2, .012), 0, .4); grava("porta_abre", eco(y, .5, .25), .7)
    y = np.zeros(int(1.5 * SR)); poe(y, rangido(.6, 62, 40, 3), 0, .28); poe(y, baque(78, 4), .62 * SR, 1.); poe(y, baque(500, 5, .01), .7 * SR, .4); grava("porta_fecha", eco(y, .7, .35), .85)
    y = np.zeros(int(1.2 * SR)); t = tempo(.55); poe(y, banda(len(t), 300, 2200, 6, .3) * np.sin(np.pi * t / .55), 0, .4); poe(y, baque(150, 7, .05), .52 * SR, 1.); grava("janela", eco(y, .4, .3), .8)
@som
def gavetas():
    for nome, i, (a, b) in (("gaveta_abre", 0, (0, .45)), ("gaveta_fecha", 1, (0, .36))): y = np.zeros(int(.9 * SR)); t = tempo(.42); poe(y, banda(len(t), 180, 1500, 8 + i, .4) * np.sin(np.pi * t / .42)**.7, 0, .5); poe(y, baque(130 - i * 20, 10 + i, .04), b * SR, .5 + i * .5); grava(nome, eco(y, .25, .25), .6)
@som
def miudos():
    t = tempo(.55); n = len(t); r = R(11); e = sum(np.exp(-((t - r.uniform(.03, .45)) / r.uniform(.008, .04))**2) * r.uniform(.3, 1) for _ in range(14)); grava("papel", banda(n, 1800, 9000, 12) * e, .45)
    y = np.zeros(int(.2 * SR)); poe(y, baque(1500, 13, .004), 0); poe(y, baque(900, 14, .005), .03 * SR, .7); grava("interruptor", y, .6)
    y = np.zeros(int(1.6 * SR)); [poe(y, rangido(.4, 90 + k * 14, 120 + k * 14, 15 + k), k * .45 * SR, .6) for k in range(3)]; grava("registro", y, .5)
    t = tempo(1.2); y = sum(np.sin(2 * np.pi * f * t) * np.exp(-t / d) * g for f, d, g in ((310, .25, 1), (742, .2, .7), (1311, .13, .5), (2204, .08, .4))) * np.minimum(t / .002, 1); grava("balde", eco(y, .5, .3), .6)
    t = tempo(2.6); f = 55 * np.exp(-t * .9) + 22; y = np.tanh(np.sin(2 * np.pi * np.cumsum(f) / SR) * 2) * np.exp(-t / 1.) + banda(len(t), 2000, 8000, 16) * env(t, .001, .03) * 1.2; grava("queda_luz", eco(y, 1.2, .3), .85)
    t = tempo(1.0); y = np.zeros(SR); [poe(y, np.sin(2 * np.pi * 52 * tempo(.25) * np.exp(-tempo(.25) * 4)) * env(tempo(.25), .008, .06), c * SR, g) for c, g in ((0, 1), (.27, .7))]; grava("coracao", y, .8)
@som
def gato_sons():
    n = 4 * SR; t = np.arange(n) / SR; resp = np.sin(2 * np.pi * t / 2); f = np.where(resp > 0, 26, 23); ph = np.cumsum(f) / SR; ph *= round(ph[-1]) / ph[-1]; p = np.exp(-(ph % 1) * 7); y = banda(n, 60, 700, 17, .25, p * (R(18).standard_normal(n) * .5 + 1)) * (.55 + .45 * np.abs(resp)**.5); grava("ronronar", y, .7)
    for k, (d, a, b, c) in enumerate(((.75, 480, 720, 430), (.45, 560, 690, 600))):
        t = tempo(d); f = np.interp(t / d, [0, .35, 1], [a, b, c]) * (1 + .012 * np.sin(2 * np.pi * 7 * t)); ph = 2 * np.pi * np.cumsum(f) / SR; F1 = np.interp(t / d, [0, .4, 1], [500, 1250, 700]); F2 = np.interp(t / d, [0, .4, 1], [2300, 1900, 1100]); y = 0
        for h in range(1, 13): g = 1 / (1 + ((f * h - F1) / 260)**2) + .5 / (1 + ((f * h - F2) / 350)**2) + .03; y = y + np.sin(ph * h) * g
        y = y * np.sin(np.pi * np.clip(t / d, 0, 1))**.5 + banda(len(t), 1500, 6000, 19) * .05; grava(f"miado{k + 1}", eco(y, .4, .2), .55)
@som
def tv_chiado(): n = 4 * SR; t = np.arange(n) / SR; grava("tv_chiado", banda(n, 700, 9000, 20) * (.7 + .3 * np.sign(np.sin(2 * np.pi * 15 * t))) + .4 * np.sin(2 * np.pi * 60 * t), .5)
@som
def tv_novela():
    # vozes ininteligiveis de telejornal, abafadas
    n = 8 * SR; y = np.zeros(n); r = R(21); i = 0.
    while i < 7.6:
        d = r.uniform(.09, .2); t = tempo(d); f0 = r.uniform(105, 135); F = r.choice([[730, 1090], [270, 2290], [530, 1840], [570, 840], [300, 870]]); s = 0
        for h in range(1, 24): fr = f0 * h; s = s + np.sin(2 * np.pi * fr * t) * sum(1 / (1 + ((fr - q) / 110)**2) for q in F) / h**.3
        poe(y, s * np.sin(np.pi * t / d), i * SR, r.uniform(.5, 1)); i += d * .92 + (r.random() < .12) * .3
    grava("tv_voz", banda(n, 280, 2600, 0, 0, y), .5)
@som
def ovni_sons():
    n = 12 * SR; t = np.arange(n) / SR; w = 2 * np.pi; y = []
    for c in (0, 1): s = sum(np.sin(w * f * t + c * k) * g * (1 + .4 * np.sin(w * m * t / 12 + k + c)) for k, (f, g, m) in enumerate(((33, 1, 1), (33.5, .8, 2), (49.5, .6, 3), (66.25, .5, 2), (99, .2, 5), (140, .12, 7), (211, .06, 9)))); y.append(np.tanh(s * .7) + banda(n, 60, 300, 22 + c, .5) * .3)
    grava("ovni_loop", np.stack(y, 1), .8)
    t = tempo(9); f = 41 * (1 - .12 * np.clip((t - 3) / 6, 0, 1)); ph = w * np.cumsum(f) / SR; s = sum(np.sin(ph * h * (1 + .002 * h)) / h**.6 for h in range(1, 26)); s = np.tanh(s * .8) * np.interp(t, [0, .5, 3.5, 9], [0, 1, .8, 0]); s = s + sum(np.sin(ph * k) for k in (9.03, 11.9, 14.2)) * .12 * np.interp(t, [0, 3, 6, 9], [0, 1, .5, 0]); grava("ovni_chegada", eco(s, 3, .5, 23, 1800), .95)
@som
def monstro_sons():
    r = R(24); y = np.zeros(int(2.6 * SR)); i = .05; g = .085
    while i < 2.1: t = tempo(.03); poe(y, np.sin(2 * np.pi * r.uniform(1100, 2100) * t) * np.exp(-t / .004) + banda(len(t), 900, 5000, int(i * 999)) * np.exp(-t / .003), i * SR, r.uniform(.5, 1)); i += g * r.uniform(.75, 1.25); g = max(g * .955, .022)
    grava("monstro_cliques", eco(y, 1.2, .5, 25), .8)
    t = tempo(2.2); f = np.interp(t, [0, .15, .9, 2.2], [260, 780, 640, 190]) * (1 + .05 * banda(len(t), 5, 40, 26)); ph = 2 * np.pi * np.cumsum(f) / SR; s = sum(np.sin(ph * h * m) / h**.5 for h in range(1, 9) for m in (1, 1.41)); s = np.tanh(s * .8 * (1 + .7 * np.sin(2 * np.pi * 34 * t))) + banda(len(t), 600, 6000, 27) * .5; grava("monstro_grito", eco(s * np.interp(t, [0, .08, 1.4, 2.2], [0, 1, .8, 0]), 2, .45, 28), .95)

def corda(f, d, seed, brilho=.5):
    """violao: Karplus-Strong com afinacao fracionaria, resolvido na frequencia"""
    n = int(d * SR); N = 2 * n; w = 2 * np.pi * np.fft.rfftfreq(N, 1); L = int(SR / f); x = np.zeros(N); e = R(seed).uniform(-1, 1, L); e = np.convolve(e, np.ones(3) / 3, "same"); x[:L] = e - np.roll(e, L // 6) * .7
    c = .996 ** (220 / f) if f > 220 else .9965; H = np.exp(-1j * w * (SR / f - brilho)) * (1 - brilho + brilho * np.exp(-1j * w)) * c; y = np.fft.irfft(np.fft.rfft(x) / (1 - H), N)[:n]; return y * np.minimum(1, np.arange(n)[::-1] / 4000)
NT = {n: i for i, n in enumerate("C C# D D# E F F# G G# A A# B".split())}
def hz(s): return 440 * 2**((NT[s[:-1]] + 12 * int(s[-1]) - 57) / 12)
@som
def musica_tema():
    # Re menor, 6/8 lento, arpejo de violao e melodia esparsa; loop de 16 compassos
    comp = 3.0; ac = [("D2 A2 D3 F3 A3 F3", "A4 . . F4 . E4"), ("A#1 F2 A#2 D3 F3 D3", "D4 . . . . ."), ("F2 C3 F3 A3 C4 A3", "C4 . D4 . . F4"), ("C2 G2 C3 E3 G3 E3", "E4 . . . . ."),
        ("D2 A2 D3 F3 A3 F3", "A4 . C5 . . A4"), ("A#1 F2 A#2 D3 F3 D3", "G4 . F4 . . ."), ("G2 D3 G3 A#3 D4 A#3", "D4 . . E4 . F4"), ("A2 E3 A3 C#4 E4 C#4", "E4 . . . . .")]
    n = int(16 * comp * SR); y = np.zeros((n, 2)); r = R(29)
    for v in range(2):
        for c, (a, m) in enumerate(ac):
            t0 = (v * 8 + c) * comp
            for k, s in enumerate(a.split()):
                x = corda(hz(s), 3.6, 100 + k + c * 7) * (.5 if k else .75); i = (t0 + k * comp / 6 + r.normal(0, .008)) * SR; p = .4 + .04 * k
                for q, g in ((0, 1 - p), (1, p)): poe_loop(y[:, q], x, i, g)
            if v == 1 or c % 4 == 0:
                for k, s in enumerate(m.split()):
                    if s == ".": continue
                    x = corda(hz(s), 4., 300 + k + c, .4); i = (t0 + k * comp / 6 + .012) * SR
                    for q in (0, 1): poe_loop(y[:, q], x, i, .62)
    pad = np.zeros(n)
    for c in range(16): t = tempo(comp * 1.6); f = hz(ac[c % 8][0].split()[1]); poe_loop(pad, sum(np.sin(2 * np.pi * f * m * t) for m in (1, 1.003, 1.5, 2.001)) * np.sin(np.pi * t / t[-1])**2, c * comp * SR, .02)
    y += pad[:, None]; w = np.stack([eco(np.concatenate([y[-3 * SR:, q], y[:, q]]), 2.5, .35, 30 + q)[3 * SR:3 * SR + n] for q in (0, 1)], 1); grava("musica_tema", w, .75)
@som
def musica_tensao():
    n = 24 * SR; t = np.arange(n) / SR; y = []
    for c in (0, 1):
        s = 0
        for k, f in enumerate((36.71, 73.42, 77.78, 110, 146.8, 155.6)): f = round(f * 24) / 24; s = s + sum(np.sin(2 * np.pi * (f * h) * t + k + c) / h**1.4 for h in range(1, 5)) * (.5 + .5 * np.sin(2 * np.pi * t * (k + 1) / 24 + k * 1.3 + c)) / (1 + k * .35)
        y.append(s + banda(n, 100, 600, 31 + c, .5) * .4)
    grava("musica_tensao", np.stack(y, 1), .7)

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); nomes = sys.argv[1:] or list(S)
    with ThreadPoolExecutor(8) as ex: list(ex.map(lambda n: S[n](), nomes))
    print(len(os.listdir(OUT)), "sons")
