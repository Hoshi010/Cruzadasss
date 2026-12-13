@tool
class_name AguaFunda
extends AreaTiles
## Água funda (redimensionável em tiles).
##
## - Matuto: morre quando os pés passam da superfície.
## - Capivara: nada na superfície, mergulha segurando baixo (fôlego de 30 s).
##   Levando o matuto nas costas: os dois morrem.
## - Caixa e tronco boiam. Pedra volta ao lugar onde começou.
## Quem quiser reagir à água implementa entrar_agua(agua) / sair_agua(agua).

## Ticks depois de a fase abrir em que não faz barulho (tronco que já começa na água).
const TICKS_SILENCIO := 10

var _tick_pronta: int = 0

@export var cor: Color = Color(0.2, 0.5, 0.85, 0.55):
	set(valor):
		cor = valor
		queue_redraw()


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	_tick_pronta = Engine.get_physics_frames()
	body_entered.connect(_ao_entrar)
	body_exited.connect(_ao_sair)


func _ao_entrar(corpo: Node2D) -> void:
	if Engine.get_physics_frames() - _tick_pronta > TICKS_SILENCIO:
		Audio.tocar_sfx(&"agua", 0.15)
		_espirrar(corpo, 1.0)
	if corpo.has_method(&"entrar_agua"):
		corpo.entrar_agua(self)


func _ao_sair(corpo: Node2D) -> void:
	_espirrar(corpo, 0.6)
	if corpo.has_method(&"sair_agua"):
		corpo.sair_agua(self)


## Respingo na superfície, no x de quem entrou ou saiu.
func _espirrar(corpo: Node2D, forca: float) -> void:
	if not corpo.is_inside_tree():
		return
	Particulas.respingo(get_parent(), Vector2(corpo.global_position.x, superficie_y()),
		Particulas.COR_AGUA, forca)


func _draw() -> void:
	var tamanho := tamanho_px()
	draw_rect(Rect2(Vector2.ZERO, tamanho), cor)
	draw_rect(Rect2(Vector2.ZERO, Vector2(tamanho.x, 6)), cor.lightened(0.5))
