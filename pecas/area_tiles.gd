@tool
class_name AreaTiles
extends Area2D
## Base das áreas retangulares medidas em TILES de 64 px (água funda, lama...).
##
## O canto superior esquerdo fica na posição do nó; a borda de cima é a superfície.
## Mude `tamanho_tiles` no Inspector: a colisão e o desenho acompanham no editor.

const TAMANHO_TILE := 64

## Largura x altura em tiles.
@export var tamanho_tiles: Vector2i = Vector2i(4, 2):
	set(valor):
		tamanho_tiles = Vector2i(maxi(valor.x, 1), maxi(valor.y, 1))
		_atualizar()

## Faixa no topo (px) que NÃO conta como dentro da área.
var margem_topo: float = 0.0

var _forma: CollisionShape2D


func _ready() -> void:
	_atualizar()


func tamanho_px() -> Vector2:
	return Vector2(tamanho_tiles * TAMANHO_TILE)


## Altura (y global) da superfície.
func superficie_y() -> float:
	return global_position.y


func retangulo_global() -> Rect2:
	return Rect2(global_position, tamanho_px())


func _atualizar() -> void:
	if not is_inside_tree():
		return
	if _forma == null:
		_forma = CollisionShape2D.new()
		_forma.shape = RectangleShape2D.new()
		add_child(_forma, false, Node.INTERNAL_MODE_FRONT)
	var tamanho := tamanho_px()
	var altura_util := maxf(tamanho.y - margem_topo, 1.0)
	(_forma.shape as RectangleShape2D).size = Vector2(tamanho.x, altura_util)
	_forma.position = Vector2(tamanho.x * 0.5, margem_topo + altura_util * 0.5)
	_ao_mudar_tamanho()
	queue_redraw()


## Para as subclasses reagirem a uma mudança de tamanho.
func _ao_mudar_tamanho() -> void:
	pass
