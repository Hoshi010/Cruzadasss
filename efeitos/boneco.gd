@tool
class_name Boneco
extends Node2D
## Desenho animado por código, com contorno, para personagens e inimigos.
##
## Fica dentro do nó "Visual" (que já espelha ao virar): desenhe olhando para a DIREITA,
## com a origem no mesmo ponto do corpo (pés, ou centro no carcará).
## Cada subclasse monta a pose em _montar(): chama circulo(), capsula(), poligono() de
## trás para a frente, e camada() para separar o que fica atrás do que fica na frente.
## Cada camada ganha um contorno só em volta dela (as partes de uma camada se fundem).
##
## Estilo a lápis: o material "lapis" troca as cores por grafite e hachura (vermelho
## continua vermelho). O contorno é tremido e ganha traços soltos por cima; tudo
## "ferve" (muda um pouco) `fervura_fps` vezes por segundo, mesmo parado.
##
## Molejo: estica no pulo, achata na aterrissagem e inclina correndo. Ele continua
## valendo quando a arte do artista chegar: com "Visual/Animacao" presente o desenho
## some e o molejo passa para o sprite (Animacao.preparar chama usar_sprite()).

const COR_CONTORNO := Color(0.1, 0.09, 0.09)
const MATERIAL_LAPIS := preload("res://efeitos/lapis_personagem.tres")

## Grossura do contorno (px).
@export var contorno: float = 2.6

@export_group("Lápis")
## Quantas vezes por segundo o traço é "redesenhado" (tremido).
@export var fervura_fps: float = 10.0
## Quanto o contorno treme (px).
@export var tremor_traco: float = 0.9
## Traços soltos por cima do contorno (0 = nenhum).
@export_range(0.0, 1.0) var rabiscos: float = 0.6

@export_group("Molejo")
@export var molejo_ligado: bool = true
## Quanto achata numa queda forte (0.28 = 28%).
@export var achatar_max: float = 0.28
## Quanto estica no instante do pulo.
@export var esticar_pulo: float = 0.18
## Inclinação máxima correndo (graus).
@export var inclinar_max: float = 6.0
## Força e amortecimento da mola do molejo (mais mola = volta mais rápido).
@export var mola: float = 320.0
@export var amortecer: float = 13.0
## Velocidade em que a inclinação chega no máximo (px/s).
@export var velocidade_referencia: float = 384.0

## Corpo dono do desenho (pai do Visual). Null no editor.
var corpo: CharacterBody2D
## Segundos desde que nasceu.
var t: float = 0.0
## Ciclo das passadas (radianos); avança com a distância andada.
var fase_passo: float = 0.0
## Comprimento de meia passada (px): quanto anda enquanto um pé fica no chão.
var meia_passada: float = 16.0
## Velocidade no espaço do desenho (x positivo = para a frente).
var vel_local: Vector2 = Vector2.ZERO
var no_chao: bool = true
## 0 no chão, 1 no ar (muda suave, para misturar poses).
var peso_ar: float = 0.0
## Positivo estica, negativo achata.
var esticar: float = 0.0
var inclinacao: float = 0.0
## 0 = olho aberto, 1 = fechado.
var piscar: float = 0.0

var _vel_esticar: float = 0.0
var _vy_no_ar: float = 0.0
var _passos: int = 0
var _proxima_piscada: float = 2.0
var _tempo_piscada: float = 0.0
var _alvo_molejo: Node2D
var _escala_base: Vector2 = Vector2.ONE
var _desenhar: bool = true
var _formas: Array = []
var _acao: StringName = &""
var _tempo_acao: float = 0.0
var _duracao_acao: float = 1.0
var _semente: float = 0.0
var _fervura: int = 0
var _sorteios: int = 0


func _ready() -> void:
	_alvo_molejo = self
	if material == null:
		material = MATERIAL_LAPIS
	_semente = randf() * 100.0
	_proxima_piscada = randf_range(1.0, 4.0)
	if Engine.is_editor_hint():
		return
	var visual := get_parent()
	if visual:
		corpo = visual.get_parent() as CharacterBody2D
	if corpo and corpo.has_signal(&"acao_tocada"):
		corpo.connect(&"acao_tocada", _ao_acao_do_corpo)


## A arte do artista chegou: o desenho some e o molejo passa para o sprite.
func usar_sprite(sprite: Node2D) -> void:
	_desenhar = false
	_alvo_molejo = sprite
	_escala_base = sprite.scale
	scale = Vector2.ONE
	rotation = 0.0
	hide()  # escondido continua processando (o molejo segue no sprite)


func _process(delta: float) -> void:
	t += delta
	if not Engine.is_editor_hint():
		_ler_corpo(delta)
		_atualizar_molejo(delta)
	_atualizar_piscada(delta)
	if _tempo_acao > 0.0:
		_tempo_acao = maxf(_tempo_acao - delta, 0.0)
		if _tempo_acao == 0.0:
			_acao = &""
	_atualizar(delta)
	if _desenhar:
		queue_redraw()


func _ler_corpo(delta: float) -> void:
	if corpo == null:
		return
	var lado := signf(get_parent().scale.x) if get_parent() is Node2D else 1.0
	vel_local = Vector2(corpo.velocity.x * (lado if lado != 0.0 else 1.0), corpo.velocity.y)
	var chao := _esta_no_chao()
	if not chao:
		_vy_no_ar = maxf(_vy_no_ar, corpo.velocity.y)
	if chao and not no_chao:
		_ao_aterrissar(_vy_no_ar)
		_vy_no_ar = 0.0
	elif not chao and no_chao and corpo.velocity.y < -200.0:
		_ao_saltar()
	if chao:
		_vy_no_ar = 0.0
	no_chao = chao
	peso_ar = move_toward(peso_ar, 0.0 if chao else 1.0, delta * 7.0)
	if chao:
		fase_passo += absf(vel_local.x) * delta * PI / (2.0 * meia_passada)
		var passos := floori(fase_passo / PI)
		if passos != _passos:
			_passos = passos
			if absf(vel_local.x) > 120.0:
				_ao_pisar()


## Sobrescreva quando "no chão" não for is_on_floor() (ex.: nadando).
func _esta_no_chao() -> bool:
	return corpo.is_on_floor()


func _atualizar_molejo(delta: float) -> void:
	if not molejo_ligado or _alvo_molejo == null:
		return
	# Passos pequenos: com um quadro travado (delta grande) a mola não explode.
	var resta := minf(delta, 0.1)
	while resta > 0.0:
		var passo := minf(resta, 1.0 / 120.0)
		resta -= passo
		_vel_esticar += (-esticar * mola - _vel_esticar * amortecer) * passo
		esticar = clampf(esticar + _vel_esticar * passo, -0.5, 0.5)
	var alvo_inclinacao := 0.0
	if no_chao:
		alvo_inclinacao = clampf(vel_local.x / velocidade_referencia, -1.0, 1.0) * deg_to_rad(inclinar_max)
	inclinacao = lerpf(inclinacao, alvo_inclinacao, 1.0 - exp(-10.0 * delta))
	_alvo_molejo.scale = _escala_base * Vector2(1.0 - esticar * 0.7, 1.0 + esticar)
	_alvo_molejo.rotation = inclinacao + _rotacao_extra()


func _atualizar_piscada(delta: float) -> void:
	_proxima_piscada -= delta
	if _proxima_piscada <= 0.0:
		_proxima_piscada = randf_range(2.0, 5.0)
		_tempo_piscada = 0.12
	_tempo_piscada = maxf(_tempo_piscada - delta, 0.0)
	piscar = 1.0 if _tempo_piscada > 0.0 else 0.0


## Dá um tranco no molejo: positivo estica, negativo achata.
func impulso(valor: float) -> void:
	esticar = clampf(valor, -0.5, 0.5)
	_vel_esticar = 0.0


## Começa uma ação curta (golpe, arremesso...). acao_t() vai de 0 a 1 durante ela.
func tocar_acao(nome: StringName, duracao: float) -> void:
	_acao = nome
	_duracao_acao = maxf(duracao, 0.01)
	_tempo_acao = _duracao_acao


func acao() -> StringName:
	return _acao


func acao_t() -> float:
	return 1.0 - _tempo_acao / _duracao_acao


## Lê uma propriedade do corpo com valor padrão (no editor o corpo não existe).
func ler(propriedade: StringName, padrao: Variant = null) -> Variant:
	if corpo == null:
		return padrao
	var valor: Variant = corpo.get(propriedade)
	return padrao if valor == null else valor


## Onde soltar efeitos no mundo (partículas).
func mundo() -> Node:
	if corpo and corpo.get_parent():
		return corpo.get_parent()
	return get_tree().current_scene


# --- Ganchos para as subclasses -------------------------------------------------

## Monta a pose do quadro com circulo(), capsula(), poligono() e camada().
func _montar() -> void:
	pass


## Lógica por quadro além do molejo (timers próprios, partículas...).
func _atualizar(_delta: float) -> void:
	pass


func _ao_aterrissar(vy: float) -> void:
	if vy > 250.0:
		impulso(-clampf(vy / 1600.0, 0.08, 1.0) * achatar_max)
	if vy > 700.0:
		Particulas.poeira(mundo(), global_position, clampf(vy / 1200.0, 0.6, 1.4))


func _ao_saltar() -> void:
	impulso(esticar_pulo)
	Particulas.poeira(mundo(), global_position, 0.6)


func _ao_pisar() -> void:
	pass


func _ao_acao_do_corpo(_nome: StringName) -> void:
	pass


## Rotação somada à inclinação (ex.: carcará mergulhando).
func _rotacao_extra() -> float:
	return 0.0


## Transformação aplicada ao desenho todo (ex.: capivara girando no ar).
func _transformacao_extra() -> Transform2D:
	return Transform2D.IDENTITY


## Cores dos pedaços quando o inimigo é derrotado.
func cores_restos() -> Array[Color]:
	return [Color(0.5, 0.4, 0.3)]


## Efeito de quando o dono é derrotado (pedaços, penas...).
func soltar_restos(posicao: Vector2) -> void:
	Particulas.pedacos(mundo(), posicao, cores_restos())


# --- Pincel -----------------------------------------------------------------------

func circulo(centro: Vector2, raio: float, cor: Color, com_contorno: bool = true) -> void:
	_formas.append([0, cor, com_contorno, centro, raio])


## Segmento grosso de pontas redondas (braço, perna, rabo).
func capsula(a: Vector2, b: Vector2, raio: float, cor: Color, com_contorno: bool = true) -> void:
	_formas.append([1, cor, com_contorno, a, b, raio])


func poligono(pontos: PackedVector2Array, cor: Color, com_contorno: bool = true) -> void:
	_formas.append([2, cor, com_contorno, pontos])


## Traço fino, sem contorno (boca, rugas, pintas).
func linha(a: Vector2, b: Vector2, largura: float, cor: Color) -> void:
	_formas.append([3, cor, false, a, b, largura])


## Polígono com uma cor por ponto (rastros, brilhos). Sem contorno.
func degrade(pontos: PackedVector2Array, cores: PackedColorArray) -> void:
	_formas.append([4, Color.WHITE, false, pontos, cores])


## Fecha a camada atual: desenha o contorno tremido dela, o preenchimento e os
## traços soltos de lápis por cima.
func camada() -> void:
	for f: Array in _formas:
		if not f[2]:
			continue
		match f[0]:
			0:
				draw_circle(f[3] + _tremido(), f[4] + contorno + _sorteio() * 0.6, COR_CONTORNO)
			1:
				_capsula(f[3] + _tremido(), f[4] + _tremido(), f[5] + contorno, COR_CONTORNO)
			2:
				var p: PackedVector2Array = f[3]
				var fechado := PackedVector2Array()
				for ponto in p:
					fechado.append(ponto + _tremido())
				fechado.append(fechado[0])
				draw_polyline(fechado, COR_CONTORNO, contorno * 2.0)
				for ponto in fechado:
					draw_circle(ponto, contorno, COR_CONTORNO)
	for f: Array in _formas:
		match f[0]:
			0:
				draw_circle(f[3], f[4], f[1])
			1:
				_capsula(f[3], f[4], f[5], f[1])
			2:
				draw_colored_polygon(f[3], f[1])
			3:
				var a: Vector2 = f[3] + _tremido() * 0.5
				var b: Vector2 = f[4] + _tremido() * 0.5
				draw_line(a, b, f[1], f[5], true)
			4:
				draw_polygon(f[3], f[4])
	if rabiscos > 0.0:
		for f: Array in _formas:
			if f[2]:
				_rabiscar(f)
	_formas.clear()


## Traço solto de lápis sobre a borda da forma: começa e termina fora do lugar,
## não fecha a volta toda e sai um pouco do contorno.
func _rabiscar(f: Array) -> void:
	var cor := Color(COR_CONTORNO, 0.55 * rabiscos)
	match f[0]:
		0:
			var centro: Vector2 = f[3] + _tremido()
			var raio: float = f[4] + _sorteio() * 1.2
			var inicio := _sorteio() * PI
			var volta := TAU * (0.55 + 0.25 * absf(_sorteio()))
			draw_arc(centro, raio, inicio, inicio + volta, 14, cor, 1.1)
		1:
			var a: Vector2 = f[3]
			var b: Vector2 = f[4]
			var raio: float = f[5]
			if a.distance_squared_to(b) < 1.0:
				return
			var d := (b - a).normalized()
			var n := d.orthogonal() * raio
			var sobra := d * (2.0 + absf(_sorteio()) * 3.0)
			draw_line(a + n - sobra * 0.5 + _tremido(), b + n + sobra + _tremido(), cor, 1.1)
			if _sorteio() > -0.3:
				draw_line(a - n + _tremido(), b - n + sobra * 0.7 + _tremido(), cor, 1.0)
		2:
			var p: PackedVector2Array = f[3]
			if p.size() < 3:
				return
			var comeco := int(absf(_sorteio()) * p.size()) % p.size()
			var quantos := int(p.size() * (0.5 + 0.3 * absf(_sorteio())))
			var traco := PackedVector2Array()
			for k in quantos + 1:
				traco.append(p[(comeco + k) % p.size()] + _tremido() * 1.3)
			draw_polyline(traco, cor, 1.1)


## Número entre -1 e 1 que só muda quando o traço "ferve" (fervura_fps).
func _sorteio() -> float:
	_sorteios += 1
	return fposmod(sin(float(_sorteios) * 12.9898 + float(_fervura) * 78.233 + _semente) * 43758.5453, 1.0) * 2.0 - 1.0


func _tremido() -> Vector2:
	return Vector2(_sorteio(), _sorteio()) * tremor_traco


func _capsula(a: Vector2, b: Vector2, raio: float, cor: Color) -> void:
	if a.distance_squared_to(b) > 0.01:
		draw_line(a, b, cor, raio * 2.0)
	draw_circle(a, raio, cor)
	draw_circle(b, raio, cor)


func _draw() -> void:
	if not _desenhar:
		return
	_fervura = floori(t * fervura_fps)
	_sorteios = 0
	draw_set_transform_matrix(_transformacao_extra())
	_montar()
	camada()


# --- Geometria ------------------------------------------------------------------

## Junta do meio de um membro de dois ossos (joelho, cotovelo) e a ponta alcançada.
## dobra = 1 dobra para um lado, -1 para o outro. Retorna [junta, ponta].
static func ik(raiz: Vector2, alvo: Vector2, osso1: float, osso2: float, dobra: float) -> PackedVector2Array:
	var para := alvo - raiz
	var d := clampf(para.length(), absf(osso1 - osso2) + 0.01, osso1 + osso2 - 0.01)
	var direcao := para.normalized() if para.length() > 0.001 else Vector2.DOWN
	var a := (osso1 * osso1 + d * d - osso2 * osso2) / (2.0 * d)
	var h := sqrt(maxf(osso1 * osso1 - a * a, 0.0))
	var junta := raiz + direcao * a + Vector2(-direcao.y, direcao.x) * h * dobra
	return PackedVector2Array([junta, raiz + direcao * d])


static func elipse(centro: Vector2, rx: float, ry: float, pontos: int = 18, giro: float = 0.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in pontos:
		var a := TAU * i / pontos
		p.append(centro + Vector2(cos(a) * rx, sin(a) * ry).rotated(giro))
	return p


## Gira e move uma lista de pontos.
static func girar(pontos: PackedVector2Array, pivo: Vector2, angulo: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for ponto in pontos:
		p.append(pivo + (ponto - pivo).rotated(angulo))
	return p


static func polar(angulo: float, raio: float) -> Vector2:
	return Vector2.RIGHT.rotated(angulo) * raio
