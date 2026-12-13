class_name HudFase
extends CanvasLayer
## HUD leve da fase (nos cantos, sem tapar o jogo e some sozinho):
## - Seta na borda da tela apontando para o jogador que saiu do campo de visão.
## - Contador de tentativas a lápis (tracinhos riscados) no canto superior direito,
##   que aparece ao iniciar/reiniciar a fase e some sozinho depois de alguns segundos.

const FONTE := preload("res://arte/terceiros/fontes/gochi_hand/GochiHand-Regular.ttf")
const MARGEM_SETA := 46.0
const TEMPO_VISIVEL_TENTATIVAS := 3.2
const TEMPO_FADE_TENTATIVAS := 0.8

var _tela: Control
var _tempo_tentativas: float = 0.0
var _tentativas: int = 1


func _ready() -> void:
	layer = 50
	_tentativas = maxi(1, GameManager.tentativas_fase)
	_tempo_tentativas = TEMPO_VISIVEL_TENTATIVAS + TEMPO_FADE_TENTATIVAS

	_tela = Control.new()
	_tela.name = "DesenhoHUD"
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.draw.connect(_desenhar)
	add_child(_tela)


func _process(delta: float) -> void:
	if _tempo_tentativas > 0.0:
		_tempo_tentativas = maxf(0.0, _tempo_tentativas - delta)
	if Lapis.passo(self) > 0.0:
		_tela.queue_redraw()


func _desenhar() -> void:
	var tam := _tela.size
	if tam.x <= 1.0 or tam.y <= 1.0:
		return
	var t := Lapis.relogio()
	_desenhar_setas_borda(tam, t)
	if _tempo_tentativas > 0.0:
		var alpha := clampf(_tempo_tentativas / TEMPO_FADE_TENTATIVAS, 0.0, 1.0)
		_desenhar_tentativas(tam, t, alpha)


func _desenhar_setas_borda(tam: Vector2, t: float) -> void:
	var xform := get_viewport().get_canvas_transform()
	var jogadores := get_tree().get_nodes_in_group(&"jogadores")
	for no in jogadores:
		var j := no as BaseJogador
		if j == null or not j.esta_vivo():
			continue
		var pos_tela := xform * (j.global_position + Vector2(0, -48))
		var fora := pos_tela.x < 18.0 or pos_tela.x > tam.x - 18.0 \
			or pos_tela.y < 18.0 or pos_tela.y > tam.y - 18.0
		if not fora:
			continue
		var ancora := Vector2(
			clampf(pos_tela.x, MARGEM_SETA, tam.x - MARGEM_SETA),
			clampf(pos_tela.y, MARGEM_SETA, tam.y - MARGEM_SETA)
		)
		var dir := (pos_tela - ancora).normalized()
		if dir.length_squared() < 0.001:
			dir = Vector2.RIGHT
		var perp := Vector2(-dir.y, dir.x)

		# Triângulo da seta apontando para o jogador fora da tela
		var ponta := ancora + dir * 24.0
		var base_esq := ancora - dir * 10.0 + perp * 15.0
		var base_dir := ancora - dir * 10.0 - perp * 15.0
		var papel := Color(0.95, 0.92, 0.85, 0.95)
		var graf := Color(0.14, 0.12, 0.11, 0.95)
		var cor_sigla := Color(0.55, 0.28, 0.14, 0.98) if j is Matuto else Color(0.32, 0.24, 0.15, 0.98)

		_tela.draw_colored_polygon(PackedVector2Array([ponta, base_esq, base_dir]), papel)
		var pts := PackedVector2Array([ponta, base_esq, base_dir, ponta])
		for i in pts.size():
			pts[i] += Vector2(sin(t * 16.0 + i * 2.3), cos(t * 13.0 + i * 3.1)) * 1.1
		_tela.draw_polyline(pts, graf, 3.0, true)

		# Bolinha com a inicial ("M" ou "C") atrás da ponta
		var centro_letra := ancora - dir * 22.0
		centro_letra.x = clampf(centro_letra.x, 26.0, tam.x - 26.0)
		centro_letra.y = clampf(centro_letra.y, 26.0, tam.y - 26.0)
		_tela.draw_circle(centro_letra, 16.0, papel)
		_tela.draw_arc(centro_letra, 16.0, 0.0, TAU, 16, graf, 2.5, true)
		var letra := "M" if j is Matuto else "C"
		_tela.draw_string(FONTE, centro_letra + Vector2(-9, 9), letra, HORIZONTAL_ALIGNMENT_CENTER, 18, 24, cor_sigla)


func _desenhar_tentativas(tam: Vector2, t: float, alpha: float) -> void:
	var graf := Color(0.15, 0.13, 0.12, 0.92 * alpha)
	var papel := Color(0.95, 0.92, 0.86, 0.88 * alpha)
	var margem_dir := tam.x - 36.0
	var topo_y := 36.0

	# Rótulo discreto "Tentativa"
	var titulo := "Tentativa" if _tentativas == 1 else "Tentativas"
	_tela.draw_string_outline(FONTE, Vector2(margem_dir - 150.0, topo_y + 22.0), titulo,
		HORIZONTAL_ALIGNMENT_RIGHT, 150.0, 26, 6, papel)
	_tela.draw_string(FONTE, Vector2(margem_dir - 150.0, topo_y + 22.0), titulo,
		HORIZONTAL_ALIGNMENT_RIGHT, 150.0, 26, graf)

	# Tracinhos a lápis (grupos de 5: 4 verticais + 1 diagonal)
	var y0 := topo_y + 34.0
	var y1 := y0 + 26.0
	if _tentativas <= 25:
		var grupos := ceili(float(_tentativas) / 5.0)
		var largura_total := grupos * 52.0 - 14.0
		var x_inicio := margem_dir - largura_total
		for g in grupos:
			var qtd := mini(5, _tentativas - g * 5)
			var gx := x_inicio + g * 52.0
			var verticais := mini(4, qtd)
			for i in verticais:
				var vx := gx + i * 9.0
				var j0 := Vector2(sin(t * 14.0 + g * 3.1 + i * 1.9), cos(t * 11.0 + i * 2.7)) * 0.9
				var j1 := Vector2(cos(t * 13.0 + g * 2.3 + i * 2.5), sin(t * 12.0 + i * 1.7)) * 0.9
				var p0 := Vector2(vx + 1.5, y0) + j0
				var p1 := Vector2(vx - 1.0, y1) + j1
				_tela.draw_line(p0, p1, papel, 6.0, true)
				_tela.draw_line(p0, p1, graf, 3.0, true)
			if qtd == 5:
				var p0 := Vector2(gx - 5.0, y1 - 4.0)
				var p1 := Vector2(gx + 32.0, y0 + 4.0)
				_tela.draw_line(p0, p1, papel, 6.0, true)
				_tela.draw_line(p0, p1, graf, 3.2, true)
	else:
		var txt := "× %d" % _tentativas
		_tela.draw_string_outline(FONTE, Vector2(margem_dir - 120.0, y1), txt,
			HORIZONTAL_ALIGNMENT_RIGHT, 120.0, 32, 6, papel)
		_tela.draw_string(FONTE, Vector2(margem_dir - 120.0, y1), txt,
			HORIZONTAL_ALIGNMENT_RIGHT, 120.0, 32, graf)
