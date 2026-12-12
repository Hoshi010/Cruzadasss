@tool
class_name NuvensCenario
extends Node2D
## Nuvens fofas espalhadas na largura do padrão. Andam empurrando a camada
## (Parallax2D) em degraus, no ritmo do lápis.

const BOLAS := [Vector3(-62, 2, 32), Vector3(-26, -16, 42), Vector3(18, -22, 48), Vector3(58, -2, 34), Vector3(0, 6, 40)]

## Velocidade das nuvens (px/s).
@export var velocidade: float = 10.0
var cor: Color = Color.WHITE
var cor_sombra: Color = Color.WHITE
var _nuvens: Array = []  # [posição, escala]


func configurar(quantas: int, largura: float, semente: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	_nuvens.clear()
	for i in quantas:
		var x := (i + rng.randf_range(0.1, 0.9)) * largura / quantas
		_nuvens.append([Vector2(x, rng.randf_range(190.0, 450.0)), rng.randf_range(0.7, 1.6)])
	queue_redraw()


func _draw() -> void:
	for n in _nuvens:
		var pos: Vector2 = n[0]
		var esc: float = n[1]
		for b in BOLAS:
			draw_circle(pos + Vector2(b.x, b.y + 8.0) * esc, b.z * esc, cor_sombra)
		for b in BOLAS:
			draw_circle(pos + Vector2(b.x, b.y) * esc, b.z * esc, cor)


## Anda a camada das nuvens em degraus (FPS baixo do lápis), 10 px/s.
func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var delta := Lapis.passo(self)
	var camada := get_parent() as Parallax2D
	if delta > 0.0 and camada:
		camada.scroll_offset.x += velocidade * delta
