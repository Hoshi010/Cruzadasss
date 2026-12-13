class_name Matuto
extends BaseJogador
## Matuto (P1): alto, chapéu de couro.
##
## - Anda e pula alto (4 tiles). Os números de pulo ficam no matuto.tscn.
## - F (p1_acao): pega a capivara ou a pedra que estiver na frente; F de novo arremessa.
##   Segurando, anda e pula normal. Arremesso: ~6 tiles no chão; pulando, sai mais longe (~8).
## - G (p1_ataque): facão. Corta mato e corda; mata inimigos (quem tiver receber_facao()).
##   Não dá para usar o facão segurando alguma coisa: arremesse primeiro.
## - Monta na capivara pulando em cima dela. Montado, não anda (ela dirige), mas usa
##   facão e pega coisas. Desce pulando. Montado segurando algo: a capivara fica travada.
## - Morre na água funda. Afunda e morre na lama. Não cabe no túnel.

@export_group("Pegar e arremessar")
## Distância dos pés do matuto até a base da carga (um pouco acima do chapéu).
@export var altura_carga: float = 142.0
## Velocidade do arremesso para a frente (x) e para cima (y negativo).
@export var velocidade_arremesso: Vector2 = Vector2(430.0, -980.0)
## Multiplica a velocidade x quando o arremesso sai no ar (alcance maior pulando).
@export var bonus_arremesso_no_ar: float = 1.05
## Espera até as mãos alcançarem a carga (quadro 3 da animação de pegar, a 12 quadros/s).
@export var atraso_pegar: float = 0.17
## Espera até os braços soltarem a carga (quadro 2 da animação de arremesso).
@export var atraso_arremesso: float = 0.08

@export_group("Facão")
## Tempo em que o golpe acerta (s).
@export var duracao_golpe: float = 0.15
## Espera até a lâmina descer (quadro 5 da animação do facão, a 14 quadros/s).
@export var atraso_golpe: float = 0.28
## Tempo mínimo entre dois golpes (s).
@export var recarga_golpe: float = 0.5

@export_group("Fraquezas")
## Quanto os pés podem passar da superfície da água antes de morrer (px).
@export var tolerancia_agua: float = 8.0
## Tempo afundando na lama antes de morrer (s).
@export var tempo_afundar_lama: float = 0.6
@export var velocidade_afundar: float = 90.0

## O que está em cima da cabeça (capivara ou objeto), ou null.
var segurando: Node2D = null
## Capivara em que está montado, ou null.
var montado_em: Node2D = null

var _na_agua: AguaFunda = null
var _afundando: bool = false
var _tick_fim_afundar: int = 0
var _tick_fim_golpe: int = NUNCA
var _tick_inicio_golpe: int = NUNCA
var _carga_a_pegar: Node2D = null
var _tick_pegar: int = NUNCA
var _tick_soltar: int = NUNCA
var _tick_proximo_golpe: int = 0
var _ja_golpeados: Array[Node] = []

@onready var alcance_pegar: Area2D = $AlcancePegar
@onready var facao: Area2D = $Facao


func _ready() -> void:
	super()
	add_to_group(&"matuto")


func _movimento_especial(delta: float) -> bool:
	if not _afundando:
		return false
	global_position.y += velocidade_afundar * delta
	if _tick >= _tick_fim_afundar:
		morrer()
	return true


func _ler_direcao() -> float:
	if montado_em != null:
		return 0.0  # montado: quem anda é a capivara
	return super()


func _antes_do_movimento(_delta: float) -> void:
	_posicionar_areas()
	if controle_ativo:
		if Input.is_action_just_pressed(_acao_acao) and _carga_a_pegar == null and _tick_soltar == NUNCA:
			if segurando != null:
				_arremessar()
			else:
				_tentar_pegar()
		if Input.is_action_just_pressed(acao(&"ataque")) and segurando == null:
			_golpear()  # com algo na mão, o facão fica na bainha
	if _tick_inicio_golpe <= _tick and _tick <= _tick_fim_golpe:
		_aplicar_golpe()
	if _carga_a_pegar != null and _tick >= _tick_pegar:
		_concluir_pegar()
	if _tick_soltar != NUNCA and _tick >= _tick_soltar:
		_soltar_carga()


func _depois_do_movimento(_delta: float) -> void:
	_atualizar_montaria()
	_posicionar_carga()
	if _na_agua != null:
		_checar_afogamento()


## Na água: morre ao passar os pés da superfície. Montado na capivara (que afunda com
## ele), só morre quando ficar todo submerso, e leva a capivara junto.
func _checar_afogamento() -> void:
	var superficie := _na_agua.superficie_y()
	if montado_em == null:
		if global_position.y > superficie + tolerancia_agua:
			morrer()
		return
	if global_position.y - altura_corpo() > superficie:
		var capivara := montado_em as BaseJogador
		morrer()
		if capivara:
			capivara.morrer()


# --- Montar na capivara -------------------------------------------------------

func _atualizar_montaria() -> void:
	var nova: Node2D = null
	if is_on_floor():
		for i in get_slide_collision_count():
			var outro := get_slide_collision(i).get_collider() as Node
			if outro and outro.is_in_group(&"costas"):
				nova = outro.get_parent()
				break
	if nova == montado_em:
		return
	if montado_em != null:
		montado_em.definir_cavaleiro(null)
	montado_em = nova
	if montado_em != null:
		montado_em.definir_cavaleiro(self)


# --- Pegar e arremessar ---------------------------------------------------------

func _tentar_pegar() -> void:
	var melhor: Node2D = null
	var menor_distancia := INF
	for corpo in alcance_pegar.get_overlapping_bodies():
		if corpo == montado_em or not corpo.is_in_group(&"carregavel"):
			continue
		if not corpo.pode_ser_pego(self):
			continue
		var distancia := global_position.distance_squared_to(corpo.global_position)
		if distancia < menor_distancia:
			menor_distancia = distancia
			melhor = corpo
	if melhor != null:
		tocar_acao(&"pegar")
		_carga_a_pegar = melhor
		_tick_pegar = _tick + roundi(atraso_pegar * Engine.physics_ticks_per_second)


func _concluir_pegar() -> void:
	var carga := _carga_a_pegar
	_carga_a_pegar = null
	_tick_pegar = NUNCA
	if not is_instance_valid(carga) or not carga.pode_ser_pego(self):
		return
	Audio.tocar_sfx(&"pegar")
	segurando = carga
	carga.ser_pego(self)
	_posicionar_carga()


func _arremessar() -> void:
	tocar_acao(&"arremesso")
	_tick_soltar = _tick + roundi(atraso_arremesso * Engine.physics_ticks_per_second)


func _soltar_carga() -> void:
	_tick_soltar = NUNCA
	if segurando == null:
		return
	Audio.tocar_sfx(&"arremesso")
	var velocidade := velocidade_arremesso
	velocidade.x *= direcao_olhar
	if not is_on_floor():
		velocidade.x *= bonus_arremesso_no_ar
	var carga := segurando
	segurando = null
	carga.ser_lancado(velocidade)


func _posicionar_carga() -> void:
	if segurando != null:
		segurando.seguir_carregador(global_position + Vector2(0, -altura_carga))


# --- Facão ----------------------------------------------------------------------

func _golpear() -> void:
	if _tick < _tick_proximo_golpe:
		return
	tocar_acao(&"facao")
	Audio.tocar_sfx(&"facao", 0.12)
	var taxa := float(Engine.physics_ticks_per_second)
	_tick_inicio_golpe = _tick + roundi(atraso_golpe * taxa)
	_tick_fim_golpe = _tick_inicio_golpe + roundi(duracao_golpe * taxa)
	_tick_proximo_golpe = _tick + roundi(recarga_golpe * taxa)
	_ja_golpeados.clear()


func _aplicar_golpe() -> void:
	# Consulta direta (mesmo tick, pega corpos parados e áreas) usando a forma da área "Facao".
	var forma := facao.get_node("Colisao") as CollisionShape2D
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = forma.shape
	consulta.transform = forma.global_transform
	consulta.collision_mask = facao.collision_mask
	consulta.collide_with_areas = true
	consulta.collide_with_bodies = true
	consulta.exclude = [get_rid()]
	for resultado in get_world_2d().direct_space_state.intersect_shape(consulta, 16):
		var alvo := resultado["collider"] as Node
		if alvo == null or _ja_golpeados.has(alvo) or not alvo.has_method(&"receber_facao"):
			continue
		_ja_golpeados.append(alvo)
		alvo.receber_facao(self)
		var ponto := (alvo as Node2D).global_position if alvo is Node2D else facao.global_position
		Particulas.faiscas(get_parent(), ponto.lerp(facao.global_position + Vector2(0, -60), 0.5),
			Vector2(direcao_olhar, -0.4))
		Impacto.golpe(0.35)


## As áreas de pegar e do facão ficam na frente; não usam escala negativa (a física não gosta).
func _posicionar_areas() -> void:
	alcance_pegar.position.x = 34.0 * direcao_olhar
	facao.position.x = 50.0 * direcao_olhar


# --- Água e lama ----------------------------------------------------------------

func entrar_agua(agua: AguaFunda) -> void:
	_na_agua = agua


func sair_agua(agua: AguaFunda) -> void:
	if _na_agua == agua:
		_na_agua = null


func entrar_lama(_lama: Lama) -> void:
	if _afundando or not esta_vivo():
		return
	_afundando = true
	controle_ativo = false
	velocity = Vector2.ZERO
	_tick_fim_afundar = _tick + roundi(tempo_afundar_lama * Engine.physics_ticks_per_second)
	mudar_estado(&"afundando")


func _pode_abaixar() -> bool:
	return segurando == null and montado_em == null


func _nome_animacao() -> StringName:
	if estado == ESTADO_MORTO or estado == &"afundando":
		return estado
	if montado_em != null:
		return &"montado"
	if segurando != null:
		if estado == ESTADO_ANDANDO:
			return &"andando_segurando"
		if estado == ESTADO_PARADO:
			return &"segurando"
	return estado
