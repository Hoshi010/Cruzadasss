class_name EfeitosUI
extends RefCounted
## Deixa os menus no traço do jogo, sem desenhar papel nem lápis na tela:
## - as letras tremem como o contorno dos personagens (ui/texto_lapis.gdshader, 12 quadros/s);
## - o item escolhido ganha um risco de grafite embaixo (ui/risco_foco.gd);
## - textos e listas aparecem em degraus de 1/12 s, no ritmo do lápis.

const MATERIAL := preload("res://ui/texto_lapis.tres")
const QUADRO := 1.0 / Lapis.FPS


## Liga a tremida das letras e o risco de foco em tudo dentro de `raiz`.
static func ligar(raiz: Node) -> void:
	for no in raiz.find_children("*", "", true, false):
		if no is Label or no is Button:
			(no as CanvasItem).material = MATERIAL
		if (no is Button or no is Range) and (no as Control).focus_mode != Control.FOCUS_NONE:
			if not no.has_node(^"RiscoFoco"):
				var risco := RiscoFoco.new()
				risco.name = "RiscoFoco"
				no.add_child(risco)


## Escreve o texto do `rotulo` letra a letra, em degraus de 1/12 s. Devolve o Tween.
static func escrever(rotulo: Label, duracao: float, atraso: float = 0.0) -> Tween:
	rotulo.visible_ratio = 0.0
	var quadros := maxi(1, roundi(duracao / QUADRO))
	var t := rotulo.create_tween()
	if atraso > 0.0:
		t.tween_interval(atraso)
	for i in quadros:
		t.tween_callback(rotulo.set.bind(&"visible_ratio", float(i + 1) / quadros))
		t.tween_interval(QUADRO)
	return t


## Mostra os filhos de `lista` um por quadro do lápis, de cima para baixo.
static func mostrar_um_por_um(lista: Control, atraso: float = 0.0) -> void:
	var t := lista.create_tween()
	if atraso > 0.0:
		t.tween_interval(atraso)
	for filho in lista.get_children():
		var item := filho as CanvasItem
		if item == null:
			continue
		item.modulate.a = 0.0
		t.tween_callback(item.set.bind(&"modulate", Color.WHITE))
		t.tween_interval(QUADRO)
