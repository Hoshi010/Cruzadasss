@tool
class_name Porteira
extends AnimatableBody2D
## Porteira que sobe quando um botão com o mesmo `id` está apertado.
##
## Canto superior esquerdo na posição do nó; tamanho em tiles. Abre deslizando para
## cima a própria altura. Com vários botões de mesmo id, abre se QUALQUER um estiver apertado.

const TAMANHO_TILE := 64

@export var id: StringName = &"a"
@export var tamanho_tiles: Vector2i = Vector2i(1, 3):
	set(valor):
		tamanho_tiles = Vector2i(maxi(valor.x, 1), maxi(valor.y, 1))
		_atualizar()
## Segundos para abrir ou fechar.
@export var tempo_movimento: float = 0.4

var aberta: bool = false
var _forma: CollisionShape2D
var _posicao_fechada: Vector2
var _botoes_ativos: Array[Node] = []
var _tween: Tween


func _ready() -> void:
	sync_to_physics = false
	_atualizar()
	if Engine.is_editor_hint():
		return
	_posicao_fechada = position
	Eventos.botao_mudou.connect(_ao_mudar_botao)


func _ao_mudar_botao(id_botao: StringName, ativo: bool, botao: Node) -> void:
	if id_botao != id:
		return
	if ativo and not _botoes_ativos.has(botao):
		_botoes_ativos.append(botao)
	elif not ativo:
		_botoes_ativos.erase(botao)
	var deve_abrir := not _botoes_ativos.is_empty()
	if deve_abrir != aberta:
		aberta = deve_abrir
		_mover()


func _mover() -> void:
	if _tween:
		_tween.kill()
	var alvo := _posicao_fechada
	if aberta:
		alvo += Vector2(0, -tamanho_tiles.y * TAMANHO_TILE)
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, "position", alvo, tempo_movimento) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _atualizar() -> void:
	if not is_inside_tree():
		return
	if _forma == null:
		_forma = CollisionShape2D.new()
		_forma.shape = RectangleShape2D.new()
		add_child(_forma, false, Node.INTERNAL_MODE_FRONT)
	var tamanho := Vector2(tamanho_tiles * TAMANHO_TILE)
	(_forma.shape as RectangleShape2D).size = tamanho
	_forma.position = tamanho * 0.5
	queue_redraw()


func _draw() -> void:
	var tamanho := Vector2(tamanho_tiles * TAMANHO_TILE)
	draw_rect(Rect2(Vector2.ZERO, tamanho), Color(0.4, 0.26, 0.14))
	var ripa := Color(0.55, 0.38, 0.2)
	for i in range(tamanho_tiles.y * 2):
		draw_rect(Rect2(4, i * 32 + 4, tamanho.x - 8, 20), ripa)
	draw_line(Vector2(4, 4), Vector2(tamanho.x - 4, tamanho.y - 4), ripa.darkened(0.3), 4.0)
