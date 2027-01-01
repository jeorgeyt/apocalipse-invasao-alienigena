"""Seres organicos esculpidos por campos de distancia (SDF) + OpenVDB.
blender -b --python personagens.py -- [jogador|gato|monstro|ovni]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comum import *
import numpy as np, openvdb
R = {}
def modelo(f): R[f.__name__] = f; return f
arr = lambda *p: np.array(p, np.float32)
DETALHE = 1.  # fracao de triangulos; o modelo da multidao usa bem menos

# ---------------------------------------------------------------- escultura: relevo fino aplicado na malha subdividida
def ondas(P, freq, semente, n=7):
    """ruido suave (-1..1) feito de ondas em direcoes sorteadas"""
    r = np.random.default_rng(semente); d = r.normal(size=(n, 3)); d = d / np.linalg.norm(d, axis=1, keepdims=True) * freq * r.uniform(.6, 1.4, (n, 1)); f = r.uniform(0, 6.283, n)
    return np.sin(P @ d.T + f).sum(1) / math.sqrt(n)
def veias(P, freq, semente, larg=.13):
    """linhas ramificadas onde o ruido cruza zero"""
    Q = P + np.stack([ondas(P, freq * .8, semente + k) for k in range(3)], 1) * (.5 / freq); return np.exp(-(ondas(Q, freq, semente + 9) / larg) ** 2)
def no_eixo(P, a, b):
    """posicao ao longo do segmento (0..1) e distancia ate ele"""
    a, b = arr(*a), arr(*b); v = b - a; t = np.clip((P - a) @ v / (v @ v), 0, 1); return t, np.linalg.norm(P - a - t[:, None] * v, axis=1)

class Sdf:
    def __init__(s, a, b, vox):
        s.a = np.array(a, np.float32) - vox * 4; s.vox = vox; n = np.ceil((np.array(b) + vox * 4 - s.a) / vox).astype(int) + 1; s.n = n
        s.ax = [s.a[k] + np.arange(n[k], dtype=np.float32) * vox for k in range(3)]; s.d = np.full(n, 1e3, np.float32)
    def _sub(s, lo, hi):
        i = [slice(max(0, int((lo[k] - s.a[k]) / s.vox)), max(0, min(s.n[k], int((hi[k] - s.a[k]) / s.vox) + 2))) for k in range(3)]
        return tuple(i), np.stack(np.meshgrid(*[s.ax[k][i[k]] for k in range(3)], indexing="ij"), -1)
    def _une(s, i, d, k, op):
        o = s.d[i]
        if op == "+": h = np.maximum(k - np.abs(o - d), 0) / k; s.d[i] = np.minimum(o, d) - h * h * k * .25
        else: d = -d; h = np.maximum(k - np.abs(o - d), 0) / k; s.d[i] = np.maximum(o, d) + h * h * k * .25
    def cap(s, a, b, ra, rb=None, k=.02, op="+"):
        rb = ra if rb is None else rb; a, b = arr(*a), arr(*b); m = max(ra, rb) + k * 1.5; i, p = s._sub(np.minimum(a, b) - m, np.maximum(a, b) + m)
        v = b - a; t = np.clip(((p - a) @ v) / (v @ v + 1e-9), 0, 1); s._une(i, np.linalg.norm(p - a - t[..., None] * v, axis=-1) - (ra + (rb - ra) * t), k, op); return s
    def eli(s, c, r, k=.02, op="+", rx=0, ry=0, rz=0):
        c, r = arr(*c), arr(*r); m = r.max() + k * 1.5; i, p = s._sub(c - m, c + m); q = p - c
        if rx or ry or rz: M = (Matrix.Rotation(math.radians(ry), 3, 'Y') @ Matrix.Rotation(math.radians(rx), 3, 'X') @ Matrix.Rotation(math.radians(rz), 3, 'Z')); q = q @ np.array(M, np.float32)
        l = np.linalg.norm(q / r, axis=-1); g = np.linalg.norm(q / (r * r), axis=-1); s._une(i, l * (l - 1) / np.maximum(g, 1e-6), k, op); return s
    def linha(s, pts, rs, k=.02, op="+"):
        for (a, b), (x, y) in zip(zip(pts, pts[1:]), zip(rs, rs[1:])): s.cap(a, b, x, y, k, op)
        return s
    def soma(s, f): s.d += f(*np.meshgrid(*s.ax, indexing="ij")).astype(np.float32); return s
    def malha(s, nome, mat, tris, escolher=None, eixoV=None, alisar=1, subdiv=0, esculpir=None):
        """subdiv + esculpir(P, N)->altura: esculpe numa copia densa, reduz para "tris" e herda as normais da copia densa"""
        g = openvdb.FloatGrid(s.vox * 3); g.copyFromArray(np.clip(s.d, -s.vox * 3, s.vox * 3).astype(np.float32)); v, q = g.convertToQuads(0.)
        v = v * s.vox + s.a; me = bpy.data.meshes.new(nome); me.from_pydata([(x, -z, y) for x, y, z in v.tolist()], [], q.tolist()); me.update()
        ob = bpy.data.objects.new(nome, me); bpy.context.collection.objects.link(ob)
        bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
        if alisar: a = ob.modifiers.new("s", "SMOOTH"); a.iterations = alisar; a.factor = .5
        tris = int(tris * DETALHE); n = len(q) * 2; alta = None
        if subdiv and DETALHE == 1.:
            a = ob.modifiers.new("Subdivisao", "SUBSURF"); a.levels = a.render_levels = subdiv; densa = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); ob.modifiers.clear(); ob.data = me = densa
            if esculpir:
                P = np.zeros(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", P); N = np.zeros_like(P); me.vertex_normals.foreach_get("vector", N); P, N = P.reshape(-1, 3), N.reshape(-1, 3); gd = lambda A: A[:, [0, 2, 1]] * arr(1, 1, -1)
                me.vertices.foreach_set("co", (P + N * esculpir(gd(P), gd(N))[:, None]).astype(np.float32).ravel()); me.update()
            for p in me.polygons: p.use_smooth = True
            n = len(me.polygons) * 2; alta = bpy.data.objects.new(nome + "_alta", me.copy()); bpy.context.collection.objects.link(alta)
        if n > tris: a = ob.modifiers.new("d", "DECIMATE"); a.ratio = tris / n
        if alta: a = ob.modifiers.new("n", "DATA_TRANSFER"); a.object = alta; a.use_loop_data = True; a.data_types_loops = {"CUSTOM_NORMAL"}; a.loop_mapping = "POLYINTERP_NEAREST"
        dg = bpy.context.evaluated_depsgraph_get(); novo = bpy.data.meshes.new_from_object(ob.evaluated_get(dg)); ob.modifiers.clear(); ob.data = novo; me = novo
        if alta: bpy.data.objects.remove(alta)
        mats = mat if isinstance(mat, list) else [mat]; me.materials.clear()
        for m in mats: me.materials.append(material(m))
        uv = me.uv_layers.new(name="UVMap")
        for p in me.polygons:
            c = p.center; cg = (c.x, c.z, -c.y); p.use_smooth = True; mi = escolher(cg) if escolher else 0; p.material_index = mi; tl = MAT[mats[mi]][1] if isinstance(MAT[mats[mi]], tuple) else 1
            N = p.normal; ng = (abs(N.x), abs(N.z), abs(N.y)); k = ng.index(max(ng))
            if eixoV is not None:
                ax = [0, 1, 2]; ax.remove(eixoV)
                if k == eixoV: iu, iv = ax
                else: ax.remove(k); iu, iv = ax[0], eixoV
            else: iu, iv = {0: (2, 1), 1: (0, 2), 2: (0, 1)}[k]
            for li, vi in zip(p.loop_indices, p.vertices): q = me.vertices[vi].co; w = (q.x, q.z, -q.y); uv.data[li].uv = (w[iu] / tl, w[iv] / tl)
        return ob

def esqueleto(ossos):
    """ossos: {nome: (pai, cabeca, cauda)}"""
    a = bpy.data.armatures.new("Esqueleto"); o = bpy.data.objects.new("Esqueleto", a); bpy.context.collection.objects.link(o); bpy.context.view_layer.objects.active = o; o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for n, (p, h, t) in ossos.items():
        b = a.edit_bones.new(n); b.head = g2b(h); b.tail = g2b(t)
        if p: b.parent = a.edit_bones[p]
    bpy.ops.object.mode_set(mode="OBJECT"); return o
def pesar(ob, arm, ossos, usar=None, sig=.05, rigido=None, musculos=None):
    me = ob.data; ob.parent = arm; ob.modifiers.new("Armature", "ARMATURE").object = arm; nomes = [n for n in ossos if (rigido == n if rigido else usar(n))]
    for n in nomes: ob.vertex_groups.new(name=n)
    if rigido: ob.vertex_groups[rigido].add(range(len(me.vertices)), 1., "REPLACE"); return
    V = np.zeros(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", V); V = V.reshape(-1, 3)[:, [0, 2, 1]] * arr(1, 1, -1); D = []
    for n in nomes: a, b = arr(*ossos[n][1]), arr(*ossos[n][2]); v = b - a; t = np.clip((V - a) @ v / (v @ v), 0, 1); D.append(np.linalg.norm(V - a - t[:, None] * v, axis=1))
    D = np.array(D).T; m = D.min(1, keepdims=True); W = np.exp(-((D - m) / sig) ** 2 * 1.) ; W /= W.sum(1, keepdims=True)
    for n, (_, a, b, r) in (musculos or {}).items():   # cada musculo assume a pele em volta do seu ventre
        ob.vertex_groups.new(name=n); nomes.append(n); t, d = no_eixo(V, a, b); q = np.clip((1.75 - d / r) / 1.05, 0, 1); w = .8 * q * q * (3 - 2 * q) * np.maximum(np.sin(math.pi * t), 0) ** .7; W = np.hstack([W * (1 - w)[:, None], w[:, None]])
    ordem = np.argsort(-W, 1)[:, :4]
    for i in range(len(V)):
        w = W[i, ordem[i]]; w = w / w.sum()
        for j, x in zip(ordem[i], w):
            if x > .02: ob.vertex_groups[nomes[j]].add([i], float(x), "REPLACE")
def esfera(nome, c, r, mat, seg=16, esc=(1, 1, 1)):
    m = Malha(nome); n = seg // 2; m.em(*c); m.m = m.m @ Matrix.Diagonal((*esc, 1)); m.torno((0, 0, 0), [(r * math.sin(math.pi * k / n), -r * math.cos(math.pi * k / n)) for k in range(n + 1)], mat, seg); return m.objeto(suave=180)

# ---------------------------------------------------------------- jogador
@modelo
def jogador():
    O = {"quadril": (None, (0, .95, 0), (0, 1.08, .01)), "coluna": ("quadril", (0, 1.08, .01), (0, 1.27, .02)), "peito": ("coluna", (0, 1.27, .02), (0, 1.48, .03))}
    dedos = {"indicador": (-.03, .088, .0085, (.042, .024, .02)), "medio": (-.0095, .092, .009, (.046, .028, .021)), "anelar": (.011, .088, .0085, (.042, .026, .02)), "minimo": (.03, .081, .0075, (.033, .02, .018))}
    X = {}
    for l, s in (("E", -1), ("D", 1)):
        O["braco" + l] = ("peito", (s * .19, 1.43, .02), (s * .47, 1.43, .02)); O["antebraco" + l] = ("braco" + l, (s * .47, 1.43, .02), (s * .73, 1.43, .02)); O["mao" + l] = ("antebraco" + l, (s * .73, 1.43, .02), (s * .82, 1.43, .02))
        for d, (z, x0, r, f) in dedos.items():
            a = [(s * (.73 + x0), 1.43, .02 + z)]
            for q in f: a.append((a[-1][0] + s * q, 1.43, a[-1][2] + z * q * 2.2))
            X[d + l] = (a, r); O[f"{d}1{l}"] = ("mao" + l, a[0], a[1]); O[f"{d}2{l}"] = (f"{d}1{l}", a[1], a[3])
        a = [(s * .755, 1.42, -.012), (s * .785, 1.412, -.045), (s * .812, 1.41, -.066), (s * .836, 1.41, -.078)]; X["polegar" + l] = (a, .0098); O["polegar1" + l] = ("mao" + l, a[0], a[1]); O["polegar2" + l] = ("polegar1" + l, a[1], a[3])
        O["coxa" + l] = ("quadril", (s * .095, .93, 0), (s * .1, .5, -.01)); O["canela" + l] = ("coxa" + l, (s * .1, .5, -.01), (s * .1, .09, .02)); O["pe" + l] = ("canela" + l, (s * .1, .09, .02), (s * .105, .03, -.12))
    arm = esqueleto(O)
    # moletom
    S = Sdf((-.76, .88, -.17), (.76, 1.56, .2), .006); S.eli((0, 1.02, .005), (.165, .12, .118), .05).eli((0, 1.16, .0), (.16, .16, .112), .06).eli((0, 1.33, .01), (.18, .15, .12), .06)
    for s in (-1, 1):
        S.cap((0, 1.46, .025), (s * .17, 1.44, .02), .055, .068, .05); S.linha([(s * .19, 1.43, .02), (s * .33, 1.43, .02), (s * .47, 1.43, .024), (s * .6, 1.43, .02), (s * .715, 1.43, .02)], [.07, .057, .05, .047, .038], .03); S.cap((s * .708, 1.43, .02), (s * .728, 1.43, .02), .037, .037, .006)
    S.cap((-.115, .92, .003), (.115, .92, .003), .092, .092, .02); S.eli((0, 1.53, .02), (.082, .035, .08), .02); S.eli((0, 1.57, .015), (.068, .055, .066), .01, "-")
    def rugas(x, y, z):
        c = np.exp(-((np.abs(x) - .47) / .09) ** 2) + .8 * np.exp(-((np.abs(x) - .66) / .05) ** 2); b = np.exp(-((y - 1.0) / .07) ** 2) * (np.abs(x) < .25)
        return .0035 * c * np.sin(np.abs(x) * 170 + z * 60 + np.sin(y * 70) * 1.2) * (np.abs(x) > .25) + .0035 * b * np.sin(y * 130 + np.sin(x * 25) * 2 + z * 14)
    S.soma(rugas); t = S.malha("Moletom", "moletom", 13000); pesar(t, arm, O, lambda n: n in ("quadril", "coluna", "peito") or n[:-1] in ("braco", "antebraco"), .045)
    # calca
    S = Sdf((-.22, .08, -.17), (.22, 1.04, .17), .006); S.eli((0, .95, .01), (.158, .1, .112), .04)
    for s in (-1, 1): S.linha([(s * .088, .9, .005), (s * .1, .7, 0), (s * .1, .5, -.008), (s * .1, .33, .018), (s * .1, .115, .02)], [.092, .079, .063, .066, .062], .025)
    S.soma(lambda x, y, z: .004 * (np.exp(-((y - .5) / .07) ** 2) + 1.3 * np.exp(-((y - .17) / .07) ** 2) + .6 * np.exp(-((y - .86) / .05) ** 2)) * np.sin(y * 150 + np.sin(x * 40) * 1.5 + z * 25))
    t = S.malha("Calca", "jeans", 9000); pesar(t, arm, O, lambda n: n == "quadril" or n[:-1] in ("coxa", "canela"), .05)
    # botas
    for l, s in (("E", -1), ("D", 1)):
        c = s * .1; S = Sdf((c - .07, 0, -.22), (c + .07, .2, .12), .004); S.cap((c, .17, .02), (c, .07, .025), .05, .046, .03); S.eli((c, .045, .045), (.042, .05, .045), .03); S.cap((c, .06, 0), (c + s * .004, .046, -.11), .045, .042, .03); S.eli((c + s * .004, .043, -.135), (.046, .037, .055), .03)
        for k in range(5): z = -.035 - k * .017; y = .112 - k * .0095; S.cap((c - .022, y, z), (c + .022, y, z), .0035, .0035, .003)
        S.d = np.maximum(S.d, .012 - np.meshgrid(*S.ax, indexing="ij")[1]); b = S.malha("Bota" + l, "couro", 3500); pesar(b, arm, O, lambda n: n in ("pe" + l, "canela" + l), .03)
        S = Sdf((c - .07, -.01, -.22), (c + .07, .05, .12), .004); S.cap((c, .02, .05), (c, .02, .06), .046, .044, .02).cap((c, .02, 0), (c + s * .004, .02, -.14), .043, .05, .03); Y = np.meshgrid(*S.ax, indexing="ij")[1]; S.d = np.maximum(np.maximum(S.d, Y - .022), -Y); b = S.malha("Sola" + l, "borracha", 900); pesar(b, arm, O, rigido="pe" + l)
        # maos
        S = Sdf((min(s * .69, s * .95), 1.38, -.075), (max(s * .69, s * .95), 1.47, .08), .0017); w = lambda x, y, z: (s * (.73 + x), 1.43 + y, .02 + z)
        S.linha([w(-.012, 0, 0), w(.008, 0, 0), w(.03, 0, 0)], [.017, .022, .022], .015); S.eli(w(.05, -.001, .0), (.047, .0135, .04), .016)
        for z in (-.027, -.0095, .011, .029): S.cap(w(.02, .003, z * .55), w(.084, .003, z), .0095, .0092, .01)
        S.eli(w(.035, -.009, -.024), (.032, .0125, .017), .014, rx=0, ry=s * 28); S.eli(w(.045, -.009, .026), (.036, .011, .014), .014)
        for d, (a, r) in X.items():
            if d[-1] != l: continue
            S.linha(a, [r * 1.08, r, r * .95, r * .82], .004)
            for p in a[1:3]: S.eli((p[0], p[1] + .0012, p[2]), (r * 1.0, r * 1.02, r * 1.07), .003)
            for p in a[1:3]:
                for e in (-.0022, .0022): S.cap((p[0] + e, p[1] + r * 1.25, p[2] - r * .55), (p[0] + e, p[1] + r * 1.25, p[2] + r * .55), .0009, .0009, .002, "-")
        for z in (-.02, 0., .02): S.cap(w(.035, .0125, z * .6), w(.078, .013, z), .0014, .0018, .008)
        juntas = [Vector(a[k]) for d, (a, r) in X.items() if d[-1] == l for k in (1, 2)]
        def pele(P, N):
            dorso = np.clip(N[:, 1] * 1.6, 0, 1); x = np.abs(P[:, 0]) - .73; palma = np.clip(-N[:, 1] * 1.6, 0, 1); meio = np.clip((x + .02) / .02, 0, 1) * np.clip((.085 - x) / .02, 0, 1)
            h_ = .00065 * veias(P * arr(.45, 1, 1), 95, 21, .16) * dorso * meio - .0005 * veias(P, 60, 40, .07) * palma * meio + .00012 * ondas(P, 1500, 5)
            for j in juntas: d = P - arr(*j); h_ += .00022 * np.sin(d[:, 0] * 2600) * np.exp(-(np.linalg.norm(d, axis=1) / .008) ** 2) * dorso
            return h_
        h = S.malha("Mao" + l, "pele", 12000, alisar=2, subdiv=1, esculpir=pele); pesar(h, arm, O, lambda n: n == "mao" + l or (n[-1] == l and n[-2] in "12"), .0075)
        for d, (a, r) in X.items():
            if d[-1] != l: continue
            p, q = Vector(a[3]), Vector(a[2]); u = (p - q).normalized(); c0 = p - u * .001 + Vector((0, r * .62, 0)); m = Malha("Unha_" + d); lado = u.cross(Vector((0, 1, 0))); g = []
            for i in range(5):
                for j in range(5): e, f = (i / 4 - .5), (j / 4 - .5) * 2; g.append(c0 + u * e * r * 1.5 + lado * f * r * .62 + Vector((0, r * .16 * (1 - f * f) - .0006 - (.0015 if i == 0 else 0), 0)))
            b = m._vs(g)
            for i in range(4):
                for j in range(4): m.face((b + i * 5 + j, b + i * 5 + j + 1, b + i * 5 + j + 6, b + i * 5 + j + 5), "unha"); m.face((b + i * 5 + j + 5, b + i * 5 + j + 6, b + i * 5 + j + 1, b + i * 5 + j), "unha")
            pesar(m.objeto(suave=180), arm, O, rigido=(d[:-1] + "2" + l))
    c = esfera("Cabeca", (0, 1.65, .0), .1, "pele", 16, (.85, 1.25, 1.)); pesar(c, arm, O, rigido="peito")

# ---------------------------------------------------------------- gato
@modelo
def gato():
    O = {"corpo": (None, (0, .1, .15), (0, .11, -.05)), "peito": ("corpo", (0, .11, -.05), (0, .15, -.15)), "cabeca": ("peito", (0, .19, -.185), (0, .24, -.27)), "orelhaE": ("cabeca", (-.032, .268, -.21), (-.037, .315, -.21)), "orelhaD": ("cabeca", (.032, .268, -.21), (.037, .315, -.21)),
         "rabo1": ("corpo", (.06, .04, .225), (.155, .03, .13)), "rabo2": ("rabo1", (.155, .03, .13), (.165, .028, .01)), "rabo3": ("rabo2", (.165, .028, .01), (.125, .03, -.13))}
    arm = esqueleto(O); S = Sdf((-.2, 0, -.31), (.2, .34, .27), .0026)
    S.eli((0, .105, .05), (.1, .1, .185), .04).eli((0, .1, -.09), (.082, .092, .1), .05)
    for s in (-1, 1):
        S.eli((s * .078, .078, .12), (.05, .078, .095), .025).eli((s * .058, .085, -.09), (.038, .07, .055), .03).cap((s * .045, .024, -.1), (s * .038, .02, -.215), .023, .017, .015).eli((s * .038, .019, -.235), (.02, .017, .024), .008).cap((s * .098, .02, .07), (s * .1, .018, .0), .02, .018, .012)
        for k in (-1, 0, 1): S.cap((s * .038 + k * .007 + .0035, .02, -.262), (s * .038 + k * .007 + .0035, .034, -.25), .0012, .0012, .003, "-") if k < 1 else None
    S.cap((0, .13, -.13), (0, .205, -.2), .066, .05, .035)
    S.eli((0, .235, -.222), (.053, .046, .05), .02).eli((0, .215, -.262), (.021, .016, .022), .014).cap((0, .254, -.248), (0, .229, -.276), .013, .009, .014)
    for s in (-1, 1):
        S.eli((s * .013, .2165, -.276), (.0145, .011, .012), .005).eli((s * .034, .222, -.232), (.025, .026, .03), .015)
        S.eli((s * .0225, .2425, -.272), (.0125, .0105, .011), .006, "-")
        S.linha([(s * (.033 + .0035 * q), .262 + .0125 * q, -.208 + .001 * q) for q in range(5)], [.0075, .0065, .005, .0035, .0022], .004)
        for q in range(5): S.eli((s * (.033 + .0035 * q), .262 + .0125 * q, -.208), (.024 - .0051 * q, .012, .0075 - .0008 * q), .006)
        for q in range(3): S.eli((s * (.0335 + .0035 * q), .268 + .0125 * q, -.2175), (.0145 - .004 * q, .012, .006), .004, "-")
    S.eli((0, .204, -.264), (.013, .009, .012), .006)
    S.linha([(0, .05, .215), (.07, .038, .232), (.13, .03, .18), (.158, .028, .1), (.166, .027, .01), (.155, .027, -.07), (.125, .027, -.135)], [.026, .025, .024, .023, .022, .021, .015], .012)
    S.d = np.maximum(S.d, .001 - np.meshgrid(*S.ax, indexing="ij")[1])
    claro = lambda c: 1 if ((c[2] < -.2 and c[1] < .06) or (c[2] < -.247 and c[1] < .232 and abs(c[0]) < .032) or (c[2] < -.12 and .05 < c[1] < .215 and abs(c[0]) < .045 and c[2] < -.17 + (c[1] - .1) * -.4) or (c[2] < -.1 and c[0] > .1)) else 0
    t = S.malha("Pelo", ["gato", "gato_claro"], 16000, claro, eixoV=2); pesar(t, arm, O, lambda n: True, .022)
    for l, s in (("E", -1), ("D", 1)):
        pesar(esfera("Olho" + l, (s * .0225, .2425, -.2655), .0112, "olho_gato", 20), arm, O, rigido="cabeca"); pesar(esfera("Pupila" + l, (s * .0229, .2425, -.2747), .0062, "pupila", 14, (.45, 1.1, .42)), arm, O, rigido="cabeca"); pesar(esfera("Palpebra" + l, (s * .0225, .2425, -.2655), .0124, "gato", 16), arm, O, rigido="cabeca")
        m = Malha("Bigodes" + l)
        for k in range(5): m.tubo([(s * .02, .218 - k * .002, -.28), (s * .05, .222 - k * .006, -.288), (s * .082, .217 - k * .011, -.28)], .00035, "branco", 4)
        pesar(m.objeto(), arm, O, rigido="cabeca")
    pesar(esfera("Nariz", (0, .2265, -.2865), .0052, "nariz", 12, (1.1, .8, .7)), arm, O, rigido="cabeca")
    m = Malha("Coleira"); n = 28; c, d = Vector((0, .183, -.182)), Vector((0, .75, -.7)).normalized(); u = Vector((1, 0, 0)); w = d.cross(u); P = [c + (u * math.cos(a) * .058 + w * math.sin(a) * .058) for a in [2 * math.pi * k / n for k in range(n + 1)]]; m.tubo(P, .0045, "vermelho", 8); pesar(m.objeto(suave=80), arm, O, rigido="peito")
    m = Malha("Medalha"); m.cil((0, .125, -.234), (0, .127, -.2365), .013, .013, "latao", 20); pesar(m.objeto(), arm, O, rigido="peito")

# ---------------------------------------------------------------- monstro
@modelo
def monstro():
    O = {"quadril": (None, (0, 1.32, .06), (0, 1.55, .11)), "coluna": ("quadril", (0, 1.55, .11), (0, 1.85, .08)), "peito": ("coluna", (0, 1.85, .08), (0, 2.16, -.02)), "pescoco": ("peito", (0, 2.16, -.02), (0, 2.32, -.17)), "cabeca": ("pescoco", (0, 2.32, -.17), (0, 2.34, -.55))}
    for n, sx, sy in (("placaSE", -1, 1), ("placaSD", 1, 1), ("placaIE", -1, -1), ("placaID", 1, -1)): O[n] = ("cabeca", (sx * .05, 2.34 + sy * .05, -.2), (sx * .07, 2.34 + sy * .06, -.5))
    X = []
    for l, s in (("E", -1), ("D", 1)):
        for n, y, x0, x1, x2, z in (("sup", 2.08, .24, .86, 1.5, .0), ("inf", 1.76, .19, .62, 1.08, -.02)):
            O[f"braco_{n}{l}"] = ("peito", (s * x0, y, z), (s * x1, y, z)); O[f"ante_{n}{l}"] = (f"braco_{n}{l}", (s * x1, y, z), (s * x2, y, z)); O[f"mao_{n}{l}"] = (f"ante_{n}{l}", (s * x2, y, z), (s * (x2 + .12), y, z))
            for k in range(4): a = (k - 1.2) * .5; q = [(s * (x2 + .1), y, z + math.sin(a) * .05), (s * (x2 + .1 + .16 * math.cos(a)), y + .015, z + math.sin(a) * .16), (s * (x2 + .1 + .36 * math.cos(a * .8)), y - .05, z + math.sin(a * .8) * .3)]; O[f"garra{k}_{n}{l}"] = (f"mao_{n}{l}", q[0], q[2]); X.append((q, l, k))
        O["coxa" + l] = ("quadril", (s * .15, 1.32, .05), (s * .2, .82, -.14)); O["canela" + l] = ("coxa" + l, (s * .2, .82, -.14), (s * .2, .38, .2)); O["pe" + l] = ("canela" + l, (s * .2, .38, .2), (s * .2, .06, .02)); O["dedos" + l] = ("pe" + l, (s * .2, .06, .02), (s * .2, .03, -.24))
    # musculos: {osso: (pai, origem, insercao, raio)}. O jogo incha cada um conforme a articulacao dobra (scripts/musculos.gd)
    M = {}
    for l, s in (("E", -1), ("D", 1)):
        M["mus_deltoide" + l] = ("braco_sup" + l, (s * .2, 2.12, .0), (s * .44, 2.115, .0), .062); M["mus_peitoral" + l] = ("peito", (s * .05, 1.99, -.125), (s * .21, 2.06, -.07), .055)
        M["mus_biceps_sup" + l] = ("braco_sup" + l, (s * .36, 2.085, -.038), (s * .74, 2.08, -.032), .044); M["mus_triceps_sup" + l] = ("braco_sup" + l, (s * .34, 2.08, .04), (s * .7, 2.08, .038), .04)
        M["mus_biceps_inf" + l] = ("braco_inf" + l, (s * .27, 1.765, -.05), (s * .54, 1.76, -.046), .035); M["mus_triceps_inf" + l] = ("braco_inf" + l, (s * .27, 1.76, .012), (s * .52, 1.76, .014), .032)
        M["mus_quadriceps" + l] = ("coxa" + l, (s * .165, 1.27, -.035), (s * .207, .9, -.165), .066); M["mus_isquiotibial" + l] = ("coxa" + l, (s * .165, 1.24, .095), (s * .2, .92, -.05), .055); M["mus_panturrilha" + l] = ("canela" + l, (s * .2, .765, -.06), (s * .2, .55, .11), .05)
    for n, (p, a, b, r) in M.items(): O[n] = (p, a, b)
    arm = esqueleto(O); S = Sdf((-1.7, 0, -.4), (1.7, 2.45, .38), .0115)
    S.eli((0, 1.34, .06), (.17, .13, .12), .08).linha([(0, 1.36, .07), (0, 1.55, .1), (0, 1.72, .09)], [.1, .078, .1], .06).eli((0, 1.93, .02), (.2, .24, .165), .08).linha([(0, 2.1, .02), (0, 2.22, -.07), (0, 2.33, -.2)], [.12, .072, .075], .06)
    for k in range(6):
        y = 1.72 + k * .066; w = .19 + .02 * math.sin(k * .6)
        for s in (-1, 1): S.linha([(s * .02, y - .05, -.15 + abs(k - 3) * .006), (s * w * .65, y - .015, -.125), (s * w, y + .03, -.0), (s * w * .7, y + .06, .13), (0, y + .08, .19)], [.013, .015, .016, .014, .012], .016)
    for k in range(13): t = k / 12; y = 1.35 + t * .9; z = .17 + .045 * math.sin(t * 3.1) - t * t * .12; S.cap((0, y, z - .03), (0, y + .035, z + .055 - .02 * t), .028, .008, .02)
    for s in (-1, 1):
        S.cap((s * .05, 2.13, .03), (s * .24, 2.08, .0), .075, .085, .06).cap((s * .03, 1.85, -.08), (s * .22, 2.05, -.04), .06, .05, .05).cap((s * .1, 1.76, .02), (s * .19, 1.76, -.02), .07, .06, .05)
        for y, x0, x1, x2, z, e in ((2.08, .24, .86, 1.5, .0, 1.), (1.76, .19, .62, 1.08, -.02, .78)):
            L1, L2 = x1 - x0, x2 - x1; S.linha([(s * x0, y, z), (s * (x0 + L1 * .35), y + .012, z), (s * (x0 + L1 * .8), y, z), (s * x1, y, z + .015), (s * (x1 + L2 * .25), y - .005, z), (s * (x1 + L2 * .75), y, z), (s * x2, y, z)], [r * e for r in (.08, .067, .043, .05, .052, .029, .032)], .03)
            S.cap((s * x1, y, z + .02), (s * (x1 - .05), y + .005, z + .12 * e), .03 * e, .007, .025); S.linha([(s * (x0 + .1), y - .045 * e, z - .02), (s * (x0 + L1 * .6), y - .05 * e, z - .02), (s * x1, y - .02, z - .03)], [.018 * e, .022 * e, .012 * e], .015); S.eli((s * (x2 + .055), y, z), (.07 * e, .032 * e, .062 * e), .03)
        S.linha([(s * .13, 1.34, .05), (s * .185, 1.1, -.03), (s * .2, .82, -.14)], [.115, .1, .06], .05).linha([(s * .2, .82, -.14), (s * .205, .66, .0), (s * .2, .38, .2)], [.062, .068, .036], .035).cap((s * .2, .38, .2), (s * .2, .43, .27), .036, .015, .03).linha([(s * .2, .38, .2), (s * .2, .2, .1), (s * .2, .07, .0)], [.04, .036, .045], .03); S.cap((s * .2, .84, -.17), (s * .2, .9, -.22), .04, .01, .03)
        for k in (-1, 0, 1): S.linha([(s * .2, .07, -.0), (s * .2 + k * .06, .055, -.12), (s * .2 + k * .085, .03, -.21)], [.04, .032, .02], .02)
        S.cap((s * .2, .06, .02), (s * .2, .03, .12), .03, .014, .02)
    for q, l, k in X: S.linha(q, [.03, .025, .019], .014)
    for p, a, b, r in M.values(): a_, b_ = Vector(a), Vector(b); S.linha([tuple(a_), tuple(a_.lerp(b_, .28)), tuple(a_.lerp(b_, .6)), tuple(b_)], [r * .35, r * .95, r * .9, r * .25], .022)
    def couro(P, N):
        """fibras ao longo dos musculos, veias saltadas, pregas nas articulacoes e pele irregular"""
        h = .0024 * veias(P, 17, 60, .1) + .0011 * ondas(P, 170, 70) + .0016 * ondas(P, 75, 71)
        for p, a, b, r in M.values():
            a, b = arr(*a), arr(*b); v = (b - a) / np.linalg.norm(b - a); u = np.cross(v, arr(.31, .57, .76)); u /= np.linalg.norm(u); w = np.cross(v, u); t, d = no_eixo(P, a, b); q = P - a
            fibra = np.sin(np.arctan2(q @ w, q @ u) * 15 + t * 2.5 + ondas(P, 30, 72) * .8); h += .0032 * fibra * np.exp(-np.maximum(d / r - .9, 0) ** 2 * 9) * np.maximum(np.sin(math.pi * t), 0) ** .6
        for n, (p, a, b) in O.items():
            if not n.startswith(("ante_", "canela", "mao_", "pescoco", "pe")) or n == "peito": continue
            a, b = arr(*a), arr(*b); v = (b - a) / np.linalg.norm(b - a); q = P - a; h += .0028 * np.sin((q @ v) * 330 + ondas(P, 28, 73)) * np.exp(-(np.linalg.norm(q, axis=1) / .075) ** 2)
        return h
    r = np.random.default_rng(3); F = [(r.uniform(-1, 1, 3) * 34, r.uniform(0, 6.28)) for _ in range(9)] + [(r.uniform(-1, 1, 3) * 80, r.uniform(0, 6.28)) for _ in range(8)]
    S.soma(lambda x, y, z: .0008 * sum(np.sin(a[0] * x + a[1] * y + a[2] * z + f) for a, f in F) * (1 / 1.6)); t = S.malha("Corpo", "monstro", 42000, subdiv=1, esculpir=couro); pesar(t, arm, O, lambda n: not n.startswith(("placa", "garra", "cabeca", "mus_")), .05, musculos=M)
    m = Malha("Garras")
    for i, (q, l, k) in enumerate(X):
        a, b = Vector(q[1]), Vector(q[2]); m = Malha("Garra"); m.cil(tuple(b - (b - a) * .25), tuple(b), .0135, .008, "garra", 8, False); m.cil(tuple(b), tuple(b + (b - a).normalized() * .09 + Vector((0, -.05, 0))), .008, .0008, "garra", 8, False); n = [n for n in O if n.startswith("garra") and (Vector(O[n][2]) - b).length < .001][0]; pesar(m.objeto(suave=80), arm, O, rigido=n)
    for l, s in (("E", -1), ("D", 1)):
        m = Malha("Unhas" + l)
        for k in (-1, 0, 1): m.cil((s * .2 + k * .083, .035, -.2), (s * .2 + k * .1, .008, -.31), .018, .002, "garra", 8, False)
        pesar(m.objeto(suave=80), arm, O, rigido="dedos" + l)
    # cabeca: miolo carnudo + 4 placas que se abrem
    S = Sdf((-.15, 2.18, -.6), (.15, 2.5, -.08), .006); S.eli((0, 2.34, -.3), (.082, .095, .17), .03); S.eli((0, 2.34, -.47), (.05, .055, .07), .02, "-")
    for k in range(7): a = k * 2 * math.pi / 7; S.linha([(math.cos(a) * .072, 2.34 + math.sin(a) * .085, -.2), (math.cos(a) * .07, 2.34 + math.sin(a) * .08, -.36), (math.cos(a) * .045, 2.34 + math.sin(a) * .05, -.46)], [.014, .016, .008], .012)
    pesar(S.malha("Miolo", "monstro_carne", 5000), arm, O, rigido="cabeca"); m = Malha("Dentes")
    for a in range(22): t = a * 2 * math.pi / 22; r = .056 if a % 2 else .046; z = -.43 if a % 2 else -.4; m.cil((math.cos(t) * r, 2.34 + math.sin(t) * r * 1.1, z), (math.cos(t) * r * .45, 2.34 + math.sin(t) * r * .5, z - .05), .0055, .0006, "dente", 6, False)
    pesar(m.objeto(suave=80), arm, O, rigido="cabeca")
    for n, sx, sy in (("placaSE", -1, 1), ("placaSD", 1, 1), ("placaIE", -1, -1), ("placaID", 1, -1)):
        S = Sdf((-.16, 2.15, -.76), (.16, 2.54, -.0), .0055); S.eli((0, 2.36, -.36), (.105, .125, .35), .02); S.eli((0, 2.35, -.35), (.088, .103, .32), .01, "-"); x, y, z = np.meshgrid(*S.ax, indexing="ij"); y0 = 2.325 + .03 * np.sin(z * 18)
        S.d = np.maximum(np.maximum(S.d, .004 - x * sx + .006 * np.sin(z * 40)), .004 - (y - y0) * sy); S.d = np.maximum(S.d, z + .09)
        S.d += .004 * np.sin(z * 42 + np.abs(x) * 34) * np.clip((-z - .1) * 5, 0, 1); pesar(S.malha(n[:1].upper() + n[1:], "monstro", 3600), arm, O, rigido=n)

@modelo
def monstro_multidao():
    """versao leve da criatura, usada pela multidao (ver ferramentas_godot/assar_multidao.gd)"""
    global DETALHE
    DETALHE = .09; monstro(); DETALHE = 1.
    for o in list(bpy.data.objects):
        if o.name.startswith(("Dentes", "Miolo", "Unhas")): bpy.data.objects.remove(o)

# ---------------------------------------------------------------- nave
@modelo
def ovni():
    """ovo de ~64 m de altura, origem no centro"""
    H, W = 32., 21.; na, nh = 160, 120; m = Malha("Casco"); r_ = np.random.default_rng(5); gl = [(a, r_.uniform(.8, 1.3)) for a in np.linspace(0, 2 * math.pi, 7)[:-1]]
    def raio(t): return W * math.sin(math.pi * t) ** .92 * (1 + .2 * math.cos(math.pi * t))
    anel = [.22, .43, .6, .8]
    P = []
    for j in range(nh + 1):
        t = min(max(j / nh, .0005), .9995); y = -H * math.cos(math.pi * t)
        for i in range(na + 1):
            a = 2 * math.pi * (i % na) / na; r = raio(t); s = 0
            for k, (g, e) in enumerate(gl): d = (a - g - .35 * math.sin(t * 5 + k) + math.pi) % (2 * math.pi) - math.pi; s -= .9 * e * math.exp(-(d * r / 1.) ** 2) * (.12 < t < .93)
            for q in anel: s -= 1.1 * math.exp(-((t - q) * H * 3 / .9) ** 2)
            s += .35 * math.sin(a * 9 + math.sin(t * 14) * 2) * math.sin(t * 24) * math.sin(math.pi * t); P.append((math.sin(a) * (r + s), y, math.cos(a) * (r + s)))
    b = m._vs(P); T = MAT["ovni"][1]
    for j in range(nh):
        for i in range(na): q = (b + j * (na + 1) + i, b + j * (na + 1) + i + 1, b + (j + 1) * (na + 1) + i + 1, b + (j + 1) * (na + 1) + i); u = [(i / na * 9, j / nh * 7), ((i + 1) / na * 9, j / nh * 7), ((i + 1) / na * 9, (j + 1) / nh * 7), (i / na * 9, (j + 1) / nh * 7)]; m.face(q, "ovni", u)
    m.objeto(suave=180); f = Malha("Fendas")
    for k, (g, e) in enumerate(gl):
        L = []
        for j in range(60): t = .14 + j / 59 * .77; a = g + .35 * math.sin(t * 5 + k); r = raio(t) - .55; L.append((a, r, -H * math.cos(math.pi * t), .28 * math.sin(math.pi * j / 59)))
        for (a, r, y, w), (a1, r1, y1, w1) in zip(L, L[1:]): f.quad([(math.sin(a - w / r) * r, y, math.cos(a - w / r) * r), (math.sin(a + w / r) * r, y, math.cos(a + w / r) * r), (math.sin(a1 + w1 / r1) * r1, y1, math.cos(a1 + w1 / r1) * r1), (math.sin(a1 - w1 / r1) * r1, y1, math.cos(a1 - w1 / r1) * r1)], "ovni_luz")
    f.objeto(suave=180); o = Malha("Iris"); o.torno((0, -H, 0), [(2.6, -.8), (5.2, -.4), (6.4, .8), (6.2, 1.6)], "ovni", 48); o.torno((0, -H, 0), [(6.2, 1.5), (2.7, .2), (2.6, -.8)], "ovni", 48); o.torno((0, -H, 0), [(0, -.3), (2.65, -.35)], "ovni_luz", 48); o.objeto()
    for n, (y, R0, arcs, inc) in enumerate(((-6, 28., 5, 7), (9, 25., 4, -10))):
        a = Malha(f"Anel{n + 1}"); a.em(rx=inc)
        for k in range(arcs):
            g0 = 2 * math.pi * k / arcs; g1 = g0 + 2 * math.pi / arcs * .72; N = 18; S0 = [(-1.5, 0), (-.5, .8), (1.6, .35), (1.6, -.35), (-.5, -.8)]; an = []
            for i in range(N + 1): t = i / N; g = g0 + (g1 - g0) * t; e = .25 + .75 * math.sin(math.pi * t) ** .5; an.append(a._vs([(math.sin(g) * (R0 + x * e), y * 0 + v * e * 1.6, math.cos(g) * (R0 + x * e)) for x, v in S0]))
            for i in range(N):
                for j in range(5): q = (j + 1) % 5; a.face((an[i] + j, an[i] + q, an[i + 1] + q, an[i + 1] + j), "ovni", [(i / 4, j / 4), (i / 4, (j + 1) / 4), ((i + 1) / 4, (j + 1) / 4), ((i + 1) / 4, j / 4)])
            a.face([an[0] + j for j in (4, 3, 2, 1, 0)], "ovni"); a.face([an[N] + j for j in range(5)], "ovni")
        a.fim(); ob = a.objeto(); ob.location = (0, 0, y)

if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for n in (a or list(R)): zerar(); R[n](); exportar(n, animar=n != "ovni"); print("OK", n)
