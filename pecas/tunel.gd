@tool
class_name Tunel
extends StaticBody2D
## Túnel: teto sólido com a passagem de 1 tile de altura logo abaixo.
## Só a capivara cabe (ela tem 52 px de altura; o caboclo, 128).
##
## O canto superior esquerdo do TETO fica na posição do nó. Coloque o nó de forma
## que a parte de baixo do teto fique 1 tile acima do chão.
## `espessura_tiles` maior vira um morro que o caboclo pode subir por cima.

const TAMANHO_TILE := 64

@export var comprimento_tiles: int = 4:
	set(valor):
		comprimento_tiles = maxi(valor, 1)
		_atualizar()
@export var espessura_tiles: int = 1:
	set(valor):
		espessura_tiles = maxi(valor, 1)
		_atualizar()
@export var cor: Color = Color(0.58, 0.44, 0.3):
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
		add_child(_forma, false, Node.INTERNAL_MODE_FRONT)
	var teto := Vector2(comprimento_tiles, espessura_tiles) * TAMANHO_TILE
	(_forma.shape as RectangleShape2D).size = teto
	_forma.position = teto * 0.5
	queue_redraw()


func _draw() -> void:
	var largura := comprimento_tiles * TAMANHO_TILE
	var altura := espessura_tiles * TAMANHO_TILE
	draw_rect(Rect2(0, 0, largura, altura), cor)
	draw_rect(Rect2(0, 0, largura, 10), cor.lightened(0.25))
	# Passagem escura (sem colisão) só para ler como túnel.
	draw_rect(Rect2(0, altura, largura, TAMANHO_TILE), Color(0.12, 0.08, 0.05, 0.55))
	draw_arc(Vector2(0, altura + TAMANHO_TILE), TAMANHO_TILE * 0.5, -PI * 0.5, 0, 8, cor.darkened(0.3), 6.0)
	draw_arc(Vector2(largura, altura + TAMANHO_TILE), TAMANHO_TILE * 0.5, PI, PI * 1.5, 8, cor.darkened(0.3), 6.0)
