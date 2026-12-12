@tool
class_name BandoCenario
extends Node2D
## Bichos voando no céu: asa-branca em V (manhã), urubus planando em
## círculo (pôr do sol) ou morcegos (noite). Dão a volta na largura do padrão.

enum Tipo { ASA_BRANCA, URUBU, MORCEGO }

var tipo: Tipo = Tipo.ASA_BRANCA
var cor: Color = Color.BLACK
var largura: float = 2560.0
var _aves: Array = []  # [posição base, fase]
var _t: float = 0.0


func configurar(novo_tipo: Tipo, nova_cor: Color, nova_largura: float, semente: int) -> void:
	tipo = novo_tipo
	cor = nova_cor
	largura = nova_largura
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	_aves.clear()
	match tipo:
		Tipo.ASA_BRANCA:
			for bando in 2:
				var ponta := Vector2(rng.randf_range(0.0, largura), rng.randf_range(200.0, 380.0))
				for i in 7:
					var lado := absf(i - 3.0)
					_aves.append([ponta + Vector2(-lado * 26.0, lado * 15.0), rng.randf() * TAU])
		Tipo.URUBU:
			for i in 3:
				_aves.append([Vector2(largura * (0.15 + 0.3 * i) + rng.randf_range(-80, 80), rng.randf_range(220.0, 340.0)), rng.randf() * TAU])
		Tipo.MORCEGO:
			for i in 6:
				_aves.append([Vector2(rng.randf_range(0.0, largura), rng.randf_range(230.0, 520.0)), rng.randf() * TAU])


func _process(_delta: float) -> void:
	var delta := Lapis.passo(self)  # anima a 12 quadros/s, como o lápis
	if delta <= 0.0:
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	for a in _aves:
		var base: Vector2 = a[0]
		var fase: float = a[1]
		match tipo:
			Tipo.ASA_BRANCA:
				var p := Vector2(fposmod(base.x + _t * 70.0, largura), base.y + sin(_t * 1.1 + fase) * 5.0)
				_asa_em_v(p, 11.0, sin(_t * 9.0 + fase), 2.5)
			Tipo.URUBU:
				var ang := _t * 0.35 + fase
				var centro := Vector2(fposmod(base.x + _t * 10.0, largura), base.y)
				var p := centro + Vector2(cos(ang) * 95.0, sin(ang) * 30.0)
				_asa_em_v(p, 24.0, 0.18 + 0.12 * sin(_t * 0.9 + fase), 4.0)
			Tipo.MORCEGO:
				var p := Vector2(fposmod(base.x + _t * 95.0, largura),
					base.y + sin(_t * 2.6 + fase) * 26.0 + sin(_t * 7.3 + fase) * 6.0)
				_morcego(p, 10.0, sin(_t * 16.0 + fase))


func _asa_em_v(p: Vector2, tam: float, abertura: float, espessura: float) -> void:
	var pontos := PackedVector2Array([
		p + Vector2(-tam, -tam * 0.7 * abertura), p + Vector2(-tam * 0.45, -tam * 0.12),
		p, p + Vector2(tam * 0.45, -tam * 0.12), p + Vector2(tam, -tam * 0.7 * abertura)])
	draw_polyline(pontos, cor, espessura, true)
	draw_circle(p, espessura * 0.8, cor)


func _morcego(p: Vector2, tam: float, abertura: float) -> void:
	var pontos := PackedVector2Array([
		p + Vector2(-tam, -tam * 0.6 * abertura), p + Vector2(-tam * 0.65, tam * 0.15),
		p + Vector2(-tam * 0.35, -tam * 0.35 * abertura), p,
		p + Vector2(tam * 0.35, -tam * 0.35 * abertura), p + Vector2(tam * 0.65, tam * 0.15),
		p + Vector2(tam, -tam * 0.6 * abertura)])
	draw_polyline(pontos, cor, 3.0, true)
	draw_circle(p, 3.5, cor)
