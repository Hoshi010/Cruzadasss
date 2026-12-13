"""Junta os quadros renderizados pelo personagens.py em folhas para o Godot.

Para cada personagem: corta todos os quadros no mesmo retângulo (o menor que cabe
tudo), monta uma folha PNG por animação em personagens/<nome>/quadros/ e escreve
personagens/<nome>/<nome>_quadros.tres (SpriteFrames com a velocidade e o laço de
cada animação). Também acerta o `offset` do nó Visual/Animacao na cena do personagem
para os pés ficarem na origem.

Uso (na pasta do projeto, com Python 3 e Pillow):
    python arte/blender/empacotar.py [SAIDA_DO_BLENDER]
"""

import ast
import os
import re
import sys

from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SCRIPT = os.path.join(RAIZ, "arte", "blender", "personagens.py")
LARGURA_MAX = 4096
PX_POR_METRO_JOGO = 74.0


def constantes():
    """Lê do personagens.py os valores de câmera e a tabela de animações."""
    arvore = ast.parse(open(SCRIPT, encoding="utf-8").read())
    valores = {}
    for no in arvore.body:
        if isinstance(no, ast.Assign) and len(no.targets) == 1 and isinstance(no.targets[0], ast.Name):
            nome = no.targets[0].id
            if nome in ("PX_POR_METRO", "PERSONAGENS", "ANIMACOES"):
                valores[nome] = ast.literal_eval(no.value)
    return valores


def caixa_comum(arquivos):
    caixa = None
    for f in arquivos:
        b = Image.open(f).getchannel("A").getbbox()
        if b is None:
            continue
        caixa = b if caixa is None else (min(caixa[0], b[0]), min(caixa[1], b[1]), max(caixa[2], b[2]), max(caixa[3], b[3]))
    return caixa


def empacotar(personagem, entrada, c):
    pasta = os.path.join(entrada, personagem)
    anims = c["ANIMACOES"][personagem]
    quadros = {}
    for nome in anims:
        p = os.path.join(pasta, nome)
        if os.path.isdir(p):
            quadros[nome] = sorted(os.path.join(p, f) for f in os.listdir(p) if f.endswith(".png"))
    todos = [f for lista in quadros.values() for f in lista]
    if not todos:
        print("nada para", personagem)
        return
    x0, y0, x1, y1 = caixa_comum(todos)
    x0, y0, x1, y1 = max(x0 - 2, 0), max(y0 - 2, 0), x1 + 2, y1 + 2
    w, h = x1 - x0, y1 - y0
    tam = c["PERSONAGENS"][personagem]["tam"]
    centro = c["PERSONAGENS"][personagem]["centro"]
    ppm = c["PX_POR_METRO"]
    origem = (tam[0] / 2.0 - x0, tam[1] / 2.0 + centro[1] * ppm - y0)
    offset = (w / 2.0 - origem[0], h / 2.0 - origem[1])

    destino = os.path.join(RAIZ, "personagens", personagem, "quadros")
    os.makedirs(destino, exist_ok=True)
    ext, sub, animacoes = [], [], []
    for nome, lista in quadros.items():
        colunas = max(1, min(len(lista), LARGURA_MAX // w))
        linhas = (len(lista) + colunas - 1) // colunas
        folha = Image.new("RGBA", (w * colunas, h * linhas), (0, 0, 0, 0))
        regioes = []
        for k, f in enumerate(lista):
            img = Image.open(f).convert("RGBA").crop((x0, y0, x1, y1))
            px, py = (k % colunas) * w, (k // colunas) * h
            folha.paste(img, (px, py))
            regioes.append((px, py))
        folha.save(os.path.join(destino, nome + ".png"), optimize=True)
        id_tex = "tex_" + nome
        ext.append('[ext_resource type="Texture2D" path="res://personagens/%s/quadros/%s.png" id="%s"]' % (personagem, nome, id_tex))
        ids = []
        for k, (px, py) in enumerate(regioes):
            i = "q_%s_%d" % (nome, k)
            sub.append('[sub_resource type="AtlasTexture" id="%s"]\natlas = ExtResource("%s")\nregion = Rect2(%d, %d, %d, %d)' % (i, id_tex, px, py, w, h))
            ids.append(i)
        _, laco, fps = anims[nome]
        frames = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("%s")\n}' % i for i in ids)
        animacoes.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %.1f\n}' % (
            frames, "true" if laco else "false", nome, fps))

    tres = os.path.join(RAIZ, "personagens", personagem, personagem + "_quadros.tres")
    with open(tres, "w", encoding="utf-8", newline="\n") as arq:
        arq.write('[gd_resource type="SpriteFrames" format=3]\n\n')
        arq.write("\n".join(ext) + "\n\n")
        arq.write("\n\n".join(sub) + "\n\n")
        arq.write("[resource]\nanimations = [%s]\n" % ", ".join(animacoes))

    escala = PX_POR_METRO_JOGO / ppm
    cena = os.path.join(RAIZ, "personagens", personagem, personagem + ".tscn")
    texto = open(cena, encoding="utf-8").read()
    novo = re.sub(r'(\[node name="Animacao"[^\[]*?\noffset = )Vector2\([^)]*\)',
                  lambda m: m.group(1) + "Vector2(%.1f, %.1f)" % offset, texto)
    novo = re.sub(r'(\[node name="Animacao"[^\[]*?\nscale = )Vector2\([^)]*\)',
                  lambda m: m.group(1) + "Vector2(%.4f, %.4f)" % (escala, escala), novo)
    if novo != texto:
        open(cena, "w", encoding="utf-8", newline="\n").write(novo)
    print("%s: %d animações, quadro %dx%d, offset (%.1f, %.1f), escala %.4f" % (
        personagem, len(animacoes), w, h, offset[0], offset[1], escala))


def main():
    entrada = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.join(RAIZ, "arte", "blender", "saida")
    c = constantes()
    for personagem in c["ANIMACOES"]:
        empacotar(personagem, entrada, c)


if __name__ == "__main__":
    main()
