extends Node2D
## Barrinha de fôlego que acompanha a capivara. Só aparece quando o fôlego não está cheio.

@export var largura: float = 44.0
@export var altura: float = 6.0

var _fracao: float = 1.0


func definir(fracao: float) -> void:
	fracao = clampf(fracao, 0.0, 1.0)
	if is_equal_approx(fracao, _fracao):
		return
	_fracao = fracao
	visible = _fracao < 0.999
	queue_redraw()


func _ready() -> void:
	visible = false


func _draw() -> void:
	var fundo := Rect2(-largura * 0.5, 0, largura, altura)
	draw_rect(fundo.grow(1.5), Color(0.05, 0.05, 0.1, 0.8))
	var cor := Color(0.4, 0.8, 1.0) if _fracao > 0.3 else Color(1.0, 0.35, 0.3)
	draw_rect(Rect2(fundo.position, Vector2(largura * _fracao, altura)), cor)
