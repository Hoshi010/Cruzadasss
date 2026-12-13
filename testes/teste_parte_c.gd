extends Node
## Teste automático da parte C (inimigos e cactos) na fase teste_03.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://testes/teste_parte_c.tscn
## Sai com código 0 se tudo passou.

const FASE := preload("res://fases/teste_03.tscn")
const PEDRA := preload("res://pecas/pedra_leve.tscn")
const TILE := 64.0

var _falhas: int = 0
var _fase: Node
var _cab: Matuto
var _capi: Capivara


func _ready() -> void:
	Eventos.jogador_morreu.disconnect(GameManager._ao_jogador_morrer)
	Eventos.fase_concluida.disconnect(GameManager._ao_concluir_fase)
	await _testar_escorpiao()
	await _testar_cobra()
	await _testar_cobra_erra()
	await _testar_carcara()
	await _testar_pedra_mata()
	await _testar_cactos()
	print("\n%s (%d falha(s))" % ["TUDO OK" if _falhas == 0 else "FALHOU", _falhas])
	# Som tocando na hora de fechar deixa aviso de vazamento: para tudo e espera um pouco.
	Audio.parar_tudo()
	await get_tree().create_timer(0.1, true).timeout
	get_tree().quit(1 if _falhas > 0 else 0)


func _testar_escorpiao() -> void:
	await _nova_fase()
	var esc := _fase.get_node("Inimigos/Escorpiao") as Escorpiao
	var minx := INF
	var maxx := -INF
	for i in 600:
		await get_tree().physics_frame
		minx = minf(minx, esc.global_position.x)
		maxx = maxf(maxx, esc.global_position.x)
	_checar(minx > 704.0 and maxx < 1216.0 and maxx - minx > 300.0,
		"escorpião vai e volta entre os degraus (%.0f a %.0f)" % [minx, maxx])
	_colocar(_capi, esc.global_position)
	await _ticks(5)
	_checar(not _capi.esta_vivo(), "encostar no escorpião mata")
	await _nova_fase()
	esc = _fase.get_node("Inimigos/Escorpiao") as Escorpiao
	await _ticks(2)
	_virado_para(_cab, esc, 60.0)
	await _apertar(&"p1_ataque")
	await _ticks(20)
	_checar(not is_instance_valid(esc) and _cab.esta_vivo(), "facão mata o escorpião")


func _testar_cobra() -> void:
	await _nova_fase()
	var cobra := _fase.get_node("Inimigos/Cobra") as Cobra
	await _ticks(2)
	var vx := absf(cobra.velocity.x)
	_checar(absf(vx - 256.0) < 1.0, "cobra patrulha a 4 tiles/s (%.0f px/s)" % vx)
	# Personagem atrás da cobra: ela não reage.
	cobra.global_position = Vector2(2880, 896)
	cobra._virar(-1)
	_colocar(_capi, Vector2(2880 + 3 * TILE, 896))
	_colocar(_cab, Vector2(2880 + 4 * TILE, 896))
	await _ticks(15)
	_checar(cobra.estado == Cobra.Estado.PATRULHA, "cobra não vê quem está atrás dela")
	# Na frente, a 3 tiles: para, prepara 2 s e pula até ele.
	cobra.global_position = Vector2(2880, 896)
	cobra._virar(1)
	_colocar(_capi, Vector2(2880 + 3 * TILE, 896))
	await _ticks(15)
	_checar(cobra.estado == Cobra.Estado.PREPARANDO, "cobra vê quem está à frente e prepara o bote")
	var x_parada := cobra.global_position.x
	await _ticks(100)
	_checar(cobra.estado == Cobra.Estado.PREPARANDO and absf(cobra.global_position.x - x_parada) < 1.0,
		"cobra fica parada preparando o bote")
	var limite := 140
	while cobra.estado == Cobra.Estado.PREPARANDO and limite > 0:
		await get_tree().physics_frame
		limite -= 1
	_checar(cobra.estado == Cobra.Estado.BOTE, "bote sai depois de ~2 s")
	await _ticks(60)
	_checar(not _capi.esta_vivo(), "bote acerta quem ficou parado")


func _testar_cobra_erra() -> void:
	await _nova_fase()
	var cobra := _fase.get_node("Inimigos/Cobra") as Cobra
	cobra.global_position = Vector2(2600, 896)
	cobra._virar(1)
	_colocar(_capi, Vector2(2600 + 3 * TILE, 896))
	_colocar(_cab, Vector2(2400, 896))
	await _ticks(15)
	_checar(cobra.estado == Cobra.Estado.PREPARANDO, "cobra prepara o bote (alvo a 3 tiles)")
	# A capivara se afasta um pouco durante o preparo (continua no alcance).
	Input.action_press(&"p2_direita")
	await _ticks(12)
	Input.action_release(&"p2_direita")
	var alvo_x := _capi.global_position.x
	var limite := 200
	while cobra.estado != Cobra.Estado.DESCANSO and limite > 0:
		await get_tree().physics_frame
		limite -= 1
	_checar(absf(cobra.global_position.x - alvo_x) < 40.0,
		"bote vai até onde o alvo estava no fim do preparo (caiu a %.0f px)" % absf(cobra.global_position.x - alvo_x))
	# Alvo longe: o pulo para no alcance máximo (5 tiles).
	await _nova_fase()
	cobra = _fase.get_node("Inimigos/Cobra") as Cobra
	cobra.global_position = Vector2(2560, 896)
	cobra._virar(1)
	_colocar(_capi, Vector2(2560 + 4.5 * TILE, 896))
	_colocar(_cab, Vector2(2300, 896))
	await _ticks(15)
	Input.action_press(&"p2_direita")
	await _ticks(25)
	Input.action_release(&"p2_direita")
	limite = 200
	while cobra.estado != Cobra.Estado.DESCANSO and limite > 0:
		await get_tree().physics_frame
		limite -= 1
	var pulo := (cobra.global_position.x - 2560.0) / TILE
	_checar(absf(pulo - 5.0) < 0.3 and _capi.esta_vivo(), "bote alcança no máximo 5 tiles (%.1f) e quem fugiu escapa" % pulo)


func _testar_carcara() -> void:
	await _nova_fase()
	var carcara := _fase.get_node("Inimigos/Carcara") as Carcara
	for outro in _fase.get_node("Inimigos").get_children():
		if outro != carcara:
			outro.queue_free()  # só o carcará neste teste
	_colocar(_cab, Vector2(3300, 896))
	_colocar(_capi, Vector2(3500, 896))
	var x0 := carcara.global_position.x
	await _ticks(20)
	_checar(carcara.estado == Carcara.Estado.VOANDO and carcara.global_position.x < x0 - 40.0,
		"carcará entra voando no sentido da direção")
	var limite := 300
	while carcara.estado == Carcara.Estado.VOANDO and limite > 0:
		await get_tree().physics_frame
		limite -= 1
	_checar(carcara.estado == Carcara.Estado.AVISO and absf(carcara.global_position.x - 3500.0) <= TILE + 8.0,
		"para em cima da capivara e avisa antes de mergulhar")
	await _ticks(10)
	_checar(carcara.estado == Carcara.Estado.AVISO and _capi.esta_vivo(), "o aviso dura um tempo (dá para reagir)")
	Input.action_press(&"p2_direita")
	await _ticks(45)
	Input.action_release(&"p2_direita")
	_checar(_capi.esta_vivo(), "quem sai do lugar durante o aviso escapa")
	var atacou_de_novo := false
	limite = 900
	while is_instance_valid(carcara) and limite > 0:
		if carcara.estado == Carcara.Estado.AVISO:
			atacou_de_novo = true
		await get_tree().physics_frame
		limite -= 1
	_checar(not atacou_de_novo and _cab.esta_vivo(), "errou: segue em frente sem atacar de novo (passa pelo matuto)")
	_checar(not is_instance_valid(carcara), "sai da tela e some")
	# Parado embaixo: é pego.
	await _nova_fase()
	_colocar(_cab, Vector2(3300, 896))
	_colocar(_capi, Vector2(3500, 896))
	await _ticks(200)
	_checar(not _capi.esta_vivo(), "mergulho acerta quem ficou parado")


func _testar_pedra_mata() -> void:
	await _nova_fase()
	var esc := _fase.get_node("Inimigos/Escorpiao") as Escorpiao
	esc.set_physics_process(false)
	esc.global_position = Vector2(1110, 896)
	var pedra := PEDRA.instantiate() as ObjetoFisico
	pedra.position = Vector2(780, 880)
	_fase.add_child(pedra)
	_colocar(_cab, Vector2(740, 896))
	_colocar(_capi, Vector2(500, 896))
	await _ticks(10)
	await _apertar(&"p1_acao")
	_checar(_cab.segurando == pedra, "matuto pega a pedra")
	await _apertar(&"p1_acao")
	await _ticks(90)
	_checar(not is_instance_valid(esc), "pedra arremessada mata o escorpião")
	# Pedra parada no chão não mata.
	await _nova_fase()
	esc = _fase.get_node("Inimigos/Escorpiao") as Escorpiao
	pedra = PEDRA.instantiate() as ObjetoFisico
	pedra.position = Vector2(1000, 880)
	_fase.add_child(pedra)
	await _ticks(10)
	esc.global_position = Vector2(1000, 896)
	await _ticks(10)
	_checar(is_instance_valid(esc), "pedra parada no chão não mata")


func _testar_cactos() -> void:
	await _nova_fase()
	var obstaculo := _fase.get_node("Inimigos/CactoObstaculo") as CactoObstaculo
	_colocar(_cab, Vector2(3990, 896))
	_colocar(_capi, Vector2(3700, 896))
	await _ticks(5)
	await _apertar(&"p1_ataque")
	await _ticks(10)
	_checar(is_instance_valid(obstaculo), "facão não mata o cacto obstáculo")
	_colocar(_capi, Vector2(4064, 896))
	await _ticks(5)
	_checar(not _capi.esta_vivo(), "encostar no cacto obstáculo mata")
	# Cacto atirador.
	await _nova_fase()
	var atirador := _fase.get_node("Inimigos/CactoAtirador") as CactoAtirador
	_fase.get_node("Pecas/Caixa").queue_free()
	_colocar(_capi, Vector2(4400, 896))
	_colocar(_cab, Vector2(4000, 896))
	var espinhos := 0
	for i in 200:
		await get_tree().physics_frame
		espinhos = maxi(espinhos, get_tree().get_nodes_in_group(&"projeteis").size())
	_checar(espinhos > 0, "cacto atirador dispara espinhos")
	_checar(not _capi.esta_vivo(), "espinho mata")
	await _nova_fase()
	atirador = _fase.get_node("Inimigos/CactoAtirador") as CactoAtirador
	_colocar(_capi, Vector2(4300, 896))  # atrás da caixa (x 4352)
	_colocar(_cab, Vector2(4000, 896))
	await _ticks(240)
	_checar(_capi.esta_vivo(), "a caixa segura os espinhos")
	_virado_para(_cab, atirador, 60.0)
	_fase.get_node("Pecas/Caixa").queue_free()
	await _ticks(1)
	await _apertar(&"p1_ataque")
	await _ticks(20)
	_checar(not is_instance_valid(atirador), "facão mata o cacto atirador")


# --- utilidades ---------------------------------------------------------------

func _nova_fase() -> void:
	for acao in [&"p1_esquerda", &"p1_direita", &"p1_cima", &"p1_acao", &"p1_ataque",
			&"p2_esquerda", &"p2_direita", &"p2_cima", &"p2_baixo"]:
		Input.action_release(acao)
	if _fase:
		_fase.queue_free()
		await get_tree().process_frame
		for e in get_tree().get_nodes_in_group(&"projeteis"):
			e.queue_free()
	_fase = FASE.instantiate()
	add_child(_fase)
	_cab = _fase.get_node("Matuto")
	_capi = _fase.get_node("Capivara")
	await _ticks(5)


## Põe o matuto a `distancia` px do alvo, do lado mais perto, olhando para ele.
func _virado_para(j: BaseJogador, alvo: Node2D, distancia: float) -> void:
	_colocar(j, alvo.global_position + Vector2(-distancia, 0))
	j.direcao_olhar = 1


func _colocar(j: BaseJogador, pos: Vector2) -> void:
	j.global_position = pos
	j.velocity = Vector2.ZERO


func _apertar(acao: StringName) -> void:
	Input.action_press(acao)
	await _ticks(2)
	Input.action_release(acao)
	await _ticks(1)
	# pegar, arremessar e o facão esperam o quadro da animação em que a mão chega
	if acao.ends_with("_acao"):
		await _ticks(14)
	elif acao.ends_with("_ataque"):
		await _ticks(28)


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _checar(ok: bool, descricao: String) -> void:
	print(("  ok      " if ok else "  FALHOU  ") + descricao)
	if not ok:
		_falhas += 1
