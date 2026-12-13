"""Gera os quadros animados do Matuto e da capivara no Blender, do zero.

Monta os modelos (malhas com modificador Skin sobre um "esqueleto" de pontos),
um esqueleto de ossos, materiais em tons de cinza e o traço de lápis (Freestyle).
Depois anima cada movimento pose a pose, renderiza de lado em câmera ortográfica e
salva os quadros PNG com fundo transparente.

Uso (na pasta do projeto):
    blender -b --factory-startup -P arte/blender/personagens.py -- SAIDA [--teste] [--so NOME]

    SAIDA     pasta onde os quadros vão (uma subpasta por personagem/animação)
    --teste   só um quadro parado de cada personagem (para conferir o visual)
    --so X    só o personagem X (matuto ou capivara)

Convenções: metros, Z para cima, o personagem olha para +X, a câmera fica em -Y
olhando para +Y. Ângulos das poses em graus no plano da tela (X, Z), positivo =
anti-horário (para membros pendurados, positivo = balançar para a frente).
"""

import math
import os
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

# --- Parâmetros de render ------------------------------------------------------

# 2x o tamanho no jogo (74 px por metro): no Godot o sprite fica com escala 0.5.
PX_POR_METRO = 148.0
# Câmera girada para mostrar um pouco da frente (vista três-quartos), em graus.
GIRO_CAMERA = 25.0
# Cores em valor linear (o Blender converte para sRGB na saída): grafite ~#2b2826.
COR_TRACO = (0.016, 0.014, 0.013)
GROSSURA_TRACO = 6.0
FPS_LAPIS = 12  # quantas vezes por segundo o traço "ferve" (muda)

PERSONAGENS = {
    # largura e altura do quadro (px) e o centro da câmera (x, z) em metros
    "matuto": {"tam": (384, 384), "centro": (0.0, 1.1)},
    "capivara": {"tam": (288, 288), "centro": (0.0, 0.6)},
}


# --- Utilidades 2D (plano da tela: x, z) ------------------------------------

def girar2(v, graus):
    a = math.radians(graus)
    c, s = math.cos(a), math.sin(a)
    return (v[0] * c - v[1] * s, v[0] * s + v[1] * c)


def soma(a, b):
    return (a[0] + b[0], a[1] + b[1])


def menos(a, b):
    return (a[0] - b[0], a[1] - b[1])


def angulo(v):
    return math.degrees(math.atan2(v[1], v[0]))


def ik2(raiz, alvo, osso1, osso2, dobra):
    """Junta do meio de um membro de dois ossos. dobra=1 dobra para um lado, -1 para o outro."""
    dx, dz = alvo[0] - raiz[0], alvo[1] - raiz[1]
    dist = math.hypot(dx, dz)
    d = max(abs(osso1 - osso2) + 1e-4, min(dist, osso1 + osso2 - 1e-4))
    ux, uz = (dx / dist, dz / dist) if dist > 1e-6 else (0.0, -1.0)
    a = (osso1 * osso1 + d * d - osso2 * osso2) / (2.0 * d)
    h = math.sqrt(max(osso1 * osso1 - a * a, 0.0))
    junta = (raiz[0] + ux * a - uz * h * dobra, raiz[1] + uz * a + ux * h * dobra)
    return junta, (raiz[0] + ux * d, raiz[1] + uz * d)


def onda(t, periodo, fase=0.0, harmonico=1):
    return math.sin(2.0 * math.pi * harmonico * t / periodo + fase)


# --- Cena ------------------------------------------------------------------------

def limpar_cena():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def preparar_render(tam, centro):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = tam
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    sc.render.fps = 24

    if sc.world is None:
        sc.world = bpy.data.worlds.new("Mundo")
    sc.world.use_nodes = True
    fundo = sc.world.node_tree.nodes.get("Background")
    if fundo:
        fundo.inputs[0].default_value = (0.0, 0.0, 0.0, 1.0)
        fundo.inputs[1].default_value = 0.0

    cam_dados = bpy.data.cameras.new("Camera")
    cam_dados.type = "ORTHO"
    cam_dados.ortho_scale = max(tam) / PX_POR_METRO
    cam = bpy.data.objects.new("Camera", cam_dados)
    giro = math.radians(GIRO_CAMERA)
    cam.location = (centro[0] + 20.0 * math.sin(giro), -20.0 * math.cos(giro), centro[1])
    cam.rotation_euler = (math.radians(90), 0.0, giro)
    sc.collection.objects.link(cam)
    sc.camera = cam

    sol_dados = bpy.data.lights.new("Sol", "SUN")
    sol_dados.energy = 3.2
    sol = bpy.data.objects.new("Sol", sol_dados)
    direcao = Vector((-0.6, 0.65, -0.5)).normalized()  # luz vem da frente do personagem, do lado da câmera e de cima
    sol.rotation_euler = direcao.to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(sol)

    # Traço de lápis: contorno com várias passadas soltas, grossura e posição tremidas.
    sc.render.use_freestyle = True
    sc.render.line_thickness_mode = "ABSOLUTE"
    sc.render.line_thickness = 1.0
    fs = sc.view_layers[0].freestyle_settings
    fs.crease_angle = math.radians(135)
    ls = fs.linesets[0] if len(fs.linesets) else fs.linesets.new("Contorno")
    if ls.linestyle is None:
        ls.linestyle = bpy.data.linestyles.new("Lapis")
    ls.select_by_visibility = True
    ls.visibility = "VISIBLE"
    ls.select_silhouette = True
    ls.select_border = True
    ls.select_crease = True
    ls.select_external_contour = True
    # Detalhes miúdos (fio e sulco do facão, rebites) ficam sem contorno: o traço
    # grosso engoliria o desenho deles.
    ls.select_by_collection = True
    ls.collection = colecao_sem_traco()
    ls.collection_negation = "EXCLUSIVE"
    estilo = ls.linestyle
    estilo.color = COR_TRACO
    estilo.thickness = GROSSURA_TRACO
    estilo.chaining = "PLAIN"
    estilo.caps = "ROUND"
    ruido = estilo.geometry_modifiers.new("Ruido", "PERLIN_NOISE_1D")
    ruido.frequency = 0.08
    ruido.amplitude = 1.5
    ruido.octaves = 2
    sobra = estilo.geometry_modifiers.new("Sobra", "BACKBONE_STRETCHER")
    sobra.backbone_length = 3.0
    grossura = estilo.thickness_modifiers.new("Grossura", "NOISE")
    grossura.amplitude = 1.5
    grossura.period = 30.0
    return estilo


def ferver_traco(estilo, quadro_lapis):
    """Muda o sorteio do traço e da hachura: cada valor dá linhas um pouco diferentes."""
    for m in estilo.geometry_modifiers:
        if m.type == "PERLIN_NOISE_1D":
            m.seed = 7 + quadro_lapis * 13
    for m in estilo.thickness_modifiers:
        if m.type == "NOISE":
            m.seed = 3 + quadro_lapis * 7
    valor = (quadro_lapis * 0.6180339) % 1.0 * 40.0
    for mat in bpy.data.materials:
        if mat.node_tree and "fervura" in mat.node_tree.nodes:
            mat.node_tree.nodes["fervura"].outputs[0].default_value = valor


PAPEL = (0.84, 0.79, 0.68)  # papel creme (~#ede6d8 em sRGB)
GRAFITE = (0.022, 0.02, 0.019)
# Hachuras: (ângulo em graus, limite de luz abaixo do qual aparece, força da tinta)
HACHURAS = [(52.0, 0.62, 0.7), (-38.0, 0.4, 0.75), (8.0, 0.22, 0.8)]
ESPACO_HACHURA = 34.0  # linhas por largura do quadro


def material_tom(nome, tom, angulo_pelo=None):
    """Lápis sobre papel: o tom claro é o papel levemente acinzentado; onde a luz cai,
    entram hachuras (uma, depois cruzadas). `tom` (0 a 1) escurece o material e faz as
    hachuras aparecerem antes. angulo_pelo: troca a 1ª hachura por traços curtos
    ondulados nesse ângulo (pelo)."""
    mat = bpy.data.materials.new(nome)
    mat.use_nodes = True
    arv = mat.node_tree
    nos, links = arv.nodes, arv.links
    nos.clear()

    def no(tipo, **props):
        n = nos.new(tipo)
        for k, v in props.items():
            setattr(n, k, v)
        return n

    def mat_op(op, a, b=None, valor_b=None):
        n = no("ShaderNodeMath", operation=op)
        links.new(a, n.inputs[0])
        if b is not None:
            links.new(b, n.inputs[1])
        elif valor_b is not None:
            n.inputs[1].default_value = valor_b
        return n.outputs[0]

    difuso = no("ShaderNodeBsdfDiffuse")
    para_cor = no("ShaderNodeShaderToRGB")
    links.new(difuso.outputs[0], para_cor.inputs[0])
    cinza = no("ShaderNodeRGBToBW")
    links.new(para_cor.outputs[0], cinza.inputs[0])
    luz = mat_op("MULTIPLY", mat_op("MULTIPLY", cinza.outputs[0], valor_b=tom), valor_b=1.7)

    fervura = no("ShaderNodeValue")
    fervura.name = "fervura"
    coord = no("ShaderNodeTexCoord")
    tinta = None
    for k, (ang, limite, forca) in enumerate(HACHURAS):
        mapa = no("ShaderNodeMapping")
        mapa.inputs["Rotation"].default_value = (0.0, 0.0, math.radians(ang if not (k == 0 and angulo_pelo is not None) else angulo_pelo))
        links.new(coord.outputs["Window"], mapa.inputs["Vector"])
        onda = no("ShaderNodeTexWave", wave_type="BANDS", bands_direction="X", wave_profile="SIN")
        pelo = k == 0 and angulo_pelo is not None
        onda.inputs["Scale"].default_value = ESPACO_HACHURA * (1.4 if pelo else 1.0 + 0.1 * k)
        onda.inputs["Distortion"].default_value = 5.0 if pelo else 1.6
        onda.inputs["Detail"].default_value = 2.0
        onda.inputs["Detail Scale"].default_value = 2.5 if pelo else 1.2
        links.new(mapa.outputs[0], onda.inputs["Vector"])
        fase = mat_op("MULTIPLY", fervura.outputs[0], valor_b=1.0 + k * 0.37)
        links.new(fase, onda.inputs["Phase Offset"])
        # Traço fino: só o topo da onda vira linha.
        linha = mat_op("GREATER_THAN", onda.outputs["Fac"], valor_b=0.8 if not pelo else 0.78)
        # Quebra o traço em pedaços (lápis não risca contínuo).
        quebra = no("ShaderNodeTexNoise")
        quebra.inputs["Scale"].default_value = 4.0 if not pelo else 14.0
        links.new(coord.outputs["Window"], quebra.inputs["Vector"])
        quebra_m = mat_op("GREATER_THAN", quebra.outputs["Fac"], valor_b=0.42)
        linha = mat_op("MULTIPLY", linha, quebra_m)
        escuro = mat_op("LESS_THAN", luz, valor_b=limite)
        camada = mat_op("MULTIPLY", mat_op("MULTIPLY", linha, escuro), valor_b=forca)
        tinta = camada if tinta is None else mat_op("MAXIMUM", tinta, camada)
    # Mancha leve de grafite nas sombras fundas e no tom escuro do material.
    mancha = mat_op("MULTIPLY", mat_op("LESS_THAN", luz, valor_b=0.16), valor_b=0.35)
    tinta = mat_op("MAXIMUM", tinta, mancha)
    base = no("ShaderNodeMix", data_type="RGBA")
    # Mistura em linear: precisa de mais grafite do que parece para o tom chegar lá.
    base.inputs[0].default_value = min((1.0 - tom) * 1.2, 0.95)
    base.inputs[6].default_value = (*PAPEL, 1.0)
    base.inputs[7].default_value = (*GRAFITE, 1.0)
    final = no("ShaderNodeMix", data_type="RGBA")
    links.new(tinta, final.inputs[0])
    links.new(base.outputs[2], final.inputs[6])
    final.inputs[7].default_value = (*GRAFITE, 1.0)
    emissao = no("ShaderNodeEmission")
    links.new(final.outputs[2], emissao.inputs[0])
    saida = no("ShaderNodeOutputMaterial")
    links.new(emissao.outputs[0], saida.inputs[0])
    return mat


# --- Modelagem ----------------------------------------------------------------------

def parte_skin(nome, pontos, arestas, raios, material, subdiv=2):
    """Malha orgânica: tubos (Skin) em volta de pontos ligados por arestas, suavizada.
    pontos: lista de (x, y, z); raios: lista de r ou (rx, ry)."""
    me = bpy.data.meshes.new(nome + "_esq")
    me.from_pydata([Vector(p) for p in pontos], arestas, [])
    obj = bpy.data.objects.new(nome + "_esq", me)
    bpy.context.scene.collection.objects.link(obj)
    obj.modifiers.new("Skin", "SKIN")
    sk = me.skin_vertices[0].data
    for i, r in enumerate(raios):
        sk[i].radius = (r, r) if isinstance(r, (int, float)) else r
    sk[0].use_root = True
    sub = obj.modifiers.new("Suave", "SUBSURF")
    sub.levels = subdiv
    sub.render_levels = subdiv
    dg = bpy.context.evaluated_depsgraph_get()
    malha = bpy.data.meshes.new_from_object(obj.evaluated_get(dg))
    bpy.data.objects.remove(obj)
    bpy.data.meshes.remove(me)
    final = bpy.data.objects.new(nome, malha)
    bpy.context.scene.collection.objects.link(final)
    malha.materials.append(material)
    for p in malha.polygons:
        p.use_smooth = True
    return final


def colecao_sem_traco():
    col = bpy.data.collections.get("SemTraco")
    if col is None:
        col = bpy.data.collections.new("SemTraco")
        bpy.context.scene.collection.children.link(col)
    return col


def sem_traco(obj):
    """Tira o objeto do contorno do Freestyle (fica só a pintura dele)."""
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    colecao_sem_traco().objects.link(obj)
    return obj


def prisma(nome, contorno, y0, y1, material):
    """Placa: o contorno (x, z) puxado de y0 a y1 (espessura)."""
    n = len(contorno)
    verts = [(x, y0, z) for x, z in contorno] + [(x, y1, z) for x, z in contorno]
    faces = [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))]
    faces += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return parte_malha(nome, verts, faces, material, suave=False)


def contorno_afastado(contorno, d):
    """Contorno (x, z) empurrado d para fora (para fazer borda fina por trás)."""
    n = len(contorno)
    area = sum(contorno[i][0] * contorno[(i + 1) % n][1] - contorno[(i + 1) % n][0] * contorno[i][1] for i in range(n))
    sinal = 1.0 if area > 0 else -1.0
    saida = []
    for i in range(n):
        x0, z0 = contorno[i - 1]
        x1, z1 = contorno[i]
        x2, z2 = contorno[(i + 1) % n]
        nx = (z1 - z0) + (z2 - z1)
        nz = -(x1 - x0) - (x2 - x1)
        tam = math.hypot(nx, nz) or 1.0
        saida.append((x1 + sinal * nx / tam * d, z1 + sinal * nz / tam * d))
    return saida


def faixa(nome, pontos, largura, y, material):
    """Tira fina ao longo de uma linha (x, z), para riscos sobre uma superfície."""
    lado = [(x + largura, z) for x, z in pontos]
    return prisma(nome, list(pontos) + lado[::-1], y, y + 0.0005, material)


def mostrar(obj, visivel):
    """Liga/desliga no render um objeto e tudo pendurado nele."""
    obj.hide_render = not visivel
    for filho in obj.children_recursive:
        filho.hide_render = not visivel


def montar_facao(material_lamina, material_metal, material_madeira, couro_bainha=None):
    """Facão sertanejo: lâmina larga de ~48 cm com barriga, ponta recortada na
    lombada, fio marcado, sulco perto da lombada, guarda de metal, cabo de madeira
    com dois rebites e pomo. Origem no meio do cabo (onde a mão fecha). Em pé, a
    lâmina desce em -Z com o fio virado para -X. Devolve o objeto-pai (vazio)."""
    pai = bpy.data.objects.new("Facao", None)
    bpy.context.scene.collection.objects.link(pai)
    partes = []
    lamina = [(0.016, -0.062), (-0.036, -0.062), (-0.05, -0.12), (-0.064, -0.26), (-0.071, -0.40),
              (-0.064, -0.48), (-0.038, -0.535), (0.008, -0.465), (0.016, -0.41), (0.018, -0.34),
              (0.017, -0.2)]
    if couro_bainha is not None:
        # Embainhado: a lâmina fica dentro de uma bainha de couro com costura.
        bainha = contorno_afastado(lamina, -0.012)
        partes.append(prisma("Bainha", bainha, -0.012, 0.012, couro_bainha))
        costura = [(0.008, -0.08), (0.01, -0.2), (0.01, -0.34), (0.004, -0.44), (-0.02, -0.5)]
        partes.append(sem_traco(faixa("Costura", costura, 0.0035, -0.0126, material_lamina)))
        partes.append(sem_traco(faixa("Ponteira", [(-0.05, -0.47), (-0.012, -0.52)], 0.012, -0.0126, material_metal)))
        partes += _cabo_facao(material_lamina, material_metal, material_madeira)
        for o in partes:
            o.parent = pai
        return pai
    # Sem o contorno grosso (engoliria a lâmina): borda fina escura por trás.
    partes.append(sem_traco(prisma("Lamina", lamina, -0.003, 0.003, material_lamina)))
    partes.append(sem_traco(prisma("Borda", contorno_afastado(lamina, -0.018), 0.0032, 0.004, material_metal)))
    # Fio: risco paralelo ao corte, onde o bisel começa.
    fio = [(-0.031, -0.075), (-0.043, -0.13), (-0.056, -0.26), (-0.062, -0.40), (-0.056, -0.47),
           (-0.035, -0.515)]
    partes.append(sem_traco(faixa("Fio", fio, 0.003, -0.0036, material_metal)))
    # Sulco perto da lombada.
    partes.append(sem_traco(faixa("Sulco", [(0.004, -0.08), (0.004, -0.37)], 0.0035, -0.0036, material_metal)))
    partes += _cabo_facao(material_lamina, material_metal, material_madeira)
    for o in partes:
        o.parent = pai
    return pai


def _cabo_facao(material_lamina, material_metal, material_madeira):
    """Guarda, cabo de madeira, pomo e rebites (iguais na mão e na bainha)."""
    partes = []
    # Guarda (anel de metal entre lâmina e cabo).
    guarda = [(0.02, -0.046), (-0.037, -0.046), (-0.037, -0.064), (0.02, -0.064)]
    partes.append(prisma("Guarda", guarda, -0.008, 0.008, material_metal))
    cabo = parte_skin("Cabo", [(-0.008, 0, -0.046), (-0.007, 0, 0.0), (-0.004, 0, 0.05)],
                      [(0, 1), (1, 2)], [(0.017, 0.016), (0.02, 0.018), (0.018, 0.017)], material_madeira)
    partes.append(cabo)
    partes.append(esfera("Pomo", (-0.002, 0.0, 0.062), 0.024, material_madeira, (1.25, 0.85, 0.65)))
    for i, z in enumerate((-0.024, 0.026)):
        partes.append(sem_traco(esfera("Rebite%d" % i, (-0.006, -0.019, z), 0.0055, material_lamina, (1, 0.5, 1))))
    return partes


def parte_malha(nome, verts, faces, material, suave=True):
    me = bpy.data.meshes.new(nome)
    me.from_pydata([Vector(v) for v in verts], [], faces)
    me.materials.append(material)
    for p in me.polygons:
        p.use_smooth = suave
    obj = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def esfera(nome, centro, raio, material, escala=(1, 1, 1)):
    me = bpy.data.meshes.new(nome)
    import bmesh
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=10, radius=raio)
    for v in bm.verts:
        v.co = Vector((v.co.x * escala[0], v.co.y * escala[1], v.co.z * escala[2])) + Vector(centro)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(material)
    for p in me.polygons:
        p.use_smooth = True
    obj = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def torno(nome, perfil, centro, material, segmentos=28, deformar=None):
    """Sólido de revolução em volta do eixo Z. perfil: lista de (raio, altura).
    deformar(angulo, raio, altura) -> altura extra (ex.: aba do chapéu virada)."""
    verts, faces = [], []
    for i in range(segmentos):
        a = 2 * math.pi * i / segmentos
        for r, h in perfil:
            dz = deformar(a, r, h) if deformar else 0.0
            verts.append((centro[0] + math.cos(a) * r, centro[1] + math.sin(a) * r, centro[2] + h + dz))
    n = len(perfil)
    for i in range(segmentos):
        j = (i + 1) % segmentos
        for k in range(n - 1):
            faces.append((i * n + k, j * n + k, j * n + k + 1, i * n + k + 1))
    return parte_malha(nome, verts, faces, material)


# --- Esqueleto ------------------------------------------------------------------------

class Esqueleto:
    """Ossos num plano lateral + poses em 2D, convertidas para o Blender."""

    def __init__(self, nome, ossos):
        # ossos: lista de (nome, cabeca(x,y,z), cauda(x,y,z), pai)
        self.ordem = [o[0] for o in ossos]
        self.pais = {o[0]: o[3] for o in ossos}
        self.cabeca = {o[0]: o[1] for o in ossos}
        self.cauda = {o[0]: o[2] for o in ossos}
        dados = bpy.data.armatures.new(nome)
        self.obj = bpy.data.objects.new(nome, dados)
        bpy.context.scene.collection.objects.link(self.obj)
        bpy.context.view_layer.objects.active = self.obj
        bpy.ops.object.mode_set(mode="EDIT")
        for nome_osso, cab, cau, pai in ossos:
            eb = dados.edit_bones.new(nome_osso)
            eb.head = cab
            eb.tail = cau
            eb.roll = 0.0
            if pai:
                eb.parent = dados.edit_bones[pai]
        bpy.ops.object.mode_set(mode="OBJECT")
        self.eixo_local = {}
        for pb in self.obj.pose.bones:
            pb.rotation_mode = "QUATERNION"
            m = pb.bone.matrix_local.to_3x3().inverted()
            self.eixo_local[pb.name] = (m @ Vector((0.0, 1.0, 0.0))).normalized()
        self.loc_local = self.obj.pose.bones[self.ordem[0]].bone.matrix_local.to_3x3().inverted()

    def ponto(self, nome, ponta=False):
        p = self.cauda[nome] if ponta else self.cabeca[nome]
        return (p[0], p[2])

    def direcao_repouso(self, nome):
        return angulo(menos(self.ponto(nome, True), self.ponto(nome)))

    def pesar(self, obj, ossos, alcance=0.035):
        """Pesos de cada vértice para os ossos da lista, pela distância a cada osso."""
        grupos = {n: obj.vertex_groups.new(name=n) for n in ossos}
        for v in obj.data.vertices:
            p = v.co
            dists = []
            for n in ossos:
                a = Vector(self.cabeca[n])
                b = Vector(self.cauda[n])
                ab = b - a
                t = 0.0 if ab.length_squared < 1e-9 else max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
                dists.append(((a + ab * t - p).length, n))
            dists.sort()
            dmin = dists[0][0]
            pesos = [(math.exp(-(d - dmin) / alcance), n) for d, n in dists[:3]]
            total = sum(w for w, _ in pesos)
            for w, n in pesos:
                grupos[n].add([v.index], w / total, "REPLACE")
        mod = obj.modifiers.new("Esqueleto", "ARMATURE")
        mod.object = self.obj
        obj.parent = self.obj

    def prender(self, obj, osso):
        """Objeto rígido que segue um osso (chapéu, facão, olho)."""
        mundo = obj.matrix_world.copy()
        obj.parent = self.obj
        obj.parent_type = "BONE"
        obj.parent_bone = osso
        bpy.context.view_layer.update()
        obj.matrix_world = mundo

    def aplicar(self, delta, deslocamento=(0.0, 0.0), escala=None):
        """delta: rotação de cada osso no mundo (graus, relativa ao repouso)."""
        pbs = self.obj.pose.bones
        for nome in self.ordem:
            pai = self.pais[nome]
            d = delta.get(nome, delta.get(pai, 0.0) if pai else 0.0)
            dpai = 0.0
            if pai:
                dpai = delta.get(pai, 0.0)
            rel = d - dpai
            pbs[nome].rotation_quaternion = Quaternion(self.eixo_local[nome], math.radians(-rel))
            pbs[nome].scale = (1.0, 1.0, 1.0)
        if escala:
            for nome, s in escala.items():
                pbs[nome].scale = s
        raiz = pbs[self.ordem[0]]
        raiz.location = self.loc_local @ Vector((deslocamento[0], 0.0, deslocamento[1]))

    def gravar(self, quadro):
        for pb in self.obj.pose.bones:
            pb.keyframe_insert("rotation_quaternion", frame=quadro)
            pb.keyframe_insert("location", frame=quadro)
            pb.keyframe_insert("scale", frame=quadro)


def completar_delta(esq, alfas):
    """Converte ângulos relativos ao pai (alfas) em rotações no mundo (delta)."""
    delta = {}
    for nome in esq.ordem:
        pai = esq.pais[nome]
        delta[nome] = (delta[pai] if pai else 0.0) + alfas.get(nome, 0.0)
    return delta


def pos_junta(esq, delta, desloc, nome):
    """Onde fica a cabeça do osso `nome` depois da pose (2D)."""
    cadeia = []
    n = nome
    while n:
        cadeia.append(n)
        n = esq.pais[n]
    cadeia.reverse()
    # cada osso gira em volta da própria cabeça; a posição da cabeça do filho segue o pai
    pos = soma(esq.ponto(cadeia[0]), desloc)
    for i in range(1, len(cadeia)):
        pai, filho = cadeia[i - 1], cadeia[i]
        rel = menos(esq.ponto(filho), esq.ponto(pai))
        pos = soma(pos, girar2(rel, delta[pai]))
    return pos


def perna_ik(esq, delta, desloc, coxa, canela, pe, alvo, ang_pe=0.0, dobra=1.0):
    """Põe o tornozelo em `alvo` (2D, mundo) e o pé no ângulo `ang_pe` (graus, 0 = repouso)."""
    quadril = pos_junta(esq, delta, desloc, coxa)
    l1 = math.dist(esq.ponto(coxa), esq.ponto(coxa, True))
    l2 = math.dist(esq.ponto(canela), esq.ponto(canela, True))
    joelho, ponta = ik2(quadril, alvo, l1, l2, dobra)
    delta[coxa] = angulo(menos(joelho, quadril)) - esq.direcao_repouso(coxa)
    delta[canela] = angulo(menos(ponta, joelho)) - esq.direcao_repouso(canela)
    delta[pe] = ang_pe
    return delta


# --- Matuto -----------------------------------------------------------------------

def montar_matuto():
    pele = material_tom("Pele", 0.8)
    camisa = material_tom("Camisa", 0.88)
    gibao = material_tom("Gibao", 0.42)
    calca = material_tom("Calca", 0.34)
    bota = material_tom("Bota", 0.18)
    couro = material_tom("Chapeu", 0.38)
    escuro = material_tom("Escuro", 0.1)
    lamina = material_tom("Lamina", 1.0)

    Y = 0.10  # meia distância entre as pernas (profundidade)
    B = 0.19  # meia largura dos ombros
    ossos = [
        ("raiz", (0, 0, 0), (0, 0, 0.25), None),
        ("quadril", (0, 0, 0.95), (0, 0, 1.12), "raiz"),
        ("coluna", (0, 0, 1.12), (0.01, 0, 1.30), "quadril"),
        ("peito", (0.01, 0, 1.30), (0.01, 0, 1.47), "coluna"),
        ("pescoco", (0.01, 0, 1.47), (0.025, 0, 1.56), "peito"),
        ("cabeca", (0.025, 0, 1.56), (0.03, 0, 1.76), "pescoco"),
    ]
    for lado, y in (("D", -Y), ("E", Y)):  # D = direito (perto da câmera), E = esquerdo
        ossos += [
            ("coxa." + lado, (0, y, 0.95), (0.015, y, 0.52), "quadril"),
            ("canela." + lado, (0.015, y, 0.52), (0, y, 0.09), "coxa." + lado),
            ("pe." + lado, (0, y, 0.09), (0.15, y, 0.03), "canela." + lado),
        ]
    for lado, y in (("D", -B), ("E", B)):
        ossos += [
            ("braco." + lado, (0, y, 1.42), (0, y * 1.05, 1.14), "peito"),
            ("antebraco." + lado, (0, y * 1.05, 1.14), (0.03, y * 1.05, 0.90), "braco." + lado),
            ("mao." + lado, (0.03, y * 1.05, 0.90), (0.05, y * 1.05, 0.80), "antebraco." + lado),
        ]
    esq = Esqueleto("MatutoEsq", ossos)

    # Tronco: gibão de couro que desce até o quadril, abrindo embaixo.
    tronco = parte_skin("Tronco", [
        (0.0, 0, 0.86), (0.0, 0, 0.98), (0.005, 0, 1.12), (0.02, 0, 1.30), (0.015, 0, 1.42), (0.01, 0, 1.47)],
        [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5)],
        [(0.19, 0.16), (0.18, 0.15), (0.165, 0.13), (0.195, 0.14), (0.185, 0.13), (0.085, 0.075)], gibao)
    esq.pesar(tronco, ["quadril", "coluna", "peito", "pescoco"])
    # Camisa clara aparecendo na frente do peito (gibão aberto).
    peitilho = parte_skin("Camisa", [(0.075, -0.02, 1.2), (0.1, -0.02, 1.33), (0.08, -0.02, 1.41)],
        [(0, 1), (1, 2)], [0.07, 0.085, 0.06], camisa)
    esq.pesar(peitilho, ["coluna", "peito"])

    for lado, s in (("D", -1), ("E", 1)):
        y = s * Y
        perna = parte_skin("Perna." + lado, [
            (0.0, y, 0.98), (0.01, y, 0.78), (0.015, y, 0.53), (0.0, y, 0.34), (-0.005, y, 0.14)],
            [(0, 1), (1, 2), (2, 3), (3, 4)],
            [0.105, 0.088, 0.064, 0.066, 0.05], calca)
        esq.pesar(perna, ["quadril", "coxa." + lado, "canela." + lado])
        botina = parte_skin("Bota." + lado, [
            (-0.005, y, 0.20), (-0.005, y, 0.08), (-0.04, y, 0.045), (0.07, y, 0.04), (0.16, y, 0.035)],
            [(0, 1), (1, 2), (1, 3), (3, 4)],
            [0.058, 0.055, 0.045, 0.05, 0.04], bota)
        esq.pesar(botina, ["canela." + lado, "pe." + lado])

        y = s * B
        braco = parte_skin("Braco." + lado, [
            (0.0, y, 1.45), (0.0, y * 1.05, 1.28), (0.0, y * 1.05, 1.14), (0.02, y * 1.05, 1.02), (0.03, y * 1.05, 0.93)],
            [(0, 1), (1, 2), (2, 3), (3, 4)],
            [0.075, 0.062, 0.054, 0.05, 0.044], gibao)
        esq.pesar(braco, ["peito", "braco." + lado, "antebraco." + lado])
        mao = parte_skin("Mao." + lado, [
            (0.03, y * 1.05, 0.92), (0.04, y * 1.05, 0.86), (0.055, y * 1.05, 0.79), (0.06, y * 1.05 - s * 0.02, 0.86)],
            [(0, 1), (1, 2), (1, 3)],
            [0.035, 0.042, 0.03, 0.018], pele)
        esq.pesar(mao, ["antebraco." + lado, "mao." + lado])

    # Cabeça: crânio, queixo, nariz e orelha.
    cabeca = parte_skin("Cabeca", [
        (0.015, 0, 1.47), (0.025, 0, 1.56), (0.03, 0, 1.645), (0.035, 0, 1.70),
        (0.085, 0, 1.585), (0.128, 0, 1.64)],
        [(0, 1), (1, 2), (2, 3), (1, 4), (2, 5)],
        [0.06, 0.065, 0.098, 0.09, 0.05, 0.02], pele)
    esq.pesar(cabeca, ["pescoco", "cabeca"], alcance=0.02)
    olho = esfera("Olho", (0.105, -0.06, 1.665), 0.012, escuro)
    bigode = parte_skin("Bigode", [(0.125, 0.04, 1.598), (0.13, 0.0, 1.605), (0.125, -0.04, 1.598), (0.1, -0.07, 1.585)],
        [(0, 1), (1, 2), (2, 3)], [0.012, 0.014, 0.012, 0.008], escuro, 1)
    for o in (olho, bigode):
        esq.prender(o, "cabeca")

    # Chapéu de couro: copa e aba larga com a frente virada para cima.
    def aba(a, r, h):
        frente = max(0.0, math.cos(a))
        tras = max(0.0, -math.cos(a))
        k = (r - 0.1) / 0.11 if r > 0.1 else 0.0
        return (0.15 * frente ** 1.5 + 0.03 * tras ** 2) * k
    chapeu = torno("Chapeu", [(0.0, 0.135), (0.07, 0.13), (0.1, 0.09), (0.104, 0.03), (0.13, 0.015),
                               (0.2, -0.005), (0.215, 0.0), (0.2, 0.012), (0.12, 0.035), (0.1, 0.04)],
                   (0.035, 0.0, 1.70), couro, deformar=aba)
    chapeu.rotation_euler = (0.0, math.radians(-8), 0.0)
    estrela = esfera("Estrela", (0.24, -0.01, 1.79), 0.018, camisa, (0.4, 1, 1))
    for o in (chapeu, estrela):
        esq.prender(o, "cabeca")

    # Facão na mão direita, inclinado para a frente e para baixo (não é bengala).
    madeira = material_tom("Madeira", 0.3)
    metal = material_tom("Metal", 0.16)
    aco = material_tom("Aco", 0.8)
    facao = montar_facao(aco, metal, madeira)
    y_mao = -B * 1.05 - 0.03
    facao.location = (0.05, y_mao, 0.80)
    facao.rotation_euler = (0.0, math.radians(-22), 0.0)
    facao.scale = (1.1, 1.1, 1.1)
    bpy.context.view_layer.update()
    esq.prender(facao, "mao.D")
    # Embainhado na cintura, do lado da câmera: cabo para a frente e para cima,
    # bainha descendo para trás pela coxa. Só sai da bainha no golpe.
    bainha = montar_facao(aco, metal, madeira, couro_bainha=couro)
    bainha.location = (0.05, -0.2, 0.99)
    bainha.rotation_euler = (0.0, math.radians(18), 0.0)
    bainha.scale = (1.1, 1.1, 1.1)
    bpy.context.view_layer.update()
    esq.prender(bainha, "quadril")
    esq.facao_mao = facao
    esq.facao_bainha = bainha
    return esq


# --- Capivara -----------------------------------------------------------------------

def montar_capivara():
    # Proporções tiradas de fotos de capivara de lado: traseira alta e redonda (sem
    # rabo), lombo descendo até o pescoço grosso, cabeça grande e retangular com o
    # focinho reto na frente, olho e orelha no alto, patas da frente finas e coxa
    # traseira grossa com o pé comprido.
    pelo = material_tom("Pelo", 0.34, angulo_pelo=-8.0)
    escuro = material_tom("Escuro", 0.1)
    focinho = material_tom("Focinho", 0.45)

    X = -0.03  # corpo centrado na origem
    Y = 0.12
    ossos = [
        ("raiz", (0, 0, 0), (0, 0, 0.2), None),
        ("ancas", (X - 0.45, 0, 0.40), (X - 0.12, 0, 0.40), "raiz"),
        ("corpo", (X - 0.12, 0, 0.40), (X + 0.22, 0, 0.36), "ancas"),
        ("pescoco", (X + 0.22, 0, 0.36), (X + 0.38, 0, 0.47), "corpo"),
        ("cabeca", (X + 0.38, 0, 0.47), (X + 0.65, 0, 0.42), "pescoco"),
        ("orelha", (X + 0.38, -0.06, 0.56), (X + 0.38, -0.06, 0.61), "cabeca"),
    ]
    for lado, y in (("D", -Y), ("E", Y)):
        ossos += [
            ("braco." + lado, (X + 0.17, y, 0.30), (X + 0.2, y, 0.16), "corpo"),
            ("antebraco." + lado, (X + 0.2, y, 0.16), (X + 0.19, y, 0.04), "braco." + lado),
            ("mao." + lado, (X + 0.19, y, 0.04), (X + 0.27, y, 0.015), "antebraco." + lado),
            ("coxa." + lado, (X - 0.36, y, 0.32), (X - 0.27, y, 0.15), "ancas"),
            ("canela." + lado, (X - 0.27, y, 0.15), (X - 0.38, y, 0.05), "coxa." + lado),
            ("pe." + lado, (X - 0.38, y, 0.05), (X - 0.22, y, 0.015), "canela." + lado),
        ]
    esq = Esqueleto("CapivaraEsq", ossos)

    corpo = parte_skin("Corpo", [
        (X - 0.52, 0, 0.36), (X - 0.37, 0, 0.39), (X - 0.14, 0, 0.37), (X + 0.12, 0, 0.33),
        (X + 0.26, 0, 0.38), (X - 0.02, 0, 0.27),
        (X + 0.38, 0, 0.465), (X + 0.48, 0, 0.47), (X + 0.58, 0, 0.445), (X + 0.645, 0, 0.42),
        (X + 0.52, 0, 0.385), (X + 0.62, 0, 0.385)],
        [(0, 1), (1, 2), (2, 3), (3, 4), (2, 5), (4, 6), (6, 7), (7, 8), (8, 9), (7, 10), (10, 11)],
        [(0.15, 0.15), (0.23, 0.2), (0.22, 0.2), (0.19, 0.175), (0.15, 0.14), (0.13, 0.12),
         (0.12, 0.105), (0.105, 0.095), (0.095, 0.085), (0.08, 0.075), (0.07, 0.065), (0.06, 0.055)], pelo)
    esq.pesar(corpo, ["ancas", "corpo", "pescoco", "cabeca"], alcance=0.05)
    nariz = esfera("Nariz", (X + 0.705, -0.035, 0.425), 0.022, focinho, (0.5, 1.0, 1.0))
    olho = esfera("Olho", (X + 0.47, -0.085, 0.515), 0.015, escuro, (1.3, 1, 0.75))
    for o in (nariz, olho):
        esq.prender(o, "cabeca")
    orelha = parte_skin("Orelha", [(X + 0.385, -0.06, 0.55), (X + 0.375, -0.06, 0.6)], [(0, 1)], [0.026, 0.028], focinho, 1)
    esq.prender(orelha, "orelha")

    for lado, s in (("D", -1), ("E", 1)):
        y = s * Y
        frente = parte_skin("PernaFrente." + lado, [
            (X + 0.16, y, 0.32), (X + 0.2, y, 0.16), (X + 0.19, y, 0.05), (X + 0.27, y, 0.02)],
            [(0, 1), (1, 2), (2, 3)], [0.075, 0.05, 0.04, 0.032], pelo)
        esq.pesar(frente, ["corpo", "braco." + lado, "antebraco." + lado, "mao." + lado], alcance=0.02)
        tras = parte_skin("PernaTras." + lado, [
            (X - 0.36, y, 0.34), (X - 0.27, y, 0.16), (X - 0.38, y, 0.055), (X - 0.22, y, 0.02)],
            [(0, 1), (1, 2), (2, 3)], [0.15, 0.07, 0.045, 0.035], pelo)
        esq.pesar(tras, ["ancas", "coxa." + lado, "canela." + lado, "pe." + lado], alcance=0.02)
    return esq


# --- Animações -----------------------------------------------------------------------

def pose_matuto(esq, nome, t):
    """Pose do Matuto no tempo t (s) da animação `nome`. Retorna (delta, deslocamento)."""
    a = {}
    desloc = (0.0, 0.0)
    pes = {"D": (0.0, 0.09), "E": (0.0, 0.09)}
    ang_pes = {"D": 0.0, "E": 0.0}
    # Andando com algo nos braços: pernas da corrida, braços para cima.
    levando = nome == "andando_segurando"
    if levando:
        nome = "andando"
    if nome == "parado":
        T = 4.0
        # Respira, troca o peso de perna, mexe a cabeça e as mãos o tempo todo.
        resp = onda(t, T, 0.0, 2)
        desloc = (0.012 * onda(t, T, 0.4) + 0.004 * onda(t, T, 1.0, 3), -0.006 + 0.005 * resp)
        a["quadril"] = 1.2 * onda(t, T, 0.4)
        a["coluna"] = -1.5 + 1.0 * onda(t, T, 2.0)
        a["peito"] = 1.4 * resp
        a["pescoco"] = 2.0 * onda(t, T, 1.0) + 1.0 * onda(t, T, 0.3, 3)
        a["cabeca"] = -2.5 * onda(t, T, 2.5) + 1.2 * onda(t, T, 4.0, 2)
        a["braco.D"] = 4.0 + 2.5 * onda(t, T, 3.0)
        a["antebraco.D"] = 14.0 + 3.0 * onda(t, T, 3.6, 2)
        a["mao.D"] = 5.0 * onda(t, T, 0.8, 2)
        a["braco.E"] = -3.0 + 2.0 * onda(t, T, 1.4)
        a["antebraco.E"] = 10.0 + 3.0 * onda(t, T, 5.0, 2)
        a["mao.E"] = 4.0 * onda(t, T, 2.2, 3)
        pes = {"D": (0.06, 0.09), "E": (-0.07, 0.09)}
    elif nome == "andando":
        T = 0.66  # passada de corrida (dois passos)
        for lado, fase in (("D", 0.0), ("E", 0.5)):
            u = ((t / T) + fase) % 1.0
            passada = 0.7
            if u < 0.42:  # no chão, indo para trás: calcanhar, pé chapado, ponta
                k = u / 0.42
                x = passada * (0.5 - k)
                if k < 0.25:  # pisa de calcanhar, ponta para cima
                    ang = 14.0 * (1.0 - k / 0.25)
                    z = 0.09
                elif k < 0.7:  # pé chapado no chão
                    ang = 0.0
                    z = 0.09
                else:  # tira o calcanhar e empurra com a ponta
                    q = (k - 0.7) / 0.3
                    ang = -32.0 * q
                    z = 0.09 + 0.07 * q
            else:  # no ar, o pé volta para a frente e se prepara para pisar
                k = (u - 0.42) / 0.58
                x = passada * (-0.5 + k)
                z = 0.16 * (1.0 - k) + 0.09 * k + 0.17 * math.sin(math.pi * k) ** 1.5
                ang = -32.0 + 46.0 * k
            pes[lado] = (x + 0.06, z)
            ang_pes[lado] = ang
        balanco = onda(t, T)
        # Quadril alto: a perna de apoio fica quase esticada (nada de andar agachado).
        desloc = (0.0, -0.015 + 0.03 * abs(onda(t, T, 0.6)))
        a["quadril"] = -6.0 + 3.0 * onda(t, T, 0.5, 2)
        a["coluna"] = -6.0
        a["peito"] = -2.0 + 2.0 * onda(t, T, 1.0, 2)
        a["pescoco"] = 8.0
        a["cabeca"] = 2.0 - 2.0 * onda(t, T, 1.3, 2)
        a["braco.D"] = -38.0 * balanco + 10
        a["antebraco.D"] = 70.0 + 15.0 * balanco
        a["braco.E"] = 38.0 * balanco + 10
        a["antebraco.E"] = 70.0 - 15.0 * balanco
        a["mao.D"] = -55.0 + 8.0 * balanco  # lâmina para a frente e para baixo
    elif nome == "pulando":
        k = min(t / 0.25, 1.0)
        desloc = (0.0, 0.05 * k)
        a["coluna"] = -8.0 * k
        a["pescoco"] = 6.0
        a["braco.D"] = 140.0 * k
        a["antebraco.D"] = 30.0 * k
        a["braco.E"] = 120.0 * k
        a["antebraco.E"] = 40.0 * k
        pes = {"D": (0.12 * k, 0.09 + 0.32 * k), "E": (-0.1 * k, 0.09 + 0.2 * k)}
        ang_pes = {"D": -30.0 * k, "E": -20.0 * k}
    elif nome == "caindo":
        T = 0.5
        desloc = (0.0, 0.08)
        a["coluna"] = 4.0
        a["pescoco"] = -6.0 + 2.0 * onda(t, T)
        a["braco.D"] = 150.0 + 12.0 * onda(t, T)
        a["antebraco.D"] = 20.0
        a["braco.E"] = 110.0 - 12.0 * onda(t, T, 1.5)
        a["antebraco.E"] = 30.0
        pes = {"D": (0.1, 0.06 + 0.03 * onda(t, T)), "E": (-0.12, 0.14 - 0.03 * onda(t, T))}
        ang_pes = {"D": -15.0, "E": -25.0}
    elif nome == "facao":
        # 0 a 0.08 s: levanta o facão atrás; até 0.22 s: desce cortando na frente.
        if t < 0.08:
            k = t / 0.08
            golpe = 0.0
        else:
            k = 1.0
            golpe = min((t - 0.08) / 0.14, 1.0)
        golpe = 1.0 - (1.0 - golpe) ** 3
        a["coluna"] = 8.0 * k - 22.0 * golpe
        a["peito"] = 6.0 * k - 8.0 * golpe
        a["pescoco"] = 4.0 * golpe
        a["braco.D"] = 175.0 * k - 190.0 * golpe + 0.0
        a["antebraco.D"] = 40.0 * k - 30.0 * golpe
        a["mao.D"] = 20.0 * k - 40.0 * golpe
        a["braco.E"] = -30.0 * k + 50.0 * golpe
        a["antebraco.E"] = 50.0
        desloc = (0.04 * golpe, -0.04 * golpe)
        pes = {"D": (0.22, 0.09), "E": (-0.2, 0.09)}
    elif nome == "abaixado":
        T = 3.0
        resp = onda(t, T, 0.0, 2)
        desloc = (0.0, -0.42 + 0.006 * resp)
        a["quadril"] = -30.0
        a["coluna"] = -8.0 + 1.5 * resp
        a["peito"] = -6.0
        a["pescoco"] = 30.0 + 2.0 * onda(t, T, 1.0)
        a["cabeca"] = 4.0 + 2.0 * onda(t, T, 2.0)
        a["braco.D"] = 40.0 + 2.0 * onda(t, T, 1.4)
        a["antebraco.D"] = 60.0
        a["braco.E"] = 30.0
        a["antebraco.E"] = 70.0
        pes = {"D": (0.18, 0.09), "E": (-0.12, 0.09)}
        ang_pes = {"D": 0.0, "E": -35.0}
    elif nome == "segurando":
        T = 3.0
        resp = onda(t, T, 0.0, 2)
        desloc = (0.008 * onda(t, T, 0.4), -0.01 + 0.005 * resp)
        a["coluna"] = 2.0 + 1.0 * onda(t, T, 2.0)
        a["peito"] = 1.0 * resp
        a["pescoco"] = -4.0
        a["braco.D"] = 165.0 + 3.0 * onda(t, T, 3.0)
        a["antebraco.D"] = 25.0
        a["braco.E"] = 160.0 + 3.0 * onda(t, T, 1.0)
        a["antebraco.E"] = 30.0
        pes = {"D": (0.08, 0.09), "E": (-0.09, 0.09)}
    elif nome == "arremesso":
        k = min(t / 0.25, 1.0)
        a["coluna"] = 10.0 - 30.0 * k
        a["braco.D"] = 175.0 - 95.0 * k
        a["antebraco.D"] = 20.0 - 15.0 * k
        a["braco.E"] = 170.0 - 90.0 * k
        a["antebraco.E"] = 20.0
        desloc = (0.05 * k, -0.03 * k)
        pes = {"D": (0.25, 0.09), "E": (-0.18, 0.09)}
    elif nome == "morto":
        k = min(t / 0.4, 1.0)
        desloc = (-0.1 * k, -0.85 * k)
        a["quadril"] = 75.0 * k
        a["coluna"] = 10.0 * k
        a["pescoco"] = 10.0 * k
        a["braco.D"] = 70.0 * k
        a["braco.E"] = 100.0 * k
        pes = {"D": (0.35 * k, 0.09), "E": (0.25 * k, 0.12)}
    elif nome == "montado":
        # Sentado nas costas da capivara (a origem fica em cima do lombo dela).
        T = 3.0
        resp = onda(t, T, 0.0, 2)
        desloc = (-0.04, -0.8 + 0.006 * resp)
        a["quadril"] = 2.0
        a["coluna"] = -4.0 + 1.5 * onda(t, T, 1.0)
        a["peito"] = 1.2 * resp
        a["pescoco"] = 3.0 + 2.0 * onda(t, T, 2.0)
        a["cabeca"] = -2.0 * onda(t, T, 0.5, 2)
        a["braco.D"] = 20.0 + 3.0 * onda(t, T, 1.5)
        a["antebraco.D"] = 55.0
        a["mao.D"] = -60.0
        a["braco.E"] = 15.0
        a["antebraco.E"] = 60.0
        pes = {"D": (0.2, -0.16), "E": (0.16, -0.12)}
        ang_pes = {"D": 10.0, "E": 10.0}
    elif nome == "afundando":
        T = 0.7
        desloc = (0.0, -0.05)
        a["coluna"] = 3.0 * onda(t, T)
        a["braco.D"] = 160.0 + 15.0 * onda(t, T)
        a["antebraco.D"] = 20.0
        a["braco.E"] = 150.0 - 15.0 * onda(t, T)
        a["antebraco.E"] = 30.0
        a["pescoco"] = -10.0
        pes = {"D": (0.05, 0.09), "E": (-0.05, 0.09)}
    if levando:
        a["braco.D"] = 165.0 + 4.0 * onda(t, 0.66)
        a["antebraco.D"] = 25.0
        a["mao.D"] = 0.0
        a["braco.E"] = 160.0 - 4.0 * onda(t, 0.66)
        a["antebraco.E"] = 30.0
        a["coluna"] = 0.0
    delta = completar_delta(esq, a)
    for lado in ("D", "E"):
        perna_ik(esq, delta, desloc, "coxa." + lado, "canela." + lado, "pe." + lado,
                 pes[lado], ang_pes[lado], dobra=1.0)
    return delta, desloc


def pose_capivara(esq, nome, t):
    a = {}
    desloc = (0.0, 0.0)
    X = -0.03
    pes = {"mD": (X + 0.19, 0.04), "mE": (X + 0.21, 0.04), "pD": (X - 0.38, 0.05), "pE": (X - 0.36, 0.05)}
    ang = {}
    escala = None
    if nome == "parado":
        T = 4.0
        resp = onda(t, T, 0.0, 2)
        desloc = (0.004 * onda(t, T, 0.7), 0.004 * resp)
        a["corpo"] = 0.8 * resp
        a["pescoco"] = 2.0 * onda(t, T, 1.0) + 1.0 * onda(t, T, 0.2, 3)
        # Fareja: a cabeça dá umas mexidinhas rápidas de vez em quando.
        fareja = max(0.0, onda(t, T, 2.0)) ** 6
        a["cabeca"] = -2.0 * onda(t, T, 2.8) + 3.0 * fareja * onda(t, 0.25)
        # Orelha mexe rápido duas vezes por ciclo.
        tremor = max(0.0, onda(t, T, 0.5, 2)) ** 12
        a["orelha"] = 25.0 * tremor * onda(t, 0.12)
        escala = {"corpo": (1.0 + 0.012 * resp, 1.0, 1.0 + 0.012 * resp)}
    elif nome in ("andando", "empurrando"):
        T = 0.6 if nome == "andando" else 0.9
        passada = 0.34 if nome == "andando" else 0.2
        for perna, fase, base_x, z0 in (("mD", 0.0, X + 0.19, 0.04), ("pE", 0.0, X - 0.36, 0.05),
                                         ("mE", 0.5, X + 0.21, 0.04), ("pD", 0.5, X - 0.38, 0.05)):
            u = ((t / T) + fase) % 1.0
            if u < 0.5:
                k = u / 0.5
                x = passada * (0.5 - k)
                z = z0
            else:
                k = (u - 0.5) / 0.5
                x = passada * (-0.5 + k)
                z = z0 + 0.09 * math.sin(math.pi * k)
            pes[perna] = (base_x + x, z)
        desloc = (0.0, 0.012 * abs(onda(t, T, 0.0, 2)))
        a["ancas"] = 2.0 * onda(t, T, 0.0, 2)
        a["corpo"] = -1.0 * onda(t, T, 0.5, 2)
        if nome == "empurrando":
            a["pescoco"] = -18.0
            a["cabeca"] = -8.0
        else:
            a["pescoco"] = 3.0 * onda(t, T, 1.0, 2)
            a["cabeca"] = -2.0 * onda(t, T, 1.5, 2)
    elif nome == "pulando":
        k = min(t / 0.2, 1.0)
        a["ancas"] = 12.0 * k
        a["pescoco"] = 10.0 * k
        pes = {"mD": (X + 0.32 * k + 0.2 * (1 - k), 0.05 + 0.12 * k), "mE": (X + 0.3 * k + 0.22 * (1 - k), 0.05 + 0.1 * k),
               "pD": (X - 0.5 * k - 0.36 * (1 - k), 0.06 + 0.05 * k), "pE": (X - 0.48 * k - 0.34 * (1 - k), 0.06 + 0.04 * k)}
    elif nome == "caindo":
        T = 0.5
        a["ancas"] = -8.0
        a["pescoco"] = -6.0 + 3.0 * onda(t, T)
        pes = {"mD": (X + 0.28, 0.0 + 0.02 * onda(t, T)), "mE": (X + 0.25, 0.01),
               "pD": (X - 0.3, 0.0), "pE": (X - 0.32, 0.02 * onda(t, T, 1.5))}
    elif nome == "nadando":
        T = 0.9
        desloc = (0.0, 0.01 * onda(t, T, 0.0, 2))
        a["ancas"] = -3.0
        a["pescoco"] = 10.0 + 2.0 * onda(t, T, 0.5, 2)
        a["cabeca"] = -8.0
        for perna, fase, base_x, z0 in (("mD", 0.0, X + 0.22, 0.12), ("mE", 0.5, X + 0.24, 0.12),
                                         ("pD", 0.5, X - 0.38, 0.12), ("pE", 0.0, X - 0.36, 0.12)):
            u = 2 * math.pi * ((t / T) + fase)
            pes[perna] = (base_x + 0.12 * math.cos(u), z0 + 0.06 * math.sin(u))
    elif nome == "abaixado":
        T = 4.0
        resp = onda(t, T, 0.0, 2)
        # Deitada de barriga: patas dobradas por baixo do corpo, cabeça baixa e alerta.
        desloc = (0.0, -0.15 + 0.004 * resp)
        a["ancas"] = 3.0
        a["pescoco"] = -4.0 + 2.0 * onda(t, T, 1.0)
        a["cabeca"] = 6.0 + 2.0 * onda(t, T, 2.0)
        escala = {"corpo": (1.02 + 0.012 * resp, 1.0, 0.96 + 0.012 * resp)}
        pes = {"mD": (X + 0.25, 0.022), "mE": (X + 0.23, 0.022), "pD": (X - 0.29, 0.025), "pE": (X - 0.31, 0.025)}
        ang = {"mD": 0.0, "mE": 0.0, "pD": 0.0, "pE": 0.0}
    elif nome == "carregada":
        T = 0.8
        desloc = (0.0, 0.0)
        a["pescoco"] = 12.0 + 4.0 * onda(t, T)
        a["orelha"] = 20.0
        for perna, fase, base_x in (("mD", 0.0, X + 0.24), ("mE", 0.4, X + 0.26), ("pD", 0.6, X - 0.36), ("pE", 0.2, X - 0.34)):
            pes[perna] = (base_x + 0.05 * onda(t, T, fase * 6), -0.02 + 0.04 * onda(t, T, fase * 6 + 1))
    elif nome == "arremessada":
        a["pescoco"] = 20.0
        a["orelha"] = 30.0
        pes = {"mD": (X + 0.3, 0.2), "mE": (X + 0.28, 0.18), "pD": (X - 0.3, 0.22), "pE": (X - 0.28, 0.2)}
    elif nome == "morto":
        k = min(t / 0.4, 1.0)
        a["ancas"] = -10.0 * k
        a["pescoco"] = -20.0 * k
        desloc = (0.0, -0.18 * k)
        pes = {"mD": (X + 0.4 * k + 0.2 * (1 - k), 0.05 + 0.1 * k), "mE": (X + 0.38, 0.05),
               "pD": (X - 0.5, 0.06 + 0.08 * k), "pE": (X - 0.45, 0.06)}
    delta = completar_delta(esq, a)
    for perna, (coxa, canela, pe) in {
        "mD": ("braco.D", "antebraco.D", "mao.D"), "mE": ("braco.E", "antebraco.E", "mao.E"),
        "pD": ("coxa.D", "canela.D", "pe.D"), "pE": ("coxa.E", "canela.E", "pe.E"),
    }.items():
        dobra = -1.0 if perna.startswith("m") else 1.0
        perna_ik(esq, delta, desloc, coxa, canela, pe, pes[perna], ang.get(perna, 0.0), dobra)
    return delta, desloc, escala


# Animações: nome -> (duração em s, laço?, quadros por segundo)
ANIMACOES = {
    "matuto": {
        "parado": (4.0, True, 12), "andando": (0.66, True, 24), "pulando": (0.25, False, 24),
        "caindo": (0.5, True, 12), "facao": (0.22, False, 24), "abaixado": (3.0, True, 12),
        "segurando": (3.0, True, 12), "arremesso": (0.25, False, 24), "morto": (0.42, False, 24),
        "afundando": (0.7, True, 12), "andando_segurando": (0.66, True, 24),
        "montado": (3.0, True, 12),
    },
    "capivara": {
        "parado": (4.0, True, 12), "andando": (0.6, True, 24), "empurrando": (0.9, True, 16),
        "pulando": (0.2, False, 24), "caindo": (0.5, True, 12), "nadando": (0.9, True, 16),
        "abaixado": (4.0, True, 12), "carregada": (0.8, True, 12), "arremessada": (0.5, True, 12),
        "morto": (0.42, False, 24),
    },
}


def renderizar(personagem, esq, estilo, saida, so_teste):
    anims = ANIMACOES[personagem]
    if so_teste:
        anims = {"parado": (0.25, True, 12), "andando": (0.17, True, 12)}
    so_anims = os.environ.get("SO_ANIMS")
    if so_anims:
        anims = {k: v for k, v in ANIMACOES[personagem].items() if k in so_anims.split(",")}
    sc = bpy.context.scene
    for nome, (duracao, laco, fps) in anims.items():
        if hasattr(esq, "facao_mao"):  # o facão só está na mão durante o golpe
            mostrar(esq.facao_mao, nome == "facao")
            mostrar(esq.facao_bainha, nome != "facao")
        pasta = os.path.join(saida, personagem, nome)
        os.makedirs(pasta, exist_ok=True)
        n = max(1, round(duracao * fps)) if laco else max(1, round(duracao * fps)) + 1
        for i in range(n):
            t = i / fps
            if personagem == "matuto":
                delta, desloc = pose_matuto(esq, nome, t)
                escala = None
            else:
                delta, desloc, escala = pose_capivara(esq, nome, t)
            esq.aplicar(delta, desloc, escala)
            bpy.context.view_layer.update()
            ferver_traco(estilo, int(t * FPS_LAPIS))
            sc.render.filepath = os.path.join(pasta, "%03d.png" % i)
            bpy.ops.render.render(write_still=True)
        print("RENDERIZADO", personagem, nome, n)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    saida = os.path.abspath(argv[0]) if argv else os.path.join(os.getcwd(), "saida")
    so_teste = "--teste" in argv
    so = argv[argv.index("--so") + 1] if "--so" in argv else None
    for personagem in ("matuto", "capivara"):
        if so and so != personagem:
            continue
        limpar_cena()
        cfg = PERSONAGENS[personagem]
        estilo = preparar_render(cfg["tam"], cfg["centro"])
        esq = montar_matuto() if personagem == "matuto" else montar_capivara()
        renderizar(personagem, esq, estilo, saida, so_teste)


if __name__ == "__main__":
    main()
