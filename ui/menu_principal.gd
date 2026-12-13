extends Node2D
## Menu inicial: Jogar, Configurações, Controles, Créditos e Sair.
## O fundo é o mesmo cenário das fases (pôr do sol), com a câmera andando devagar
## e o mesmo pós-processamento das fases. O título se escreve sozinho ao abrir e as
## opções aparecem uma por quadro do lápis. Configurações, Controles e Créditos
## abrem por cima de um véu claro que apaga um pouco o cenário.

## Velocidade da câmera passeando pelo cenário (px/s).
@export var velocidade_camera: float = 45.0

@onready var _camera: Camera2D = $Camera2D
@onready var _menu: Control = %Menu
@onready var _logo: Control = %Logo
@onready var _veu: Control = %Veu
@onready var _paineis: Array = [%PainelConfiguracoes, %PainelControles, %PainelCreditos]

var _botao_que_abriu: Button


func _ready() -> void:
	get_tree().paused = false
	Audio.tocar_musica_nome(&"menu")
	add_child(PosProcesso.new())
	%Jogar.pressed.connect(GameManager.carregar_fase.bind(0))
	%Configuracoes.pressed.connect(_abrir.bind(%PainelConfiguracoes, %Configuracoes))
	%Controles.pressed.connect(_abrir.bind(%PainelControles, %Controles))
	%Creditos.pressed.connect(_abrir.bind(%PainelCreditos, %Creditos))
	%Sair.pressed.connect(get_tree().quit)
	%Sair.visible = not OS.has_feature("web")  # no navegador não há janela para fechar
	for voltar in [%VoltarConfiguracoes, %VoltarControles, %VoltarCreditos]:
		voltar.pressed.connect(_fechar)
	Controles.preencher(%GradeControles)
	EfeitosUI.ligar(self)
	_entrada()
	%Jogar.grab_focus()
	SonsUI.ligar(self)  # depois do foco inicial, para não soar ao abrir


func _process(delta: float) -> void:
	_camera.position.x += velocidade_camera * delta


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"ui_cancel") and not _menu.visible:
		_fechar()
		get_viewport().set_input_as_handled()


## O título se escreve, depois o subtítulo, e as opções aparecem uma a uma.
func _entrada() -> void:
	EfeitosUI.escrever(%Titulo, 0.6)
	EfeitosUI.escrever(%Subtitulo, 0.4, 0.6)
	EfeitosUI.mostrar_um_por_um(_menu, 0.5)


func _abrir(painel: Control, botao: Button) -> void:
	_botao_que_abriu = botao
	_menu.hide()
	_logo.hide()
	_veu.show()
	painel.show()
	EfeitosUI.mostrar_um_por_um(painel)
	(painel.find_child("Voltar*", true, false) as Button).grab_focus()


func _fechar() -> void:
	for painel in _paineis:
		painel.hide()
	_veu.hide()
	_menu.show()
	_logo.show()
	if _botao_que_abriu:
		_botao_que_abriu.grab_focus()
