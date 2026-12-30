"""Gera as texturas PBR repetiveis do jogo (cor, normal, ORM).
Uso (python do Blender ja tem numpy):  python texturas.py [nome ...]
"""
import numpy as np, subprocess, sys, os
from concurrent.futures import ThreadPoolExecutor
OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/texturas"))
N = 1024
V, U = np.mgrid[0:N, 0:N] / N

def save(name, a):
    a = np.clip(a, 0, 1)
    if a.ndim == 2: a = np.repeat(a[..., None], 3, 2)
    h, w, c = a.shape
    b = (a * 255 + .5).astype(np.uint8).tobytes()
    ext = "png" if c == 4 else "jpg"
    args = ["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba" if c == 4 else "rgb24",
            "-s", f"{w}x{h}", "-i", "-"]
    if ext == "jpg": args += ["-q:v", "2", "-pix_fmt", "yuvj444p"]
    subprocess.run(args + [os.path.join(OUT, f"{name}.{ext}")], input=b, check=True)

def ruido(seed, beta=1.8, lo=1, hi=400, sx=1., sy=1., n=N):
    """ruido fractal periodico, 0..1; sx/sy esticam a direcao"""
    r = np.random.default_rng(seed)
    fy = np.fft.fftfreq(n)[:, None] * n * sy; fx = np.fft.rfftfreq(n)[None] * n * sx
    f = np.sqrt(fx**2 + fy**2); f[0, 0] = 1
    amp = f**(-beta / 1.) * (f >= lo) * np.exp(-(f / hi)**2); amp[0, 0] = 0
    s = np.fft.irfft2(np.fft.rfft2(r.standard_normal((n, n))) * amp, s=(n, n))
    s = (s - s.mean()) / (s.std() + 1e-9)
    return np.clip(.5 + s * .2, 0, 1)

def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t):
    a, b = np.asarray(a, float), np.asarray(b, float)
    return a * (1 - t[..., None]) + b * t[..., None]
def rgb(h): return np.array([int(h[i:i+2], 16) for i in (0, 2, 4)]) / 255
def normal(h, k):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
    n = np.stack([-dx, dy, np.ones_like(h)], -1)
    return n / np.linalg.norm(n, axis=-1, keepdims=True) * .5 + .5
def pbr(name, cor, h, k, rough, ao=None, metal=0.):
    save(name + "_cor", cor); save(name + "_normal", normal(h, k))
    o = np.ones((N, N)) if ao is None else ao
    save(name + "_orm", np.stack([o, np.broadcast_to(rough, (N, N)), np.broadcast_to(metal, (N, N))], -1))

T = {}
def tex(f): T[f.__name__] = f; return f

def madeira(name, c1, c2, seed, tabuas, brilho):
    # veio corre no eixo V
    g = ruido(seed, 1.2, 2, 380, 1, 14); g2 = ruido(seed + 1, 1.8, 2, 60, 1, 7)
    col = np.zeros((N, N)); junta = np.ones((N, N)); des = np.zeros((N, N))
    if tabuas:
        i = np.floor(U * tabuas).astype(int); r = np.random.default_rng(seed)
        off = r.random(tabuas); tom = r.random((tabuas, 2))
        vv = (V + off[i]) % 1; j = (vv > .5).astype(int); des = tom[i, j]
        fu = np.abs((U * tabuas) % 1 - .5) * 2; fv = np.abs((vv * 2) % 1 - .5) * 2
        junta = (1 - ss(.965, .995, fu)) * (1 - ss(.994, .999, fv))
        g = g[(np.arange(N)[:, None] + (des * 700).astype(int)) % N, np.arange(N)[None]]
    aneis = .5 + .5 * np.sin((g2 * 9 + U * (0 if tabuas else 4)) * 2 * np.pi)
    t = np.clip(g * .75 + aneis * .25 + (des - .5) * .45, 0, 1)
    c = mix(rgb(c1), rgb(c2), t) * (.35 + .65 * junta)[..., None]
    pbr(name, c, g * .25 + junta, 3.0, np.clip(brilho + (g - .5) * .3 + (1 - junta) * .3, 0, 1), .4 + .6 * junta)

@tex
def piso_madeira(): madeira("piso_madeira", "3a2115", "7d5232", 11, 8, .42)
@tex
def madeira_escura(): madeira("madeira_escura", "24130c", "57341f", 21, 0, .45)
@tex
def madeira_clara(): madeira("madeira_clara", "7a5636", "b48a5c", 31, 0, .55)
@tex
def madeira_velha(): madeira("madeira_velha", "3b3630", "77706a", 41, 6, .75)

def reboco(name, cor, seed, sujo):
    h = ruido(seed, 1.3, 6, 300); m = ruido(seed + 1, 2.0, 1, 40); f = ss(.62, .85, ruido(seed + 2, 1.7, 2, 90))
    c = rgb(cor)[None, None] * (.93 + .12 * m)[..., None]
    c = c * (1 - sujo * f[..., None] * np.array([.35, .42, .5])) * (.97 + .06 * h)[..., None]
    pbr(name, c, h, 1.1, np.clip(.82 + (h - .5) * .2 - f * sujo * .2, 0, 1))
@tex
def parede_sala(): reboco("parede_sala", "b9ae97", 51, .25)
@tex
def parede_quarto(): reboco("parede_quarto", "8fa09c", 55, .25)
@tex
def parede_externa(): reboco("parede_externa", "b9ab8c", 61, .4)
@tex
def teto(): reboco("teto", "cfc9bc", 65, .35)
@tex
def concreto(): reboco("concreto", "85827b", 71, .9)

def azulejos(name, cor, junta, n, seed, rough):
    r = np.random.default_rng(seed); i = (U * n).astype(int); j = (V * n).astype(int)
    tom = r.random((n, n))[j, i]; fu = np.abs((U * n) % 1 - .5) * 2; fv = np.abs((V * n) % 1 - .5) * 2
    d = np.maximum(fu, fv); m = ss(.955, .985, d); s = ruido(seed, 1.8, 1, 80)
    c = mix(rgb(cor) * 1, rgb(junta), m) * (.9 + .12 * tom + .1 * (s - .5))[..., None]
    pbr(name, c, (1 - ss(.9, .985, d)) + s * .05, 3, np.clip(rough + m * .6 + (s - .5) * .3, .05, 1), 1 - .4 * m)
@tex
def azulejo(): azulejos("azulejo", "c9d0c9", "7f7b72", 8, 81, .16)
@tex
def ladrilho(): azulejos("ladrilho", "7d4a35", "3f3a35", 4, 85, .35)

def tecido(name, c1, c2, seed, fio, padrao=None, k=2.):
    a = np.sin(U * fio * 2 * np.pi); b = np.sin(V * fio * 2 * np.pi)
    q = ((U * fio).astype(int) + (V * fio).astype(int)) % 2
    h = np.where(q, np.abs(a), np.abs(b)); s = ruido(seed, 1.2, 4, 400); m = ruido(seed + 1, 2, 1, 30)
    c = mix(rgb(c1), rgb(c2), np.clip(h * .45 + s * .45 + (m - .5) * .5, 0, 1))
    if padrao is not None: c = padrao(c)
    pbr(name, c, h * .6 + s * .5, k, .92, .65 + .35 * h)
@tex
def sofa(): tecido("sofa", "2f3a36", "5e6d63", 91, 128)
@tex
def manta():
    def xadrez(c):
        f = ((U * 8) % 1 < .5) * .5 + ((V * 8) % 1 < .5) * .5; fino = ((np.abs((U * 8) % 1 - .25) < .03) | (np.abs((V * 8) % 1 - .25) < .03))
        o = mix(rgb("5b1f1a"), rgb("a33b2b"), f) * (c.mean(-1, keepdims=True) * 1.6 + .3)
        return np.where(fino[..., None], o * .4 + rgb("d8c08a") * .5, o)
    tecido("manta", "555555", "999999", 95, 128, xadrez, 2.5)
@tex
def cortina(): tecido("cortina", "a39a86", "cdc4ae", 101, 200, None, 1.2)
@tex
def lencol(): tecido("lencol", "8a94a0", "c2c9cf", 105, 220, None, 1.)
@tex
def jeans(): tecido("jeans", "18222f", "43566c", 111, 190, None, 1.4)
@tex
def moletom():
    n = 64; x = (U * n) % 1; y = (V * n * .8 + np.abs(x - .5)) % 1
    h = np.sin(x * np.pi) * np.sin(y * np.pi); s = ruido(115, 1.2, 4, 400)
    pbr("moletom", mix(rgb("2c1f1c"), rgb("6b4a3c"), np.clip(h * .7 + (s - .4) * .7, 0, 1)), h + s * .3, 3, .95, .5 + .5 * h)
@tex
def tapete():
    d = np.maximum(np.abs(U - .5), np.abs(V - .5)) * 2; s = ruido(121, .9, 8, 500)
    lz = np.abs((U * 6) % 1 - .5) + np.abs((V * 6) % 1 - .5)
    c = mix(rgb("4d1d1b"), rgb("7c342b"), (lz < .33) * 1.); c = mix(c, rgb("b89a68"), ((np.abs(lz - .38) < .035) & (d < .78)) * 1.)
    c = mix(c, rgb("1f2a35"), (d > .8) * 1.); c = mix(c, rgb("b89a68"), ((np.abs(d - .8) < .012) | (np.abs(d - .94) < .012)) * 1.)
    pbr("tapete", c * (.55 + .8 * s)[..., None], s, 3, .97)
@tex
def pele():
    h = ruido(131, .8, 40, 420); m = ruido(132, 1.9, 1, 60); v = ss(.6, .8, ruido(133, 1.6, 3, 80))
    c = mix(rgb("b07a5e"), rgb("cf9c7e"), m) * (.93 + .14 * h)[..., None]; c = mix(c, rgb("a8604f"), v * .3)
    pbr("pele", c, h, .45, np.clip(.52 + (h - .5) * .3, 0, 1))
@tex
def couro():
    h = 1 - np.abs(ruido(141, 1.1, 12, 200) - .5) * 4
    pbr("couro", mix(rgb("1c120d"), rgb("48301f"), np.clip(h * .5 + ruido(142, 2, 1, 40) * .5, 0, 1)), h, 1.6, .55)
@tex
def gato():
    # tigrado laranja: listras na direcao U, contra o comprimento (V)
    w = ruido(151, 2.0, 1, 30); p = ruido(152, .7, 60, 500, 3, .8); b = np.sin((V * 10 + (w - .5) * 2.6) * 2 * np.pi)
    c = mix(rgb("d08a4a"), rgb("7e3d17"), ss(.0, .75, b) * .85); c = c * (.6 + .75 * p)[..., None]
    pbr("gato", c, p, 3, .9)
@tex
def gato_claro():
    p = ruido(155, .7, 60, 500, 3, .8)
    pbr("gato_claro", rgb("e6d3b8") * (.65 + .6 * p)[..., None], p, 3, .9)
@tex
def monstro():
    a = np.abs(ruido(161, 1.7, 4, 120) - .5) * 5; r = np.clip(1 - a, 0, 1); m = ruido(162, 1.8, 1, 60); v = np.clip(1 - np.abs(ruido(163, 1.8, 3, 60) - .5) * 14, 0, 1)
    p = ruido(164, .7, 50, 450)
    c = mix(rgb("2b2622"), rgb("8a7a68"), np.clip(m * .9 + (p - .5) * .5, 0, 1)); c = mix(c, rgb("1b1210"), r * .7); c = mix(c, rgb("5b2522"), v * .55)
    pbr("monstro", c, -r * .7 + v * .5 + p * .2, 1.6, np.clip(.42 + r * .3 + (p - .5) * .4, .12, 1), 1 - r * .5)
@tex
def monstro_carne():
    r = np.clip(1 - np.abs(ruido(171, 1.5, 4, 120, 1, 3) - .5) * 6, 0, 1); p = ruido(172, 1, 30, 400)
    pbr("monstro_carne", mix(rgb("4a0f10"), rgb("a8423a"), np.clip(r * .7 + (p - .4) * .6, 0, 1)), r, 3, .18)
@tex
def ovni():
    # placas organicas com sulcos luminosos (emissao separada)
    a = ruido(181, 1.9, 2, 40); s1 = np.clip(1 - np.abs(((a * 7) % 1) - .5) * 14, 0, 1); p = ruido(182, .9, 20, 450); m = ruido(183, 1.8, 1, 50)
    c = mix(rgb("15181b"), rgb("4a4f52"), np.clip(m * .8 + (p - .5) * .4, 0, 1)) * (1 - s1 * .7)[..., None]
    pbr("ovni", c, -s1 * 1.6 + p * .25, 3, np.clip(.32 + (m - .5) * .5 + s1 * .3, .08, 1), 1 - s1 * .5, np.clip(.85 - s1 * .5, 0, 1))
    save("ovni_emissao", mix(rgb("000000"), rgb("ff5a2a"), s1**3 * ss(.5, .7, ruido(184, 2, 1, 12))))
@tex
def lama():
    h = ruido(191, 1.6, 2, 260); p = ruido(192, 1, 30, 400)
    pbr("lama", mix(rgb("241911"), rgb("5b432e"), np.clip(h * .8 + (p - .4) * .5, 0, 1)), h * 2 + p * .3, 4, np.clip(.25 + h * .7, 0, 1), .5 + .5 * h)
@tex
def grama():
    p = ruido(201, .6, 40, 500, 2.5, .7); q = ruido(202, .8, 30, 450, .7, 2.5); h = np.maximum(p, q); m = ruido(203, 1.8, 1, 40)
    c = mix(rgb("1c2212"), rgb("6b6b36"), np.clip((h - .35) * 1.6, 0, 1)); c = mix(c, rgb("5b4a2e"), ss(.5, .8, m) * .6)
    pbr("grama", c, h * 2, 4, .85, .4 + .6 * h)
@tex
def asfalto():
    p = ruido(211, .3, 60, 500); m = ruido(212, 1.8, 1, 60); r = np.clip(1 - np.abs(ruido(213, 1.7, 2, 80) - .5) * 40, 0, 1)
    pbr("asfalto", mix(rgb("222325"), rgb("56565a"), np.clip((p - .3) + m * .3, 0, 1)) * (1 - .6 * r)[..., None], p - r, 3, np.clip(.3 + m * .6, 0, 1))
@tex
def telha():
    n = 8; x = (U * n) % 1; y = (V * n) % 1; r = np.random.default_rng(221).random((n, n))[(V * n).astype(int), (U * n).astype(int)]
    on = np.abs(np.sin(x * np.pi)); h = on * 2 + (1 - y) * .8; s = ruido(222, 1.6, 2, 200); mu = ss(.55, .8, ruido(223, 1.8, 2, 60))
    c = mix(rgb("4a2116"), rgb("9b5136"), np.clip(on * .5 + r * .3 + (s - .5) * .7, 0, 1)); c = mix(c, rgb("2c2d1f"), mu * .6)
    pbr("telha", c * (.55 + .45 * np.minimum(1, y * 6 + on * .3))[..., None], h, 6, .6, .4 + .6 * on)
@tex
def casca():
    h = np.abs(ruido(231, 1.2, 4, 300, 1, 5) - .5) * 4
    pbr("casca", mix(rgb("1d1813"), rgb("665646"), np.clip(h, 0, 1)), h * 2, 4, .9, .4 + .6 * np.clip(h, 0, 1))
@tex
def metal():
    s = ruido(241, 1, 4, 500, 1, 30); m = ruido(242, 1.8, 1, 90)
    pbr("metal", rgb("a9abac") * (.8 + .3 * s)[..., None], s, .8, np.clip(.28 + (m - .5) * .5, .08, 1), None, 1.)
@tex
def papel():
    p = ruido(251, 1.1, 5, 400); m = ss(.55, .9, ruido(252, 2, 1, 30)); d = np.maximum(np.abs(U - .5), np.abs(V - .5)) * 2
    save("papel_cor", mix(rgb("ddd2b8"), rgb("a98f63"), np.clip(m * .4 + ss(.7, 1, d) * .35, 0, 1)) * (.92 + .14 * p)[..., None])
@tex
def folhagem():
    # cartao de galho de araucaria/pinheiro: agulhas radiais com alfa
    n = 512; im = np.zeros((n, n, 4)); r = np.random.default_rng(261); y, x = np.mgrid[0:n, 0:n] / n
    im[..., :3] = rgb("1d2a18")
    def risco(x0, y0, x1, y1, w, c):
        dx, dy = x1 - x0, y1 - y0; t = np.clip(((x - x0) * dx + (y - y0) * dy) / (dx * dx + dy * dy + 1e-9), 0, 1)
        d = np.hypot(x - x0 - t * dx, y - y0 - t * dy); m = d < w * (1 - .7 * t); im[m, :3] = c; im[m, 3] = 1
    for k in range(230):
        t = k / 230; s = 1 if k % 2 else -1; L = (.42 * np.sin(np.pi * min(1, t * .8 + .2))) * r.uniform(.7, 1)
        risco(.5, .98 - t * .9, .5 + s * L, .98 - t * .9 - L * r.uniform(.3, .8), .007, mix(rgb("16240f"), rgb("4a5c34"), np.array([r.random()]))[0])
    risco(.5, 1, .5, .05, .012, rgb("33271c")); save("folhagem_cor", im)
@tex
def capim():
    n = 512; im = np.zeros((n, n, 4)); im[..., :3] = rgb("4a4a26"); r = np.random.default_rng(271); y, x = np.mgrid[0:n, 0:n] / n
    for k in range(70):
        x0 = r.uniform(.12, .88); h = r.uniform(.35, .95); b = r.uniform(-.25, .25); t = np.clip((1 - y) / h, 0, 1)
        m = (np.abs(x - x0 - b * t**2) < .011 * (1 - t)) & (1 - y < h); c = mix(rgb("26301a"), rgb("8a8048"), np.array([r.random()]))[0]
        im[m, :3] = c * (.5 + .6 * t[m])[:, None]; im[m, 3] = 1
    save("capim_cor", im)

# ---- quadros e fotos ------------------------------------------------
def ceu(c1, c2, h=.6): return mix(rgb(c1), rgb(c2), np.clip(V / h, 0, 1))
def serra(a, base, amp, cor, seed):
    r = ruido(seed, 1.6, 1, 60)[3]; return mix(a, rgb(cor), ss(0, .004, V - (base - (r[None] - .5) * amp)))
def tinta(a, seed):
    dx = ((ruido(seed, 1.6, 4, 60) - .5) * 60).astype(int); dy = ((ruido(seed + 1, 1.6, 4, 60) - .5) * 60).astype(int)
    y, x = np.mgrid[0:N, 0:N]; return a[np.clip(y + dy, 0, N-1), np.clip(x + dx, 0, N-1)] * (.85 + .3 * ruido(seed + 2, .8, 20, 300, 1, 4))[..., None]
def disco(a, cx, cy, rx, ry, cor, b=.01):
    d = np.hypot((U - cx) / rx, (V - cy) / ry); return mix(a, rgb(cor), 1 - ss(1 - b / rx, 1, d))
@tex
def quadro_1():
    a = ceu("3d4f66", "e2a35f"); a = disco(a, .66, .5, .06, .06, "ffe3a6"); a = serra(a, .58, .3, "5b5a68", 1); a = serra(a, .68, .25, "3a4338", 2); a = serra(a, .8, .12, "59552b", 3)
    save("quadro_1_cor", tinta(a, 300))
@tex
def quadro_2():
    a = ceu("7f8e8c", "cfc6a8"); a = serra(a, .6, .2, "6f7c6a", 4); a = serra(a, .74, .06, "7b6a3e", 5)
    for x, s in ((.25, 1.), (.4, .7), (.8, 1.2)):
        a = mix(a, rgb("2c231b"), ((np.abs(U - x) < .009 * s) & (V > .74 - .34 * s) & (V < .78)) * 1.)
        for k in range(3): a = disco(a, x, .74 - .34 * s + k * .04 * s, (.13 - k * .025) * s, .016 * s, "26372a")
    save("quadro_2_cor", tinta(a, 310))
@tex
def quadro_3():
    a = np.ones((N, N, 3)) * rgb("4a3b32"); a = mix(a, rgb("6e543d"), ss(.66, .67, V)); a = disco(a, .5, .72, .14, .16, "9fb0b0")
    r = np.random.default_rng(9)
    for k in range(26):
        an, d = r.uniform(0, 6.28), r.uniform(0, .2); x, y = .5 + np.cos(an) * d, .4 + np.sin(an) * d * .8
        c = ["c9573d", "d9a441", "e8dcc2", "8d3f5a"][k % 4]
        for p in range(6): a = disco(a, x + np.cos(p) * .028, y + np.sin(p) * .028, .024, .024, c)
        a = disco(a, x, y, .014, .014, "4a2c14")
    save("quadro_3_cor", tinta(a, 320))
def pessoa(a, x, s, roupa, pele_, cab):
    a = disco(a, x, .8 + .1 * s, .13 * s, .32 * s, roupa); a = disco(a, x, .8 - .3 * s, .062 * s, .08 * s, cab); a = disco(a, x, .8 - .275 * s, .05 * s, .066 * s, pele_)
    return a
def foto(name, fn, seed):
    a = fn(); g = ruido(seed, .4, 60, 500); v = 1 - .55 * ss(.5, 1.1, np.hypot(U - .5, V - .5) * 1.6)
    a = mix(a * .9, a.mean(-1, keepdims=True) * np.array([1.05, .92, .72]), np.full((N, N), .45)); save(name + "_cor", a * v[..., None] * (.88 + .24 * g)[..., None])
@tex
def foto_1(): foto("foto_1", lambda: pessoa(pessoa(pessoa(serra(serra(ceu("93a9b5", "e6dcc0"), .55, .2, "6f7f6a", 6), .75, .05, "6b6c3d", 7), .36, 1., "39475a", "c49373", "33241c"), .62, .93, "8c4a3f", "d2a285", "4a2e1e"), .5, .6, "c9a94c", "d6a88b", "3a261a"), 330)
@tex
def foto_2(): foto("foto_2", lambda: pessoa(serra(ceu("d89a62", "f0d9a8"), .7, .1, "4b4a35", 8), .5, 1.15, "5d6b4c", "bb8767", "8f8a84"), 335)
@tex
def foto_3():
    def f():
        a = np.ones((N, N, 3)) * rgb("6d5b48"); a = disco(a, .5, .85, .27, .4, "c67c3e")
        for s in (-1, 1):
            t = 1 - np.clip((V - .2) / .22, 0, 1); a = mix(a, rgb("b56c33"), ((np.abs(U - .5 - s * .13) < .075 * (1 - t)) & (V > .2) & (V < .44)) * 1.)
        a = disco(a, .5, .46, .2, .17, "cf8747"); a = disco(a, .5, .53, .09, .065, "ead8bd")
        for s in (-1, 1): a = disco(a, .5 + s * .085, .43, .037, .032, "a9b84a"); a = disco(a, .5 + s * .085, .43, .011, .028, "0d0d0a")
        return disco(a, .5, .495, .018, .012, "a35a4f")
    foto("foto_3", f, 340)

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); nomes = sys.argv[1:] or list(T)
    with ThreadPoolExecutor(8) as ex: list(ex.map(lambda n: T[n](), nomes))
    print(len(nomes), "texturas em", OUT)
