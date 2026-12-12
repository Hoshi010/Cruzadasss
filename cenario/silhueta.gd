@tool
class_name SilhuetaCenario
extends Node2D
## Perfil de serra/morro que se repete sem emenda a cada `largura` px.
## A altura é uma soma de senos com número inteiro de ondas na largura,
## então o começo e o fim batem.

var cor: Color = Color.BLACK
## Y da base dos vales e quanto os picos sobem acima dela.
var y_base: float = 800.0
var amplitude: float = 100.0
var largura: float = 2560.0
var fundo_y: float = 2600.0
var _ondas: Array = []  # [ondas na largura, fase, peso]


func configurar(nova_cor: Color, base: float, amp: float, semente: int, picos: Array) -> void:
	cor = nova_cor
	y_base = base
	amplitude = amp
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	_ondas.clear()
	for k in picos:
		_ondas.append([float(k), rng.randf() * TAU, rng.randf_range(0.5, 1.0) / pow(float(k), 0.7)])
	queue_redraw()


## Y do topo da silhueta na posição x (local).
func altura_em(x: float) -> float:
	var soma := 0.0
	var total := 0.0
	for o in _ondas:
		soma += sin(TAU * o[0] * x / largura + o[1]) * o[2]
		total += o[2]
	if total == 0.0:
		return y_base
	return y_base - amplitude * (soma / total * 0.5 + 0.5)


func _draw() -> void:
	var pontos := PackedVector2Array()
	var x := 0.0
	while x < largura:
		pontos.append(Vector2(x, altura_em(x)))
		x += 12.0
	pontos.append(Vector2(largura, altura_em(largura)))
	pontos.append(Vector2(largura, fundo_y))
	pontos.append(Vector2(0.0, fundo_y))
	draw_colored_polygon(pontos, cor)
