class_name Carcara
extends Inimigo
## Carcará: paira no alto. Quando um personagem passa embaixo, trava a mira onde
## ele está e mergulha em linha reta até lá; depois volta para a altura de origem.
## Origem no CENTRO do pássaro. Não sofre gravidade.
##
## Estados: PAIRANDO -> MERGULHO -> VOLTANDO -> PAIRANDO.

enum Estado { PAIRANDO, MERGULHO, VOLTANDO }

@export_group("Detecção")
## Largura da faixa embaixo dele que dispara o mergulho, em tiles (para cada lado).
@export var faixa_tiles: float = 2.0
## Até quantos tiles abaixo enxerga.
@export var alcance_baixo_tiles: float = 8.0

@export_group("Voo")
@export var velocidade_mergulho: float = 640.0
@export var velocidade_volta: float = 256.0
## Espera pairando antes de poder mergulhar de novo (s).
@export var recarga: float = 1.0
## Balanço vertical enquanto paira (px).
@export var balanco: float = 6.0

var estado: Estado = Estado.PAIRANDO
var _origem: Vector2
var _mira: Vector2
var _tempo: float = 0.0
var _recarga_restante: float = 0.0


func _ready() -> void:
	super._ready()
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_origem = global_position


func _physics_process(delta: float) -> void:
	_tempo += delta
	match estado:
		Estado.PAIRANDO:
			_recarga_restante -= delta
			var alvo_y := _origem.y + sin(_tempo * 3.0) * balanco
			velocity = Vector2(0, (alvo_y - global_position.y) * 6.0)
			move_and_slide()
			if _recarga_restante <= 0.0:
				var alvo := _procurar_alvo()
				if alvo:
					_mira = alvo.global_position + Vector2(0, -24)
					_virar(signi(int(signf(_mira.x - global_position.x))) if _mira.x != global_position.x else direcao)
					estado = Estado.MERGULHO
		Estado.MERGULHO:
			if _voar_ate(_mira, velocidade_mergulho, delta):
				estado = Estado.VOLTANDO
		Estado.VOLTANDO:
			if _voar_ate(_origem, velocidade_volta, delta):
				global_position = _origem
				_recarga_restante = recarga
				estado = Estado.PAIRANDO


## Move em linha reta; true quando chegou ou bateu no mundo.
func _voar_ate(ponto: Vector2, velocidade: float, delta: float) -> bool:
	var falta := ponto - global_position
	if falta.length() <= velocidade * delta:
		velocity = Vector2.ZERO
		global_position = ponto
		return true
	velocity = falta.normalized() * velocidade
	move_and_slide()
	return get_slide_collision_count() > 0 and estado == Estado.MERGULHO


func _procurar_alvo() -> BaseJogador:
	for j in _jogadores_vivos():
		var d := j.global_position - global_position
		if d.y <= 0.0 or d.y > alcance_baixo_tiles * TAMANHO_TILE:
			continue
		if absf(d.x) > faixa_tiles * TAMANHO_TILE:
			continue
		if _enxerga(global_position, j.global_position + Vector2(0, -24)):
			return j
	return null
