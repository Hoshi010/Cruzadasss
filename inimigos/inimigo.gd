class_name Inimigo
extends CharacterBody2D
## Base dos inimigos que andam ou voam (cobra, escorpião, carcará).
##
## Encostar = o personagem morre (área filha "Toque").
## Morre com o facão do matuto ou com a pedra arremessada.
## Origem nos PÉS (carcará: no centro). `direcao` diz para onde está virado.
##
## Filhos esperados na cena: CollisionShape2D, "Visual" (Node2D com o desenho, é
## espelhado ao virar) e "Toque" (Area2D, máscara matuto + capivara + objetos).

signal derrotado

const TAMANHO_TILE := 64.0
const CAMADA_MUNDO := 1

## 1 = olhando para a direita, -1 = esquerda.
@export_enum("Esquerda:-1", "Direita:1") var direcao: int = 1

var vivo: bool = true

@onready var visual: Node2D = get_node_or_null(^"Visual")
@onready var toque: Area2D = get_node_or_null(^"Toque")
## Arte animada (AnimatedSprite2D "Visual/Animacao"), ou null enquanto não chega.
var animacao: AnimatedSprite2D


func _ready() -> void:
	animacao = Animacao.preparar(visual)
	_animar(&"andando")
	add_to_group(&"inimigos")
	if toque:
		toque.body_entered.connect(_ao_tocar)
	_virar(direcao)


## Chamado pelo facão do matuto.
func receber_facao(_quem: Node) -> void:
	derrotar()


func derrotar() -> void:
	if not vivo:
		return
	vivo = false
	derrotado.emit()
	Audio.tocar_sfx(&"golpe")
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0
	if toque:
		toque.set_deferred(&"monitoring", false)
	_efeito_derrota()


## Pisca branco, solta os pedaços (ou penas) e some. Treme a tela um pouco.
func _efeito_derrota() -> void:
	var centro := global_position + Vector2(0, -12)
	var boneco := visual.get_node_or_null(^"Boneco") as Boneco if visual else null
	if boneco:
		boneco.soltar_restos(centro)
	else:
		Particulas.pedacos(get_parent(), centro, [Color(0.5, 0.4, 0.3)])
	Impacto.golpe(0.5)
	modulate = Color(3.0, 3.0, 3.0)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color(1, 1, 1, 0), 0.2)
	tween.tween_callback(queue_free)


func _ao_tocar(corpo: Node) -> void:
	if not vivo:
		return
	if corpo is BaseJogador:
		(corpo as BaseJogador).morrer()
	elif corpo is ObjetoFisico and (corpo as ObjetoFisico).esta_arremessado():
		derrotar()


## Toca a animação `nome` se a arte já tiver ela.
func _animar(nome: StringName) -> void:
	Animacao.tocar(animacao, nome)


func _virar(nova: int) -> void:
	direcao = 1 if nova >= 0 else -1
	if visual:
		visual.scale.x = direcao


## Personagens vivos, para os sentidos dos inimigos.
func _jogadores_vivos() -> Array[BaseJogador]:
	var lista: Array[BaseJogador] = []
	for no in get_tree().get_nodes_in_group(&"jogadores"):
		var j := no as BaseJogador
		if j and j.esta_vivo():
			lista.append(j)
	return lista


## Linha de visão livre (só o mundo bloqueia) de `de` até `ate`, em coordenadas globais.
func _enxerga(de: Vector2, ate: Vector2) -> bool:
	var consulta := PhysicsRayQueryParameters2D.create(de, ate, CAMADA_MUNDO, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(consulta).is_empty()


## Para patrulha: tem chão um pouco à frente?
func _tem_chao_a_frente(distancia_frente: float) -> bool:
	var de := global_position + Vector2(direcao * distancia_frente, -8.0)
	var consulta := PhysicsRayQueryParameters2D.create(de, de + Vector2(0, 40), CAMADA_MUNDO, [get_rid()])
	return not get_world_2d().direct_space_state.intersect_ray(consulta).is_empty()
