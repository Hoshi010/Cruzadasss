@tool
class_name VagalumesCenario
extends Node2D
## Vaga-lumes piscando e vagando perto do chão (noite).

var cor: Color = Color(1, 0.95, 0.4)
var _luzes: Array = []  # [posição base, fase, velocidade]
var _t: float = 0.0
var _brilho: Texture2D


func configurar(quantos: int, largura: float, y_min: float, y_max: float, semente: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	_brilho = Fumaca.textura_bolinha()
	_luzes.clear()
	for i in quantos:
		_luzes.append([Vector2(rng.randf_range(0.0, largura), rng.randf_range(y_min, y_max)),
			rng.randf() * TAU, rng.randf_range(0.6, 1.4)])


func _process(_delta: float) -> void:
	var delta := Lapis.passo(self)  # anima a 12 quadros/s, como o lápis
	if delta <= 0.0:
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	for l in _luzes:
		var base: Vector2 = l[0]
		var fase: float = l[1]
		var vel: float = l[2]
		var p := base + Vector2(sin(_t * 0.5 * vel + fase) * 40.0, sin(_t * 0.8 * vel + fase * 1.7) * 18.0)
		var aceso := clampf(sin(_t * 1.7 * vel + fase) * 1.6, 0.0, 1.0)
		if aceso <= 0.0:
			continue
		draw_texture_rect(_brilho, Rect2(p - Vector2(12, 12), Vector2(24, 24)), false, Color(cor, 0.45 * aceso))
		draw_circle(p, 2.2, Color(cor, aceso))
