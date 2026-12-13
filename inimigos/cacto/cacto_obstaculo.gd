@tool
class_name CactoObstaculo
extends Area2D
## Cacto obstáculo: parado, não morre (nem com o facão). Encostar = morte.
## Origem nos pés, no centro; tamanho em tiles (largura x altura).

const TAMANHO_TILE := 64.0

@export var tamanho_tiles: Vector2i = Vector2i(1, 1):
	set(valor):
		tamanho_tiles = Vector2i(maxi(valor.x, 1), maxi(valor.y, 1))
		_atualizar()

var _forma: CollisionShape2D
var _tempo: float = 0.0
var _semente: float = 0.0


func _ready() -> void:
	add_to_group(&"perigos")
	_semente = randf() * TAU
	_atualizar()
	set_process(not Engine.is_editor_hint())
	if not Engine.is_editor_hint():
		body_entered.connect(_ao_tocar)


## Balança devagar no vento quente.
func _process(delta: float) -> void:
	_tempo += delta
	queue_redraw()


func _ao_tocar(corpo: Node) -> void:
	if corpo is BaseJogador:
		(corpo as BaseJogador).morrer()


func _atualizar() -> void:
	if not is_inside_tree():
		return
	if _forma == null:
		_forma = CollisionShape2D.new()
		_forma.shape = RectangleShape2D.new()
		add_child(_forma, false, Node.INTERNAL_MODE_FRONT)
	# Um pouco menor que o desenho: encostar de raspão no canto não mata.
	var tamanho := Vector2(tamanho_tiles) * TAMANHO_TILE - Vector2(16, 8)
	(_forma.shape as RectangleShape2D).size = tamanho
	_forma.position = Vector2(0, -tamanho.y * 0.5)
	queue_redraw()


## Mandacaru: colunas com gomos, espinhos e um bracinho; contorno escuro como o resto.
func _draw() -> void:
	var largura := tamanho_tiles.x * TAMANHO_TILE
	var altura := tamanho_tiles.y * TAMANHO_TILE
	var verde := Color(0.32, 0.6, 0.32)
	var verde_escuro := Color(0.22, 0.45, 0.24)
	var espinho := Color(0.97, 0.94, 0.78)
	var contorno := Boneco.COR_CONTORNO
	for i in tamanho_tiles.x:
		var cx := -largura * 0.5 + TAMANHO_TILE * (i + 0.5)
		var balanco := sin(_tempo * 1.3 + _semente + i * 1.7) * 2.5
		var topo := Vector2(cx + balanco, -altura + 14)
		var pe := Vector2(cx, 0)
		# Bracinho para fora (coluna da esquerda para a esquerda, da direita para a direita).
		var lado := 1.0 if cx >= 0.0 else -1.0
		var braco_y := -altura * 0.55
		var cotovelo := Vector2(cx + lado * 24 + balanco * 0.6, braco_y)
		var ponta_braco := cotovelo + Vector2(balanco * 0.3, -minf(altura * 0.3, 34.0))
		for passo in 2:
			var cor := contorno if passo == 0 else verde
			var extra := 3.0 if passo == 0 else 0.0
			_tronco(pe, topo, 14.0 + extra, cor)
			if altura >= TAMANHO_TILE:
				_tronco(Vector2(cx + lado * 8, braco_y), cotovelo, 7.0 + extra, cor)
				_tronco(cotovelo, ponta_braco, 7.0 + extra, cor)
		# Gomos.
		for k in [-6.0, 0.0, 6.0]:
			draw_line(pe + Vector2(k, -4), topo + Vector2(k * 0.8, 4), verde_escuro, 2.0)
		# Espinhos.
		for k in int(altura / 16.0):
			var f := (k + 0.5) / (altura / 16.0)
			var c := pe.lerp(topo, f)
			draw_line(c + Vector2(-14, 0), c + Vector2(-21, -4), espinho, 2.0)
			draw_line(c + Vector2(14, 0), c + Vector2(21, -4), espinho, 2.0)
		if i == 0:
			draw_circle(topo + Vector2(4, -12), 5.0, contorno)
			draw_circle(topo + Vector2(4, -12), 3.5, Color(0.95, 0.45, 0.6))


func _tronco(a: Vector2, b: Vector2, raio: float, cor: Color) -> void:
	draw_line(a, b, cor, raio * 2.0)
	draw_circle(a, raio, cor)
	draw_circle(b, raio, cor)
