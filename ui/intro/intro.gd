extends Control
## Abertura do jogo: vídeo da Colossos125 Games, com entrada e saída suaves.
## Qualquer tecla, clique ou botão do controle pula a abertura.
## Ao terminar, abre o menu inicial clareando a tela devagar.

const MENU := "res://ui/menu_principal.tscn"
## Tempo da entrada e da saída, em segundos.
@export var duracao_fade: float = 0.8

@onready var _video: VideoStreamPlayer = $Video
@onready var _veu: ColorRect = $Veu

var _saindo := false


func _ready() -> void:
	_veu.color = Color.BLACK
	_veu.modulate.a = 1.0
	_video.finished.connect(_sair)
	_video.play()
	create_tween().tween_property(_veu, "modulate:a", 0.0, duracao_fade) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# Começa a escurecer um pouco antes do fim do vídeo.
	var tempo := _video.get_stream_length() - duracao_fade
	if tempo > duracao_fade:
		get_tree().create_timer(tempo).timeout.connect(_sair)


func _unhandled_input(evento: InputEvent) -> void:
	if (evento is InputEventKey or evento is InputEventJoypadButton or evento is InputEventMouseButton) \
			and evento.is_pressed():
		get_viewport().set_input_as_handled()
		_sair()


func _sair() -> void:
	if _saindo:
		return
	_saindo = true
	var tween := create_tween().set_parallel()
	tween.tween_property(_veu, "modulate:a", 1.0, duracao_fade) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(_video, "volume_db", -40.0, duracao_fade)
	await tween.finished
	_abrir_menu()


## Troca para o menu e deixa um véu preto por cima que some devagar.
func _abrir_menu() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 100
	var veu := ColorRect.new()
	veu.color = Color.BLACK
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(veu)
	get_tree().root.add_child(camada)
	get_tree().change_scene_to_file(MENU)
	var tween := camada.create_tween()
	tween.tween_interval(0.15)
	tween.tween_property(veu, "modulate:a", 0.0, duracao_fade * 1.25) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(camada.queue_free)
