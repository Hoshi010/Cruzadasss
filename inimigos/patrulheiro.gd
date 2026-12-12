class_name Patrulheiro
extends Inimigo
## Inimigo que anda no chão indo e voltando: vira na parede e na beira da plataforma.
## Base da cobra e do escorpião.

@export var velocidade_patrulha: float = 96.0
@export var gravidade: float = 2500.0
@export var queda_maxima: float = 1280.0
## Quantos px à frente olha se ainda tem chão (metade do comprimento costuma servir).
@export var olhar_beira: float = 20.0


func _patrulhar(delta: float) -> void:
	_aplicar_gravidade(delta)
	if is_on_floor() and (is_on_wall() or not _tem_chao_a_frente(olhar_beira)):
		_virar(-direcao)
	velocity.x = direcao * velocidade_patrulha
	move_and_slide()


func _aplicar_gravidade(delta: float) -> void:
	velocity.y = minf(velocity.y + gravidade * delta, queda_maxima)
