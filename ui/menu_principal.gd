extends Node2D
## Menu inicial: Jogar, Controles, Créditos e Sair.
## O fundo é o mesmo cenário das fases, com a câmera andando devagar.

## Velocidade da câmera passeando pelo cenário (px/s).
@export var velocidade_camera: float = 45.0

@onready var _camera: Camera2D = $Camera2D
@onready var _menu: Control = %Menu
@onready var _paineis: Array = [%PainelControles, %PainelCreditos]

var _botao_que_abriu: Button


func _ready() -> void:
	get_tree().paused = false
	%Jogar.pressed.connect(GameManager.carregar_fase.bind(0))
	%Controles.pressed.connect(_abrir.bind(%PainelControles, %Controles))
	%Creditos.pressed.connect(_abrir.bind(%PainelCreditos, %Creditos))
	%Sair.pressed.connect(get_tree().quit)
	%Sair.visible = not OS.has_feature("web")  # no navegador não há janela para fechar
	for voltar in [%VoltarControles, %VoltarCreditos]:
		voltar.pressed.connect(_fechar)
	Controles.preencher(%GradeControles)
	%Jogar.grab_focus()
	SonsUI.ligar(self)  # depois do foco inicial, para não soar ao abrir


func _process(delta: float) -> void:
	_camera.position.x += velocidade_camera * delta


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"ui_cancel") and not _menu.visible:
		_fechar()
		get_viewport().set_input_as_handled()


func _abrir(painel: Control, botao: Button) -> void:
	_botao_que_abriu = botao
	_menu.hide()
	painel.show()
	(painel.find_child("Voltar*", true, false) as Button).grab_focus()


func _fechar() -> void:
	for painel in _paineis:
		painel.hide()
	_menu.show()
	if _botao_que_abriu:
		_botao_que_abriu.grab_focus()
