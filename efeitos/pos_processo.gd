class_name PosProcesso
extends CanvasLayer
## Pós-processamento da tela inteira, posto pela Fase (fica acima do jogo e abaixo
## do título, da pausa e do fade). Os números do efeito ficam no material
## (efeitos/pos_processo.gdshader); aqui só ligam e desligam.
##
## Com "Tremor e distorção" desligado nas Configurações, saem a ondulação de calor,
## o grão e a aberração; a cor e a vinheta ficam.

const SHADER := preload("res://efeitos/pos_processo.gdshader")
const CAMADA := 70

## Força da ondulação de calor e do grão quando ligados.
@export var calor: float = 0.0016
@export var grao: float = 0.035
## Aberração cromática no golpe mais forte.
@export var aberracao_golpe: float = 0.012

var material: ShaderMaterial
var _tela: ColorRect
var _tween: Tween


func _ready() -> void:
	layer = CAMADA
	add_to_group(&"pos_processo")
	material = ShaderMaterial.new()
	material.shader = SHADER
	_tela = ColorRect.new()
	_tela.name = "Tela"
	_tela.material = material
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_tela)
	atualizar_preferencias()


## Lê de novo a opção das Configurações.
func atualizar_preferencias() -> void:
	var ligado := Preferencias.efeitos_tela
	material.set_shader_parameter(&"calor", calor if ligado else 0.0)
	material.set_shader_parameter(&"grao", grao if ligado else 0.0)


## Clarão e separação de cores que somem rápido. forca de 0 a 1.
func lampejo(forca: float) -> void:
	if _tween:
		_tween.kill()
	var ligado := Preferencias.efeitos_tela
	material.set_shader_parameter(&"aberracao", aberracao_golpe * forca if ligado else 0.0)
	material.set_shader_parameter(&"lampejo", 0.6 * forca if ligado else 0.0)
	_tween = create_tween().set_ignore_time_scale(true)
	_tween.set_parallel(true)
	_tween.tween_method(func(v: float) -> void: material.set_shader_parameter(&"aberracao", v),
		aberracao_golpe * forca if ligado else 0.0, 0.0, 0.25)
	_tween.tween_method(func(v: float) -> void: material.set_shader_parameter(&"lampejo", v),
		0.6 * forca if ligado else 0.0, 0.0, 0.12)
