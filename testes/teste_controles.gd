extends Node
## Confere o mapa de controles: teclado e controle (gamepad) para os dois jogadores.
## Controle 1 move só o caboclo (P1); controle 2 move só a capivara (P2).
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://testes/teste_controles.tscn

const ACOES := [&"esquerda", &"direita", &"cima", &"baixo", &"acao"]

var _falhas: int = 0


func _ready() -> void:
	for p in [1, 2]:
		for sufixo in ACOES:
			var acao := StringName("p%d_%s" % [p, sufixo])
			var tem_tecla := false
			var tem_controle := false
			var aparelho_certo := true
			for e in InputMap.action_get_events(acao):
				if e is InputEventKey:
					tem_tecla = true
				elif e is InputEventJoypadButton or e is InputEventJoypadMotion:
					tem_controle = true
					aparelho_certo = aparelho_certo and e.device == p - 1
			_checar(tem_tecla and tem_controle and aparelho_certo, "%s: teclado e controle %d" % [acao, p])
	_checar(_tem_controle(&"p1_ataque"), "facão no controle")
	_checar(_tem_controle(&"pausar") and _tem_controle(&"reiniciar"), "pausar e reiniciar no controle")
	await _testar_alavanca()
	print("\n%s (%d falha(s))" % ["TUDO OK" if _falhas == 0 else "FALHOU", _falhas])
	# Som tocando na hora de fechar deixa aviso de vazamento: para tudo e espera um pouco.
	Audio.parar_tudo()
	await get_tree().create_timer(0.1, true).timeout
	get_tree().quit(1 if _falhas > 0 else 0)


func _testar_alavanca() -> void:
	_mover_alavanca(0, 1.0)
	await get_tree().process_frame
	_checar(is_equal_approx(Input.get_axis(&"p1_esquerda", &"p1_direita"), 1.0)
		and is_zero_approx(Input.get_axis(&"p2_esquerda", &"p2_direita")),
		"alavanca do controle 1 move só o P1")
	_mover_alavanca(0, 0.0)
	_mover_alavanca(1, -1.0)
	await get_tree().process_frame
	_checar(is_equal_approx(Input.get_axis(&"p2_esquerda", &"p2_direita"), -1.0)
		and is_zero_approx(Input.get_axis(&"p1_esquerda", &"p1_direita")),
		"alavanca do controle 2 move só o P2")
	_mover_alavanca(1, 0.0)
	await get_tree().process_frame


func _mover_alavanca(aparelho: int, valor: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = aparelho
	e.axis = JOY_AXIS_LEFT_X
	e.axis_value = valor
	Input.parse_input_event(e)


func _tem_controle(acao: StringName) -> bool:
	for e in InputMap.action_get_events(acao):
		if e is InputEventJoypadButton or e is InputEventJoypadMotion:
			return true
	return false


func _checar(ok: bool, texto: String) -> void:
	print("  %s  %s" % ["ok    " if ok else "FALHOU", texto])
	if not ok:
		_falhas += 1
