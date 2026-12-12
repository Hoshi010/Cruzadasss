class_name PosProcesso
extends CanvasLayer
## Pós-processamento da tela inteira, posto pela Fase (fica acima do jogo e abaixo
## do título, da pausa e do fade). Os números do efeito ficam no material
## (efeitos/pos_processo.gdshader); aqui só ligam e desligam.
##
## Com "Tremor e distorção" desligado nas Configurações, saem o grão, a moldura que
## treme e a aberração; a cor, a vinheta e o papel ficam.
## O cenário escolhe a cor e a vinheta do horário (usar_horario). Os raios de luz
## não são daqui: ficam no céu (cenario/raios.gdshader), atrás das montanhas.

const SHADER := preload("res://efeitos/pos_processo.gdshader")
const CAMADA := 70

## Força do grão e da moldura de lápis quando ligados.
@export var grao: float = 0.035
@export var moldura: float = 0.6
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
	material.set_shader_parameter(&"grao", grao if ligado else 0.0)
	material.set_shader_parameter(&"moldura", moldura if ligado else 0.0)


## Valores do horário (cenario.gd, POS_TEMA): nome do parâmetro do shader -> valor.
func usar_horario(valores: Dictionary) -> void:
	for chave: String in valores:
		material.set_shader_parameter(chave, valores[chave])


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
