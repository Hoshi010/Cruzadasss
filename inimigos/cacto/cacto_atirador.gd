@tool
class_name CactoAtirador
extends StaticBody2D
## Cacto atirador: parado, dispara espinhos em intervalo fixo nas direções marcadas.
## Morre com o facão ou com a pedra arremessada. Encostar = morte.
## Origem nos pés, no centro. Ocupa 1 tile de largura e 1 ou 2 de altura.
##
## Espinhos param no mundo e em objetos: uma caixa na frente protege.

signal derrotado

const TAMANHO_TILE := 64.0
const CENA_ESPINHO := preload("res://inimigos/cacto/espinho.tscn")

@export_range(1, 2) var altura_tiles: int = 1:
	set(valor):
		altura_tiles = valor
		_atualizar()
@export_group("Disparo")
@export var atira_esquerda: bool = true
@export var atira_direita: bool = true
@export var atira_cima: bool = false
## Tempo entre um disparo e o próximo (s).
@export var intervalo: float = 2.0
## Espera antes do primeiro disparo (s). Use para dessincronizar cactos vizinhos.
@export var atraso_inicial: float = 1.0
@export var velocidade_espinho: float = 320.0
@export var alcance_tiles: float = 10.0
## Altura do disparo acima do chão (px). 40 acerta os dois; acima de 70 passa por cima
## da capivara e só acerta o caboclo.
@export var altura_tiro: float = 40.0

var vivo: bool = true
var _cronometro: float = 0.0
var _forma: CollisionShape2D
var _toque: Area2D


func _ready() -> void:
	add_to_group(&"inimigos")
	_atualizar()
	_cronometro = intervalo - atraso_inicial


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not vivo:
		return
	_cronometro += delta
	if _cronometro >= intervalo:
		_cronometro -= intervalo
		_disparar()


func _disparar() -> void:
	var boca := Vector2(0, -altura_tiro)
	var direcoes: Array[Vector2] = []
	if atira_esquerda:
		direcoes.append(Vector2.LEFT)
	if atira_direita:
		direcoes.append(Vector2.RIGHT)
	if atira_cima:
		direcoes.append(Vector2.UP)
	if not direcoes.is_empty():
		Audio.tocar_sfx(&"espinho")
	for d in direcoes:
		var e := CENA_ESPINHO.instantiate() as Espinho
		e.velocidade = d * velocidade_espinho
		e.alcance = alcance_tiles * TAMANHO_TILE
		e.position = global_position + boca + d * 28.0
		get_parent().add_child(e)


func receber_facao(_quem: Node) -> void:
	derrotar()


func derrotar() -> void:
	if not vivo:
		return
	vivo = false
	derrotado.emit()
	Audio.tocar_sfx(&"golpe")
	collision_layer = 0
	_toque.set_deferred(&"monitoring", false)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.25)
	tween.tween_callback(queue_free)


func _ao_tocar(corpo: Node) -> void:
	if not vivo:
		return
	if corpo is BaseJogador:
		(corpo as BaseJogador).morrer()
	elif corpo is ObjetoFisico and (corpo as ObjetoFisico).esta_arremessado():
		derrotar()


func _atualizar() -> void:
	if not is_inside_tree():
		return
	var tamanho := Vector2(40, altura_tiles * TAMANHO_TILE - 8)
	if _forma == null:
		_forma = CollisionShape2D.new()
		_forma.shape = RectangleShape2D.new()
		add_child(_forma, false, Node.INTERNAL_MODE_FRONT)
		_toque = Area2D.new()
		_toque.collision_layer = 0
		_toque.collision_mask = 2 | 4 | 16  # caboclo, capivara, objetos
		_toque.monitorable = false
		var forma_toque := CollisionShape2D.new()
		forma_toque.shape = RectangleShape2D.new()
		_toque.add_child(forma_toque)
		add_child(_toque, false, Node.INTERNAL_MODE_FRONT)
		if not Engine.is_editor_hint():
			_toque.body_entered.connect(_ao_tocar)
	(_forma.shape as RectangleShape2D).size = tamanho
	_forma.position = Vector2(0, -tamanho.y * 0.5)
	var forma_toque := _toque.get_child(0) as CollisionShape2D
	(forma_toque.shape as RectangleShape2D).size = tamanho + Vector2(8, 8)
	forma_toque.position = _forma.position
	queue_redraw()


func _draw() -> void:
	var altura := altura_tiles * TAMANHO_TILE
	var corpo := Color(0.25, 0.55, 0.32)
	draw_rect(Rect2(-18, -altura + 10, 36, altura - 10), corpo)
	draw_circle(Vector2(0, -altura + 10), 18, corpo)
	draw_circle(Vector2(0, -altura + 10), 6, Color(0.85, 0.3, 0.45))  # flor = boca
	for k in int(altura / 14.0):
		var y := -altura + 18 + k * 14.0
		draw_line(Vector2(-18, y), Vector2(-26, y), Color(0.95, 0.92, 0.75), 2.0)
		draw_line(Vector2(18, y), Vector2(26, y), Color(0.95, 0.92, 0.75), 2.0)
