"""Ferramentas comuns de modelagem. TODAS as coordenadas usam os eixos da Godot
(x direita, y cima, z para tras/sul), em metros; a conversao para o Blender e feita aqui."""
import bpy, bmesh, math, os
from mathutils import Vector, Matrix
AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, "../.."))
TEX = os.path.join(RAIZ, "assets", "texturas"); MOD = os.path.join(RAIZ, "assets", "modelos")

# nome: (textura, metros por repeticao)  |  nome: dict(cor=, rough=, metal=, emissao=)
MAT = {
    "piso_madeira": ("piso_madeira", 1.3), "madeira_escura": ("madeira_escura", .7), "madeira_clara": ("madeira_clara", .7),
    "madeira_velha": ("madeira_velha", 1.), "parede_sala": ("parede_sala", 2.2), "parede_quarto": ("parede_quarto", 2.2),
    "parede_externa": ("parede_externa", 3.), "teto": ("teto", 3.), "concreto": ("concreto", 2.), "azulejo": ("azulejo", 1.2),
    "ladrilho": ("ladrilho", 1.2), "sofa": ("sofa", .5), "manta": ("manta", .6), "cortina": ("cortina", .5), "lencol": ("lencol", .6),
    "jeans": ("jeans", .35), "moletom": ("moletom", .3), "tapete": ("tapete", 1.), "pele": ("pele", .3), "couro": ("couro", .3),
    "gato": ("gato", .3), "gato_claro": ("gato_claro", .2), "monstro": ("monstro", 1.1), "monstro_carne": ("monstro_carne", .25),
    "ovni": ("ovni", 14.), "asfalto": ("asfalto", 3.), "telha": ("telha", 1.6), "casca": ("casca", .8), "metal": ("metal", .5),
    "folhagem": ("folhagem", 1.), "capim": ("capim", 1.), "terreno": ("lama", 3.), "papel": ("papel", 1.),
    **{k: (k, 1.) for k in ("quadro_1", "quadro_2", "quadro_3", "foto_1", "foto_2", "foto_3")},
    "vidro": dict(cor=(.6, .7, .72), rough=.05), "tela_tv": dict(cor=(.01, .01, .012), rough=.12),
    "plastico_preto": dict(cor=(.015, .015, .017), rough=.4), "branco": dict(cor=(.72, .71, .67), rough=.3), "louca": dict(cor=(.8, .79, .75), rough=.12),
    "cromado": dict(cor=(.7, .7, .7), rough=.18, metal=1.), "latao": dict(cor=(.55, .38, .16), rough=.35, metal=1.),
    "ferro": dict(cor=(.03, .03, .032), rough=.5, metal=.8), "creme": dict(cor=(.62, .55, .4), rough=.35), "vermelho": dict(cor=(.35, .05, .035), rough=.35),
    "azul": dict(cor=(.06, .13, .22), rough=.4), "verde": dict(cor=(.09, .17, .1), rough=.5), "verde_folha": dict(cor=(.07, .15, .04), rough=.55),
    "petala_a": dict(cor=(.75, .3, .05), rough=.6), "petala_b": dict(cor=(.7, .62, .45), rough=.6), "petala_c": dict(cor=(.45, .05, .1), rough=.6),
    "borracha": dict(cor=(.02, .02, .02), rough=.85), "terra": dict(cor=(.06, .035, .02), rough=1.), "cupula": dict(cor=(.75, .6, .4), rough=.9),
    "lampada": dict(cor=(1, .8, .5), rough=.5, emissao=2.), "janela_acesa": dict(cor=(1., .6, .25), rough=.5, emissao=1.6), "janela_escura": dict(cor=(.02, .025, .03), rough=.1),
    "olho_gato": dict(cor=(.45, .5, .08), rough=.05), "pupila": dict(cor=(.0, .0, .0), rough=.05), "nariz": dict(cor=(.35, .12, .1), rough=.4),
    "dente": dict(cor=(.45, .4, .28), rough=.25), "garra": dict(cor=(.03, .025, .02), rough=.25), "unha": dict(cor=(.7, .48, .4), rough=.3),
    "ovni_luz": dict(cor=(1., .32, .1), rough=.5, emissao=6.), "livro_a": dict(cor=(.2, .06, .04), rough=.7), "livro_b": dict(cor=(.05, .1, .12), rough=.7), "livro_c": dict(cor=(.3, .24, .12), rough=.7),
}
MADEIRAS = {"piso_madeira", "madeira_escura", "madeira_clara", "madeira_velha"}

def zerar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.view.use_translate_new_dataname = False

def material(nome):
    m = bpy.data.materials.get(nome)
    if m: return m
    d = MAT[nome]; m = bpy.data.materials.new(nome); m.use_nodes = True; nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    if isinstance(d, dict):
        b.inputs["Base Color"].default_value = (*d["cor"], 1); b.inputs["Roughness"].default_value = d["rough"]; b.inputs["Metallic"].default_value = d.get("metal", 0)
        if d.get("emissao"):
            b.inputs["Emission Color"].default_value = (*d["cor"], 1); b.inputs["Emission Strength"].default_value = d["emissao"]
        return m
    def img(suf, dados):
        for ext in ("jpg", "png"):
            p = os.path.join(TEX, f"{d[0]}_{suf}.{ext}")
            if os.path.exists(p):
                n = nt.nodes.new("ShaderNodeTexImage"); n.image = bpy.data.images.load(p, check_existing=True)
                if dados: n.image.colorspace_settings.name = "Non-Color"
                return n
    c = img("cor", False); nt.links.new(c.outputs[0], b.inputs["Base Color"])
    n = img("normal", True)
    if n:
        nm = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(n.outputs[0], nm.inputs["Color"]); nt.links.new(nm.outputs[0], b.inputs["Normal"])
        o = img("orm", True); s = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(o.outputs[0], s.inputs[0])
        nt.links.new(s.outputs[1], b.inputs["Roughness"]); nt.links.new(s.outputs[2], b.inputs["Metallic"])
    else: b.inputs["Roughness"].default_value = .7
    e = img("emissao", False)
    if e: nt.links.new(e.outputs[0], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 1.
    return m

def g2b(p): return Vector((p[0], -p[2], p[1]))

class Malha:
    def __init__(s, nome):
        s.nome = nome; s.v = []; s.f = []; s.m = Matrix.Identity(4); s.pilha = []
    # --- transformacoes
    def em(s, x=0, y=0, z=0, ry=0, rx=0, rz=0, e=1.):
        s.pilha.append(s.m.copy())
        s.m = s.m @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(ry), 4, 'Y') @ Matrix.Rotation(math.radians(rx), 4, 'X') @ Matrix.Rotation(math.radians(rz), 4, 'Z') @ Matrix.Scale(e, 4)
        return s
    def fim(s): s.m = s.pilha.pop(); return s
    def _vs(s, ps):
        i = len(s.v); s.v += [s.m @ Vector(p) for p in ps]; return i
    def face(s, idx, mat, uv=None, eixo=None): s.f.append((tuple(idx), mat, uv, eixo))
    # --- primitivas
    def caixa(s, a, b, mat, mats=None, pular="", uv01=""):
        (x0, y0, z0), (x1, y1, z1) = [min(p, q) for p, q in zip(a, b)], [max(p, q) for p, q in zip(a, b)]
        i = s._vs([(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)])
        F = {"n": (1, 0, 3, 2), "s": (4, 5, 6, 7), "o": (0, 4, 7, 3), "l": (5, 1, 2, 6), "c": (7, 6, 2, 3), "b": (0, 1, 5, 4)}
        d = (x1 - x0, y1 - y0, z1 - z0); ex = s.m.to_3x3() @ Vector([1. if k == d.index(max(d)) else 0. for k in range(3)])
        for k, q in F.items():
            if k in pular: continue
            s.face([i + n for n in q], (mats or {}).get(k, mat), [(0, 0), (1, 0), (1, 1), (0, 1)] if k in uv01 else None, ex)
        return s
    def cil(s, p0, p1, r0, r1, mat, seg=16, tampas=True):
        p0, p1 = Vector(p0), Vector(p1); d = (p1 - p0).normalized(); t = d.orthogonal().normalized(); b = d.cross(t)
        an = [2 * math.pi * k / seg for k in range(seg)]
        i = s._vs([p0 + (t * math.cos(a) + b * math.sin(a)) * r0 for a in an] + [p1 + (t * math.cos(a) + b * math.sin(a)) * r1 for a in an])
        L = (p1 - p0).length; tl = s._tile(mat); per = max(1, round(2 * math.pi * max(r0, r1) / tl)) if tl else 1
        for k in range(seg):
            n = (k + 1) % seg; u0, u1 = k / seg * per, (k + 1) / seg * per; h = L / (tl or 1)
            s.face((i + k, i + n, i + seg + n, i + seg + k), mat, [(u0, 0), (u1, 0), (u1, h), (u0, h)])
        if tampas: s.face([i + k for k in reversed(range(seg))], mat); s.face([i + seg + k for k in range(seg)], mat)
        return s
    def _tile(s, mat): return MAT[mat][1] if isinstance(MAT[mat], tuple) else None
    def torno(s, c, perfil, mat, seg=20):
        """perfil [(raio, y)] de baixo para cima"""
        tl = s._tile(mat) or 1; aneis = []
        for r, y in perfil: aneis.append(s._vs([(c[0] + math.sin(2 * math.pi * k / seg) * max(r, 1e-4), c[1] + y, c[2] + math.cos(2 * math.pi * k / seg) * max(r, 1e-4)) for k in range(seg)]))
        rm = max(p[0] for p in perfil); per = max(1, round(2 * math.pi * rm / tl)); h = 0
        for j in range(len(perfil) - 1):
            h1 = h + math.dist(perfil[j], perfil[j + 1]) / tl
            for k in range(seg):
                n = (k + 1) % seg; u0, u1 = k / seg * per, (k + 1) / seg * per
                s.face((aneis[j] + k, aneis[j] + n, aneis[j + 1] + n, aneis[j + 1] + k), mat, [(u0, h), (u1, h), (u1, h1), (u0, h1)])
            h = h1
        return s
    def tubo(s, pts, r, mat, seg=8):
        for a, b in zip(pts, pts[1:]): s.cil(a, b, r, r, mat, seg, False)
        return s
    def quad(s, p, mat, uv=((0, 0), (1, 0), (1, 1), (0, 1)), dupla=False):
        i = s._vs(p); s.face((i, i + 1, i + 2, i + 3), mat, uv)
        if dupla: s.face((i + 3, i + 2, i + 1, i), mat, tuple(reversed(uv)))
        return s
    def almofada(s, c, t, mat, exp=.35, seg=12):
        """bloco estofado (superelipsoide) centrado em c com tamanho t"""
        n = seg; g = lambda w, e: math.copysign(abs(w) ** e, w); linhas = []
        for j in range(n + 1):
            la = -math.pi / 2 + math.pi * j / n
            linhas.append(s._vs([(c[0] + t[0] / 2 * g(math.cos(la), exp) * g(math.sin(lo), exp), c[1] + t[1] / 2 * g(math.sin(la), exp * 1.6), c[2] + t[2] / 2 * g(math.cos(la), exp) * g(math.cos(lo), exp)) for lo in [2 * math.pi * k / (2 * n) for k in range(2 * n)]]))
        for j in range(n):
            for k in range(2 * n):
                q = (k + 1) % (2 * n); s.face((linhas[j] + k, linhas[j] + q, linhas[j + 1] + q, linhas[j + 1] + k), mat)
        return s
    # --- gera objeto
    def objeto(s, bisel=0., suave=38, sufixo="", origem=(0, 0, 0), subdiv=0):
        """subdiv: niveis de subdivisao (Catmull-Clark); arestas mais fechadas que "suave" continuam vivas"""
        me = bpy.data.meshes.new(s.nome); o0 = Vector(origem)
        me.from_pydata([g2b(v - o0) for v in s.v], [], [f[0] for f in s.f]); mats = []
        uvl = me.uv_layers.new(name="UVMap")
        for p, (idx, mat, uv, ex) in zip(me.polygons, s.f):
            if mat not in mats: mats.append(mat); me.materials.append(material(mat))
            p.material_index = mats.index(mat); p.use_smooth = True
            if uv is None:
                tl = s._tile(mat) or 1.; pts = [s.v[i] for i in idx]; n = Vector((0, 0, 0))
                for a, b in zip(pts, pts[1:] + pts[:1]): n += Vector(((a.y - b.y) * (a.z + b.z), (a.z - b.z) * (a.x + b.x), (a.x - b.x) * (a.y + b.y)))
                k = max(range(3), key=lambda q: abs(n[q])); e = [q for q in range(3) if q != k]
                iu, iv = {0: (2, 1), 1: (0, 2), 2: (0, 1)}[k]
                if mat in MADEIRAS and ex is not None and abs(ex[iu]) > abs(ex[iv]): iu, iv = iv, iu
                uv = [(q[iu] / tl, q[iv] / tl) for q in pts]
            for li, c in zip(p.loop_indices, uv): uvl.data[li].uv = c
        me.validate(); me.update()
        ob = bpy.data.objects.new(s.nome + sufixo, me); bpy.context.collection.objects.link(ob)
        if subdiv:
            bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=2e-4); cr = bm.edges.layers.float.new("crease_edge")
            for e in bm.edges: e[cr] = 1. if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(suave) else 0.
            bm.to_mesh(me); bm.free(); me.set_sharp_from_angle(angle=math.radians(suave)); d = ob.modifiers.new("Subdivisao", "SUBSURF"); d.levels = d.render_levels = subdiv
        elif bisel:
            b = ob.modifiers.new("Bisel", "BEVEL"); b.width = bisel; b.segments = 2; b.limit_method = "ANGLE"; b.angle_limit = math.radians(40); b.harden_normals = False
            w = ob.modifiers.new("Normais", "WEIGHTED_NORMAL"); w.keep_sharp = True
        else: me.set_sharp_from_angle(angle=math.radians(suave))
        return ob

def colisor(nome, a, b):
    """caixa invisivel de colisao (sufixo -colonly reconhecido pela Godot)"""
    return Malha(nome).caixa(a, b, "concreto").objeto(sufixo="-colonly")

def exportar(nome, animar=False):
    os.makedirs(MOD, exist_ok=True)
    blend = os.path.join(AQUI, "modelos"); os.makedirs(blend, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(blend, nome + ".blend"), relative_remap=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(MOD, nome + ".gltf"), export_format="GLTF_SEPARATE", export_keep_originals=True,
        export_apply=not animar, export_tangents=True, export_yup=True, export_animations=animar, export_skins=True)
