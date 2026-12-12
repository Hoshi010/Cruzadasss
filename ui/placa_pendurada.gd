class_name PlacaPendurada
extends VBoxContainer
## Placa de madeira pendurada por duas cordas que descem do alto da tela.
## Balança devagar; ao aparecer, dá um balanço maior, como se tivesse acabado de ser pendurada.
## Coloque dentro dela a faixa do título e a placa com o conteúdo.

## Comprimento das cordas acima da placa (px). Grande o bastante para sair da tela.
@export var comprimento_corda: float = 1400.0
## Onde as cordas prendem, em fração da largura (esquerda, direita).
@export var posicoes_corda: Vector2 = Vector2(0.2, 0.8)
## Balanço parado, em graus.
@export var balanco_graus: float = 0.4
## Balanço extra quando a placa aparece, em graus (some em ~1,5 s).
@export var impulso_graus: float = 2.0
## Idas e voltas por segundo.
@export var velocidade_balanco: float = 0.4

var _tempo: float = 0.0
var _impulso: float = 0.0


func _ready() -> void:
	offset_transform_enabled = true
	resized.connect(queue_redraw)
	visibility_changed.connect(_ao_mudar_visibilidade)
	_ao_mudar_visibilidade()


func _process(delta: float) -> void:
	_tempo += delta
	_impulso = move_toward(_impulso, 0.0, impulso_graus * delta / 1.5)
	# Gira em volta do ponto onde as cordas se prendem, lá no alto.
	offset_transform_pivot = Vector2(size.x * 0.5, -comprimento_corda)
	offset_transform_rotation = deg_to_rad(sin(_tempo * velocidade_balanco * TAU) * (balanco_graus + _impulso))


func _ao_mudar_visibilidade() -> void:
	if not is_visible_in_tree():
		return
	_tempo = 0.0
	_impulso = impulso_graus
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)


func _draw() -> void:
	for fracao: float in [posicoes_corda.x, posicoes_corda.y]:
		var x := size.x * fracao
		_desenhar_corda(Vector2(x, -comprimento_corda), Vector2(x, 40.0))


## Corda torcida: contorno escuro, corpo claro e tracinhos diagonais.
func _desenhar_corda(de: Vector2, ate: Vector2) -> void:
	draw_line(de, ate, Color(0.17, 0.09, 0.03), 14.0)
	draw_line(de, ate, Color(0.8, 0.62, 0.36), 8.0)
	var y := de.y
	while y < ate.y - 6.0:
		draw_line(Vector2(de.x - 4.0, y), Vector2(de.x + 4.0, y + 7.0), Color(0.52, 0.36, 0.18), 2.5)
		y += 10.0
