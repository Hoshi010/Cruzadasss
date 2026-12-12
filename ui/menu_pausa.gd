class_name MenuPausa
extends Control
## Menu de pausa (Esc ou Start). Quem abre e fecha é o GameManager.
## Continuar, Reiniciar, Configurações, Controles e Menu inicial.
## Configurações e Controles abrem outra lista no lugar desta. O jogo fica atrás de um
## véu claro; as opções aparecem uma por quadro do lápis.

@onready var _principal: Control = %Principal
@onready var _paineis: Array = [%PainelConfiguracoes, %PainelControles]
@onready var _continuar: Button = %Continuar

var _botao_que_abriu: Button


func _ready() -> void:
	hide()
	%Continuar.pressed.connect(GameManager.continuar)
	%Reiniciar.pressed.connect(GameManager.reiniciar_fase)
	%Configuracoes.pressed.connect(_abrir.bind(%PainelConfiguracoes, %Configuracoes))
	%Controles.pressed.connect(_abrir.bind(%PainelControles, %Controles))
	%VoltarConfiguracoes.pressed.connect(_fechar_painel)
	%Voltar.pressed.connect(_fechar_painel)
	%Menu.pressed.connect(GameManager.ir_para_menu)
	Controles.preencher(%GradeControles)
	EfeitosUI.ligar(self)
	SonsUI.ligar(self)


func abrir() -> void:
	_mostrar_principal()
	show()
	EfeitosUI.mostrar_um_por_um(%Botoes)
	_continuar.grab_focus()


func fechar() -> void:
	hide()


## Esc com outra lista aberta volta para o menu de pausa em vez de despausar.
func voltar() -> bool:
	for painel in _paineis:
		if painel.visible:
			_fechar_painel()
			return true
	return false


func _abrir(painel: Control, botao: Button) -> void:
	_botao_que_abriu = botao
	_principal.hide()
	painel.show()
	EfeitosUI.mostrar_um_por_um(painel)
	(painel.find_child("Voltar*", true, false) as Button).grab_focus()


func _fechar_painel() -> void:
	_mostrar_principal()
	if _botao_que_abriu:
		_botao_que_abriu.grab_focus()


func _mostrar_principal() -> void:
	for painel in _paineis:
		painel.hide()
	_principal.show()
