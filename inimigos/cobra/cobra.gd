class_name Cobra
extends Patrulheiro
## Cobra: patrulha. Ao ver um personagem à frente, para e prepara o bote;
## depois de `tempo_preparo` pula até onde o personagem está NAQUELE momento.
##
## Estados: PATRULHA -> PREPARANDO -> BOTE (no ar) -> DESCANSO -> PATRULHA.

enum Estado { PATRULHA, PREPARANDO, BOTE, DESCANSO }

@export_group("Visão")
## Alcance à frente, em tiles.
@export var visao_tiles: float = 5.0
## Diferença de altura aceita, em tiles (para cima ou para baixo).
@export var visao_altura_tiles: float = 2.0
## Quantas vezes por segundo olha em volta.
@export var olhadas_por_segundo: float = 10.0

@export_group("Bote")
## Parar, preparar e pular: tempo total até sair do chão (s).
@export var tempo_preparo: float = 2.0
## Distância máxima do pulo, em tiles.
@export var bote_max_tiles: float = 5.0
## Altura do arco do pulo, em tiles.
@export var bote_altura_tiles: float = 1.5
## Pausa depois de cair, antes de voltar a patrulhar (s).
@export var tempo_descanso: float = 0.5

var estado: Estado = Estado.PATRULHA
var alvo: BaseJogador = null
var _tempo_estado: float = 0.0
var _tempo_olhar: float = 0.0


func _physics_process(delta: float) -> void:
	_tempo_estado += delta
	match estado:
		Estado.PATRULHA:
			_patrulhar(delta)
			_tempo_olhar -= delta
			if _tempo_olhar <= 0.0:
				_tempo_olhar = 1.0 / olhadas_por_segundo
				alvo = _procurar_alvo()
				if alvo and is_on_floor():
					_mudar(Estado.PREPARANDO)
		Estado.PREPARANDO:
			_aplicar_gravidade(delta)
			velocity.x = 0.0
			move_and_slide()
			if _tempo_estado >= tempo_preparo:
				_dar_bote()
		Estado.BOTE:
			_aplicar_gravidade(delta)
			move_and_slide()
			if is_on_floor() and _tempo_estado > 0.05:
				velocity.x = 0.0
				_mudar(Estado.DESCANSO)
		Estado.DESCANSO:
			_aplicar_gravidade(delta)
			velocity.x = 0.0
			move_and_slide()
			if _tempo_estado >= tempo_descanso:
				_mudar(Estado.PATRULHA)


const ANIMACOES := {
	Estado.PATRULHA: &"andando", Estado.PREPARANDO: &"preparando",
	Estado.BOTE: &"bote", Estado.DESCANSO: &"parado",
}


func _mudar(novo: Estado) -> void:
	estado = novo
	_tempo_estado = 0.0
	_animar(ANIMACOES[novo])


## Personagem vivo mais perto, à frente, dentro do alcance e sem parede no meio.
func _procurar_alvo() -> BaseJogador:
	var melhor: BaseJogador = null
	var melhor_dist := INF
	var olho := global_position + Vector2(0, -16)
	for j in _jogadores_vivos():
		var d := j.global_position - global_position
		if d.x * direcao <= 0.0 or absf(d.x) > visao_tiles * TAMANHO_TILE:
			continue
		if absf(d.y) > visao_altura_tiles * TAMANHO_TILE:
			continue
		if not _enxerga(olho, j.global_position + Vector2(0, -24)):
			continue
		if absf(d.x) < melhor_dist:
			melhor_dist = absf(d.x)
			melhor = j
	return melhor


## Pulo balístico até onde o alvo está agora (limitado ao alcance máximo).
func _dar_bote() -> void:
	var destino := global_position + Vector2(direcao * TAMANHO_TILE * 2.0, 0)
	if is_instance_valid(alvo) and alvo.esta_vivo():
		destino = alvo.global_position
	var dx := clampf(destino.x - global_position.x, -bote_max_tiles * TAMANHO_TILE, bote_max_tiles * TAMANHO_TILE)
	var dy := destino.y - global_position.y  # positivo = mais baixo
	if dx != 0.0:
		_virar(signi(int(signf(dx))))
	# Topo do arco: `bote_altura_tiles` acima do mais alto entre a cobra e o destino.
	var subida := bote_altura_tiles * TAMANHO_TILE + maxf(-dy, 0.0)
	var vy := -sqrt(2.0 * gravidade * subida)
	var t_subida := -vy / gravidade
	var t_descida := sqrt(2.0 * maxf(subida + dy, 1.0) / gravidade)
	velocity = Vector2(dx / (t_subida + t_descida), vy)
	_mudar(Estado.BOTE)
