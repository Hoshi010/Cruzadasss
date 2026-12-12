class_name TituloFase
extends Control
## "Fase X" (e o nome da fase, se tiver) que aparece por um instante quando a fase começa.
## Escreve-se letra a letra e some em degraus, no ritmo do lápis (12 quadros/s).

## Quanto tempo o título fica parado na tela (s), sem contar o aparecer e o sumir.
@export var tempo_na_tela: float = 1.4

@onready var _numero: Label = $Coluna/Numero
@onready var _nome: Label = $Coluna/Nome

var _tween: Tween


func _ready() -> void:
	modulate.a = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EfeitosUI.ligar(self)


func mostrar(numero: int, nome: String = "") -> void:
	_numero.text = "Fase %d" % numero
	_nome.text = nome
	_nome.visible = not nome.is_empty()
	if _tween:
		_tween.kill()
	modulate.a = 1.0
	EfeitosUI.escrever(_numero, 0.4)
	if _nome.visible:
		EfeitosUI.escrever(_nome, 0.5, 0.4)
	_tween = create_tween()
	_tween.tween_interval(0.9 + tempo_na_tela)
	for alfa in [0.6, 0.25, 0.0]:  # some em três quadros do lápis
		_tween.tween_property(self, "modulate:a", alfa, 0.0)
		_tween.tween_interval(EfeitosUI.QUADRO)


func esconder() -> void:
	if _tween:
		_tween.kill()
	modulate.a = 0.0
