@tool
class_name BlocoTerreno
extends StaticBody2D
## Bloco de terreno provisório (greybox), medido em TILES de 64 px.
##
## Arraste `pecas/bloco_terreno.tscn` para a fase e mude `tamanho_tiles` no Inspector:
## a colisão e o desenho acompanham, inclusive no editor.
## O canto superior esquerdo fica na posição do nó. Será trocado por TileMapLayer
## quando o tileset dos assets chegar.

const TAMANHO_TILE := 64

## Largura x altura em tiles.
@export var tamanho_tiles: Vector2i = Vector2i(4, 1):
	set(valor):
		tamanho_tiles = Vector2i(maxi(valor.x, 1), maxi(valor.y, 1))
		_atualizar()

@export var cor: Color = Color(0.62, 0.47, 0.3):
	set(valor):
		cor = valor
		queue_redraw()

var _forma: CollisionShape2D


func _ready() -> void:
	_atualizar()


func _atualizar() -> void:
	if not is_inside_tree():
		return
	if _forma == null:
		_forma = CollisionShape2D.new()
		_forma.shape = RectangleShape2D.new()
		# Filho interno: não é salvo na cena, é recriado ao abrir.
		add_child(_forma, false, Node.INTERNAL_MODE_FRONT)
	var tamanho := Vector2(tamanho_tiles * TAMANHO_TILE)
	(_forma.shape as RectangleShape2D).size = tamanho
	_forma.position = tamanho * 0.5
	queue_redraw()


func _draw() -> void:
	var tamanho := Vector2(tamanho_tiles * TAMANHO_TILE)
	draw_rect(Rect2(Vector2.ZERO, tamanho), cor)
	# Faixa de "grama" no topo e grade de tiles para o level designer contar.
	draw_rect(Rect2(Vector2.ZERO, Vector2(tamanho.x, 10)), cor.lightened(0.25))
	var linha := cor.darkened(0.15)
	for x in range(1, tamanho_tiles.x):
		draw_line(Vector2(x * TAMANHO_TILE, 0), Vector2(x * TAMANHO_TILE, tamanho.y), linha)
	for y in range(1, tamanho_tiles.y):
		draw_line(Vector2(0, y * TAMANHO_TILE), Vector2(tamanho.x, y * TAMANHO_TILE), linha)
