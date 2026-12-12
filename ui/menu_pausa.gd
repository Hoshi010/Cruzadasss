class_name MenuPausa
extends Control
## Menu de pausa (Esc ou Start). Quem abre e fecha é o GameManager.
## Continuar, Reiniciar, Controles e Menu.

@onready var _principal: Control = %Principal
@onready var _painel_controles: Control = %PainelControles
@onready var _continuar: Button = %Continuar


func _ready() -> void:
	hide()
	%Continuar.pressed.connect(GameManager.continuar)
	%Reiniciar.pressed.connect(GameManager.reiniciar_fase)
	%Controles.pressed.connect(_mostrar_controles.bind(true))
	%Voltar.pressed.connect(_mostrar_controles.bind(false))
	%Menu.pressed.connect(GameManager.ir_para_menu)
	Controles.preencher(%GradeControles)
	SonsUI.ligar(self)


func abrir() -> void:
	_mostrar_controles(false)
	show()
	_continuar.grab_focus()


func fechar() -> void:
	hide()


## Esc com a tabela de controles aberta volta para o menu de pausa em vez de despausar.
func voltar() -> bool:
	if _painel_controles.visible:
		_mostrar_controles(false)
		return true
	return false


func _mostrar_controles(mostrar: bool) -> void:
	_principal.visible = not mostrar
	_painel_controles.visible = mostrar
	if mostrar:
		%Voltar.grab_focus()
	elif visible:
		%Controles.grab_focus()
