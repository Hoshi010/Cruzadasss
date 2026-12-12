class_name EfeitosUI
extends RefCounted
## Pequeno movimento dos botões de menu: a tábua escolhida cresce um pouco, com um quique.

## Quanto a tábua escolhida cresce.
const ESCALA_FOCO := Vector2(1.06, 1.06)


static func ligar(raiz: Node) -> void:
	for no in raiz.find_children("*", "Button", true, false):
		var botao := no as Button
		botao.offset_transform_enabled = true
		botao.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
		botao.focus_entered.connect(_animar.bind(botao, true))
		botao.focus_exited.connect(_animar.bind(botao, false))


static func _animar(botao: Button, focado: bool) -> void:
	var t := botao.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(botao, "offset_transform_scale", ESCALA_FOCO if focado else Vector2.ONE, 0.16)
