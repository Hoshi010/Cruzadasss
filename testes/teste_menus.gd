extends Node
## Confere menu inicial, pausa, título da fase e tela de fim passando pelo GameManager.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://testes/teste_menus.tscn

var _falhas: int = 0


func _ready() -> void:
	# Sai de "cena atual" para o GameManager poder trocar de cena sem apagar o teste.
	var lugar := Node.new()
	get_tree().root.add_child.call_deferred(lugar)
	await get_tree().process_frame
	get_tree().current_scene = lugar

	Preferencias.arquivo = "user://teste_preferencias.cfg"  # não mexe nas preferências de quem joga
	_checar(Controles.nome_tecla(&"p1_cima") == "W" and Controles.nome_tecla(&"p2_cima") == "seta p/ cima"
		and Controles.nome_tecla(&"pausar") == "Esc", "nomes das teclas saem do Input Map")

	print("menu inicial")
	GameManager.ir_para_menu()
	await _esperar(0.8)
	var menu := get_tree().current_scene
	_checar(menu.scene_file_path == GameManager.cena_menu, "abre o menu inicial")
	_checar(_foco() == "Jogar", "Jogar começa com o foco (teclado e controle)")
	var grade := menu.find_child("GradeControles", true, false) as GridContainer
	_checar(grade.get_child_count() >= 3 * 12, "tabela de controles preenchida")
	(menu.find_child("Controles", true, false) as Button).pressed.emit()
	await _esperar(0.1)
	_checar(_foco() == "VoltarControles", "Controles abre a tabela com foco no Voltar")
	_apertar(&"ui_cancel")
	await _esperar(0.1)
	_checar(_foco() == "Controles" and (menu.find_child("Menu", true, false) as Control).visible,
		"Esc volta para o menu")
	(menu.find_child("Configuracoes", true, false) as Button).pressed.emit()
	await _esperar(0.1)
	_checar(_foco() == "VoltarConfiguracoes", "Configurações abre com foco no Voltar")
	var efeitos := menu.find_child("Efeitos", true, false) as HSlider
	efeitos.value = 30
	var volume := db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Audio.BARRAMENTO_SFX)))
	_checar(is_equal_approx(volume, 0.3) and FileAccess.file_exists(Preferencias.arquivo),
		"volume dos efeitos muda na hora e fica salvo")
	efeitos.value = 80
	var efeitos_tela := menu.find_child("EfeitosTela", true, false) as Button
	efeitos_tela.button_pressed = false
	_checar(not Preferencias.efeitos_tela and efeitos_tela.text == "Desligados",
		"tremor e distorção desliga e o botão mostra")
	efeitos_tela.button_pressed = true
	_apertar(&"ui_cancel")
	await _esperar(0.1)
	_checar(_foco() == "Configuracoes" and (menu.find_child("Logo", true, false) as Control).visible,
		"Esc fecha as configurações e a logo volta")
	_apertar(&"reiniciar")
	await _esperar(0.8)
	_checar(get_tree().current_scene == menu, "R no menu não abre fase")

	print("fase e pausa")
	(menu.find_child("Jogar", true, false) as Button).pressed.emit()
	await _esperar(0.9)
	var fase := get_tree().current_scene
	_checar(fase is Fase and GameManager.indice_atual == 0, "Jogar abre a primeira fase")
	_checar(GameManager._titulo.modulate.a > 0.5 and GameManager._titulo._numero.text == "Fase 1",
		"mostra \"Fase 1\"")
	_apertar(&"pausar")
	await _esperar(0.1)
	_checar(get_tree().paused and GameManager._pausa.visible and _foco() == "Continuar", "Esc pausa com foco em Continuar")
	_checar(GameManager._titulo.modulate.a == 0.0, "o título da fase some ao pausar")
	(GameManager._pausa.find_child("Controles", true, false) as Button).pressed.emit()
	await _esperar(0.1)
	_apertar(&"pausar")
	await _esperar(0.1)
	_checar(get_tree().paused and _foco() == "Controles", "Esc na tabela volta ao menu de pausa sem despausar")
	(GameManager._pausa.find_child("Configuracoes", true, false) as Button).pressed.emit()
	await _esperar(0.1)
	_checar(_foco() == "VoltarConfiguracoes", "Configurações abre na pausa")
	_apertar(&"pausar")
	await _esperar(0.1)
	_checar(get_tree().paused and _foco() == "Configuracoes", "Esc nas configurações volta à pausa")
	_apertar(&"pausar")
	await _esperar(0.1)
	_checar(not get_tree().paused and not GameManager._pausa.visible, "Esc de novo continua o jogo")
	_apertar(&"pausar")
	await _esperar(0.1)
	var cab := get_tree().current_scene.get_node(^"Matuto") as BaseJogador
	var aperto := InputEventAction.new()
	aperto.action = &"p1_cima"
	aperto.pressed = true
	Input.parse_input_event(aperto)  # A no controle: confirma o Continuar e também é o pulo
	GameManager.continuar()
	await _esperar(0.25)
	var solta := InputEventAction.new()
	solta.action = &"p1_cima"
	Input.parse_input_event(solta)
	_checar(not get_tree().paused and cab.is_on_floor(), "confirmar o Continuar com A não faz pular")
	_apertar(&"pausar")
	await _esperar(0.1)
	(GameManager._pausa.find_child("Reiniciar", true, false) as Button).pressed.emit()
	await _esperar(0.9)
	_checar(get_tree().current_scene is Fase and get_tree().current_scene != fase and not get_tree().paused,
		"Reiniciar recarrega a fase despausada")
	_apertar(&"pausar")
	await _esperar(0.1)
	(GameManager._pausa.find_child("Menu", true, false) as Button).pressed.emit()
	await _esperar(0.9)
	_checar(get_tree().current_scene.scene_file_path == GameManager.cena_menu and not get_tree().paused
		and not GameManager._pausa.visible, "Menu inicial volta ao menu despausado")

	print("fim")
	GameManager.carregar_fase(GameManager.fases.size())
	await _esperar(0.9)
	_checar(get_tree().current_scene.scene_file_path == GameManager.cena_fim, "depois da última fase vem o fim")
	_apertar(&"pausar")
	await _esperar(0.9)
	_checar(get_tree().current_scene.scene_file_path == GameManager.cena_menu, "Esc no fim vai para o menu")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(Preferencias.arquivo))
	print("\n%s (%d falha(s))" % ["TUDO OK" if _falhas == 0 else "FALHOU", _falhas])
	# Som tocando na hora de fechar deixa aviso de vazamento: para tudo e espera um pouco.
	Audio.parar_tudo()
	await get_tree().create_timer(0.1, true).timeout
	get_tree().quit(1 if _falhas > 0 else 0)


func _foco() -> String:
	var dono := get_viewport().gui_get_focus_owner()
	return String(dono.name) if dono else ""


func _apertar(acao: StringName) -> void:
	var e := InputEventAction.new()
	e.action = acao
	e.pressed = true
	Input.parse_input_event(e)
	var solta := InputEventAction.new()
	solta.action = acao
	Input.parse_input_event(solta)


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos, true).timeout


func _checar(ok: bool, texto: String) -> void:
	print("  %s  %s" % ["ok    " if ok else "FALHOU", texto])
	if not ok:
		_falhas += 1
