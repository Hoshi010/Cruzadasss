@tool
class_name BlocoDica
extends Area2D
## Plaquinha de madeira com "?" riscado a lápis.
## Quando um jogador encosta (ou bate por baixo), abre uma caixinha de dica acima
## com a letra Gochi Hand, contorno tremido e texto escrito aos poucos.
##
## No Inspector, use marcadores como {p1_andar}, {p1_cima}, {p1_acao}, {p1_ataque},
## {p2_andar}, {p2_cima}, {p2_baixo}, {reiniciar} para mostrar a tecla/botão real
## do Input Map automaticamente.

const FONTE := preload("res://arte/terceiros/fontes/gochi_hand/GochiHand-Regular.ttf")

## Texto da dica (aceita marcadores do Input Map entre chaves, ex.: {p1_cima}).
@export_multiline var texto: String = "Matuto: {p1_cima} pula alto"

## Largura máxima da caixinha de dica (px).
@export var largura_caixa: float = 340.0

var _jogadores_perto: int = 0
var _usando_controle: bool = false
var _aberto: bool = false
var _pulo_y: float = 0.0
var _semente: float = 0.0
var _caixa: Node2D
var _rotulo: Label
var _tween_texto: Tween
var _tween_caixa: Tween


func _ready() -> void:
	_semente = fposmod(position.x * 0.17 + position.y * 0.31, 100.0)
	if Engine.is_editor_hint():
		return
	body_entered.connect(_ao_entrar)
	body_exited.connect(_ao_sair)
	_criar_caixa()


func _input(evento: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	var mudou := false
	if evento is InputEventJoypadButton or (evento is InputEventJoypadMotion and absf(evento.axis_value) > 0.4):
		if not _usando_controle:
			_usando_controle = true
			mudou = true
	elif evento is InputEventKey and evento.pressed:
		if _usando_controle:
			_usando_controle = false
			mudou = true
	if mudou and _aberto and _rotulo:
		_rotulo.text = Controles.formatar_dica(texto, _usando_controle)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _pulo_y < 0.0:
		_pulo_y = minf(0.0, _pulo_y + delta * 95.0)
	if Lapis.passo(self) > 0.0:
		queue_redraw()
		if _caixa and _caixa.visible:
			_caixa.queue_redraw()


func _ao_entrar(corpo: Node2D) -> void:
	if not corpo.is_in_group(&"jogadores"):
		return
	_jogadores_perto += 1
	if _jogadores_perto == 1:
		_abrir()


func _ao_sair(corpo: Node2D) -> void:
	if not corpo.is_in_group(&"jogadores"):
		return
	_jogadores_perto = maxi(0, _jogadores_perto - 1)
	if _jogadores_perto == 0:
		_fechar()


func _abrir() -> void:
	_aberto = true
	_pulo_y = -12.0
	Audio.tocar_sfx(&"ui_mover")
	if _caixa == null:
		return
	_rotulo.text = Controles.formatar_dica(texto, _usando_controle)
	_ajustar_caixa()
	_caixa.visible = true
	if _tween_caixa:
		_tween_caixa.kill()
	_caixa.modulate.a = 0.0
	_caixa.scale = Vector2(0.88, 0.88)
	_tween_caixa = create_tween().set_parallel(true)
	_tween_caixa.tween_property(_caixa, "modulate:a", 1.0, 0.14)
	_tween_caixa.tween_property(_caixa, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _tween_texto:
		_tween_texto.kill()
	var duracao := clampf(_rotulo.text.length() * 0.022, 0.25, 0.9)
	_tween_texto = EfeitosUI.escrever(_rotulo, duracao)


func _fechar() -> void:
	_aberto = false
	if _caixa == null:
		return
	if _tween_caixa:
		_tween_caixa.kill()
	_tween_caixa = create_tween()
	_tween_caixa.tween_property(_caixa, "modulate:a", 0.0, 0.15)
	_tween_caixa.tween_callback(_caixa.hide)


func _criar_caixa() -> void:
	_caixa = Node2D.new()
	_caixa.name = "CaixaDica"
	_caixa.z_index = 40
	_caixa.position = Vector2(0, -96)
	_caixa.visible = false
	_caixa.set_meta(&"sem_lapis", true)
	_caixa.draw.connect(_desenhar_caixa)
	add_child(_caixa)

	_rotulo = Label.new()
	_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rotulo.custom_minimum_size = Vector2(largura_caixa - 28.0, 0)
	_rotulo.size = Vector2(largura_caixa - 28.0, 40)
	_rotulo.add_theme_font_override(&"font", FONTE)
	_rotulo.add_theme_font_size_override(&"font_size", 26)
	_rotulo.add_theme_color_override(&"font_color", Color(0.14, 0.12, 0.11, 1))
	_rotulo.add_theme_color_override(&"font_outline_color", Color(0.96, 0.94, 0.89, 0.9))
	_rotulo.add_theme_constant_override(&"outline_size", 5)
	_rotulo.material = EfeitosUI.MATERIAL
	_rotulo.set_meta(&"sem_lapis", true)
	_caixa.add_child(_rotulo)


func _ajustar_caixa() -> void:
	var w := maxf(largura_caixa, 240.0)
	_rotulo.custom_minimum_size = Vector2(w - 28.0, 0.0)
	_rotulo.size = Vector2(w - 28.0, 10.0)
	var linhas := maxi(1, _rotulo.get_line_count())
	var h := maxf(linhas * 34.0 + 26.0, 66.0)
	_rotulo.size = Vector2(w - 28.0, h - 16.0)
	_rotulo.position = Vector2(-w * 0.5 + 14.0, -h + 8.0)
	_caixa.set_meta(&"tam", Vector2(w, h))
	_caixa.queue_redraw()


func _desenhar_caixa() -> void:
	var tam: Vector2 = _caixa.get_meta(&"tam", Vector2(largura_caixa, 70.0))
	var w := tam.x
	var h := tam.y
	var r := Rect2(-w * 0.5, -h, w, h)
	var t := Lapis.relogio() + _semente
	# Fundo de papel claro com pontinha apontando para a placa
	_caixa.draw_rect(r, Color(0.95, 0.92, 0.86, 0.96))
	_caixa.draw_colored_polygon(PackedVector2Array([
		Vector2(-10, 0), Vector2(10, 0), Vector2(0, 13)
	]), Color(0.95, 0.92, 0.86, 0.96))
	# Contorno a grafite tremendo (2 passadas leves)
	var graf := Color(0.15, 0.13, 0.12, 0.95)
	for passada in 2:
		var pts := PackedVector2Array()
		var cantos := [
			Vector2(r.position.x, r.position.y),
			Vector2(r.end.x, r.position.y),
			Vector2(r.end.x, r.end.y),
			Vector2(10, r.end.y),
			Vector2(0, r.end.y + 13),
			Vector2(-10, r.end.y),
			Vector2(r.position.x, r.end.y),
			Vector2(r.position.x, r.position.y),
		]
		for i in cantos.size():
			var p: Vector2 = cantos[i]
			var jx := sin(t * 17.3 + i * 2.9 + passada * 4.1) * 1.4
			var jy := cos(t * 13.7 + i * 3.7 + passada * 2.3) * 1.4
			pts.append(p + Vector2(jx, jy))
		_caixa.draw_polyline(pts, graf, 2.8 if passada == 0 else 1.4, true)


func _draw() -> void:
	var y := _pulo_y
	var t := Lapis.relogio() + _semente
	var madeira := Color(0.76, 0.59, 0.40)
	var madeira_esc := Color(0.54, 0.39, 0.25)
	var graf := Color(0.14, 0.12, 0.11)

	# Estaca fincada no chão (origem nos pés da estaca)
	draw_rect(Rect2(-6, -34 + y, 12, 34), madeira_esc)
	draw_rect(Rect2(-6, -34 + y, 12, 34), graf, false, 2.5)

	# Plaquinha quadrada inclinada bem leve no topo da estaca
	var placa := Rect2(-26, -78 + y, 52, 48)
	draw_rect(placa, madeira)
	draw_rect(Rect2(-24, -76 + y, 48, 44), Color(0.93, 0.89, 0.81))
	# Borda tremida da placa
	var pts := PackedVector2Array([
		placa.position, Vector2(placa.end.x, placa.position.y),
		placa.end, Vector2(placa.position.x, placa.end.y), placa.position,
	])
	for i in pts.size():
		pts[i] += Vector2(sin(t * 15.0 + i * 2.1), cos(t * 11.0 + i * 3.3)) * 1.1
	draw_polyline(pts, graf, 3.0, true)

	# Interrogação "?" desenhada com a fonte Gochi Hand
	var cor_q := Color(0.16, 0.12, 0.10) if not _aberto else Color(0.68, 0.22, 0.12)
	draw_string(FONTE, Vector2(-12, -41 + y), "?", HORIZONTAL_ALIGNMENT_CENTER, 24, 42, cor_q)
