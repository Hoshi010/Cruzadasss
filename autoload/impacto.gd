extends Node
## Impacto dos golpes: tremor de tela, congelada rápida (hit-stop) e lampejo de cor.
##
##   Impacto.golpe(0.6)       # inimigo derrotado
##   Impacto.tremer(0.3)      # só tremer (0 a 1)
##   Impacto.congelar(0.06)   # para o jogo por um instante (segundos reais)
##
## Tremor e lampejo respeitam a opção "Tremor e distorção" das Configurações.

## Deslocamento máximo da câmera no tremor mais forte (px).
@export var tremor_max_px: float = 22.0
## Quanto do tremor some por segundo.
@export var tremor_queda: float = 2.2

var _trauma: float = 0.0
var _tempo: float = 0.0
var _fim_congelar_ms: int = 0
var _camera: Camera2D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Eventos.fase_iniciada.connect(func(_i: int) -> void: parar())


## Combinação para golpes: treme, congela e dá o lampejo. forca de 0 a 1.
func golpe(forca: float) -> void:
	tremer(forca * 0.6)
	congelar(0.03 + 0.06 * forca)
	for pos in get_tree().get_nodes_in_group(&"pos_processo"):
		pos.lampejo(forca)


func tremer(forca: float) -> void:
	if not Preferencias.efeitos_tela:
		return
	_trauma = clampf(maxf(_trauma, forca), 0.0, 1.0)


func congelar(segundos: float) -> void:
	_fim_congelar_ms = maxi(_fim_congelar_ms, Time.get_ticks_msec() + roundi(segundos * 1000.0))
	Engine.time_scale = 0.05


## Volta tudo ao normal (troca de fase, menu).
func parar() -> void:
	_trauma = 0.0
	_fim_congelar_ms = 0
	Engine.time_scale = 1.0
	_aplicar_offset(Vector2.ZERO)


func _process(_delta: float) -> void:
	# Usa o relógio real: o delta fica minúsculo enquanto o jogo está congelado.
	var agora := Time.get_ticks_msec()
	if _fim_congelar_ms > 0 and agora >= _fim_congelar_ms:
		_fim_congelar_ms = 0
		Engine.time_scale = 1.0
	if _trauma <= 0.0:
		return
	var dt := get_process_delta_time() / maxf(Engine.time_scale, 0.001)
	_tempo += dt
	_trauma = maxf(_trauma - tremor_queda * dt, 0.0)
	var forca := _trauma * _trauma * tremor_max_px
	var desvio := Vector2(sin(_tempo * 53.0) + sin(_tempo * 31.7) * 0.5,
		cos(_tempo * 47.0) + sin(_tempo * 23.3 + 1.3) * 0.5) * forca / 1.5
	_aplicar_offset(desvio)


func _aplicar_offset(desvio: Vector2) -> void:
	if not is_instance_valid(_camera) or not _camera.is_inside_tree():
		_camera = get_viewport().get_camera_2d()
	if _camera:
		_camera.offset = desvio
