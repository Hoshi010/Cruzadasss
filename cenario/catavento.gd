@tool
class_name CataventoCenario
extends Node2D
## Catavento de fazenda girando ao vento. Origem no pé da torre.

const ALTURA := 170.0
const PAS := 12

var cor: Color = Color.BLACK
## Velocidade do rotor (rad/s). Varia um pouco como rajadas.
var velocidade: float = 1.8
var _angulo: float = 0.0
var _t: float = 0.0


func _process(_delta: float) -> void:
	var delta := Lapis.passo(self)  # anima a 12 quadros/s, como o lápis
	if delta <= 0.0:
		return
	_t += delta
	_angulo += velocidade * (0.75 + 0.25 * sin(_t * 0.5)) * delta
	queue_redraw()


func _draw() -> void:
	var topo := Vector2(0, -ALTURA)
	# Torre: duas pernas afunilando e travessas em X.
	draw_line(Vector2(-24, 0), topo + Vector2(-4, 0), cor, 4.0)
	draw_line(Vector2(24, 0), topo + Vector2(4, 0), cor, 4.0)
	var niveis := 5
	for i in niveis:
		var y0 := -ALTURA * float(i) / niveis
		var y1 := -ALTURA * float(i + 1) / niveis
		var l0 := lerpf(24.0, 4.0, float(i) / niveis)
		var l1 := lerpf(24.0, 4.0, float(i + 1) / niveis)
		draw_line(Vector2(-l0, y0), Vector2(l1, y1), cor, 2.0)
		draw_line(Vector2(l0, y0), Vector2(-l1, y1), cor, 2.0)
	# Cauda (leme).
	draw_line(topo, topo + Vector2(-50, 0), cor, 3.0)
	draw_colored_polygon(PackedVector2Array([topo + Vector2(-44, -14), topo + Vector2(-62, -10),
		topo + Vector2(-62, 10), topo + Vector2(-44, 6)]), cor)
	# Rotor.
	for i in PAS:
		var direcao := Vector2.from_angle(_angulo + TAU * i / PAS)
		draw_line(topo + direcao * 6.0, topo + direcao * 36.0, cor, 5.0)
	draw_arc(topo, 30.0, 0.0, TAU, 32, cor, 2.0)
	draw_circle(topo, 7.0, cor)
