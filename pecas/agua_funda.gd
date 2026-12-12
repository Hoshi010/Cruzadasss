@tool
class_name AguaFunda
extends AreaTiles
## Água funda (redimensionável em tiles).
##
## - Caboclo: morre quando os pés passam da superfície.
## - Capivara: nada na superfície, mergulha segurando baixo (fôlego de 30 s).
##   Levando o caboclo nas costas: os dois morrem.
## - Caixa e tronco boiam. Pedra volta ao lugar onde começou.
## Quem quiser reagir à água implementa entrar_agua(agua) / sair_agua(agua).

@export var cor: Color = Color(0.2, 0.5, 0.85, 0.55):
	set(valor):
		cor = valor
		queue_redraw()


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	body_entered.connect(_ao_entrar)
	body_exited.connect(_ao_sair)


func _ao_entrar(corpo: Node2D) -> void:
	if corpo.has_method(&"entrar_agua"):
		corpo.entrar_agua(self)


func _ao_sair(corpo: Node2D) -> void:
	if corpo.has_method(&"sair_agua"):
		corpo.sair_agua(self)


func _draw() -> void:
	var tamanho := tamanho_px()
	draw_rect(Rect2(Vector2.ZERO, tamanho), cor)
	draw_rect(Rect2(Vector2.ZERO, Vector2(tamanho.x, 6)), cor.lightened(0.5))
