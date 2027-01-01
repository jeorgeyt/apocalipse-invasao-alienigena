"""Casa, moveis e cidade.  blender -b --python cenario.py -- [modelo ...]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comum import *
import random
R = {}
def modelo(f): R[f.__name__] = f; return f
PD = 2.75  # pe-direito

def parede(m, eixo, pos, a, b, vaos, ma, mb, h=PD, y0=0., e=.075, baixo=None):
    """parede ao longo de 'x' ou 'z'; ma = material do lado negativo, mb = positivo; vaos (a,b,y0,y1)"""
    def bloco(u0, u1, v0, v1):
        if u1 - u0 < .001 or v1 - v0 < .001: return
        if eixo == "x": m.caixa((u0, v0, pos - e), (u1, v1, pos + e), mb, {"n": ma, "s": mb})
        else: m.caixa((pos - e, v0, u0), (pos + e, v1, u1), mb, {"o": ma, "l": mb})
    c = a
    for (p, q, v0, v1) in sorted(vaos): bloco(c, p, y0, h); bloco(p, q, y0, v0); bloco(p, q, v1, h); c = q
    bloco(c, b, y0, h)

def batente(m, eixo, pos, a, b, v0, v1, mat="madeira_escura", janela=False):
    t, l = .05, .11
    def bl(u0, u1, w0, w1):
        if eixo == "x": m.caixa((u0, w0, pos - l), (u1, w1, pos + l), mat)
        else: m.caixa((pos - l, w0, u0), (pos + l, w1, u1), mat)
    bl(a - .05, a + .01, v0, v1 + .05); bl(b - .01, b + .05, v0, v1 + .05); bl(a - .05, b + .05, v1 - .01, v1 + .05)
    if janela: bl(a - .08, b + .08, v0 - .05, v0 + .01)

@modelo
def casa():
    SA, QU, EX, AZ = "parede_sala", "parede_quarto", "parede_externa", "azulejo"
    m = Malha("Paredes")
    parede(m, "x", 0, -5, 1.5, [(-3, -.6, 0, 2.2)], EX, SA); parede(m, "x", 0, 1.5, 5, [(2.4, 4, 1, 2.1)], EX, SA)
    parede(m, "x", 10, -5, -.6, [(-3.6, -2, 1, 2.1)], QU, EX); parede(m, "x", 10, -.6, 1.7, [(.3, .9, 1.6, 2.1)], AZ, EX); parede(m, "x", 10, 1.7, 5, [(3.2, 4.1, 0, 2.1)], SA, EX)
    parede(m, "z", -5, -.075, 6.3, [], EX, SA); parede(m, "z", -5, 6.3, 10.075, [], EX, QU)
    parede(m, "z", 5, -.075, 5, [(1.6, 3, 1.15, 2.1)], AZ, EX); parede(m, "z", 5, 5, 10.075, [], SA, EX)
    parede(m, "z", 1.5, .075, 4.925, [(1.2, 3.4, 0, 2.3)], SA, SA)
    parede(m, "x", 5, -4.925, 4.925, [(-.9, .3, 0, 2.25)], SA, SA)
    parede(m, "x", 6.3, -4.925, -.6, [(-2.2, -1.35, 0, 2.1)], SA, QU); parede(m, "x", 6.3, -.6, 1.7, [(.1, .95, 0, 2.1)], SA, AZ); parede(m, "x", 6.3, 1.7, 4.925, [(2.6, 3.45, 0, 2.1)], SA, SA)
    parede(m, "z", -.6, 6.375, 9.925, [], QU, AZ); parede(m, "z", 1.7, 6.375, 9.925, [], AZ, SA)
    m.objeto(sufixo="-col")
    p = Malha("Pisos")
    def piso(x0, x1, z0, z1, mat): p.caixa((x0, -.12, z0), (x1, 0, z1), mat, pular="b")
    piso(-5, 1.5, 0, 6.3, "piso_madeira"); piso(1.5, 5, 0, 5, "ladrilho"); piso(1.5, 5, 5, 6.3, "piso_madeira")
    piso(-5, -.6, 6.3, 10, "piso_madeira"); piso(-.6, 5, 6.3, 10, "ladrilho"); piso(-5.1, 5.1, -3, 0, "ladrilho")
    p.caixa((-5.1, -1.2, -3), (5.1, -.12, 10.1), "concreto", pular="cb")
    for k in range(3): p.caixa((.45, -.6, -3 - .3 * (k + 1)), (1.75, -.12 * (k + 1), -3 - .3 * k), "concreto")
    for k in range(3): p.caixa((3., -.6, 10.1 + .3 * k), (4.3, -.12 * (k + 1), 10.1 + .3 * (k + 1)), "concreto")
    p.objeto(sufixo="-col")
    # rampas invisiveis: deixam subir os degraus suavemente
    for n, x0, x1, za, zb in (("RampaFrente", .45, 1.75, -2.98, -4.3), ("RampaFundos", 4.3, 3., 10., 11.75)):
        q = Malha(n); i = q._vs([(x0, .0, za), (x1, .0, za), (x1, -.47, zb), (x0, -.47, zb), (x0, -.6, za), (x1, -.6, za), (x1, -.6, zb), (x0, -.6, zb)])
        for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 3, 7, 4), (1, 5, 6, 2), (3, 2, 6, 7), (0, 4, 5, 1)): q.face([i + k for k in f], "concreto")
        q.objeto(sufixo="-colonly")
    t = Malha("Teto")
    t.caixa((-5, PD, 0), (5, PD + .06, 10), "teto")
    t.objeto(sufixo="-col")
    d = Malha("Acabamento")
    batente(d, "x", 0, -3, -.6, 0, 2.2); batente(d, "x", 0, 2.4, 4, 1, 2.1, janela=True); batente(d, "x", 10, -3.6, -2, 1, 2.1, janela=True)
    batente(d, "x", 10, .3, .9, 1.6, 2.1, janela=True); batente(d, "x", 10, 3.2, 4.1, 0, 2.1); batente(d, "z", 5, 1.6, 3, 1.15, 2.1, janela=True)
    batente(d, "z", 1.5, 1.2, 3.4, 0, 2.3); batente(d, "x", 5, -.9, .3, 0, 2.25)
    for a, b in ((-2.2, -1.35), (.1, .95), (2.6, 3.45)): batente(d, "x", 6.3, a, b, 0, 2.1)
    # rodapes e rodateto
    def rod(x0, z0, x1, z1):
        for y0, y1, g in ((0, .11, .018), (PD - .06, PD, .03)):
            if z0 == z1: d.caixa((x0, y0, z0 - g), (x1, y1, z0 + g), "madeira_escura")
            else: d.caixa((x0 - g, y0, z0), (x0 + g, y1, z1), "madeira_escura")
    for a, b in ((-4.92, -3.06), (-.54, 1.42)): rod(a, .075, b, .075)
    rod(-4.925, .08, -4.925, 4.92); rod(-4.92, 4.925, -.96, 4.925); rod(.36, 4.925, 1.42, 4.925); rod(1.425, .08, 1.425, 1.14); rod(1.425, 3.46, 1.425, 4.92)
    rod(-4.925, 5.08, -4.925, 6.22); rod(-4.92, 5.075, -.96, 5.075); rod(.36, 5.075, 4.92, 5.075); rod(4.925, 5.08, 4.925, 6.22)
    for a, b in ((-4.92, -2.26), (-1.29, .04), (1.01, 2.54), (3.51, 4.92)): rod(a, 6.225, b, 6.225)
    rod(-4.925, 6.38, -4.925, 9.92); rod(-.675, 6.38, -.675, 9.92); rod(-4.92, 9.925, -.68, 9.925); rod(-4.92, 6.375, -2.26, 6.375); rod(-1.29, 6.375, -.68, 6.375)
    for k in range(4): d.caixa((-4.92, PD - .14, 1. + k * 1.1), (1.42, PD, 1.12 + k * 1.1), "madeira_escura")
    d.objeto(bisel=.006)
    v = Malha("Varanda")
    for x in (-4.95, .2, 4.95):
        v.caixa((x - .1, 0, -2.95), (x + .1, 2.5, -2.75), "madeira_escura"); v.caixa((x - .16, 0, -3.0), (x + .16, .55, -2.7), "parede_externa")
    for a, b in ((-4.8, .05), (2., 4.8)): v.caixa((a, 0, -2.94), (b, .44, -2.76), "parede_externa"); v.caixa((a, .44, -2.98), (b, .5, -2.72), "ladrilho")
    for x in (-5, 5): v.caixa((x - .09, 0, -2.72), (x + .09, .44, -.075), "parede_externa"); v.caixa((x - .13, .44, -2.72), (x + .13, .5, -.075), "ladrilho")
    v.objeto(bisel=.01, sufixo="-col")
    t = Malha("Telhado"); ZF, ZB, ZC, YE, YC = -3.5, 11.0, 3.6, 2.62, 4.8
    def agua(za, zb):
        L = math.hypot(zb - za, YC - YE); q = [(-5.7, YE, za), (5.7, YE, za), (5.7, YC, zb), (-5.7, YC, zb)]
        if zb < za: q = [q[1], q[0], q[3], q[2]]
        t.quad(q if zb > za else q, "telha", uv=[(0, 0), (11.4 / 1.6, 0), (11.4 / 1.6, L / 1.6), (0, L / 1.6)])
        t.quad([(a, b - .07, c) for a, b, c in reversed(q)], "madeira_velha", uv=[(0, 0), (0, 8), (6, 8), (6, 0)])
    # frente: normal para cima e para fora
    L = math.hypot(ZC - ZF, YC - YE)
    for za in (ZF, ZB):
        s = 1 if za == ZF else -1
        q = [(5.7 * s, YE, za), (-5.7 * s, YE, za), (-5.7 * s, YC, ZC), (5.7 * s, YC, ZC)]; W = 11.4 / 1.6; H = L / 1.6
        t.quad(q, "telha", uv=[(0, 0), (W, 0), (W, H), (0, H)])
        t.quad([(a, b - .08, c) for a, b, c in reversed(q)], "madeira_velha", uv=[(0, 8), (11, 8), (11, 0), (0, 0)])
        t.caixa((-5.7, YE - .12, za - .02), (5.7, YE + .03, za + .02), "madeira_escura")
        t.cil((-5.7, YE - .04, za - .08 * s), (5.7, YE - .06, za - .08 * s), .07, .07, "ferro", 10)
        for k in range(12):
            x = -5.5 + k; t.em(x, 0, 0); y = lambda z: YE + (YC - YE) * abs(z - za) / abs(ZC - za) - .1
            i = t._vs([(-.04, y(za) - .1, za), (.04, y(za) - .1, za), (.04, y(ZC) - .1, ZC), (-.04, y(ZC) - .1, ZC), (-.04, y(za), za), (.04, y(za), za), (.04, y(ZC), ZC), (-.04, y(ZC), ZC)])
            for f in ((0, 1, 2, 3), (0, 4, 5, 1), (1, 5, 6, 2), (3, 7, 4, 0)): t.face([i + n for n in (f if s > 0 else reversed(f))], "madeira_escura")
            t.fim()
    t.cil((-5.72, YC, ZC), (5.72, YC, ZC), .11, .11, "telha", 12)
    for x in (-5.075, 5.0):
        i = t._vs([(x, PD, -.07), (x, PD, 10.07), (x, 4.72, ZC), (x + .075, PD, -.07), (x + .075, PD, 10.07), (x + .075, 4.72, ZC)])
        t.face((i, i + 1, i + 2), "parede_externa"); t.face((i + 5, i + 4, i + 3), "parede_externa")
    t.caixa((-5, PD, -.075), (5, 3.42, .075), "parede_externa"); t.caixa((-5, PD, 9.925), (5, 2.76, 10.075), "parede_externa")
    t.objeto()

# ---------------------------------------------------------------- portas
def almofadada(m, w, h, mat, e=.04):
    m.caixa((0, 0, -e / 2), (w, h, e / 2), mat)
    for y0, y1 in ((.15, .85), (1.0, h - .15)):
        for x0, x1 in ((.1, w / 2 - .04), (w / 2 + .04, w - .1)): m.caixa((x0, y0, -e / 2 - .012), (x1, y1, e / 2 + .012), mat)
def macaneta(m, x, y, mat="latao", dirx=-1):
    for s in (-1, 1):
        m.cil((x, y, 0), (x, y, s * .06), .012, .012, mat, 10); m.cil((x, y, s * .06), (x + dirx * .11, y, s * .06), .011, .009, mat, 10); m.cil((x, y, s * .018), (x, y, s * .026), .028, .028, mat, 16)
@modelo
def porta_interna(): m = Malha("Porta"); almofadada(m, .84, 2.09, "madeira_escura"); macaneta(m, .77, 1.02); m.objeto(bisel=.005)
@modelo
def porta_fundos(): m = Malha("Porta"); almofadada(m, .89, 2.09, "madeira_velha", .05); macaneta(m, .82, 1.02, "ferro"); m.objeto(bisel=.005)
def caixilho(nome, w, h, nx, ny, painel=0., mac=None):
    m = Malha(nome); t = .07; e = .022
    for a, b in (((0, 0), (t, h)), ((w - t, 0), (w, h)), ((0, 0), (w, t)), ((0, h - t), (w, h))): m.caixa((*a, -e), (*b, e), "madeira_escura")
    y0 = painel or t
    if painel: m.caixa((t, t, -.012), (w - t, painel, .012), "madeira_escura"); m.caixa((t, painel - .04, -e), (w - t, painel + .03, e), "madeira_escura")
    for k in range(1, nx): x = t + (w - 2 * t) * k / nx; m.caixa((x - .013, y0, -.014), (x + .013, h - t, .014), "madeira_escura")
    for k in range(1, ny): y = y0 + (h - t - y0) * k / ny; m.caixa((t, y - .013, -.014), (w - t, y + .013, .014), "madeira_escura")
    if mac: macaneta(m, *mac)
    m.objeto(bisel=.004)
    v = Malha("Vidro"); v.quad([(t, y0, 0), (w - t, y0, 0), (w - t, h - t, 0), (t, h - t, 0)], "vidro"); v.objeto()
@modelo
def porta_varanda(): caixilho("Folha", 1.19, 2.19, 3, 4, .55, (1.13, 1.02))
@modelo
def janela_folha(): caixilho("Folha", .795, 1.09, 2, 3)
@modelo
def janela_banheiro(): caixilho("Folha", .59, .49, 2, 1)
@modelo
def janela_cozinha(): caixilho("Folha", 1.39, .94, 4, 2)

# ---------------------------------------------------------------- moveis
@modelo
def sofa():
    m = Malha("Estofado"); L = 2.5
    m.almofada((0, .27, 0), (L, .26, .92), "sofa", .18); m.almofada((0, .56, .36), (L - .1, .72, .26), "sofa", .25)
    for s in (-1, 1): m.almofada((s * (L / 2 - .12), .4, 0), (.27, .5, .94), "sofa", .28)
    for s in (-1, 1): m.almofada((s * .5, .43, -.08), (.99, .19, .74), "sofa", .22); m.em(s * .5, .66, .21, rx=8); m.almofada((0, 0, 0), (.97, .45, .2), "sofa", .3); m.fim()
    m.objeto(subdiv=1)
    m = Malha("Pes")
    for x in (-1.1, 1.1):
        for z in (-.36, .36): m.cil((x, 0, z), (x, .16, z), .022, .032, "madeira_escura", 10)
    m.objeto()
    m = Malha("Almofadas"); m.em(.98, .63, .02, ry=24, rz=-28); m.almofada((0, 0, 0), (.42, .4, .15), "manta", .55); m.fim(); m.objeto(subdiv=1)
    # manta jogada no encosto
    m = Malha("Manta"); n, k = 28, 22; g = []
    prof = [(-.22, .535), (.06, .54), (.13, .62), (.19, .8), (.27, .935), (.38, .945), (.5, .9), (.505, .7), (.51, .45)]
    for i in range(k + 1):
        t = i / k * (len(prof) - 1); a = min(int(t), len(prof) - 2); f = t - a; z = prof[a][0] * (1 - f) + prof[a + 1][0] * f; y = prof[a][1] * (1 - f) + prof[a + 1][1] * f
        for j in range(n + 1): u = j / n; g.append((-.72 + u * .62 + .02 * math.sin(i * .7), y + .028 + .012 * math.sin(u * 19 + i * .3), z + (.02 if z > .4 else -.012) - .008 * math.sin(u * 14)))
    b = m._vs(g)
    for i in range(k):
        for j in range(n):
            q = [b + i * (n + 1) + j, b + (i + 1) * (n + 1) + j, b + (i + 1) * (n + 1) + j + 1, b + i * (n + 1) + j + 1]; uv = [(j / n, i / k * 2), (j / n, (i + 1) / k * 2), ((j + 1) / n, (i + 1) / k * 2), ((j + 1) / n, i / k * 2)]
            m.face(q, "manta", uv); m.face(q[::-1], "manta", uv[::-1])
    m.objeto(suave=180)
    colisor("Col1", (-L / 2, 0, -.46), (L / 2, .52, .48)); colisor("Col2", (-L / 2, .5, .2), (L / 2, .92, .5))
@modelo
def poltrona():
    m = Malha("Estofado"); m.almofada((0, .3, 0), (.86, .26, .84), "couro", .2); m.almofada((0, .46, -.05), (.6, .18, .66), "couro", .25); m.em(0, .72, .34, rx=10); m.almofada((0, 0, 0), (.8, .75, .22), "couro", .28); m.fim()
    for s in (-1, 1): m.almofada((s * .37, .46, -.02), (.18, .42, .82), "couro", .3)
    for x in (-.32, .32):
        for z in (-.32, .32): m.cil((x, 0, z), (x, .2, z), .02, .03, "madeira_escura", 10)
    m.objeto(subdiv=1); colisor("Col", (-.45, 0, -.44), (.45, .95, .46))
@modelo
def mesa_centro():
    m = Malha("Mesa"); m.caixa((-.55, .37, -.3), (.55, .41, .3), "madeira_escura"); m.caixa((-.5, .13, -.26), (.5, .15, .26), "madeira_escura")
    for x in (-.5, .5):
        for z in (-.25, .25): m.caixa((x - .025, 0, z - .025), (x + .025, .37, z + .025), "madeira_escura")
    m.objeto(bisel=.006); colisor("Col", (-.55, 0, -.3), (.55, .41, .3))
@modelo
def tapete(): m = Malha("Tapete"); m.caixa((-1.45, 0, -.95), (1.45, .014, .95), "tapete", uv01="c"); m.objeto(bisel=.004)

def corpo_gavetas(nome, w, h, d, cols, linhas, mat, y0, tampo=.03):
    """movel com vaos; frente em -z. vaos abertos para gavetas de tamanho (w/cols, hg)"""
    m = Malha(nome); hg = (h - y0 - tampo) / linhas; lw = w / cols; e = .018
    m.caixa((-w / 2 - .02, h - tampo, -d / 2 - .02), (w / 2 + .02, h, d / 2), mat); m.caixa((-w / 2, y0, d / 2 - .012), (w / 2, h - tampo, d / 2), mat)
    for k in range(cols + 1): x = -w / 2 + k * lw; x = min(max(x, -w / 2 + e / 2), w / 2 - e / 2); m.caixa((x - e / 2, y0, -d / 2 + .004), (x + e / 2, h - tampo, d / 2 - .012), mat)
    for k in range(linhas + 1): y = y0 + k * hg; m.caixa((-w / 2 + e, y - e / 2, -d / 2 + .006), (w / 2 - e, y + e / 2, d / 2 - .012), mat)
    for x in (-w / 2 + .04, w / 2 - .04):
        for z in (-d / 2 + .04, d / 2 - .04): m.caixa((x - .02, 0, z - .02), (x + .02, y0, z + .02), mat)
    return m
def gaveta(w, h, d, mat, pux="latao"):
    """origem no centro da frente; corpo cresce para +z"""
    m = Malha("Gaveta"); w -= .026; h -= .026; e = .01
    m.caixa((-w / 2, -h / 2, -.018), (w / 2, h / 2, 0), mat); wi = w - .02; b = -h / 2 + .01; tt = h / 2 - .03
    m.caixa((-wi / 2, b, 0), (wi / 2, b + e, d - .05), "madeira_clara")
    for s in (-1, 1): m.caixa((s * wi / 2, b, 0), (s * (wi / 2 - e), tt, d - .05), "madeira_clara")
    m.caixa((-wi / 2, b, d - .06), (wi / 2, tt, d - .05), "madeira_clara"); m.caixa((-wi / 2, b, 0), (wi / 2, tt, .008), "madeira_clara")
    for s in ((-1, 1) if w > .5 else (0,)):
        x = s * w * .28; m.cil((x, 0, -.018), (x, 0, -.035), .006, .006, pux, 8); m.torno((x, 0, -.042), [(0, -.013), (.01, -.009), (.014, 0), (.01, .009), (0, .013)], pux, 12)
    m.objeto(bisel=.003)
@modelo
def rack_tv(): corpo_gavetas("Rack", 1.7, .5, .42, 3, 1, "madeira_escura", .2).objeto(bisel=.005); colisor("Col", (-.87, 0, -.23), (.87, .5, .21))
@modelo
def gaveta_rack(): gaveta(1.7 / 3, .27, .42, "madeira_escura")
@modelo
def aparador(): corpo_gavetas("Aparador", 1.1, .82, .36, 2, 1, "madeira_clara", .62).objeto(bisel=.005); colisor("Col", (-.57, 0, -.2), (.57, .82, .18))
@modelo
def gaveta_aparador(): gaveta(.55, .17, .36, "madeira_clara", "ferro")
@modelo
def criado_mudo(): corpo_gavetas("Criado", .46, .56, .38, 1, 2, "madeira_escura", .14).objeto(bisel=.005); colisor("Col", (-.25, 0, -.21), (.25, .56, .19))
@modelo
def gaveta_criado(): gaveta(.46, .195, .38, "madeira_escura")
@modelo
def tv():
    m = Malha("TV"); m.caixa((-.62, -.36, 0), (.62, .36, .035), "plastico_preto"); m.caixa((-.3, -.2, .035), (.3, .15, .08), "plastico_preto"); m.objeto(bisel=.006)
    t = Malha("Tela"); t.quad([(.605, -.335, -.0015), (-.605, -.335, -.0015), (-.605, .345, -.0015), (.605, .345, -.0015)], "tela_tv"); t.objeto()
@modelo
def estante():
    m = Malha("Estante"); w, h, d = .95, 2.05, .3
    for x in (-w / 2, w / 2 - .025): m.caixa((x, 0, -d / 2), (x + .025, h, d / 2), "madeira_escura")
    m.caixa((-w / 2, 0, d / 2 - .01), (w / 2, h, d / 2), "madeira_escura")
    for y in (.06, .45, .84, 1.23, 1.62, 2.03): m.caixa((-w / 2, y, -d / 2), (w / 2, y + .024, d / 2 - .01), "madeira_escura")
    m.objeto(bisel=.004); r = random.Random(4); b = Malha("Livros")
    for y in (.084, .474, .864, 1.254, 1.644):
        x = -w / 2 + .04
        while x < w / 2 - .09:
            if r.random() < .1: x += r.uniform(.05, .18); continue
            e, a, p = r.uniform(.018, .05), r.uniform(.19, .3), r.uniform(.14, .2); q = r.choice(["livro_a", "livro_b", "livro_c", "couro", "azul"])
            b.em(x, y, 0, rz=r.choice([0, 0, 0, 0, -5])); b.caixa((0, 0, -.12), (e, a, -.12 + p), q); b.caixa((.003, a - .001, -.117), (e - .003, a + .001, -.12 + p), "branco"); b.fim(); x += e + .003
    b.objeto(); colisor("Col", (-w / 2, 0, -d / 2), (w / 2, h, d / 2))
@modelo
def vaso_flores():
    m = Malha("Vaso"); m.torno((0, 0, 0), [(0, 0), (.055, 0), (.085, .06), (.09, .12), (.05, .2), (.045, .24), (.06, .27), (.052, .27), (.038, .23), (0, .2)], "azul", 24); m.objeto(suave=60, subdiv=1)
    r = random.Random(3); f = Malha("Flores")
    for k in range(17):
        a = r.uniform(0, 6.28); d = r.uniform(.03, .17); h = r.uniform(.42, .62); p0 = Vector((0, .2, 0)); p2 = Vector((math.cos(a) * d, h, math.sin(a) * d)); p1 = Vector((math.cos(a) * d * .3, .38, math.sin(a) * d * .3))
        f.tubo([p0, p1, p2], .0028, "verde_folha", 5); cor = "petala_" + r.choice("aabc"); n = r.choice([8, 11]); t = r.uniform(.028, .042); inc = Vector((math.cos(a) * d * 3, 1, math.sin(a) * d * 3)).normalized(); u = inc.orthogonal().normalized(); w = inc.cross(u)
        for c, esc, sobe in ((0, 1., .25), (.4, .7, .7)):
            for j in range(n):
                b = 2 * math.pi * j / n + c; di = u * math.cos(b) + w * math.sin(b); la = inc.cross(di) * t * .28 * esc; q = p2 + inc * .002
                f.quad([q - la * .4, q + la * .4, q + di * t * esc + inc * t * sobe * esc + la, q + di * t * esc + inc * t * sobe * esc - la], cor, dupla=True)
        f.torno(tuple(p2), [(0, -.004), (.009, 0), (.009, .006), (0, .011)], "latao" if cor != "petala_c" else "terra", 8)
        if k % 2:
            b = a + 1; di = Vector((math.cos(b), .5, math.sin(b))) * .07; la = Vector((-math.sin(b), 0, math.cos(b))) * .014
            f.quad([p1, p1 + di * .5 + la, p1 + di, p1 + di * .5 - la], "verde_folha", dupla=True)
    f.objeto(suave=180)
@modelo
def planta_vaso():
    m = Malha("Vaso"); m.torno((0, 0, 0), [(0, 0), (.14, 0), (.19, .3), (.21, .3), (.21, .34), (.18, .34), (.17, .3), (0, .3)], "telha", 20); m.torno((0, .295, 0), [(.175, 0), (0, .015)], "terra", 16); m.objeto(subdiv=1); r = random.Random(8); f = Malha("Folhas")
    for k in range(34):
        a = k * 2.4; L = r.uniform(.35, .75); inc = r.uniform(.3, 1.1); w = r.uniform(.025, .045); p = [Vector((math.cos(a) * L * inc * t * .75, .3 + L * (t - .45 * inc * t * t), math.sin(a) * L * inc * t * .75)) for t in (0, .3, .6, .85, 1)]; la = Vector((-math.sin(a), 0, math.cos(a)))
        for j, (w0, w1) in enumerate(((.3, .9), (.9, 1), (1, .6), (.6, .02))): f.quad([p[j] - la * w * w0, p[j] + la * w * w0, p[j + 1] + la * w * w1, p[j + 1] - la * w * w1], "verde_folha", dupla=True)
    f.objeto(suave=180)
@modelo
def abajur():
    m = Malha("Base"); m.torno((0, 0, 0), [(0, 0), (.075, 0), (.075, .015), (.02, .03), (.035, .09), (.045, .14), (.02, .2), (.009, .22), (.009, .3), (0, .3)], "latao", 20); m.objeto(suave=60, subdiv=1)
    c = Malha("Cupula"); c.torno((0, .24, 0), [(.15, 0), (.095, .2)], "cupula", 24); c.torno((0, .24, 0), [(.093, .2), (.148, 0)], "cupula", 24); c.torno((0, .27, 0), [(0, 0), (.028, .03), (.028, .06), (0, .09)], "lampada", 12); c.objeto(subdiv=1)
@modelo
def luminaria():
    m = Malha("Luminaria"); m.cil((0, 0, 0), (0, -.03, 0), .06, .06, "latao", 20); m.cil((0, -.03, 0), (0, -.3, 0), .006, .006, "ferro", 8); m.torno((0, -.46, 0), [(.19, 0), (.17, .06), (.07, .14), (.03, .17), (0, .17)], "verde", 24); m.torno((0, -.46, 0), [(0, .16), (.065, .135), (.165, .055), (.187, 0)], "branco", 24)
    m.objeto(suave=60, subdiv=1); l = Malha("Bulbo"); l.torno((0, -.45, 0), [(0, 0), (.03, .02), (.035, .05), (.02, .1), (0, .1)], "lampada", 12); l.objeto(suave=80)
def moldura(nome, w, h, img, b=.045, mat="madeira_escura"):
    m = Malha("Moldura"); W, H = w / 2, h / 2
    for a, c in (((-W - b, -H - b), (W + b, -H)), ((-W - b, H), (W + b, H + b)), ((-W - b, -H), (-W, H)), ((W, -H), (W + b, H))): m.caixa((*a, 0), (*c, .03), mat)
    m.objeto(bisel=.006); t = Malha("Tela"); t.quad([(-W, -H, .012), (W, -H, .012), (W, H, .012), (-W, H, .012)], img); t.objeto()
@modelo
def quadro_1(): moldura("q", 1.1, .8, "quadro_1", .06, "madeira_clara")
@modelo
def quadro_2(): moldura("q", .75, .75, "quadro_2")
@modelo
def quadro_3(): moldura("q", .55, .7, "quadro_3", .04, "latao")
@modelo
def foto_1(): moldura("f", .3, .24, "foto_1", .022)
@modelo
def foto_2(): moldura("f", .2, .26, "foto_2", .02, "latao")
@modelo
def foto_3(): moldura("f", .2, .2, "foto_3", .02, "madeira_clara")
@modelo
def mesa_jantar():
    m = Malha("Mesa"); m.caixa((-.6, .73, -.42), (.6, .765, .42), "madeira_clara"); m.caixa((-.53, .64, -.35), (.53, .73, .35), "madeira_clara")
    for x in (-.53, .53):
        for z in (-.35, .35): m.cil((x, 0, z), (x, .73, z), .024, .036, "madeira_clara", 12)
    m.objeto(bisel=.006); colisor("Col", (-.6, 0, -.42), (.6, .765, .42))
@modelo
def cadeira():
    m = Malha("Cadeira"); m.caixa((-.21, .43, -.2), (.21, .46, .21), "madeira_clara")
    for x in (-.18, .18): m.cil((x, 0, -.17), (x, .43, -.17), .016, .022, "madeira_clara", 10); m.tubo([(x, 0, .2), (x, .45, .18), (x, .92, .25)], .018, "madeira_clara", 10)
    for y, z in ((.6, .2), (.72, .218), (.86, .24)): m.caixa((-.18, y, z - .01), (.18, y + .06, z + .01), "madeira_clara")
    for z in (-.17, .19): m.cil((-.18, .2, z), (.18, .2, z), .01, .01, "madeira_clara", 8)
    m.objeto(bisel=.004); colisor("Col", (-.21, 0, -.2), (.21, .9, .25))
@modelo
def bancada():
    # encostada na parede x+, frente para -x; comprimento em z 0..2.9
    m = Malha("Bancada"); m.caixa((0, .08, 0), (.58, .86, 2.9), "madeira_clara"); m.caixa((.06, 0, .02), (.58, .08, 2.88), "plastico_preto")
    for z0, z1 in ((0, .86), (1.36, 2.9)): m.caixa((-.03, .86, z0), (.6, .9, z1), "concreto")
    m.caixa((-.03, .86, .86), (.1, .9, 1.36), "concreto"); m.caixa((.5, .86, .86), (.6, .9, 1.36), "concreto")
    m.caixa((.1, .7, .86), (.5, .71, 1.36), "cromado")
    for a, b in (((.1, .71, .86), (.105, .905, 1.36)), ((.495, .71, .86), (.5, .905, 1.36)), ((.1, .71, .86), (.5, .905, .865)), ((.1, .71, 1.355), (.5, .905, 1.36))): m.caixa(a, b, "cromado")
    for k in range(5):
        z = .03 + k * .575
        if k == 3: continue   # vao das gavetas
        m.caixa((-.018, .12, z), (0, .83, z + .55), "madeira_clara"); m.cil((-.04, .74, z + .48), (-.04, .62, z + .48), .006, .006, "ferro", 8)
    m.tubo([(.55, .9, 1.11), (.55, 1.12, 1.11), (.5, 1.18, 1.11), (.38, 1.18, 1.11), (.34, 1.12, 1.11)], .012, "cromado", 10)
    for z in (1.02, 1.2): m.cil((.55, .9, z), (.55, .95, z), .018, .014, "cromado", 12)
    m.objeto(bisel=.004); colisor("Col", (-.03, 0, 0), (.6, .9, 2.9))
@modelo
def gaveta_cozinha(): gaveta(.575, .24, .5, "madeira_clara", "ferro")
@modelo
def armario_alto():
    m = Malha("Armario"); m.caixa((0, 0, 0), (.34, .7, 1.1), "madeira_clara")
    for z in (.01, .555): m.caixa((-.018, .01, z), (0, .69, z + .535), "madeira_clara")
    for z in (.5, .6): m.cil((-.035, .06, z), (-.035, .18, z), .006, .006, "ferro", 8)
    m.objeto(bisel=.004)
@modelo
def fogao():
    m = Malha("Fogao"); m.caixa((-.28, .06, -.3), (.28, .86, .3), "branco"); m.caixa((-.28, .86, -.3), (.28, .875, .3), "cromado"); m.caixa((-.23, .2, -.318), (.23, .62, -.3), "plastico_preto"); m.cil((-.22, .66, -.345), (.22, .66, -.345), .01, .01, "cromado", 10); m.caixa((-.28, .875, .27), (.28, 1.25, .3), "branco")
    for k in range(5): m.cil((-.2 + k * .1, .77, -.3), (-.2 + k * .1, .77, -.33), .02, .017, "plastico_preto", 12)
    for x in (-.13, .13):
        for z in (-.13, .13):
            m.cil((x, .875, z), (x, .89, z), .045, .04, "ferro", 16)
            for a in range(4): c, s = math.cos(a * math.pi / 2), math.sin(a * math.pi / 2); m.cil((x + c * .03, .905, z + s * .03), (x + c * .1, .905, z + s * .1), .005, .005, "ferro", 6)
    m.torno((-.13, .908, .13), [(0, 0), (.1, 0), (.105, .02), (.1, .1), (.06, .13), (.02, .135), (.02, .155), (0, .16)], "vermelho", 24); m.tubo([(-.03, .97, .13), (.04, 1.0, .13), (.06, 1.05, .13)], .012, "vermelho", 8); m.tubo([(-.22, 1.03, .13), (-.18, 1.13, .13), (-.08, 1.13, .13), (-.04, 1.03, .13)], .007, "ferro", 8)
    m.objeto(bisel=.005); colisor("Col", (-.28, 0, -.3), (.28, 1., .3))
@modelo
def geladeira():
    m = Malha("Geladeira"); m.caixa((-.32, .06, -.27), (.32, 1.62, .33), "creme"); m.caixa((-.32, .07, -.325), (.32, 1.08, -.275), "creme"); m.caixa((-.32, 1.1, -.325), (.32, 1.61, -.275), "creme")
    for y0, y1 in ((.75, 1.02), (1.15, 1.35)): m.cil((-.26, y0, -.365), (-.26, y1, -.365), .011, .011, "cromado", 10)
    m.objeto(bisel=.02); colisor("Col", (-.32, 0, -.33), (.32, 1.62, .33))
@modelo
def cama():
    m = Malha("Armacao"); w = 1.45
    m.caixa((0, .18, -w / 2), (2.0, .3, w / 2), "madeira_escura"); m.caixa((-.02, 0, -w / 2 - .04), (.05, 1.05, w / 2 + .04), "madeira_escura"); m.caixa((1.98, 0, -w / 2 - .02), (2.03, .5, w / 2 + .02), "madeira_escura")
    for z in (-.4, 0, .4): m.caixa((.05, .5, z - .16), (.065, .95, z + .16), "madeira_escura")
    m.objeto(bisel=.008); t = Malha("Tecidos"); t.almofada((1.02, .4, 0), (1.94, .26, w - .02), "lencol", .15); t.almofada((1.25, .455, 0), (1.52, .22, w + .05), "manta", .13, 16)
    for z in (-.35, .35): t.em(.32, .6, z, rz=14, ry=z * 14); t.almofada((0, 0, 0), (.42, .16, .62), "lencol", .5); t.fim()
    t.objeto(suave=90, subdiv=1); colisor("Col", (0, 0, -w / 2), (2.03, .56, w / 2))
@modelo
def guarda_roupa():
    m = Malha("Armario"); m.caixa((-.8, .08, -.27), (.8, 2.1, .3), "madeira_escura"); m.caixa((-.83, 2.1, -.31), (.83, 2.15, .3), "madeira_escura"); m.caixa((-.78, 0, -.25), (.78, .08, .28), "madeira_escura")
    for k in range(3): x = -.79 + k * .53; m.caixa((x, .1, -.292), (x + .52, 2.08, -.27), "madeira_escura"); m.caixa((x + .07, .2, -.3), (x + .45, 1.98, -.29), "madeira_escura"); m.torno((x + (.47 if k != 1 else .05), 1.05, -.31), [(0, -.012), (.012, 0), (0, .012)], "latao", 10)
    m.objeto(bisel=.005); colisor("Col", (-.83, 0, -.31), (.83, 2.15, .3))
@modelo
def vaso_sanitario():
    m = Malha("Louca"); m.torno((0, 0, 0), [(0, 0), (.12, 0), (.11, .12), (.13, .25), (.19, .38), (.2, .41), (.16, .41), (.12, .3), (0, .25)], "louca", 28); m.caixa((-.2, .4, .14), (.2, .78, .34), "louca"); m.caixa((-.21, .78, .13), (.21, .81, .35), "louca"); m.torno((0, .41, 0), [(.2, 0), (.205, .02), (0, .03)], "branco", 28); m.objeto(suave=50, subdiv=1); colisor("Col", (-.2, 0, -.2), (.2, .8, .35))
@modelo
def pia_banheiro():
    m = Malha("Louca"); m.torno((0, 0, 0), [(0, 0), (.1, 0), (.07, .1), (.065, .6), (.12, .7), (.24, .82), (.25, .85), (.22, .85), (.14, .75), (0, .72)], "louca", 28); m.tubo([(0, .82, .22), (0, .97, .21), (0, .97, .08)], .011, "cromado", 10); m.objeto(suave=50, subdiv=1)
    e = Malha("Espelho"); e.caixa((-.24, 1.2, .3), (.24, 1.85, .32), "madeira_escura"); e.caixa((-.21, 1.23, .295), (.21, 1.82, .3), "cromado"); e.objeto(bisel=.003); colisor("Col", (-.24, 0, -.22), (.24, .85, .3))
@modelo
def chuveiro():
    m = Malha("Chuveiro"); m.tubo([(0, 2.1, 0), (0, 2.1, -.35)], .011, "cromado", 10); m.torno((0, 1.98, -.36), [(0, 0), (.06, 0), (.07, .03), (.05, .1), (0, .13)], "branco", 20); m.cil((0, 1.05, 0), (0, 1.05, -.05), .03, .02, "cromado", 12); m.objeto(suave=50)
    c = Malha("Cortina"); pregas(c, 0, .9, .25, 2., -.95, "cortina", 9, .035); c.cil((-.9, 2.02, -.95), (.9, 2.02, -.95), .012, .012, "cromado", 10); c.objeto(suave=180)
def pregas(m, x0, x1, y0, y1, z, mat, ondas, amp, n=0):
    n = n or ondas * 8; ny = 8; b = m._vs([(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * j / ny, z + math.sin(i / n * ondas * 6.283) * amp * (1.1 - .45 * j / ny) + .01 * math.sin(i * 1.7)) for j in range(ny + 1) for i in range(n + 1)])
    for j in range(ny):
        for i in range(n):
            q = [b + j * (n + 1) + i, b + j * (n + 1) + i + 1, b + (j + 1) * (n + 1) + i + 1, b + (j + 1) * (n + 1) + i]; uv = [(k[0] / n * (x1 - x0) * 3, k[1] / ny * (y1 - y0) * 2) for k in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]; m.face(q, mat, uv); m.face(q[::-1], mat, uv[::-1])
@modelo
def cortina():
    # par de cortinas para vao de 2.4 m; origem no varao central
    m = Malha("Cortina"); pregas(m, -1.62, -1.18, -2.28, 0, 0, "cortina", 6, .04); pregas(m, 1.18, 1.62, -2.28, 0, 0, "cortina", 6, .04); m.objeto(suave=180)
    v = Malha("Varao"); v.cil((-1.72, .02, 0), (1.72, .02, 0), .013, .013, "ferro", 10)
    for s in (-1, 1): v.torno((s * 1.74, 0, 0), [(0, -.01), (.028, .02), (0, .05)], "ferro", 12); v.cil((s * 1.4, .02, 0), (s * 1.4, .02, -.1), .008, .008, "ferro", 8)
    v.objeto()
@modelo
def cortina_janela():
    m = Malha("Cortina"); pregas(m, -1.0, -.68, -1.4, 0, 0, "cortina", 5, .03); pregas(m, .68, 1.0, -1.4, 0, 0, "cortina", 5, .03); m.cil((-1.1, .02, 0), (1.1, .02, 0), .012, .012, "ferro", 10); m.objeto(suave=180)
@modelo
def maquina_lavar():
    m = Malha("Maquina"); m.caixa((-.3, .02, -.3), (.3, .85, .3), "branco"); m.caixa((-.3, .85, .16), (.3, .98, .3), "branco"); m.caixa((-.26, .85, -.26), (.26, .865, .13), "plastico_preto")
    for k in range(3): m.cil((-.15 + k * .15, .92, .16), (-.15 + k * .15, .92, .14), .025, .022, "cromado", 14)
    m.objeto(bisel=.012); colisor("Col", (-.3, 0, -.3), (.3, .98, .3))
@modelo
def tanque():
    m = Malha("Tanque"); m.caixa((-.28, 0, -.2), (.28, .5, .25), "concreto")
    for a, b in (((-.32, .5, -.28), (-.27, .86, .28)), ((.27, .5, -.28), (.32, .86, .28)), ((-.32, .5, -.28), (.32, .86, -.23)), ((-.32, .5, .23), (.32, .86, .28))): m.caixa(a, b, "concreto")
    m.caixa((-.3, .5, -.26), (.3, .55, .26), "concreto"); m.tubo([(0, 1.05, .3), (0, 1.05, .15), (0, 1., .12)], .012, "latao", 10); m.objeto(bisel=.01); colisor("Col", (-.32, 0, -.28), (.32, .86, .28))
@modelo
def balde():
    m = Malha("Balde"); m.torno((0, 0, 0), [(0, 0), (.1, 0), (.135, .26), (.142, .26), (.142, .27), (.13, .27), (.097, .012), (0, .012)], "metal", 28); m.objeto(suave=50, subdiv=1); a = Malha("Alca"); a.tubo([(math.cos(t) * .14, .25 - math.sin(t) * .02 , math.sin(t) * .14 + .0) for t in [math.pi * k / 12 for k in range(13)]], .004, "ferro", 6); a.objeto()
@modelo
def prateleira():
    m = Malha("Prateleira")
    for y in (0, .38): m.caixa((-.6, y, -.13), (.6, y + .025, .13), "madeira_velha")
    for k, (x, c, h, r) in enumerate(((-.5, "verde", .16, .05), (-.36, "creme", .2, .045), (-.2, "vermelho", .13, .06), (.1, "azul", .22, .04), (.24, "branco", .18, .055), (.45, "ferro", .1, .07))): m.torno((x, .025 + .38 * (k % 2), 0), [(0, 0), (r, 0), (r, h * .8), (r * .5, h), (0, h)], c, 16)
    m.caixa((-.02, .025, -.1), (.36, .2, .1), "madeira_clara"); m.objeto(bisel=.003)
@modelo
def caneca():
    m = Malha("Caneca"); m.torno((0, 0, 0), [(0, 0), (.036, 0), (.04, .01), (.04, .09), (.036, .09), (.035, .012), (0, .012)], "louca", 22); m.tubo([(.038, .075, 0), (.062, .07, 0), (.066, .045, 0), (.056, .022, 0), (.038, .02, 0)], .005, "louca", 8); m.torno((0, .062, 0), [(.0355, 0), (0, 0)], "terra", 16); m.objeto(suave=50, subdiv=1)
@modelo
def radio():
    m = Malha("Radio"); m.caixa((-.15, 0, -.05), (.15, .17, .05), "madeira_escura"); m.caixa((-.135, .015, -.054), (.03, .155, -.05), "cortina"); m.caixa((.045, .09, -.054), (.135, .15, -.05), "creme")
    for x in (.065, .115): m.cil((x, .045, -.05), (x, .045, -.07), .017, .014, "latao", 14)
    m.cil((.12, .17, .03), (.24, .5, .03), .003, .002, "cromado", 6); m.objeto(bisel=.006)
@modelo
def relogio():
    m = Malha("Relogio"); m.cil((0, 0, 0), (0, 0, .035), .15, .15, "madeira_escura", 32); m.cil((0, 0, .035), (0, 0, .038), .13, .13, "branco", 32)
    for k in range(12): a = k * math.pi / 6; m.em(0, 0, .039, rz=math.degrees(a)); m.caixa((-.004, .1, -.001), (.004, .12, .001), "plastico_preto"); m.fim()
    m.em(0, 0, .041, rz=-172); m.caixa((-.005, 0, -.001), (.005, .07, .001), "plastico_preto"); m.fim(); m.em(0, 0, .042, rz=-258); m.caixa((-.003, 0, -.001), (.003, .1, .001), "plastico_preto"); m.fim(); m.objeto()
@modelo
def cadeira_balanco():
    m = Malha("Cadeira"); m.em(0, 0, 0, rx=-6)
    for x in (-.27, .27):
        m.tubo([(x, .02 + .55 * (k / 6) ** 2 * .18, k * .08) for k in range(-6, 7)], .018, "madeira_velha", 8); m.cil((x, .03, -.25), (x, .62, -.25), .018, .018, "madeira_velha", 10); m.tubo([(x, .03, .22), (x, .45, .22), (x, 1.12, .38)], .02, "madeira_velha", 10); m.caixa((x - .035, .62, -.3), (x + .035, .645, .26), "madeira_velha")
    for k in range(6): m.caixa((-.26, .4, -.26 + k * .082), (.26, .415, -.195 + k * .082), "madeira_velha")
    for k in range(5): m.em(-.2 + k * .1, .45, .225, rx=13.5); m.caixa((-.03, 0, -.007), (.03, .62, .007), "madeira_velha"); m.fim()
    m.fim(); m.objeto(bisel=.004); colisor("Col", (-.3, 0, -.32), (.3, 1.1, .42))
@modelo
def folha_papel(): m = Malha("Papel"); m.quad([(-.075, .001, .105), (.075, .001, .105), (.075, .001, -.105), (-.075, .001, -.105)], "papel", dupla=True); m.objeto()

# ---------------------------------------------------------------- cidade
def altura(x, z):
    """relevo: patio plano, encosta descendo para o vale (-z) e serras no fundo"""
    ss = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, (v - a) / (b - a))))
    y = -.45 - 11 * ss(13, 85, -z); d = math.hypot(x, z - 3)
    y += ss(18, 70, d) * (math.sin(x * .031 + 1) * math.cos(z * .027) * 1.8 + math.sin(x * .011) * 1.5)
    s = math.sin(x * .012 + 2) * .5 + math.sin(x * .031) * .25 + math.sin(z * .017 + x * .006) * .3
    y += ss(190, 420, d) * (30 + 22 * s) + 16 * ss(45, 160, z) * (1 + .3 * s)
    return y
@modelo
def terreno():
    xs = sorted(set([-520 + k * 26 for k in range(41)] + [-60 + k * 3 for k in range(41)])); zs = sorted(set([-520 + k * 26 for k in range(41)] + [-90 + k * 3 for k in range(47)]))
    m = Malha("Terreno"); b = m._vs([(x, altura(x, z) - (.9 if -5 < x < 5 and -3 < z < 10 else 0), z) for z in zs for x in xs]); n = len(xs)
    for j in range(len(zs) - 1):
        for i in range(n - 1): q = [b + (j + 1) * n + i, b + (j + 1) * n + i + 1, b + j * n + i + 1, b + j * n + i]; m.face(q, "terreno", [(m.v[k].x / 4, m.v[k].z / 4) for k in q])
    m.objeto(suave=180); colisor("Chao", (-20, -1.45, -13), (20, -.45, 24))
    r = Malha("Rua"); L = [(-60 + k * 3) for k in range(41)]
    for a, c in zip(L, L[1:]): r.quad([(a, altura(a, -9) + .03, -8.2), (c, altura(c, -9) + .03, -8.2), (c, altura(c, -12) + .03, -13), (a, altura(a, -12) + .03, -13)], "asfalto", uv=[(a / 3, 0), (c / 3, 0), (c / 3, 1.6), (a / 3, 1.6)])
    Z = [-13 - k * 3 for k in range(26)]
    for a, c in zip(Z, Z[1:]): r.quad([(7, max(altura(x, a) for x in (7, 9, 12)) + .06, a), (12, max(altura(x, a) for x in (7, 9, 12)) + .06, a), (12, max(altura(x, c) for x in (7, 9, 12)) + .06, c), (7, max(altura(x, c) for x in (7, 9, 12)) + .06, c)], "asfalto", uv=[(0, a / 3), (1.6, a / 3), (1.6, c / 3), (0, c / 3)])
    r.objeto(suave=180)
def casinha(w, d, h, parede_, acesas, seed):
    r = random.Random(seed); m = Malha("Casinha"); m.caixa((-w / 2, -2, -d / 2), (w / 2, h, d / 2), parede_); c = h + d * .24; b = .45
    for s in (-1, 1):
        q = [(-s * (w / 2 + b), h - .1, s * (d / 2 + b)), (s * (w / 2 + b), h - .1, s * (d / 2 + b)), (s * (w / 2 + b), c, 0), (-s * (w / 2 + b), c, 0)]; m.quad(q, "telha", uv=[(0, 0), (w / 1.6, 0), (w / 1.6, d / 3), (0, d / 3)]); m.quad([(x, y - .1, z) for x, y, z in reversed(q)], "madeira_velha")
        i = m._vs([(s * w / 2, h, s * d / 2), (s * w / 2, h, -s * d / 2), (s * w / 2, c - .1, 0)]); m.face((i, i + 1, i + 2), parede_)
        for k, x in enumerate((-w * .3, 0, w * .3)):
            z = s * d / 2; j = "janela_acesa" if (k + (s > 0)) in acesas else "janela_escura"
            if k == 1: m.caixa((x - .45, 0, z - .04), (x + .45, 2.1, z + .04), "madeira_velha")
            else: m.caixa((x - .55, .95, z - .05), (x + .55, 2.05, z + .05), "madeira_escura"); m.caixa((x - .47, 1.03, z - .06), (x - .02, 1.97, z + .06), j); m.caixa((x + .02, 1.03, z - .06), (x + .47, 1.97, z + .06), j)
    m.caixa((w * .28, h, -.3 - d * .2), (w * .28 + .6, c + .7, .2 - d * .2), "concreto"); m.objeto()
@modelo
def casa_vizinha_a(): casinha(9, 7, 2.9, "parede_externa", {1, 2}, 1)
@modelo
def casa_vizinha_b(): casinha(7, 8, 3., "parede_quarto", {2}, 2)
@modelo
def casa_vizinha_c(): casinha(8, 6.5, 2.7, "parede_sala", {0, 3}, 3)
@modelo
def igreja():
    m = Malha("Igreja"); m.caixa((-4.5, -3, 0), (4.5, 7, 18), "parede_sala"); m.caixa((-2.2, -3, -2.5), (2.2, 13, 1.9), "parede_sala")
    for s in (-1, 1): q = [(s * 5, 6.8, s * -0. + (18.4 if s > 0 else -.3)), (s * 5, 6.8, -.3 if s > 0 else 18.4), (0, 10.4, -.3 if s > 0 else 18.4), (0, 10.4, 18.4 if s > 0 else -.3)]; m.quad(q, "telha", uv=[(0, 0), (12, 0), (12, 4), (0, 4)], dupla=True)
    m.quad([(-4.5, 7, 18), (4.5, 7, 18), (0, 10.3, 18), (0, 10.3, 18)], "parede_sala"); m.quad([(4.5, 7, 0), (-4.5, 7, 0), (0, 10.3, 0), (0, 10.3, 0)], "parede_sala"); m.caixa((-2.5, 13, -2.8), (2.5, 13.3, 2.2), "concreto")
    for q in (((-2.4, -2.7), (2.4, -2.7)), ((2.4, -2.7), (2.4, 2.1)), ((2.4, 2.1), (-2.4, 2.1)), ((-2.4, 2.1), (-2.4, -2.7))): i = m._vs([(q[1][0], 13.3, q[1][1]), (q[0][0], 13.3, q[0][1]), (0, 18.5, -.3)]); m.face((i, i + 1, i + 2), "telha")
    m.caixa((-.07, 18.3, -.37), (.07, 20.4, -.23), "ferro"); m.caixa((-.6, 19.5, -.37), (.6, 19.65, -.23), "ferro"); m.caixa((-1, -.2, -2.56), (1, 3, -2.4), "madeira_escura"); m.cil((0, 6.5, -2.6), (0, 6.5, -2.4), .9, .9, "janela_acesa", 24)
    for z in (-2.55, 1.85): m.caixa((-.7, 9.4, z), (.7, 11.8, z + .1), "janela_escura")
    m.objeto()
@modelo
def poste():
    m = Malha("Poste"); m.cil((0, -1, 0), (0, 8, 0), .16, .11, "concreto", 12); m.caixa((-.9, 7.3, -.06), (.9, 7.42, .06), "madeira_velha"); m.tubo([(0, 6.3, 0), (0, 6.8, -.8), (0, 6.9, -1.5)], .035, "ferro", 8); m.caixa((-.11, 6.83, -1.9), (.11, 6.95, -1.4), "ferro"); m.caixa((-.08, 6.81, -1.87), (.08, 6.83, -1.45), "lampada")
    for x in (-.8, 0, .8): m.cil((x, 7.42, 0), (x, 7.56, 0), .035, .025, "louca", 8)
    m.objeto()
    f = Malha("Fios")
    for x in (-.8, 0, .8):
        pts = [(x + 0, 7.56 - 1.0 * (1 - (2 * k / 10 - 1) ** 2), 0) for k in range(11)]; f.tubo([(p[0] + 18 * k / 10, p[1], 0) for k, p in enumerate(pts)], .012, "borracha", 4)
    f.objeto(suave=180)
def galho(m, p, d, t, cima=Vector((0, 1, 0))):
    d = d.normalized(); l = d.cross(cima); l = l.normalized() if l.length > .01 else Vector((1, 0, 0))
    for r in (l, d.cross(l)): m.quad([p - r * t * .5, p + r * t * .5, p + r * t * .5 + d * t, p - r * t * .5 + d * t], "folhagem", dupla=False)
@modelo
def araucaria():
    r = random.Random(12); m = Malha("Tronco"); H = 13; m.cil((0, -1, 0), (0, H * .6, 0), .34, .24, "casca", 14, False); m.cil((0, H * .6, 0), (0, H, 0), .24, .06, "casca", 12, False); f = Malha("Copa")
    for c, (y, n, L) in enumerate(((H * .66, 7, 3.2), (H * .74, 9, 3.6), (H * .82, 9, 3.4), (H * .9, 8, 2.8), (H * .97, 7, 1.9))):
        for k in range(n):
            a = 2 * math.pi * k / n + c * .5 + r.uniform(-.15, .15); l = L * r.uniform(.85, 1.1); D = Vector((math.cos(a), 0, math.sin(a))); p = [Vector((0, y, 0)) + D * l * t + Vector((0, l * .32 * t * t - .1 * t, 0)) for t in (0, .35, .7, 1)]
            for q, (r0, r1) in zip(zip(p, p[1:]), ((.06, .045), (.045, .03), (.03, .02))): m.cil(*q, r0, r1, "casca", 6, False)
            for j in range(9):
                di = (D * r.uniform(-.2, 1.) + Vector((r.uniform(-1, 1), r.uniform(.2, 1.1), r.uniform(-1, 1)))).normalized(); galho(f, p[3] - D * r.uniform(-.1, l * .3), di, r.uniform(.75, 1.15))
    m.objeto(suave=60); f.objeto(suave=0)
@modelo
def pinheiro():
    r = random.Random(5); m = Malha("Tronco"); m.cil((0, -.6, 0), (0, 7.5, 0), .16, .03, "casca", 10, False); m.objeto(); f = Malha("Copa")
    for j in range(16):
        y = 1. + j * .42; L = (1 - j / 17) * 2.1 + .25; n = 9 if j < 9 else 6
        for k in range(n): a = 2 * math.pi * k / n + j * .7; D = Vector((math.cos(a), -.28 + .03 * j, math.sin(a))); galho(f, Vector((0, y, 0)) + D * L * .12, D, L); 
    for k in range(3): galho(f, Vector((0, 6.9, 0)), Vector((math.cos(k * 2) * .2, 1, math.sin(k * 2) * .2)), .8)
    f.objeto(suave=0)
@modelo
def arbusto():
    r = random.Random(7); f = Malha("Copa")
    for k in range(46): a, e = r.uniform(0, 6.28), r.uniform(.0, 1.2); D = Vector((math.cos(a) * math.cos(e), math.sin(e) + .15, math.sin(a) * math.cos(e))); galho(f, D * r.uniform(0, .25), D, r.uniform(.45, .75))
    f.objeto(suave=0)
@modelo
def tufo_capim():
    m = Malha("Capim")
    for k in range(3): a = k * math.pi / 3; c, s = math.cos(a) * .28, math.sin(a) * .28; m.quad([(-c, -.03, -s), (c, -.03, s), (c, .42, s), (-c, .42, -s)], "capim")
    m.objeto(suave=0)
@modelo
def cerca():
    m = Malha("Cerca"); r = random.Random(2)
    for x in (0, 2.): m.caixa((x - .05, -.2, -.05), (x + .05, 1.15, .05), "madeira_velha")
    for y in (.35, .85): m.caixa((0, y, -.07), (2., y + .08, -.045), "madeira_velha")
    for k in range(13): x = .1 + k * .15; h = r.uniform(.98, 1.08); m.em(x, 0, -.08, rz=r.uniform(-1.5, 1.5)); m.caixa((-.05, .08, -.022), (.05, h, 0), "madeira_velha"); m.fim()
    m.objeto()
@modelo
def caminhonete():
    m = Malha("Lataria"); perfil = [(-2.35, .55), (-2.35, .95), (-2.15, 1.05), (-1.15, 1.12), (-.65, 1.68), (.45, 1.72), (.55, 1.1), (2.35, 1.1), (2.35, .55)]
    for s in (-1, 1): i = m._vs([(s * .84, y, z) for z, y in perfil]); m.face([i + k for k in (range(9) if s < 0 else reversed(range(9)))], "azul")
    for (z0, y0), (z1, y1) in zip(perfil, perfil[1:] + perfil[:1]):
        if (z0, z1) == (.55, 2.35): continue
        m.quad([(.84, y0, z0), (-.84, y0, z0), (-.84, y1, z1), (.84, y1, z1)], "azul")
    m.caixa((-.78, .7, .6), (.78, .74, 2.3), "ferro"); m.caixa((-.8, .74, .56), (.8, 1.1, .6), "azul"); m.quad([(.74, 1.17, -1.13), (-.74, 1.17, -1.13), (-.7, 1.62, -.72), (.7, 1.62, -.72)], "janela_escura")
    for s in (-1, 1):
        x = s * .845; q = [(x, 1.15, -.95), (x, 1.15, .4), (x, 1.62, .36), (x, 1.62, -.6)]; m.quad(q if s < 0 else q[::-1], "janela_escura")
        for z in (-1.5, 1.45): m.cil((s * .66, .36, z), (s * .88, .36, z), .36, .36, "borracha", 24); m.cil((s * .87, .36, z), (s * .89, .36, z), .2, .18, "cromado", 16)
        m.cil((s * .6, .85, -2.33), (s * .6, .85, -2.4), .11, .1, "vidro", 16); m.caixa((s * .78, .75, 2.34), (s * .62, .95, 2.37), "vermelho")
    m.caixa((-.9, .48, -2.46), (.9, .62, -2.34), "cromado"); m.caixa((-.9, .48, 2.34), (.9, .6, 2.44), "cromado"); m.caixa((-.45, .72, -2.37), (.45, .95, -2.34), "ferro"); m.objeto(bisel=.03); colisor("Col", (-.9, 0, -2.45), (.9, 1.7, 2.45))
@modelo
def caixa_dagua():
    m = Malha("Caixa"); m.torno((0, 0, 0), [(0, 9), (2.2, 9), (2.3, 9.2), (2.3, 12), (0, 13)], "metal", 24)
    for x in (-1.5, 1.5):
        for z in (-1.5, 1.5): m.cil((x * 1.2, -2, z * 1.2), (x, 9, z), .12, .12, "ferro", 8)
    m.objeto()

if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for n in (a or list(R)): zerar(); R[n](); exportar(n); print("OK", n)
