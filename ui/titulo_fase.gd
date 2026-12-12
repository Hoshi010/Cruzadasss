class_name TituloFase
extends Control
## "Fase X" (e o nome da fase, se tiver) que aparece por um instante quando a fase começa.

## Quanto tempo o título fica parado na tela (s), sem contar o aparecer e o sumir.
@export var tempo_na_tela: float = 1.4

@onready var _numero: Label = $Coluna/Numero
@onready var _nome: Label = $Coluna/Nome

var _tween: Tween


func _ready() -> void:
	modulate.a = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func mostrar(numero: int, nome: String = "") -> void:
	_numero.text = "Fase %d" % numero
	_nome.text = nome
	_nome.visible = not nome.is_empty()
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.3)
	_tween.tween_interval(tempo_na_tela)
	_tween.tween_property(self, "modulate:a", 0.0, 0.5)


func esconder() -> void:
	if _tween:
		_tween.kill()
	modulate.a = 0.0
