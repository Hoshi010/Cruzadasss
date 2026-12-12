@tool
class_name CasinhaCenario
extends Node2D
## Casinha de taipa com fumaça saindo da chaminé. Origem no chão, no meio da casa.

var cor: Color = Color.BLACK
var cor_detalhe: Color = Color.BLACK
var cor_janela: Color = Color.BLACK
var cor_fumaca: Color = Color(1, 1, 1, 0.4)


func configurar(nova_cor: Color, detalhe: Color, janela: Color, fumaca: Color) -> void:
	cor = nova_cor
	cor_detalhe = detalhe
	cor_janela = janela
	cor_fumaca = fumaca
	_criar_fumaca()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-55, -70, 110, 72), cor)
	draw_colored_polygon(PackedVector2Array([Vector2(-68, -66), Vector2(0, -110), Vector2(68, -66)]), cor_detalhe)
	draw_rect(Rect2(24, -112, 14, 26), cor_detalhe)  # chaminé
	draw_rect(Rect2(-14, -46, 24, 48), cor_detalhe)  # porta
	draw_rect(Rect2(22, -50, 20, 18), cor_janela)


func _criar_fumaca() -> void:
	for filho in get_children():
		filho.queue_free()
	var f := CPUParticles2D.new()
	f.position = Vector2(31, -114)
	f.amount = 10
	f.lifetime = 4.0
	f.preprocess = 4.0
	f.direction = Vector2.UP
	f.spread = 10.0
	f.initial_velocity_min = 12.0
	f.initial_velocity_max = 20.0
	f.gravity = Vector2(7, -3)  # vento leve para a direita
	f.scale_amount_min = 0.35
	f.scale_amount_max = 0.5
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.6))
	curva.add_point(Vector2(1, 2.0))
	f.scale_amount_curve = curva
	var rampa := Gradient.new()
	rampa.set_color(0, cor_fumaca)
	rampa.set_color(1, Color(cor_fumaca, 0.0))
	f.color_ramp = rampa
	f.texture = Fumaca.textura_bolinha()
	add_child(f)
