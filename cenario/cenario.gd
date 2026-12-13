@tool
class_name Cenario
extends Node2D
## Fundo parallax vivo da fase, todo desenhado em código (provisório até a arte final).
##
## Coloque UM cenario.tscn dentro da fase e escolha o `tema` no Inspector.
## Camadas, de trás para frente (quanto menor a escala, mais longe parece):
##   Céu (parado) > Nuvens (0.04, andam sozinhas) > Serra longe (0.12) > Bichos (0.16)
##   > Morros com casinha e catavento (0.32) > Vegetação (0.62) > Frente (1.35, na frente do jogo)
## Cada camada é um Parallax2D que se repete a cada LARGURA px: serve para fase de qualquer tamanho.
## Para trocar pela arte da artista: substitua o conteúdo de uma camada por um Sprite2D
## com a imagem (largura = LARGURA) e mantenha a escala da camada.
## Tudo sai a lápis: cada camada tem seu material (LAPIS_CAMADAS), mais claro quanto
## mais longe, com traços em curva que ondulam devagar como mato ao vento.

enum Tema { MANHA, POR_DO_SOL, NOITE }

## Largura do padrão que se repete (px).
const LARGURA := 2560.0
## Y do chão das fases (o terreno cobre o que fica abaixo).
const CHAO := 900.0

## Valores do material de lápis por camada (ver efeitos/lapis.gdshader).
const LAPIS_CAMADAS := {
	"Ceu": {"clarear": 0.22, "mancha": 0.35, "espacamento": 7.0, "grossura": 1.0, "fluxo": 140.0, "ondular": 0.5},
	"Nuvens": {"clarear": 0.25, "mancha": 0.3, "espacamento": 6.0, "grossura": 1.0, "fluxo": 60.0},
	"SerraLonge": {"clarear": 0.12, "mancha": 0.45, "espacamento": 5.0, "grossura": 1.1},
	"Bichos": {"clarear": 0.0, "fluxo": 0.0},
	"Morros": {"clarear": 0.02, "mancha": 0.5, "espacamento": 4.5},
	"Vegetacao": {"clarear": -0.06, "contraste": 1.15, "balanco": 2.0},
	"Frente": {"clarear": -0.15, "contraste": 1.2, "balanco": 3.0},
}

## Papel, tinta e lápis de cor de cada horário. "clarear" soma em todas as camadas
## (menos hachura cruzada no escuro); "cor_pecas" é o lápis de cor das peças e do
## chão (à noite pouco, senão o marrom da terra briga com o azul); "personagens"
## tinge o Matuto e a capivara.
const LAPIS_TEMA := {
	Tema.MANHA: {"papel": Color(0.91, 0.89, 0.85), "grafite": Color(0.13, 0.12, 0.12),
		"cor_original": 0.35, "cor_pecas": 0.35, "clarear": 0.0, "personagens": Color(1, 1, 1)},
	Tema.POR_DO_SOL: {"papel": Color(1.0, 0.86, 0.72), "grafite": Color(0.26, 0.09, 0.16),
		"cor_original": 0.75, "cor_pecas": 0.6, "clarear": 0.08, "personagens": Color(1.0, 0.86, 0.8)},
	Tema.NOITE: {"papel": Color(0.6, 0.67, 0.88), "grafite": Color(0.05, 0.06, 0.17),
		"cor_original": 0.65, "cor_pecas": 0.12, "clarear": 0.28, "personagens": Color(0.74, 0.8, 1.0)},
}

## Raios de luz saindo do sol ou da lua (cenario/raios.gdshader): força e cor por horário.
## Ficam na camada do céu, atrás das montanhas e das casas.
const RAIOS_TEMA := {
	Tema.MANHA: [0.45, Color(1.0, 0.94, 0.76)],
	Tema.POR_DO_SOL: [0.85, Color(1.0, 0.66, 0.38)],
	Tema.NOITE: [0.32, Color(0.72, 0.8, 1.0)],
}

## Pós-processamento de cada horário (efeitos/pos_processo.gdshader).
const POS_TEMA := {
	Tema.MANHA: {"vinheta": 0.34,
		"cor_vinheta": Color(0.26, 0.17, 0.09), "luz_quente": Color(1.04, 0.99, 0.9),
		"sombra_fria": Color(0.1, 0.07, 0.14), "saturacao": 1.05},
	Tema.POR_DO_SOL: {"vinheta": 0.46,
		"cor_vinheta": Color(0.3, 0.06, 0.15), "luz_quente": Color(1.08, 0.96, 0.86),
		"sombra_fria": Color(0.16, 0.05, 0.2), "saturacao": 1.15},
	Tema.NOITE: {"vinheta": 0.55,
		"cor_vinheta": Color(0.03, 0.05, 0.17), "luz_quente": Color(0.96, 0.99, 1.06),
		"sombra_fria": Color(0.04, 0.08, 0.22), "saturacao": 1.0},
}

const PALETAS := {
	Tema.MANHA: {
		"ceu": [[0.0, Color("4aa3dc")], [0.55, Color("9fd5f0")], [0.88, Color("f7e6bd")]],
		"astro": CeuCenario.Astro.SOL, "astro_pos": Vector2(1480, 170), "astro_raio": 52.0,
		"astro_cor": Color("fff7dc"), "halo": Color(1.0, 0.95, 0.7, 0.55),
		"estrelas": false,
		"nuvens": 7, "nuvem": Color("ffffff"), "nuvem_sombra": Color("dde8f2"),
		"serra_longe": Color("9fb7cc"), "morro": Color("c4a57e"), "perto": Color("7c7449"),
		"frente": Color("3f3a24"), "detalhe": Color("a8875f"), "janela": Color("6b5236"),
		"fumaca": Color(1, 1, 1, 0.55),
		"bicho": BandoCenario.Tipo.ASA_BRANCA, "cor_bicho": Color("f8f8f2"),
		"chao_vivo": "poeira", "cor_chao_vivo": Color(0.85, 0.72, 0.52, 0.7),
		"tinta": Color(1, 1, 1),
	},
	Tema.POR_DO_SOL: {
		"ceu": [[0.0, Color("2e2350")], [0.35, Color("7a3e6e")], [0.64, Color("e0603a")], [0.9, Color("ffb85c")]],
		"astro": CeuCenario.Astro.SOL_POENTE, "astro_pos": Vector2(1150, 680), "astro_raio": 92.0,
		"astro_cor": Color("ffc562"), "halo": Color(1.0, 0.55, 0.25, 0.6),
		"estrelas": false,
		"nuvens": 4, "nuvem": Color("f4a07c"), "nuvem_sombra": Color("b8596c"),
		"serra_longe": Color("8c4a68"), "morro": Color("5c3150"), "perto": Color("3b2136"),
		"frente": Color("1d0f1e"), "detalhe": Color("472640"), "janela": Color(1.4, 0.8, 0.35),
		"fumaca": Color(1.0, 0.8, 0.75, 0.4),
		"bicho": BandoCenario.Tipo.URUBU, "cor_bicho": Color("1c1018"),
		"chao_vivo": "poeira", "cor_chao_vivo": Color(1.0, 0.7, 0.45, 0.55),
		"tinta": Color(1.0, 0.84, 0.72),
	},
	Tema.NOITE: {
		"ceu": [[0.0, Color("060a22")], [0.6, Color("141e4a")], [0.92, Color("2c3b70")]],
		"astro": CeuCenario.Astro.LUA, "astro_pos": Vector2(420, 170), "astro_raio": 42.0,
		"astro_cor": Color("f3f1de"), "halo": Color(0.7, 0.78, 1.0, 0.3),
		"estrelas": true,
		"nuvens": 2, "nuvem": Color(0.24, 0.29, 0.46, 0.6), "nuvem_sombra": Color(0.16, 0.2, 0.36, 0.5),
		"serra_longe": Color("1f2b54"), "morro": Color("141c3c"), "perto": Color("0e1430"),
		"frente": Color("05081a"), "detalhe": Color("0c1130"), "janela": Color(1.6, 1.3, 0.55),
		"fumaca": Color(0.6, 0.65, 0.8, 0.3),
		"bicho": BandoCenario.Tipo.MORCEGO, "cor_bicho": Color("04050e"),
		"chao_vivo": "vagalumes", "cor_chao_vivo": Color(1.5, 1.4, 0.5),
		"tinta": Color(0.52, 0.58, 0.84),
	},
}

@export var tema: Tema = Tema.MANHA:
	set(valor):
		tema = valor
		_reconstruir()
## Tinge a fase toda (terreno, personagens) com a luz do horário. O fundo já sai na cor certa.
@export var tingir_fase: bool = false:
	set(valor):
		tingir_fase = valor
		_reconstruir()
## Muda o sorteio das serras, plantas e bichos.
@export var semente: int = 7:
	set(valor):
		semente = valor
		_reconstruir()

var _tinta: Color = Color.WHITE
var _s: int = 0


func _ready() -> void:
	_reconstruir()


func _reconstruir() -> void:
	if not is_inside_tree():
		return
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	_s = semente + int(tema) * 101  # cada horário com uma paisagem diferente
	var p: Dictionary = PALETAS[tema]
	# No editor não tinge (ficaria confuso para montar a fase); o fundo usa as cores puras.
	var tingir := tingir_fase and not Engine.is_editor_hint()
	_tinta = p["tinta"] if tingir else Color.WHITE
	_montar_ceu(p)
	_montar_nuvens(p)
	_montar_serra_longe(p)
	_montar_bichos(p)
	_montar_morros(p)
	_montar_vegetacao(p)
	_montar_frente(p)
	var lt: Dictionary = LAPIS_TEMA[tema]
	for camada in get_children():
		var valores: Dictionary = (LAPIS_CAMADAS.get(String(camada.name), {}) as Dictionary).duplicate()
		valores["realce_vermelho"] = 0.0
		valores["papel"] = lt["papel"]
		valores["grafite"] = lt["grafite"]
		valores["cor_original"] = lt["cor_original"]
		valores["clarear"] = float(valores.get("clarear", 0.0)) + float(lt["clarear"])
		Lapis.aplicar_em(camada, Lapis.fundo(valores))
	if not Engine.is_editor_hint():
		Lapis.usar_paleta(lt["papel"], lt["grafite"], lt["cor_pecas"])
		_tingir_personagens.call_deferred(lt["personagens"])
		var pos: Dictionary = (POS_TEMA[tema] as Dictionary).duplicate()
		_ajustar_pos_processo.call_deferred(pos)
	if tingir:
		var luz := CanvasModulate.new()
		luz.name = "Luz"
		luz.color = p["tinta"]
		add_child(luz)


## Os quadros do Matuto e da capivara já vêm desenhados: só ganham a luz do horário.
func _tingir_personagens(cor: Color) -> void:
	if not is_inside_tree():
		return
	for j in get_tree().get_nodes_in_group(&"jogadores"):
		var visual := j.get_node_or_null(^"Visual") as CanvasItem
		if visual:
			visual.modulate = cor


## A fase põe o PosProcesso depois do cenário: por isso vem adiado.
func _ajustar_pos_processo(valores: Dictionary) -> void:
	if not is_inside_tree():
		return
	for pos in get_tree().get_nodes_in_group(&"pos_processo"):
		pos.usar_horario(valores)


## Cor final desejada, compensando a tinta da fase (o CanvasModulate multiplica tudo).
func _c(cor: Color) -> Color:
	return Color(cor.r / _tinta.r, cor.g / _tinta.g, cor.b / _tinta.b, cor.a)


func _camada(nome: String, escala: float, z: int, repetir: bool = true) -> Parallax2D:
	var camada := Parallax2D.new()
	camada.name = nome
	camada.scroll_scale = Vector2(escala, 1.0) if escala > 0.0 else Vector2.ZERO
	if repetir:
		camada.repeat_size = Vector2(LARGURA, 0.0)
		camada.repeat_times = 3
	camada.z_index = z
	add_child(camada)
	return camada


func _rng(extra: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = _s * 1000 + extra
	return rng


func _montar_ceu(p: Dictionary) -> void:
	var camada := _camada("Ceu", 0.0, -100, false)
	var ceu := CeuCenario.new()
	var pontos := PackedFloat32Array()
	var cores := PackedColorArray()
	for ponto in p["ceu"]:
		pontos.append(ponto[0])
		cores.append(_c(ponto[1]))
	ceu.degrade = _degrade(pontos, cores)
	ceu.astro = p["astro"]
	ceu.astro_pos = p["astro_pos"]
	ceu.astro_raio = p["astro_raio"]
	ceu.astro_cor = _c(p["astro_cor"])
	ceu.halo_cor = _c(p["halo"])
	ceu.cor_estrela = _c(Color.WHITE)
	ceu.estrelas = p["estrelas"]
	ceu.raios = RAIOS_TEMA[tema][0]
	ceu.cor_raios = _c(RAIOS_TEMA[tema][1])
	camada.add_child(ceu)
	ceu.configurar(_s)


func _montar_nuvens(p: Dictionary) -> void:
	if p["nuvens"] <= 0:
		return
	var camada := _camada("Nuvens", 0.04, -96)
	var nuvens := NuvensCenario.new()
	nuvens.cor = _c(p["nuvem"])
	nuvens.cor_sombra = _c(p["nuvem_sombra"])
	camada.add_child(nuvens)
	nuvens.configurar(p["nuvens"], LARGURA, _s + 1)


func _montar_serra_longe(p: Dictionary) -> void:
	var camada := _camada("SerraLonge", 0.12, -90)
	var serra := SilhuetaCenario.new()
	camada.add_child(serra)
	serra.configurar(_c(p["serra_longe"]), 760.0, 230.0, _s + 2, [1, 2, 3, 5, 8])


func _montar_bichos(p: Dictionary) -> void:
	var camada := _camada("Bichos", 0.16, -88)
	var bando := BandoCenario.new()
	camada.add_child(bando)
	bando.configurar(p["bicho"], _c(p["cor_bicho"]), LARGURA, _s + 3)


func _montar_morros(p: Dictionary) -> void:
	var camada := _camada("Morros", 0.32, -80)
	var morros := SilhuetaCenario.new()
	camada.add_child(morros)
	morros.configurar(_c(p["morro"]), 860.0, 130.0, _s + 4, [2, 3, 4, 7])
	var casinha := CasinhaCenario.new()
	casinha.position = Vector2(780.0, morros.altura_em(780.0) + 6.0)
	camada.add_child(casinha)
	casinha.configurar(_c(p["morro"].darkened(0.08)), _c(p["detalhe"]), _c(p["janela"]), _c(p["fumaca"]))
	var catavento := CataventoCenario.new()
	catavento.position = Vector2(1720.0, morros.altura_em(1720.0) + 6.0)
	catavento.cor = _c(p["detalhe"])
	camada.add_child(catavento)
	# Mandacarus pequenos no alto dos morros.
	var rng := _rng(4)
	var cor := _c(p["detalhe"])
	for x in [260.0, 1180.0, 1450.0, 2200.0]:
		_planta(camada, Vector2(x, morros.altura_em(x) + 4.0), PlantaCenario.Tipo.MANDACARU,
			rng.randf_range(50.0, 80.0), cor, rng, 0.6)


func _montar_vegetacao(p: Dictionary) -> void:
	var camada := _camada("Vegetacao", 0.62, -70)
	var chao := SilhuetaCenario.new()
	camada.add_child(chao)
	chao.configurar(_c(p["perto"]), CHAO + 10.0, 50.0, _s + 5, [3, 5, 8])
	var rng := _rng(5)
	var cor := _c(p["perto"])
	var x := rng.randf_range(20.0, 120.0)
	while x < LARGURA - 60.0:
		var sorteio := rng.randf()
		var base := Vector2(x, chao.altura_em(x) + 6.0)
		if sorteio < 0.32:
			_planta(camada, base, PlantaCenario.Tipo.MANDACARU, rng.randf_range(150.0, 250.0), cor, rng, 1.0)
		elif sorteio < 0.6:
			_planta(camada, base, PlantaCenario.Tipo.ARBUSTO, rng.randf_range(70.0, 120.0), cor, rng, 1.0)
		elif sorteio < 0.88:
			_planta(camada, base, PlantaCenario.Tipo.MATO, rng.randf_range(40.0, 75.0), cor, rng, 1.0)
		else:
			_planta(camada, base, PlantaCenario.Tipo.XIQUE_XIQUE, rng.randf_range(55.0, 90.0), cor, rng, 1.0)
		x += rng.randf_range(110.0, 260.0)
	if p["chao_vivo"] == "vagalumes":
		var luzes := VagalumesCenario.new()
		luzes.cor = _c(p["cor_chao_vivo"])
		camada.add_child(luzes)
		luzes.configurar(30, LARGURA, 640.0, 880.0, _s + 6)
	else:
		camada.add_child(_poeira(_c(p["cor_chao_vivo"])))


func _montar_frente(p: Dictionary) -> void:
	var camada := _camada("Frente", 1.35, 60)
	var rng := _rng(7)
	var cor := _c(p["frente"])
	cor.a = 0.92
	var x := rng.randf_range(0.0, 200.0)
	while x < LARGURA - 80.0:
		var tipo := PlantaCenario.Tipo.MATO if rng.randf() < 0.65 else PlantaCenario.Tipo.ARBUSTO
		# Fica embaixo da linha do chão (y 900): enfeita a terra sem tapar quem joga.
		_planta(camada, Vector2(x, 1120.0), tipo, rng.randf_range(80.0, 120.0), cor, rng, 1.6)
		x += rng.randf_range(260.0, 620.0)


func _planta(camada: Node, base: Vector2, tipo: PlantaCenario.Tipo, altura: float, cor: Color,
		rng: RandomNumberGenerator, balanco: float) -> void:
	var planta := PlantaCenario.new()
	planta.position = base
	planta.balanco = balanco
	camada.add_child(planta)
	planta.configurar(tipo, altura, cor, rng)


## Poeira e folhas secas levadas pelo vento.
func _poeira(cor: Color) -> CPUParticles2D:
	var poeira := CPUParticles2D.new()
	poeira.name = "Poeira"
	poeira.position = Vector2(LARGURA * 0.5, 800.0)
	poeira.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	poeira.emission_rect_extents = Vector2(LARGURA * 0.5, 90.0)
	poeira.amount = 28
	poeira.lifetime = 8.0
	poeira.preprocess = 8.0
	poeira.direction = Vector2(1.0, -0.15)
	poeira.spread = 15.0
	poeira.initial_velocity_min = 30.0
	poeira.initial_velocity_max = 70.0
	poeira.gravity = Vector2(0.0, 6.0)
	poeira.angular_velocity_min = -90.0
	poeira.angular_velocity_max = 90.0
	poeira.scale_amount_min = 0.12
	poeira.scale_amount_max = 0.25
	poeira.color_ramp = _degrade(PackedFloat32Array([0.0, 0.2, 0.8, 1.0]),
		PackedColorArray([Color(cor, 0.0), cor, cor, Color(cor, 0.0)]))
	poeira.texture = Fumaca.textura_bolinha()
	return poeira


func _degrade(pontos: PackedFloat32Array, cores: PackedColorArray) -> Gradient:
	var g := Gradient.new()
	g.offsets = pontos
	g.colors = cores
	return g
