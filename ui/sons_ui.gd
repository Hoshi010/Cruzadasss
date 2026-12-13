class_name SonsUI
extends RefCounted
## Liga os sons de menu (trocar de botão e confirmar) em todos os botões dentro de `raiz`.


static func ligar(raiz: Node) -> void:
	for no in raiz.find_children("*", "BaseButton", true, false):
		var botao := no as BaseButton
		botao.focus_entered.connect(Audio.tocar_sfx.bind(&"ui_mover", 0.0))
		botao.pressed.connect(Audio.tocar_sfx.bind(&"ui_ok", 0.0))
