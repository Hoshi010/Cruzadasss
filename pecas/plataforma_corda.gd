@tool
class_name PlataformaCorda
extends Node2D
## Plataforma presa por uma corda. O facão do matuto corta a corda.
##
## Dois modos:
## - CAIR: a plataforma fica presa por uma corda amarrada num poste. A origem do nó é o
##   topo do poste; `posicao_plataforma` diz onde fica o centro da plataforma. Cortada, ela
##   cai reto até bater em algo e fica ali (degrau, tampa de buraco).
## - TOMBAR: uma ponte levadiça em pé na beira de um vão; a origem do nó é a dobradiça,
##   na beira do chão. A corda vai do topo da ponte até um poste baixo atrás.
##   Cortada, ela tomba e vira ponte por cima do vão (topo no nível do chão).
## O facão alcança a corda perto do poste: deixe o poste na altura do peito do matuto.

enum Modo { CAIR, TOMBAR }

const TAMANHO_TILE := 64
const ESPESSURA := 24.0

@export var modo: Modo = Modo.TOMBAR:
	set(valor):
		modo = valor
		_atualizar()
## Comprimento da plataforma/ponte em tiles.
@export var comprimento_tiles: int = 4:
	set(valor):
		comprimento_tiles = maxi(valor, 1)
		_atualizar()
## CAIR: centro da plataforma em relação ao topo do poste (px).
@export var posicao_plataforma: Vector2 = Vector2(160, -40):
	set(valor):
		posicao_plataforma = valor
		_atualizar()
## TOMBAR: lado para onde a ponte cai.
@export var tomba_para_direita: bool = true:
	set(valor):
		tomba_para_direita = valor
		_atualizar()
@export var gravidade_queda: float = 2500.0
@export var tempo_tombar: float = 0.6

var cortada: bool = false
var _plataforma: AnimatableBody2D
var _forma_plataforma: CollisionShape2D
var _corda: AlvoCorte
var _forma_corda: CollisionShape2D
var _velocidade_queda: float = 0.0
var _caindo: bool = false
var _tombando: bool = false


func _ready() -> void:
	_atualizar()
	if not Engine.is_editor_hint():
		_corda.cortado.connect(func(_quem: Node) -> void: cortar())


func cortar() -> void:
	if cortada:
		return
	cortada = true
	_forma_corda.set_deferred(&"disabled", true)
	var meio := to_global((_ancora() + _ponta_na_plataforma()) * 0.5)
	Particulas.faiscas(get_parent(), meio, Vector2.UP)
	Particulas.pedacos(get_parent(), meio, [Color(0.78, 0.66, 0.42), Color(0.6, 0.48, 0.28)])
	Impacto.tremer(0.2)
	queue_redraw()
	if modo == Modo.CAIR:
		_caindo = true
	else:
		_tombando = true
		var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tween.tween_property(_plataforma, "rotation", PI * 0.5 * _direcao(), tempo_tombar) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_callback(func() -> void: _tombando = false; queue_redraw())


func _physics_process(delta: float) -> void:
	if _tombando:
		queue_redraw()
	if not _caindo:
		return
	_velocidade_queda = minf(_velocidade_queda + gravidade_queda * delta, 1280.0)
	if _plataforma.move_and_collide(Vector2(0, _velocidade_queda * delta)):
		_caindo = false
	queue_redraw()


func _direcao() -> float:
	return 1.0 if tomba_para_direita else -1.0


func _comprimento_px() -> float:
	return comprimento_tiles * TAMANHO_TILE


## Ponta da corda presa na plataforma, em coordenadas locais deste nó.
func _ponta_na_plataforma() -> Vector2:
	if modo == Modo.CAIR:
		var meia := _comprimento_px() * 0.5
		var x := clampf(0.0, _plataforma.position.x - meia, _plataforma.position.x + meia)
		return Vector2(x, _plataforma.position.y - ESPESSURA * 0.5)
	return _plataforma.position + Vector2(ESPESSURA * 0.5 * _direcao(), -_comprimento_px()) \
		.rotated(_plataforma.rotation)


## Ponto fixo da corda, em coordenadas locais deste nó.
func _ancora() -> Vector2:
	if modo == Modo.CAIR:
		return Vector2.ZERO
	return Vector2(-_direcao() * 2.0 * TAMANHO_TILE, -96.0)


func _atualizar() -> void:
	if not is_inside_tree():
		return
	if _plataforma == null:
		_plataforma = AnimatableBody2D.new()
		_plataforma.sync_to_physics = false
		_plataforma.collision_layer = 1
		_plataforma.collision_mask = 1 | (1 << 4)  # para no chão e em objetos
		_forma_plataforma = CollisionShape2D.new()
		_forma_plataforma.shape = RectangleShape2D.new()
		_plataforma.add_child(_forma_plataforma)
		add_child(_plataforma, false, Node.INTERNAL_MODE_FRONT)
		_corda = AlvoCorte.new()
		_corda.collision_layer = 1  # o facão enxerga a camada 1
		_corda.collision_mask = 0
		_corda.monitoring = false
		_forma_corda = CollisionShape2D.new()
		_forma_corda.shape = SegmentShape2D.new()
		_corda.add_child(_forma_corda)
		add_child(_corda, false, Node.INTERNAL_MODE_FRONT)
	var retangulo := _forma_plataforma.shape as RectangleShape2D
	if modo == Modo.CAIR:
		_plataforma.position = posicao_plataforma
		_plataforma.rotation = 0.0
		retangulo.size = Vector2(_comprimento_px(), ESPESSURA)
		_forma_plataforma.position = Vector2.ZERO
	else:
		_plataforma.position = Vector2.ZERO
		_plataforma.rotation = 0.0
		retangulo.size = Vector2(ESPESSURA, _comprimento_px())
		_forma_plataforma.position = Vector2(ESPESSURA * 0.5 * _direcao(), -_comprimento_px() * 0.5)
	var segmento := _forma_corda.shape as SegmentShape2D
	segmento.a = _ancora()
	segmento.b = _ponta_na_plataforma()
	queue_redraw()


func _draw() -> void:
	if _plataforma == null:
		return
	var madeira := Color(0.5, 0.33, 0.17)
	# Plataforma desenhada no espaço dela (acompanha rotação e queda).
	draw_set_transform(_plataforma.position, _plataforma.rotation)
	var r := (_forma_plataforma.shape as RectangleShape2D).size
	var c := _forma_plataforma.position
	draw_rect(Rect2(c - r * 0.5, r), madeira)
	draw_rect(Rect2(c - r * 0.5, r), madeira.darkened(0.35), false, 3.0)
	draw_set_transform(Vector2.ZERO, 0.0)
	# Poste da âncora (modo TOMBAR) e corda.
	var corda := Color(0.85, 0.75, 0.5)
	var ancora := _ancora()
	var pe_do_poste := Vector2(ancora.x, 0.0) if modo == Modo.TOMBAR else ancora + Vector2(0, 96)
	draw_line(ancora + Vector2(0, -8), pe_do_poste, madeira.darkened(0.2), 10.0)
	if cortada:
		draw_line(ancora, ancora + Vector2(0, 40), corda, 3.0)  # pedaço que sobrou
	else:
		draw_line(ancora, _ponta_na_plataforma(), corda, 3.0)
