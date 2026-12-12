extends Node2D
## Menu inicial: Jogar, Configurações, Controles, Créditos e Sair.
## O fundo é o mesmo cenário das fases (pôr do sol), com a câmera andando devagar.
## A logo desce balançando ao abrir; os painéis são placas penduradas por corda.

## Velocidade da câmera passeando pelo cenário (px/s).
@export var velocidade_camera: float = 45.0
## Quanto a logo sobe e desce enquanto o menu está parado (px).
@export var flutuacao_logo: float = 8.0

@onready var _camera: Camera2D = $Camera2D
@onready var _menu: Control = %Menu
@onready var _logo: Control = %Logo
@onready var _chapeu: Control = %Chapeu
@onready var _paineis: Array = [%PainelConfiguracoes, %PainelControles, %PainelCreditos]

var _botao_que_abriu: Button
var _tempo: float = 0.0
var _altura_logo: float


func _ready() -> void:
	get_tree().paused = false
	%Jogar.pressed.connect(GameManager.carregar_fase.bind(0))
	%Configuracoes.pressed.connect(_abrir.bind(%PainelConfiguracoes, %Configuracoes))
	%Controles.pressed.connect(_abrir.bind(%PainelControles, %Controles))
	%Creditos.pressed.connect(_abrir.bind(%PainelCreditos, %Creditos))
	%Sair.pressed.connect(get_tree().quit)
	%Sair.visible = not OS.has_feature("web")  # no navegador não há janela para fechar
	for voltar in [%VoltarConfiguracoes, %VoltarControles, %VoltarCreditos]:
		voltar.pressed.connect(_fechar)
	Controles.preencher(%GradeControles)
	_altura_logo = _logo.position.y
	_entrada()
	EfeitosUI.ligar(self)
	%Jogar.grab_focus()
	SonsUI.ligar(self)  # depois do foco inicial, para não soar ao abrir


func _process(delta: float) -> void:
	_tempo += delta
	_camera.position.x += velocidade_camera * delta
	_logo.position.y = _altura_logo + sin(_tempo * 1.3) * flutuacao_logo
	_chapeu.rotation = -0.22 + sin(_tempo * 1.7) * 0.04


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"ui_cancel") and not _menu.visible:
		_fechar()
		get_viewport().set_input_as_handled()


## A logo cai do alto com um quique e as tábuas entram pela direita, uma de cada vez.
func _entrada() -> void:
	_logo.offset_transform_enabled = true
	_logo.offset_transform_position = Vector2(0, -700)
	var t := create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_property(_logo, "offset_transform_position", Vector2.ZERO, 0.9)
	var atraso := 0.25
	for botao in _menu.get_children():
		botao.offset_transform_enabled = true
		botao.offset_transform_position = Vector2(700, 0)
		var tb := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tb.tween_property(botao, "offset_transform_position", Vector2.ZERO, 0.45).set_delay(atraso)
		atraso += 0.08


func _abrir(painel: Control, botao: Button) -> void:
	_botao_que_abriu = botao
	_menu.hide()
	_logo.hide()
	painel.show()
	(painel.find_child("Voltar*", true, false) as Button).grab_focus()


func _fechar() -> void:
	for painel in _paineis:
		painel.hide()
	_menu.show()
	_logo.show()
	if _botao_que_abriu:
		_botao_que_abriu.grab_focus()
