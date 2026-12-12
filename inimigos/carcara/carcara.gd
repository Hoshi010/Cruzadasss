class_name Carcara
extends Inimigo
## Carcará: atravessa a tela UMA vez voando reto no sentido de `direcao`.
## Ao passar por cima de um personagem, para, dá um aviso curto (sobe um pouco e pisca)
## e mergulha onde ele estava. Acertando ou errando, segue no mesmo sentido, sobe de
## volta e some ao sair da tela. Só tenta atacar uma vez por passada.
## Origem no CENTRO do pássaro. Não sofre gravidade.
##
## Estados: ESPERANDO -> VOANDO -> AVISO -> MERGULHO -> SAINDO -> (some)
## Posicione-o fora da tela, no sentido de onde ele deve vir.

enum Estado { ESPERANDO, VOANDO, AVISO, MERGULHO, SAINDO }

@export_group("Passada")
## Começa a voar quando um personagem chega a esta distância horizontal (tiles).
@export var distancia_ativar_tiles: float = 16.0
@export var velocidade_voo: float = 256.0
## Some quando fica mais longe que isto de todos os personagens (tiles), já depois do ataque.
@export var distancia_sumir_tiles: float = 18.0

@export_group("Ataque")
## Largura da faixa embaixo dele que dispara o ataque, em tiles (para cada lado).
@export var faixa_tiles: float = 1.0
## Até quantos tiles abaixo enxerga.
@export var alcance_baixo_tiles: float = 8.0
## Duração do aviso antes do mergulho (s).
@export var tempo_aviso: float = 0.4
@export var velocidade_mergulho: float = 640.0
## Velocidade da subida depois do mergulho (px/s). Sobe quase na vertical e depois segue em frente.
@export var velocidade_subida: float = 320.0
## Balanço vertical enquanto voa (px).
@export var balanco: float = 6.0

var estado: Estado = Estado.ESPERANDO
var _altura_voo: float
var _mira: Vector2
var _tempo: float = 0.0
var _tempo_estado: float = 0.0


func _ready() -> void:
	super._ready()
	_animar(&"voando")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_altura_voo = global_position.y


func _physics_process(delta: float) -> void:
	_tempo += delta
	_tempo_estado += delta
	match estado:
		Estado.ESPERANDO:
			if _distancia_jogador_mais_perto() <= distancia_ativar_tiles * TAMANHO_TILE:
				_mudar(Estado.VOANDO)
		Estado.VOANDO:
			var alvo_y := _altura_voo + sin(_tempo * 3.0) * balanco
			velocity = Vector2(direcao * velocidade_voo, (alvo_y - global_position.y) * 6.0)
			move_and_slide()
			if _passou_de_todos():
				queue_free()  # atravessou sem achar ninguém embaixo
				return
			var alvo := _procurar_alvo()
			if alvo:
				_mira = alvo.global_position + Vector2(0, -24)
				_mudar(Estado.AVISO)
		Estado.AVISO:
			# Para, sobe um pouco e pisca: o jogador vê que vem o mergulho.
			velocity = Vector2(0, -40.0)
			move_and_slide()
			if visual:
				visual.modulate = Color(1.6, 0.6, 0.6) if int(_tempo_estado * 12.0) % 2 == 0 else Color.WHITE
			if _tempo_estado >= tempo_aviso:
				if visual:
					visual.modulate = Color.WHITE
				_mudar(Estado.MERGULHO)
		Estado.MERGULHO:
			var falta := _mira - global_position
			if falta.length() <= velocidade_mergulho * delta:
				global_position = _mira
				_mudar(Estado.SAINDO)
			else:
				velocity = falta.normalized() * velocidade_mergulho
				move_and_slide()
				if get_slide_collision_count() > 0:
					_mudar(Estado.SAINDO)  # bateu no chão ou na parede
		Estado.SAINDO:
			# Sobe quase na vertical primeiro, para não pegar quem está do lado do mergulho.
			var falta_subir := global_position.y - _altura_voo
			var sobe := -minf(velocidade_subida, maxf(falta_subir * 4.0, 0.0))
			var fator_x := 0.25 if falta_subir > 96.0 else 1.0
			velocity = Vector2(direcao * velocidade_voo * fator_x, sobe)
			move_and_slide()
			if _passou_de_todos():
				queue_free()


const ANIMACOES := {
	Estado.ESPERANDO: &"voando", Estado.VOANDO: &"voando", Estado.AVISO: &"aviso",
	Estado.MERGULHO: &"mergulho", Estado.SAINDO: &"voando",
}


func _mudar(novo: Estado) -> void:
	estado = novo
	_tempo_estado = 0.0
	_animar(ANIMACOES[novo])


func _distancia_jogador_mais_perto() -> float:
	var menor := INF
	for j in _jogadores_vivos():
		menor = minf(menor, absf(j.global_position.x - global_position.x))
	return menor


## Já deixou todos os personagens para trás e está longe o bastante para estar fora da tela.
func _passou_de_todos() -> bool:
	for j in _jogadores_vivos():
		if signf(j.global_position.x - global_position.x) == float(direcao):
			return false  # ainda tem alguém à frente
	return _distancia_jogador_mais_perto() > distancia_sumir_tiles * TAMANHO_TILE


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
