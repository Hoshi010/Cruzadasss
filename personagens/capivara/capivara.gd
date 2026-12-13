class_name Capivara
extends BaseJogador
## Capivara (P2): baixa e larga.
##
## - Anda e pula baixo (2 tiles). Os números de pulo ficam no capivara.tscn.
## - Costas (nó "Costas"): plataforma só por cima. O matuto monta pulando em cima.
##   Com ele nas costas: anda a 70%, NÃO pula; se ele estiver segurando algo, ela não anda.
##   Na água com o matuto nas costas ela afunda devagar; quando ele fica todo
##   submerso, os dois morrem. Dá tempo de ele pular fora antes.
## - Água funda: nada na superfície, mergulha segurando baixo. Fôlego de 30 s
##   (barrinha acima dela); acabou, morre. Pula para sair da água.
## - Anda normal na lama. Cabe no túnel. Empurra caixa e tronco andando contra eles.
## - Pode ser pega e arremessada pelo matuto: voa sem controle até cair (no mínimo 0,5 s).

@export_group("Costas")
## Fração da velocidade com o matuto nas costas.
@export_range(0.0, 1.0) var fator_com_cavaleiro: float = 0.7

@export_group("Empurrar")
## Velocidade máxima empurrando caixa ou tronco (px/s).
@export var velocidade_empurrar: float = 192.0

@export_group("Água")
## Fração da velocidade de andar ao nadar.
@export_range(0.1, 1.0) var fator_nado: float = 0.75
@export var velocidade_mergulho: float = 220.0
## Velocidade com que afunda levando o matuto nas costas (px/s).
@export var velocidade_afundar_com_cavaleiro: float = 70.0
## Profundidade dos pés ao boiar (px abaixo da superfície).
@export var profundidade_boia: float = 30.0
## Segundos de fôlego embaixo d'água.
@export var folego_max: float = 30.0
## Segundos de fôlego recuperados por segundo fora d'água.
@export var recarga_folego: float = 10.0

@export_group("Arremessada")
## Tempo mínimo sem controle depois de ser arremessada (s).
@export var tempo_sem_controle: float = 0.5
## Gravidade enquanto voa arremessada (a mesma dos objetos, para o alcance bater).
@export var gravidade_arremesso: float = 2500.0

const ALTURA_CABECA := 52.0
const CAMADA_COSTAS := 1 << 11

## Matuto montado nas costas, ou null.
var cavaleiro: Node2D = null
var folego: float
## Encostada empurrando caixa ou tronco neste tick (o desenho abaixa a cabeça).
var empurrando: bool = false
var _na_agua: AguaFunda = null
var _carregada_por: Node2D = null
var _arremessada: bool = false
var _tick_controle_volta: int = 0
var _camada_original: int
var _mascara_original: int

@onready var costas: AnimatableBody2D = $Costas
@onready var barra_folego: Node2D = $BarraFolego


func _ready() -> void:
	super()
	som_pulo = &"pulo_capivara"
	add_to_group(&"capivara")
	add_to_group(&"carregavel")
	costas.add_to_group(&"costas")
	folego = folego_max
	_camada_original = collision_layer
	_mascara_original = collision_mask


func definir_cavaleiro(novo: Node2D) -> void:
	cavaleiro = novo


func esta_na_agua() -> bool:
	return _na_agua != null


func esta_arremessada() -> bool:
	return _arremessada


## Cabeça embaixo da superfície da água.
func submersa() -> bool:
	return _na_agua != null and global_position.y - ALTURA_CABECA > _na_agua.superficie_y() + 4.0


# --- Ganchos do BaseJogador -------------------------------------------------------

func _pode_pular() -> bool:
	return cavaleiro == null


func _fator_velocidade() -> float:
	if cavaleiro == null:
		return 1.0
	if cavaleiro.segurando != null:
		return 0.0
	return fator_com_cavaleiro


func _movimento_especial(delta: float) -> bool:
	if _carregada_por != null:
		return true  # quem carrega posiciona
	if _arremessada:
		_voar(delta)
		return true
	if _na_agua != null:
		_nadar(delta)
		return true
	return false


func _depois_do_movimento(delta: float) -> void:
	_empurrar_objetos()
	_recuperar_folego(delta)


# --- Água -------------------------------------------------------------------------

func entrar_agua(agua: AguaFunda) -> void:
	_na_agua = agua
	_arremessada = false
	velocity.y *= 0.3


func sair_agua(agua: AguaFunda) -> void:
	if _na_agua == agua:
		_na_agua = null


func _nadar(delta: float) -> void:
	var direcao := _ler_direcao()
	var alvo_x := direcao * velocidade_max * fator_nado
	velocity.x = move_toward(velocity.x, alvo_x, velocidade_max / tempo_ate_velocidade_max * delta)

	var superficie := _na_agua.superficie_y()
	var altura_boia := superficie + profundidade_boia
	var mergulhando := controle_ativo and Input.is_action_pressed(_acao_baixo)
	if cavaleiro != null:
		# Peso do matuto: afunda devagar (o matuto morre quando ficar todo submerso).
		velocity.y = move_toward(velocity.y, velocidade_afundar_com_cavaleiro, 600.0 * delta)
	elif controle_ativo and Input.is_action_just_pressed(_acao_cima) \
			and global_position.y <= altura_boia + 12.0:
		velocity.y = velocidade_pulo  # sai da água
		Audio.tocar_sfx(som_pulo)
	elif mergulhando:
		velocity.y = move_toward(velocity.y, velocidade_mergulho, 1500.0 * delta)
	elif velocity.y >= 0.0 or global_position.y > altura_boia:
		var vy_alvo := clampf((altura_boia - global_position.y) * 6.0, -300.0, 300.0)
		velocity.y = move_toward(velocity.y, vy_alvo, 1800.0 * delta)
	else:
		velocity.y += gravidade_subida * delta  # saindo num pulo: gravidade normal

	_vx_antes_da_colisao = velocity.x
	velocity.x += puxo_x
	move_and_slide()
	velocity.x = _vx_antes_da_colisao
	_empurrar_objetos()

	var cabeca_y := global_position.y - ALTURA_CABECA
	if cabeca_y > superficie + 4.0:
		folego -= delta
		if folego <= 0.0:
			folego = 0.0
			morrer()
			return
	else:
		_recuperar_folego(delta)
	barra_folego.definir(folego / folego_max)
	_atualizar_olhar(direcao)
	mudar_estado(&"nadando")


func _recuperar_folego(delta: float) -> void:
	folego = minf(folego + recarga_folego * delta, folego_max)
	barra_folego.definir(folego / folego_max)


# --- Empurrar ---------------------------------------------------------------------

func _empurrar_objetos() -> void:
	empurrando = false
	var direcao := _ler_direcao()
	if direcao == 0.0:
		return
	for i in get_slide_collision_count():
		var colisao := get_slide_collision(i)
		var objeto := colisao.get_collider() as Node
		if objeto == null or not objeto.is_in_group(&"empurravel"):
			continue
		if colisao.get_normal().x * direcao >= -0.5:
			continue  # só empurra de lado, na direção em que anda
		var limite := velocidade_empurrar * _fator_velocidade()
		var velocidade := signf(direcao) * clampf(absf(_vx_antes_da_colisao), limite * 0.5, limite)
		objeto.empurrar(velocidade)
		empurrando = true
		velocity.x = velocidade  # não perde o embalo encostada no objeto


# --- Ser pega e arremessada (mesma interface do ObjetoFisico) --------------------

func pode_ser_pego(_quem: Node) -> bool:
	return esta_vivo() and cavaleiro == null and _na_agua == null and _carregada_por == null


func ser_pego(quem: Node2D) -> void:
	_carregada_por = quem
	_arremessada = false
	velocity = Vector2.ZERO
	collision_layer = 0
	collision_mask = 0
	costas.collision_layer = 0
	mudar_estado(&"carregada")


func seguir_carregador(pe: Vector2) -> void:
	global_position = pe


func ser_lancado(velocidade: Vector2) -> void:
	_carregada_por = null
	collision_layer = _camada_original
	collision_mask = _mascara_original
	costas.collision_layer = CAMADA_COSTAS
	velocity = velocidade
	_arremessada = true
	_tick_controle_volta = _tick + roundi(tempo_sem_controle * Engine.physics_ticks_per_second)
	mudar_estado(&"arremessada")


func _voar(delta: float) -> void:
	var meia := gravidade_arremesso * delta * 0.5
	velocity.y = minf(velocity.y + meia, queda_maxima)
	move_and_slide()
	velocity.y = minf(velocity.y + meia, queda_maxima)
	if is_on_wall():
		velocity.x = 0.0
	if is_on_floor() and _tick >= _tick_controle_volta:
		_arremessada = false
		velocity.x = 0.0


func _pode_abaixar() -> bool:
	return cavaleiro == null


func _nome_animacao() -> StringName:
	if estado == ESTADO_ANDANDO and empurrando:
		return &"empurrando"
	return estado
