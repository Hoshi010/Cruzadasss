extends Node2D
## Tela de fim: agradecimento e créditos completos sobre o cenário do sertão a lápis.
## R (reiniciar) recomeça da primeira fase e Esc (pausar) volta ao menu inicial.

@export var velocidade_camera: float = 35.0

@onready var _camera: Camera2D = $Camera2D


func _ready() -> void:
	get_tree().paused = false
	Audio.tocar_musica_nome(&"menu")
	add_child(PosProcesso.new())
	%JogarDeNovo.pressed.connect(GameManager.carregar_fase.bind(0))
	%MenuInicial.pressed.connect(GameManager.ir_para_menu)
	EfeitosUI.ligar(self)
	EfeitosUI.escrever(%Titulo, 0.7)
	EfeitosUI.mostrar_um_por_um(%Coluna, 0.4)
	%JogarDeNovo.grab_focus()
	SonsUI.ligar(self)


func _process(delta: float) -> void:
	_camera.position.x += velocidade_camera * delta
