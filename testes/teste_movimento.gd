extends Node
## Teste automático da parte A (movimento + câmera). Roda sem janela:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://testes/teste_movimento.tscn
## Sai com código 0 se tudo passou; cada FALHOU diz o que quebrou.

const FASE := preload("res://fases/teste_01.tscn")
const TILE := 64.0

var _falhas: int = 0
var _fase: Node
var _cab: BaseJogador
var _capi: BaseJogador
var _cam: CameraDupla
var _mortos: Array[Node] = []


func _ready() -> void:
	# Não deixa o GameManager trocar de cena durante o teste.
	Eventos.jogador_morreu.disconnect(GameManager._ao_jogador_morrer)
	Eventos.jogador_morreu.connect(func(j: Node) -> void: _mortos.append(j))
	_fase = FASE.instantiate()
	add_child(_fase)
	_cab = _fase.get_node("Matuto")
	_capi = _fase.get_node("Capivara")
	_cam = _fase.get_node("CameraDupla")
	await _rodar()
	print("\n%s (%d falha(s))" % ["TUDO OK" if _falhas == 0 else "FALHOU", _falhas])
	# Som tocando na hora de fechar deixa aviso de vazamento: para tudo e espera um pouco.
	Audio.parar_tudo()
	await get_tree().create_timer(0.1, true).timeout
	get_tree().quit(1 if _falhas > 0 else 0)


func _rodar() -> void:
	await _ticks(40)
	_checar(_cab.is_on_floor(), "matuto pousa no chão")
	_checar(_capi.is_on_floor(), "capivara pousa no chão")

	await _testar_pulo(_cab, &"p1_cima", 4.0)
	await _testar_pulo(_capi, &"p2_cima", 2.0)
	await _testar_pulo_curto(_cab, &"p1_cima", 4.0)
	await _testar_corrida()
	await _testar_atravessar()
	await _testar_costas()
	await _testar_puxo()
	await _testar_bordas()
	await _testar_abaixar()
	await _testar_abaixar_capivara()
	await _testar_queda()


func _testar_pulo(j: BaseJogador, acao: StringName, tiles_esperado: float) -> void:
	await _ticks(20)
	var y0 := j.global_position.y
	var menor := y0
	Input.action_press(acao)
	for i in 120:
		await get_tree().physics_frame
		menor = minf(menor, j.global_position.y)
		if i > 5 and j.is_on_floor():
			break
	Input.action_release(acao)
	var altura := (y0 - menor) / TILE
	var erro := absf(altura - tiles_esperado) / tiles_esperado
	_checar(erro <= 0.05, "%s pula %.2f tiles (esperado %.1f ±5%%)" % [j.name, altura, tiles_esperado])


func _testar_pulo_curto(j: BaseJogador, acao: StringName, tiles_cheio: float) -> void:
	await _ticks(20)
	var y0 := j.global_position.y
	var menor := y0
	Input.action_press(acao)
	await _ticks(2)
	Input.action_release(acao)
	for i in 90:
		await get_tree().physics_frame
		menor = minf(menor, j.global_position.y)
		if i > 5 and j.is_on_floor():
			break
	var altura := (y0 - menor) / TILE
	_checar(altura < tiles_cheio * 0.6, "toque rápido = pulo curto (%.2f tiles)" % altura)


func _testar_corrida() -> void:
	_colocar(_cab, 400.0)
	_colocar(_capi, 300.0)
	await _ticks(20)
	Input.action_press(&"p1_direita")
	await _ticks(30)
	var vx := _cab.velocity.x
	Input.action_release(&"p1_direita")
	_checar(absf(vx - 384.0) < 5.0, "matuto corre a 6 tiles/s (%.0f px/s)" % vx)
	await _ticks(15)
	_checar(absf(_cab.velocity.x) < 1.0, "matuto para ao soltar a tecla")


func _testar_atravessar() -> void:
	_colocar(_cab, 300.0)
	_colocar(_capi, 500.0)
	await _ticks(20)
	Input.action_press(&"p1_direita")
	await _ticks(50)
	Input.action_release(&"p1_direita")
	_checar(_cab.global_position.x > _capi.global_position.x + 50.0,
		"matuto atravessa a capivara de lado")


func _testar_costas() -> void:
	_colocar(_capi, 600.0)
	await _ticks(20)
	_cab.global_position = _capi.global_position + Vector2(0, -200)
	_cab.velocity = Vector2.ZERO
	await _ticks(40)
	var dy := _capi.global_position.y - _cab.global_position.y
	_checar(_cab.is_on_floor() and dy > 50.0 and dy < 70.0,
		"matuto pousa nas costas da capivara (%.0f px acima dos pés dela)" % dy)
	var x0 := _cab.global_position.x
	Input.action_press(&"p2_direita")
	await _ticks(40)
	Input.action_release(&"p2_direita")
	_checar(_cab.global_position.x - x0 > 100.0,
		"matuto é levado quando a capivara anda (%.0f px)" % (_cab.global_position.x - x0))


func _testar_puxo() -> void:
	_colocar(_capi, 200.0)
	_colocar(_cab, 200.0 + 1920.0 * 0.8)
	await _ticks(30)
	var capi_x0 := _capi.global_position.x
	var cab_x0 := _cab.global_position.x
	await _ticks(60)
	var andou := _capi.global_position.x - capi_x0
	_checar(andou > 30.0 and andou < 90.0, "puxo fraco leva quem ficou atrás (%.0f px em 1 s)" % andou)
	_checar(absf(_cab.global_position.x - cab_x0) < 2.0, "quem está na frente não é puxado")
	# Resistir: andando para trás, o puxo não vence.
	var x1 := _capi.global_position.x
	Input.action_press(&"p2_esquerda")
	await _ticks(30)
	Input.action_release(&"p2_esquerda")
	_checar(_capi.global_position.x < x1 - 50.0, "dá para resistir ao puxo andando contra")


func _testar_bordas() -> void:
	# Capivara parada no começo do chão do meio; matuto corre no trecho plano do fim.
	# Puxo desligado para medir só a parede.
	var forca := _cam.forca_puxo
	_cam.forca_puxo = 0.0
	_colocar(_capi, 1700.0)
	_colocar(_cab, 2750.0)
	await _ticks(20)
	Input.action_press(&"p1_direita")
	await _ticks(240)
	Input.action_release(&"p1_direita")
	_cam.forca_puxo = forca
	var dist := _cab.global_position.x - _capi.global_position.x
	var maximo := 1920.0 * 0.95
	_checar(dist > maximo - 120.0 and dist <= maximo + 30.0,
		"borda segura a distância máxima (%.0f px; limite %.0f)" % [dist, maximo])
	var centro := _cam.get_screen_center_position()
	_checar(absf(_cab.global_position.x - centro.x) < 960.0, "matuto continua dentro da tela")


func _testar_abaixar() -> void:
	_colocar(_cab, 400.0)
	_colocar(_capi, 300.0)  # perto: sem puxo da câmera
	await _ticks(30)
	var altura_em_pe := _cab.altura_corpo()
	var x0 := _cab.global_position.x
	Input.action_press(&"p1_baixo")
	await _ticks(4)
	_checar(_cab.abaixado and _cab.estado == BaseJogador.ESTADO_ABAIXADO, "segurar baixo abaixa")
	_checar(_cab.altura_corpo() < altura_em_pe * 0.7, "abaixado a colisão encolhe")
	Input.action_press(&"p1_direita")
	Input.action_press(&"p1_cima")
	await _ticks(20)
	Input.action_release(&"p1_direita")
	Input.action_release(&"p1_cima")
	_checar(absf(_cab.global_position.x - x0) < 4.0 and _cab.is_on_floor(),
		"abaixado não anda nem pula")
	# Teto baixo logo acima: soltar baixo não levanta.
	var teto := StaticBody2D.new()
	var forma := CollisionShape2D.new()
	var retangulo := RectangleShape2D.new()
	retangulo.size = Vector2(200, 20)
	forma.shape = retangulo
	teto.add_child(forma)
	_fase.add_child(teto)
	teto.global_position = Vector2(_cab.global_position.x, _cab.global_position.y - altura_em_pe * 0.75)
	await _ticks(2)
	Input.action_release(&"p1_baixo")
	await _ticks(4)
	_checar(_cab.abaixado, "debaixo do teto continua abaixado")
	teto.queue_free()
	await _ticks(4)
	_checar(not _cab.abaixado and is_equal_approx(_cab.altura_corpo(), altura_em_pe),
		"sem teto levanta")


func _testar_abaixar_capivara() -> void:
	_colocar(_capi, 600.0)
	_colocar(_cab, 400.0)
	await _ticks(30)
	var y0 := _capi.global_position.y
	var altura := _capi.altura_corpo()
	Input.action_press(&"p2_baixo")
	await _ticks(20)
	_checar(_capi.abaixado and _capi.altura_corpo() < altura * 0.75, "capivara abaixa e a colisão fica mais baixa")
	_checar(absf(_capi.global_position.y - y0) < 1.0 and _capi.is_on_floor(),
		"capivara abaixada continua no chão (não flutua)")
	Input.action_release(&"p2_baixo")
	await _ticks(10)


func _testar_queda() -> void:
	_capi.global_position = Vector2(2620, 1400)  # dentro do buraco, abaixo do limite
	await _ticks(3)
	_checar(_mortos.has(_capi) and not _capi.esta_vivo(), "cair no buraco mata")


# --- utilidades --------------------------------------------------------------

func _colocar(j: BaseJogador, x: float) -> void:
	j.global_position = Vector2(x, 880.0)
	j.velocity = Vector2.ZERO


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _checar(ok: bool, descricao: String) -> void:
	print(("  ok      " if ok else "  FALHOU  ") + descricao)
	if not ok:
		_falhas += 1
