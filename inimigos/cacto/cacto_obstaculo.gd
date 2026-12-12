@tool
class_name CactoObstaculo
extends Area2D
## Cacto obstáculo: parado, não morre (nem com o facão). Encostar = morte.
## Origem nos pés, no centro; tamanho em tiles (largura x altura).

const TAMANHO_TILE := 64.0

@export var tamanho_tiles: Vector2i = Vector2i(1, 1):
	set(valor):
		tamanho_tiles = Vector2i(maxi(valor.x, 1), maxi(valor.y, 1))
		_atualizar()

var _forma: CollisionShape2D


func _ready() -> void:
	add_to_group(&"perigos")
	_atualizar()
	if not Engine.is_editor_hint():
		body_entered.connect(_ao_tocar)


func _ao_tocar(corpo: Node) -> void:
	if corpo is BaseJogador:
		(corpo as BaseJogador).morrer()


func _atualizar() -> void:
	if not is_inside_tree():
		return
	if _forma == null:
		_forma = CollisionShape2D.new()
		_forma.shape = RectangleShape2D.new()
		add_child(_forma, false, Node.INTERNAL_MODE_FRONT)
	# Um pouco menor que o desenho: encostar de raspão no canto não mata.
	var tamanho := Vector2(tamanho_tiles) * TAMANHO_TILE - Vector2(16, 8)
	(_forma.shape as RectangleShape2D).size = tamanho
	_forma.position = Vector2(0, -tamanho.y * 0.5)
	queue_redraw()


func _draw() -> void:
	var largura := tamanho_tiles.x * TAMANHO_TILE
	var altura := tamanho_tiles.y * TAMANHO_TILE
	var verde := Color(0.3, 0.6, 0.3)
	var colunas := tamanho_tiles.x
	for i in colunas:
		var cx := -largura * 0.5 + TAMANHO_TILE * (i + 0.5)
		draw_rect(Rect2(cx - 14, -altura + 6, 28, altura - 6), verde)
		draw_circle(Vector2(cx, -altura + 6), 14, verde)
		for k in int(altura / 16.0):
			var y := -altura + 14 + k * 16.0
			draw_line(Vector2(cx - 14, y), Vector2(cx - 22, y - 4), Color(0.95, 0.92, 0.75), 2.0)
			draw_line(Vector2(cx + 14, y), Vector2(cx + 22, y - 4), Color(0.95, 0.92, 0.75), 2.0)
