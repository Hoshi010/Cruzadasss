class_name Espinho
extends Area2D
## Espinho disparado pelo cacto atirador. Voa reto; some ao bater no mundo ou num
## objeto (caixa, tronco e pedra protegem!). Encostar num personagem = morte.

var velocidade: Vector2 = Vector2.ZERO
var alcance: float = 640.0
var _percorrido: float = 0.0


func _ready() -> void:
	add_to_group(&"projeteis")
	body_entered.connect(_ao_tocar)
	rotation = velocidade.angle()


func _physics_process(delta: float) -> void:
	var passo := velocidade * delta
	position += passo
	_percorrido += passo.length()
	if _percorrido >= alcance:
		queue_free()


func _ao_tocar(corpo: Node) -> void:
	if corpo is BaseJogador:
		(corpo as BaseJogador).morrer()
	queue_free()  # mundo, objeto ou personagem: o espinho acaba aqui


func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(12, 0), Vector2(-10, -4), Vector2(-10, 4)]), Color(0.95, 0.92, 0.75))
