@tool
class_name Mato
extends StaticBody2D
## Mato fechado: bloqueia os dois. Só o facão do matuto corta.
## Canto superior esquerdo na posição do nó; tamanho em tiles.

const TAMANHO_TILE := 64

@export var tamanho_tiles: Vector2i = Vector2i(1, 2):
	set(valor):
		tamanho_tiles = Vector2i(maxi(valor.x, 1), maxi(valor.y, 1))
		_atualizar()

var _forma: CollisionShape2D
var _cortado: bool = false


func _ready() -> void:
	add_to_group(&"cortavel")
	_atualizar()


func receber_facao(_quem: Node) -> void:
	if _cortado:
		return
	_cortado = true
	_forma.set_deferred(&"disabled", true)
	var tamanho := Vector2(tamanho_tiles * TAMANHO_TILE)
	Particulas.pedacos(get_parent(), global_position + tamanho * 0.5,
		[Color(0.32, 0.62, 0.25), Color(0.2, 0.45, 0.18), Color(0.55, 0.7, 0.3)])
	Impacto.tremer(0.15)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)


func _atualizar() -> void:
	if not is_inside_tree():
		return
	if _forma == null:
		_forma = CollisionShape2D.new()
		_forma.shape = RectangleShape2D.new()
		add_child(_forma, false, Node.INTERNAL_MODE_FRONT)
	var tamanho := Vector2(tamanho_tiles * TAMANHO_TILE)
	(_forma.shape as RectangleShape2D).size = tamanho
	_forma.position = tamanho * 0.5
	queue_redraw()


func _draw() -> void:
	var tamanho := Vector2(tamanho_tiles * TAMANHO_TILE)
	draw_rect(Rect2(Vector2(4, 12), tamanho - Vector2(8, 12)), Color(0.2, 0.45, 0.18))
	var folha := Color(0.32, 0.62, 0.25)
	for i in range(int(tamanho.x / 12.0) + 1):
		var x := i * 12.0 + 2.0
		draw_line(Vector2(x, tamanho.y), Vector2(x + 6.0 * (1 - 2 * (i % 2)), 0), folha, 4.0)
