extends Node
## Teste automático da parte B (água, lama, túnel, costas, pegar/arremessar, facão, peças).
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://testes/teste_parte_b.tscn
## Sai com código 0 se tudo passou; cada FALHOU diz o que quebrou.

const FASE_PECAS := preload("res://fases/teste_02.tscn")
const FASE_PLANA := preload("res://fases/teste_01.tscn")
const PEDRA := preload("res://pecas/pedra_leve.tscn")
const TILE := 64.0

var _falhas: int = 0
var _fase: Node
var _cab: Matuto
var _capi: Capivara
var _concluiu: bool = false


func _ready() -> void:
	Eventos.jogador_morreu.disconnect(GameManager._ao_jogador_morrer)
	Eventos.fase_concluida.disconnect(GameManager._ao_concluir_fase)
	Eventos.fase_concluida.connect(func() -> void: _concluiu = true)
	await _rodar()
	print("\n%s (%d falha(s))" % ["TUDO OK" if _falhas == 0 else "FALHOU", _falhas])
	# Som tocando na hora de fechar deixa aviso de vazamento: para tudo e espera um pouco.
	Audio.parar_tudo()
	await get_tree().create_timer(0.1, true).timeout
	get_tree().quit(1 if _falhas > 0 else 0)


func _rodar() -> void:
	await _testar_inicio()
	await _testar_agua()
	await _testar_lama()
	await _testar_tunel()
	await _testar_costas()
	await _testar_costas_na_agua()
	await _testar_empurrar_e_boiar()
	await _testar_pedra_volta()
	await _testar_arremesso()
	await _testar_arremessar_capivara()
	await _testar_botoes()
	await _testar_porteira_esmaga()
	await _testar_animacao_morte()
	await _testar_encaixe_animacao()
	await _testar_facao()
	await _testar_chegada()


# --- Testes ------------------------------------------------------------------

func _testar_inicio() -> void:
	await _nova_fase(FASE_PECAS)
	_checar(_cab.global_position.distance_to(Vector2(160, 896)) < 4.0, "Inicio põe o matuto no marcador")
	_checar(absf(_capi.global_position.x - 288.0) < 4.0, "Inicio põe a capivara no marcador")


func _testar_agua() -> void:
	await _nova_fase(FASE_PECAS)
	_colocar(_cab, Vector2(3000, 820))
	_colocar(_capi, Vector2(3200, 880))
	await _ticks(60)
	_checar(not _cab.esta_vivo(), "matuto morre na água funda")
	await _ticks(60)
	var pes := _capi.global_position.y - 896.0
	_checar(_capi.esta_vivo() and _capi.esta_na_agua() and absf(pes - 30.0) < 10.0,
		"capivara boia na superfície (pés %.0f px abaixo)" % pes)
	Input.action_press(&"p2_baixo")
	await _ticks(60)
	var fundo := _capi.global_position.y
	_checar(fundo > 960.0 and _capi.folego < _capi.folego_max, "capivara mergulha e gasta fôlego (%.1f s)" % _capi.folego)
	_checar(_capi.barra_folego.visible, "barrinha de fôlego aparece mergulhando")
	Input.action_release(&"p2_baixo")
	await _ticks(60)
	_checar(_capi.global_position.y < fundo - 30.0, "solta o ↓ e volta para a superfície")
	Input.action_press(&"p2_cima")
	await _ticks(25)
	Input.action_release(&"p2_cima")
	_checar(_capi.global_position.y < 896.0, "capivara pula para fora d'água")
	await _ticks(40)
	_colocar(_capi, Vector2(3200, 1000))
	_capi.folego = 0.1
	Input.action_press(&"p2_baixo")
	await _ticks(30)
	Input.action_release(&"p2_baixo")
	_checar(not _capi.esta_vivo(), "fôlego acabou: capivara morre")


func _testar_lama() -> void:
	await _nova_fase(FASE_PECAS)
	_colocar(_cab, Vector2(830, 820))
	await _ticks(70)
	_checar(not _cab.esta_vivo(), "matuto afunda e morre na lama")
	await _nova_fase(FASE_PECAS)
	_colocar(_capi, Vector2(560, 896))
	_colocar(_cab, Vector2(300, 896))
	Input.action_press(&"p2_direita")
	await _ticks(120)
	Input.action_release(&"p2_direita")
	_checar(_capi.esta_vivo() and _capi.global_position.x > 1060.0, "capivara atravessa a lama andando")


func _testar_tunel() -> void:
	await _nova_fase(FASE_PECAS)
	_colocar(_capi, Vector2(2200, 896))
	_colocar(_cab, Vector2(2150, 896))
	Input.action_press(&"p2_direita")
	Input.action_press(&"p1_direita")
	await _ticks(100)
	Input.action_release(&"p2_direita")
	Input.action_release(&"p1_direita")
	_checar(_capi.global_position.x > 2700.0, "capivara passa pelo túnel")
	_checar(_cab.global_position.x < 2300.0, "matuto não cabe no túnel")


func _testar_costas() -> void:
	await _nova_fase(FASE_PECAS)
	_colocar(_capi, Vector2(1200, 896))
	await _ticks(10)
	_colocar(_cab, Vector2(1200, 700))
	await _ticks(40)
	_checar(_cab.montado_em == _capi and _capi.cavaleiro == _cab, "matuto monta pulando em cima")
	var y0 := _capi.global_position.y
	Input.action_press(&"p2_cima")
	await _ticks(20)
	Input.action_release(&"p2_cima")
	_checar(absf(_capi.global_position.y - y0) < 1.0, "capivara NÃO pula com o matuto nas costas")
	Input.action_press(&"p2_direita")
	await _ticks(40)
	var vx := _capi.velocity.x
	Input.action_release(&"p2_direita")
	_checar(absf(vx - 384.0 * 0.7) < 6.0, "com o matuto, anda a 70%% (%.0f px/s)" % vx)
	await _ticks(20)
	_checar(_cab.montado_em == _capi, "matuto continua montado depois de andar")
	# Montado pega a pedra do chão; segurando, a capivara trava.
	var pedra := PEDRA.instantiate() as ObjetoFisico
	pedra.position = Vector2(_cab.global_position.x + 44.0, 880)
	_fase.add_child(pedra)
	await _ticks(10)
	await _apertar(&"p1_acao")
	_checar(_cab.segurando == pedra, "montado, o matuto pega a pedra")
	var x0 := _capi.global_position.x
	Input.action_press(&"p2_direita")
	await _ticks(30)
	Input.action_release(&"p2_direita")
	_checar(absf(_capi.global_position.x - x0) < 2.0, "matuto segurando algo: capivara não anda")
	await _apertar(&"p1_acao")
	_checar(_cab.segurando == null, "montado, arremessa a pedra")
	await _ticks(5)
	Input.action_press(&"p1_cima")
	Input.action_press(&"p1_direita")  # pulo de lado: reto para cima ele cai de novo nas costas
	await _ticks(40)
	Input.action_release(&"p1_cima")
	Input.action_release(&"p1_direita")
	_checar(_cab.montado_em == null and _capi.cavaleiro == null, "matuto desce pulando")


func _testar_costas_na_agua() -> void:
	await _nova_fase(FASE_PECAS)
	_fase.get_node("Pecas/Tronco").queue_free()
	_colocar(_capi, Vector2(2760, 896))
	await _ticks(10)
	_colocar(_cab, Vector2(2760, 700))
	await _ticks(40)
	_checar(_cab.montado_em == _capi, "montado na beira do poço")
	Input.action_press(&"p2_direita")
	await _ticks(60)
	Input.action_release(&"p2_direita")
	_checar(_capi.esta_vivo() and _cab.esta_vivo() and _capi.esta_na_agua(),
		"entrou na água com o matuto: não morre na hora")
	var y0 := _capi.global_position.y
	await _ticks(30)
	_checar(_capi.global_position.y > y0 + 20.0 and _cab.montado_em == _capi, "capivara afunda com o matuto nas costas")
	var limite := 300
	while _cab.esta_vivo() and limite > 0:
		await get_tree().physics_frame
		limite -= 1
	_checar(not _capi.esta_vivo() and not _cab.esta_vivo(), "matuto todo submerso: os dois morrem")
	# Encostar sem querer na capivara boiando: dá tempo de pular fora.
	await _nova_fase(FASE_PECAS)
	_fase.get_node("Pecas/Tronco").queue_free()
	_colocar(_capi, Vector2(2880, 900))
	await _ticks(60)
	_colocar(_cab, Vector2(2880, 760))
	await _ticks(25)
	_checar(_cab.montado_em == _capi and _cab.esta_vivo() and _capi.esta_vivo(),
		"matuto cai nas costas da capivara na água: ninguém morre na hora")
	Input.action_press(&"p1_cima")
	Input.action_press(&"p1_esquerda")
	await _ticks(45)
	Input.action_release(&"p1_cima")
	Input.action_release(&"p1_esquerda")
	await _ticks(60)
	_checar(_cab.esta_vivo() and _cab.global_position.x < 2816.0 and _capi.esta_vivo(),
		"matuto pula fora para a margem e os dois sobrevivem")
	_checar(absf(_capi.global_position.y - (896.0 + _capi.profundidade_boia)) < 12.0, "sem o matuto, a capivara volta a boiar")


func _testar_empurrar_e_boiar() -> void:
	await _nova_fase(FASE_PECAS)
	var tronco := _fase.get_node("Pecas/Tronco") as ObjetoFisico
	var caixa := _fase.get_node("Pecas/Caixa") as ObjetoFisico
	_colocar(_capi, Vector2(2600, 896))
	Input.action_press(&"p2_direita")
	await _ticks(70)
	Input.action_release(&"p2_direita")
	_checar(tronco.global_position.x > 2830.0, "capivara empurra o tronco para a água (x %.0f)" % tronco.global_position.x)
	await _ticks(90)
	_checar(absf(tronco.global_position.y - 894.0) < 8.0, "tronco boia (centro y %.0f)" % tronco.global_position.y)
	var x_caixa := caixa.global_position.x
	_colocar(_cab, Vector2(3320, 896))
	Input.action_press(&"p1_direita")
	await _ticks(30)
	Input.action_release(&"p1_direita")
	_checar(absf(caixa.global_position.x - x_caixa) < 1.0, "matuto não empurra a caixa")
	caixa.global_position = Vector2(3100, 860)
	await _ticks(120)
	_checar(absf(caixa.global_position.y - 896.0) < 8.0, "caixa boia (centro y %.0f)" % caixa.global_position.y)
	# Matuto em pé no tronco boiando não morre.
	_colocar(_cab, Vector2(tronco.global_position.x, 820))
	await _ticks(60)
	_checar(_cab.esta_vivo() and _cab.is_on_floor(), "matuto fica em pé no tronco boiando")


func _testar_pedra_volta() -> void:
	await _nova_fase(FASE_PECAS)
	var pedra := _fase.get_node("Pecas/Pedra") as ObjetoFisico
	await _ticks(20)
	var inicio := pedra.global_position
	pedra.global_position = Vector2(3000, 850)
	await _ticks(30)
	_checar(pedra.global_position.distance_to(inicio) < 4.0, "pedra que cai na água volta ao lugar")


func _testar_arremesso() -> void:
	await _nova_fase(FASE_PLANA)
	var pedra := PEDRA.instantiate() as ObjetoFisico
	pedra.position = Vector2(2840, 880)
	_fase.add_child(pedra)
	_colocar(_cab, Vector2(2800, 896))
	_colocar(_capi, Vector2(2400, 896))
	await _ticks(20)
	await _apertar(&"p1_acao")
	_checar(_cab.segurando == pedra, "matuto pega a pedra com F")
	var x0 := _cab.global_position.x
	await _apertar(&"p1_acao")
	var tiles := (await _onde_cai(pedra) - x0) / TILE
	_checar(absf(tiles - 6.0) <= 0.6, "arremesso no chão: %.1f tiles (alvo 6)" % tiles)
	# Pulando: arremessa no topo do pulo.
	pedra.global_position = Vector2(2840, 880)
	pedra.velocity = Vector2.ZERO
	_colocar(_cab, Vector2(2800, 896))
	await _ticks(20)
	await _apertar(&"p1_acao")
	Input.action_press(&"p1_cima")
	await _ticks(2)
	while _cab.velocity.y < 0.0:
		await get_tree().physics_frame
	x0 = _cab.global_position.x
	await _apertar(&"p1_acao")
	Input.action_release(&"p1_cima")
	tiles = (await _onde_cai(pedra) - x0) / TILE
	_checar(absf(tiles - 8.0) <= 0.8, "arremesso no topo do pulo: %.1f tiles (alvo ~8)" % tiles)


func _testar_arremessar_capivara() -> void:
	await _nova_fase(FASE_PLANA)
	_colocar(_cab, Vector2(2800, 896))
	_colocar(_capi, Vector2(2850, 896))
	await _ticks(20)
	await _apertar(&"p1_acao")
	_checar(_cab.segurando == _capi, "matuto pega a capivara com F")
	await _ticks(5)
	_checar(absf(_capi.global_position.y - (896.0 - _cab.altura_carga)) < 2.0, "capivara fica em cima da cabeça")
	await _apertar(&"p1_acao")
	Input.action_press(&"p2_esquerda")  # tentando controlar no ar: não deve conseguir
	await _ticks(20)
	_checar(_capi.esta_arremessada() and _capi.velocity.x > 0.0, "arremessada: voa sem controle")
	Input.action_release(&"p2_esquerda")
	while _capi.esta_arremessada():
		await get_tree().physics_frame
	var tiles := (_capi.global_position.x - 2800.0) / TILE
	_checar(tiles > 5.0, "capivara arremessada vai longe (%.1f tiles)" % tiles)
	var x0 := _capi.global_position.x
	Input.action_press(&"p2_direita")
	await _ticks(20)
	Input.action_release(&"p2_direita")
	_checar(_capi.global_position.x > x0 + 30.0, "depois de cair, a capivara volta a andar")


func _testar_botoes() -> void:
	await _nova_fase(FASE_PECAS)
	var portao := _fase.get_node("Pecas/PortaoFresta") as Porteira
	var y_fechado := portao.position.y
	# Capivara passa pela fresta de baixo da porteira até o botão.
	_colocar(_cab, Vector2(1500, 896))  # perto, senão a borda da câmera segura a capivara
	_colocar(_capi, Vector2(1700, 896))
	Input.action_press(&"p2_direita")
	await _ticks(50)
	Input.action_release(&"p2_direita")
	_checar(_capi.global_position.x > 1950.0, "capivara passa pela fresta da porteira")
	_colocar(_capi, Vector2(2016, 896))
	await _ticks(40)
	_checar(portao.aberta and portao.position.y < y_fechado - 150.0, "botão apertado abre a porteira")
	_colocar(_cab, Vector2(1700, 896))
	Input.action_press(&"p1_direita")
	await _ticks(70)
	Input.action_release(&"p1_direita")
	_checar(_cab.global_position.x > 2060.0, "com a porteira aberta, o matuto passa")
	_colocar(_capi, Vector2(2250, 896))
	await _ticks(40)
	_checar(not portao.aberta and absf(portao.position.y - y_fechado) < 1.0, "saiu do botão: porteira fecha")
	# Botão alto (fica apertado) com a pedra.
	var alto := _fase.get_node("Pecas/PortaoAlto") as Porteira
	var pedra := _fase.get_node("Pecas/Pedra") as ObjetoFisico
	pedra.global_position = Vector2(3808, 560)
	await _ticks(40)
	_checar(alto.aberta, "pedra no botão alto abre a porteira")
	pedra.global_position = Vector2(3600, 860)
	await _ticks(40)
	_checar(alto.aberta, "botão que fica apertado mantém a porteira aberta")


func _testar_porteira_esmaga() -> void:
	await _nova_fase(FASE_PECAS)
	var portao := _fase.get_node("Pecas/PortaoFresta") as Porteira
	_colocar(_cab, Vector2(1650, 896))  # perto, senão a borda da câmera segura a capivara
	_colocar(_capi, Vector2(2016, 896))  # no botão: abre
	await _ticks(40)
	_colocar(_cab, Vector2(1856, 896))  # embaixo da porteira aberta
	await _ticks(5)
	_checar(portao.aberta and _cab.esta_vivo(), "embaixo da porteira aberta não morre")
	_colocar(_capi, Vector2(2250, 896))  # sai do botão: fecha
	await _ticks(40)
	_checar(not portao.aberta and not _cab.esta_vivo(), "porteira fechando esmaga quem está embaixo")
	# A capivara na fresta (1 tile livre embaixo) não é esmagada.
	await _nova_fase(FASE_PECAS)
	portao = _fase.get_node("Pecas/PortaoFresta") as Porteira
	_colocar(_cab, Vector2(1650, 896))
	_colocar(_capi, Vector2(2016, 896))
	await _ticks(40)
	_colocar(_cab, Vector2(2016, 896))  # o matuto segura o botão
	await _ticks(5)
	_colocar(_capi, Vector2(1856, 896))  # capivara embaixo da porteira
	await _ticks(5)
	_colocar(_cab, Vector2(2250, 896))  # solta o botão
	await _ticks(40)
	_checar(not portao.aberta and _capi.esta_vivo(), "capivara na fresta não é esmagada")
	# Encostado do lado da porteira fechando não morre.
	_colocar(_cab, Vector2(1760, 896))
	await _ticks(5)
	_colocar(_capi, Vector2(2016, 896))
	await _ticks(10)
	_colocar(_capi, Vector2(2250, 896))
	await _ticks(40)
	_checar(_cab.esta_vivo(), "encostado do lado da porteira não morre")


func _testar_animacao_morte() -> void:
	await _nova_fase(FASE_PECAS)
	_colocar(_capi, Vector2(2700, 896))
	_colocar(_cab, Vector2(3000, 960))  # dentro da água funda
	await _ticks(10)
	_checar(not _cab.esta_vivo() and _cab.visible, "morreu: ainda aparece piscando")
	var fumacas := 0
	for i in 60:
		await get_tree().physics_frame
		fumacas = maxi(fumacas, _contar_fumaca(_fase))
	_checar(not _cab.visible and fumacas > 0, "depois de piscar some numa fumaça")
	_checar(_cab.collision_layer == 0, "morto não colide com ninguém")


func _testar_encaixe_animacao() -> void:
	await _nova_fase(FASE_PECAS)
	var capi := (load("res://personagens/capivara/capivara.tscn") as PackedScene).instantiate() as Capivara
	# Troca os quadros da cena por um SpriteFrames só com "parado" e "andando".
	var anim := capi.get_node("Visual/Animacao") as AnimatedSprite2D
	anim.sprite_frames = SpriteFrames.new()
	for nome in [&"parado", &"andando"]:
		anim.sprite_frames.add_animation(nome)
		anim.sprite_frames.add_frame(nome, PlaceholderTexture2D.new())
	var escala_base := anim.scale.y
	capi.position = Vector2(600, 890)
	_fase.add_child(capi)
	await _ticks(10)
	var poligono_visivel := false
	for filho in capi.get_node("Visual").get_children():
		if filho is Polygon2D and filho.visible:
			poligono_visivel = true
	_checar(not poligono_visivel and anim.animation == &"parado" and anim.is_playing(),
		"com Visual/Animacao, o desenho provisório some e toca \"parado\"")
	var boneco := capi.get_node("Visual/Boneco") as Boneco
	boneco.impulso(0.3)
	await get_tree().process_frame  # o sinal vem antes do _process: espera dois
	await get_tree().process_frame
	_checar(not boneco.visible and not is_equal_approx(anim.scale.y, escala_base),
		"o desenho por código some e o molejo passa para o sprite")
	capi.mudar_estado(&"andando")
	_checar(anim.animation == &"andando", "trocar de estado troca a animação")
	capi.mudar_estado(&"nadando")
	_checar(anim.animation == &"andando", "estado sem animação não quebra (mantém a anterior)")
	capi.queue_free()


func _contar_fumaca(no: Node) -> int:
	var n := 1 if no is Fumaca else 0
	for filho in no.get_children():
		n += _contar_fumaca(filho)
	return n


func _testar_facao() -> void:
	await _nova_fase(FASE_PECAS)
	var mato := _fase.get_node("Pecas/Mato")
	_colocar(_cab, Vector2(4300, 896))
	await _ticks(10)
	_cab.segurando = _capi  # com algo na mão o facão não sai
	await _apertar(&"p1_ataque")
	await _ticks(20)
	_checar(is_instance_valid(mato), "segurando algo, o facão não corta")
	_cab.segurando = null
	_colocar(_capi, Vector2(3000, 896))
	await _ticks(10)
	await _apertar(&"p1_ataque")
	await _ticks(20)
	_checar(not is_instance_valid(mato), "facão corta o mato")
	var ponte := _fase.get_node("Pecas/PonteLevadica") as PlataformaCorda
	_colocar(_cab, Vector2(4440, 896))
	await _ticks(10)
	await _apertar(&"p1_ataque")
	await _ticks(60)
	_checar(ponte.cortada, "facão corta a corda da ponte")
	_checar(absf(ponte._plataforma.rotation - PI * 0.5) < 0.01, "ponte tomba e fica deitada")
	Input.action_press(&"p1_direita")
	await _ticks(120)
	Input.action_release(&"p1_direita")
	_checar(_cab.esta_vivo() and _cab.global_position.x > 5060.0, "matuto atravessa a ponte")
	var cai := _fase.get_node("Pecas/PlataformaQueCai") as PlataformaCorda
	_colocar(_cab, Vector2(5200, 896))
	await _ticks(10)
	await _apertar(&"p1_ataque")
	await _ticks(60)
	var topo := cai.global_position.y + cai._plataforma.position.y - 12.0
	_checar(cai.cortada and absf(topo - 1000.0) < 4.0, "plataforma cai no fundo do buraco (topo y %.0f)" % topo)


func _testar_chegada() -> void:
	await _nova_fase(FASE_PECAS)
	_concluiu = false
	_colocar(_cab, Vector2(5850, 896))
	await _ticks(10)
	_checar(not _concluiu, "só o matuto na chegada não termina a fase")
	_colocar(_capi, Vector2(5900, 896))
	await _ticks(10)
	_checar(_concluiu, "os dois na chegada: fase concluída")


# --- utilidades ---------------------------------------------------------------

func _nova_fase(cena: PackedScene) -> void:
	for acao in [&"p1_esquerda", &"p1_direita", &"p1_cima", &"p1_acao", &"p1_ataque",
			&"p2_esquerda", &"p2_direita", &"p2_cima", &"p2_baixo"]:
		Input.action_release(acao)
	if _fase:
		_fase.queue_free()
		await get_tree().process_frame
	_fase = cena.instantiate()
	add_child(_fase)
	_cab = _fase.get_node("Matuto")
	_capi = _fase.get_node("Capivara")
	await _ticks(5)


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


func _onde_cai(obj: ObjetoFisico) -> float:
	await _ticks(3)
	for i in 240:
		await get_tree().physics_frame
		if obj.is_on_floor():
			break
	return obj.global_position.x


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _checar(ok: bool, descricao: String) -> void:
	print(("  ok      " if ok else "  FALHOU  ") + descricao)
	if not ok:
		_falhas += 1
