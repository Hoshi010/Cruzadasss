class_name RiscoFoco
extends Control
## Risco de grafite embaixo do botão (ou do controle deslizante) que está com o foco.
## Aparece em poucos quadros, como se fosse traçado na hora, e depois treme a 12
## quadros por segundo, como o contorno dos personagens. Posto pelo EfeitosUI.

## Quadros do lápis que o risco leva para ser traçado inteiro.
const QUADROS_TRACAR := 3
const COR := Color(0.11, 0.1, 0.09, 0.92)

var _alvo: Control
var _tracado: float = 1.0
var _quadro: int = 0


func _ready() -> void:
	_alvo = get_parent() as Control
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_alvo.focus_entered.connect(_ao_focar)
	_alvo.focus_exited.connect(hide)
	_alvo.resized.connect(queue_redraw)
	visible = _alvo.has_focus()


func _ao_focar() -> void:
	_tracado = 0.0
	show()
	queue_redraw()


func _process(_delta: float) -> void:
	if not visible or Lapis.passo(self) <= 0.0:
		return
	_quadro += 1
	_tracado = minf(1.0, _tracado + 1.0 / QUADROS_TRACAR)
	queue_redraw()


func _draw() -> void:
	var faixa := _faixa_do_texto()
	var sorte := RandomNumberGenerator.new()
	sorte.seed = _quadro * 7919 + get_instance_id()
	# Dois traços rápidos, como quem sublinha à mão: um grosso e outro fino por cima.
	_risco(faixa, sorte, 4.0, 0.0, 1.0)
	_risco(faixa, sorte, 2.0, 3.0, 0.75)


## Início (x), largura e altura (y) da linha embaixo do texto, no espaço do alvo.
func _faixa_do_texto() -> Vector3:
	var area := _alvo.size
	var botao := _alvo as Button
	if botao == null:
		return Vector3(0.0, area.x, area.y + 6.0)
	var fonte := botao.get_theme_font(&"font")
	var tamanho := botao.get_theme_font_size(&"font_size")
	var largura := fonte.get_string_size(botao.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	var estilo := botao.get_theme_stylebox(&"normal")
	var x := (area.x - largura) * 0.5
	if botao.alignment == HORIZONTAL_ALIGNMENT_LEFT:
		x = estilo.get_margin(SIDE_LEFT)
	elif botao.alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		x = area.x - estilo.get_margin(SIDE_RIGHT) - largura
	return Vector3(x, largura, area.y - 6.0)


func _risco(faixa: Vector3, sorte: RandomNumberGenerator, grossura: float, desce: float, comprimento: float) -> void:
	var de := faixa.x - 10.0 + sorte.randf_range(0.0, 8.0)
	var ate := faixa.x + faixa.y * comprimento + 10.0 - sorte.randf_range(0.0, 8.0)
	ate = lerpf(de, ate, _tracado)
	var subida := sorte.randf_range(-4.0, 3.0)  # o risco sai um pouco torto
	var pontos := PackedVector2Array()
	var passos := maxi(2, int((ate - de) / 16.0))
	for i in passos + 1:
		var t := float(i) / passos
		var y := faixa.z + desce + subida * t + sorte.randf_range(-1.6, 1.6)
		pontos.append(Vector2(lerpf(de, ate, t), y))
	draw_polyline(pontos, COR, grossura, true)
