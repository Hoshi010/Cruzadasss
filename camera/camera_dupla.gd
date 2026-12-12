class_name CameraDupla
extends Camera2D
## Câmera compartilhada pelos dois jogadores (decisão: mistura de A + B).
##
## A) Segue o ponto médio dos dois, travada nos limites da fase (limit_* no Inspector).
##    Paredes invisíveis nas bordas da tela impedem que alguém saia dela.
## B) Se os dois se afastam demais, quem ficou para trás (mais à esquerda, já que a
##    fase vai da esquerda para a direita) é puxado para a frente com força BEM baixa.
##    Andando contra, o jogador consegue resistir.
##
## Coloque esta câmera dentro da fase. Ela acha os jogadores pelo grupo "jogadores".

## Quão rápido a câmera alcança o ponto médio (maior = mais grudada).
@export var velocidade_seguir: float = 6.0

@export_group("Puxo fraco")
## A partir desta fração da largura da tela de distância, começa o puxo.
@export_range(0.3, 0.95) var limite_puxo: float = 0.70
## Velocidade do puxo em px/s. Andar é 384 px/s, então 60 dá para resistir fácil.
@export var forca_puxo: float = 60.0

@export_group("Bordas")
## Posição das paredes invisíveis como fração da meia-largura da tela (0.95 = 95%).
@export_range(0.5, 1.0) var margem_borda: float = 0.95
## Desligue para testar sem paredes.
@export var bordas_ativas: bool = true

const CAMADA_BORDAS := 1 << 10  # camada 11 "bordas_camera"
const ESPESSURA_BORDA := 64.0
const ALTURA_BORDA := 20000.0

var _jogadores: Array[BaseJogador] = []
var _centro: Vector2
var _iniciada: bool = false
var _borda_esquerda: AnimatableBody2D
var _borda_direita: AnimatableBody2D


func _ready() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS  # anda junto com os corpos, sem tremer
	position_smoothing_enabled = false  # a suavização é feita aqui, para as bordas baterem
	_borda_esquerda = _criar_borda()
	_borda_direita = _criar_borda()


func _physics_process(delta: float) -> void:
	_jogadores = _jogadores.filter(func(j: BaseJogador) -> bool: return is_instance_valid(j))
	if not _iniciada:
		_iniciar()
		if not _iniciada:
			return
	var alvo := _alvo()
	_centro = _centro.lerp(alvo, 1.0 - exp(-velocidade_seguir * delta))
	global_position = _centro
	_posicionar_bordas(alvo)
	_aplicar_puxo()


## Primeiro tick de física: a fase já montou e o Inicio já posicionou os jogadores.
func _iniciar() -> void:
	for no in get_tree().get_nodes_in_group(&"jogadores"):
		if no is BaseJogador:
			_jogadores.append(no)
	if _jogadores.is_empty():
		return
	_iniciada = true
	_centro = _alvo()
	global_position = _centro
	reset_physics_interpolation()


## Ponto médio dos jogadores, preso aos limites da fase.
func _alvo() -> Vector2:
	var soma := Vector2.ZERO
	for j in _jogadores:
		soma += j.global_position
	var meio := soma / _jogadores.size()
	var meia_tela := _meia_tela()
	meio.x = _prender(meio.x, limit_left + meia_tela.x, limit_right - meia_tela.x)
	meio.y = _prender(meio.y, limit_top + meia_tela.y, limit_bottom - meia_tela.y)
	return meio


func _posicionar_bordas(alvo: Vector2) -> void:
	# As paredes usam o alvo (sem suavização) para os dois lados ficarem simétricos:
	# assim elas nunca "espremem" um jogador contra o terreno.
	var distancia := _meia_tela().x * margem_borda
	var meia_espessura := ESPESSURA_BORDA * 0.5
	_borda_esquerda.global_position = Vector2(alvo.x - distancia - meia_espessura, alvo.y)
	_borda_direita.global_position = Vector2(alvo.x + distancia + meia_espessura, alvo.y)
	var camada := CAMADA_BORDAS if bordas_ativas else 0
	_borda_esquerda.collision_layer = camada
	_borda_direita.collision_layer = camada


func _aplicar_puxo() -> void:
	for j in _jogadores:
		j.puxo_x = 0.0
	if _jogadores.size() < 2:
		return
	var a := _jogadores[0]
	var b := _jogadores[1]
	if not a.esta_vivo() or not b.esta_vivo():
		return
	var largura := _meia_tela().x * 2.0
	if absf(a.global_position.x - b.global_position.x) <= largura * limite_puxo:
		return
	var atras := a if a.global_position.x < b.global_position.x else b
	atras.puxo_x = forca_puxo  # para a direita: o sentido da fase


func _meia_tela() -> Vector2:
	return get_viewport_rect().size / zoom * 0.5


func _prender(valor: float, minimo: float, maximo: float) -> float:
	if minimo > maximo:  # fase menor que a tela: centraliza
		return (minimo + maximo) * 0.5
	return clampf(valor, minimo, maximo)


func _criar_borda() -> AnimatableBody2D:
	var corpo := AnimatableBody2D.new()
	corpo.sync_to_physics = false
	corpo.top_level = true  # posição em coordenadas do mundo, não presa à câmera
	corpo.collision_layer = CAMADA_BORDAS
	corpo.collision_mask = 0
	var forma := CollisionShape2D.new()
	var retangulo := RectangleShape2D.new()
	retangulo.size = Vector2(ESPESSURA_BORDA, ALTURA_BORDA)
	forma.shape = retangulo
	corpo.add_child(forma)
	add_child(corpo)
	return corpo
