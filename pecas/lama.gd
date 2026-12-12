@tool
class_name Lama
extends AreaTiles
## Lama (redimensionável em tiles).
##
## - Capivara: anda por cima normalmente (chão na camada 7 "lama", que só ela e os objetos enxergam).
## - Matuto: afunda e morre. Para atravessar, vai nas costas da capivara.
## Coloque a lama dentro de um buraco do terreno: a borda de cima é a superfície.

const CAMADA_LAMA := 1 << 6

@export var cor: Color = Color(0.42, 0.28, 0.14, 0.92):
	set(valor):
		cor = valor
		queue_redraw()

var _chao: StaticBody2D
var _forma_chao: CollisionShape2D


func _init() -> void:
	margem_topo = 10.0  # encostar na superfície não conta: só quem afundou


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	body_entered.connect(_ao_entrar)


func _ao_mudar_tamanho() -> void:
	if _chao == null:
		_chao = StaticBody2D.new()
		_chao.collision_layer = CAMADA_LAMA
		_chao.collision_mask = 0
		_forma_chao = CollisionShape2D.new()
		_forma_chao.shape = RectangleShape2D.new()
		_chao.add_child(_forma_chao)
		add_child(_chao, false, Node.INTERNAL_MODE_FRONT)
	var largura := tamanho_px().x
	(_forma_chao.shape as RectangleShape2D).size = Vector2(largura, 8)
	_forma_chao.position = Vector2(largura * 0.5, 4)


func _ao_entrar(corpo: Node2D) -> void:
	if corpo.is_inside_tree():
		Particulas.respingo(get_parent(), Vector2(corpo.global_position.x, superficie_y()),
			Particulas.COR_LAMA, 0.5)
	if corpo.has_method(&"entrar_lama"):
		corpo.entrar_lama(self)


func _draw() -> void:
	var tamanho := tamanho_px()
	draw_rect(Rect2(Vector2.ZERO, tamanho), cor)
	draw_rect(Rect2(Vector2.ZERO, Vector2(tamanho.x, 8)), cor.lightened(0.2))
	# Bolhas para ler como lama mesmo sem arte.
	var bolha := cor.lightened(0.3)
	for i in range(1, tamanho_tiles.x * 2):
		draw_circle(Vector2(i * 32, 22 + (i % 3) * 14), 4, bolha)
