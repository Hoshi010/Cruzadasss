class_name ObjetoFisico
extends CharacterBody2D
## Objeto solto no mundo: caixa, tronco, pedra. Cai com gravidade, pode boiar,
## ser empurrado (só pela capivara) e ser pego e arremessado (pelo caboclo).
##
## Origem no CENTRO do objeto. Marque no Inspector o que este objeto faz.
## Personagens ficam em pé em cima e são barrados por ele (camada 5 "objetos").

@export_group("Comportamento")
## A capivara empurra andando contra ele.
@export var empurravel: bool = false
## O caboclo pega com F e arremessa.
@export var carregavel: bool = false
## Boia na água funda (fica com metade fora d'água por padrão).
@export var flutua: bool = false
## Ao cair na água funda, volta para onde estava no início da fase.
@export var volta_ao_inicio_na_agua: bool = false

@export_group("Física")
## Altura do objeto em px (usada para boiar e para ficar em cima da cabeça do caboclo).
@export var altura: float = 64.0
@export var gravidade: float = 2500.0
@export var queda_maxima: float = 1280.0
## Quão rápido para quando ninguém empurra (px/s²).
@export var atrito: float = 6000.0
## Fração da altura que fica embaixo d'água ao boiar.
@export_range(0.1, 0.9) var fracao_submersa: float = 0.5

var carregado_por: Node2D = null
var _na_agua: AguaFunda = null
var _posicao_inicial: Vector2
var _camada_original: int
var _mascara_original: int
var _empurrado_neste_tick: bool = false
## Logo depois de lançado, is_on_floor() ainda é o de antes de ser pego: ignora até mover.
var _acabou_de_ser_lancado: bool = false
## Arremessado e ainda no ar: mata inimigo que acertar.
var _voando: bool = false
## Ticks desde que pousou: o tick do pouso ainda conta como acerto (as áreas avisam depois).
var _ticks_desde_pouso: int = 99


func _ready() -> void:
	add_to_group(&"objetos")
	if empurravel:
		add_to_group(&"empurravel")
	if carregavel:
		add_to_group(&"carregavel")
	_posicao_inicial = global_position
	_camada_original = collision_layer
	_mascara_original = collision_mask


func _physics_process(delta: float) -> void:
	if carregado_por != null:
		return  # quem carrega posiciona o objeto

	if _na_agua != null and flutua:
		var alvo_y := _na_agua.superficie_y() + altura * (fracao_submersa - 0.5)
		var vy_alvo := clampf((alvo_y - global_position.y) * 8.0, -400.0, 400.0)
		velocity.y = move_toward(velocity.y, vy_alvo, 3000.0 * delta)
	else:
		velocity.y = minf(velocity.y + gravidade * delta, queda_maxima)

	var apoiado := (is_on_floor() and not _acabou_de_ser_lancado) or (_na_agua != null and flutua)
	if apoiado and not _empurrado_neste_tick:
		velocity.x = move_toward(velocity.x, 0.0, atrito * delta)
	_empurrado_neste_tick = false
	move_and_slide()
	_ticks_desde_pouso += 1
	if _voando and not _acabou_de_ser_lancado and (is_on_floor() or _na_agua != null):
		_voando = false
		_ticks_desde_pouso = 0
	_acabou_de_ser_lancado = false


## A capivara chama isto todo tick em que empurra.
func empurrar(velocidade_x: float) -> void:
	if not empurravel or carregado_por != null:
		return
	velocity.x = velocidade_x
	_empurrado_neste_tick = true


# --- Pegar e arremessar (mesma interface da capivara) -----------------------

func pode_ser_pego(_quem: Node) -> bool:
	return carregavel and carregado_por == null


func ser_pego(quem: Node2D) -> void:
	carregado_por = quem
	_voando = false
	_ticks_desde_pouso = 99
	velocity = Vector2.ZERO
	collision_layer = 0
	collision_mask = 0


## `pe` = ponto onde a base do objeto deve ficar (topo da cabeça de quem carrega).
func seguir_carregador(pe: Vector2) -> void:
	global_position = pe - Vector2(0, altura * 0.5)


func ser_lancado(velocidade: Vector2) -> void:
	carregado_por = null
	collision_layer = _camada_original
	collision_mask = _mascara_original
	velocity = velocidade
	_acabou_de_ser_lancado = true
	_voando = true


## Verdadeiro do arremesso até tocar o chão ou a água.
func esta_arremessado() -> bool:
	return _voando or _ticks_desde_pouso <= 2


# --- Água -------------------------------------------------------------------

func entrar_agua(agua: AguaFunda) -> void:
	_na_agua = agua
	if volta_ao_inicio_na_agua:
		_voltar_ao_inicio.call_deferred()
	elif flutua:
		velocity.y *= 0.3  # amortece o mergulho


func sair_agua(agua: AguaFunda) -> void:
	if _na_agua == agua:
		_na_agua = null


func _voltar_ao_inicio() -> void:
	_voando = false
	_ticks_desde_pouso = 99
	global_position = _posicao_inicial
	velocity = Vector2.ZERO
	_na_agua = null
	reset_physics_interpolation()
