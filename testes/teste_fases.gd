extends Node
## Abre cada fase da lista do GameManager e confere se ela está jogável:
## tem Caboclo, Capivara, câmera e chegada; o Inicio põe os dois no chão; ninguém
## morre parado por 3 s. Sai com 0 se todas passaram.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://testes/teste_fases.tscn

var _falhas: int = 0
var _mortes: int = 0


func _ready() -> void:
	Eventos.jogador_morreu.disconnect(GameManager._ao_jogador_morrer)
	Eventos.fase_concluida.disconnect(GameManager._ao_concluir_fase)
	Eventos.jogador_morreu.connect(func(_j: Node) -> void: _mortes += 1)
	_testar_avisos_fase_vazia()
	for caminho in GameManager.fases:
		await _testar(caminho)
	print("\n%s (%d falha(s))" % ["TUDO OK" if _falhas == 0 else "FALHOU", _falhas])
	# Som tocando na hora de fechar deixa aviso de vazamento: para tudo e espera um pouco.
	Audio.parar_tudo()
	await get_tree().create_timer(0.1, true).timeout
	get_tree().quit(1 if _falhas > 0 else 0)


func _testar_avisos_fase_vazia() -> void:
	print("fase vazia")
	var vazia := Fase.new()
	var avisos := vazia._get_configuration_warnings()
	_checar(avisos.size() == 5, "fase vazia avisa o que falta (%d avisos)" % avisos.size())
	vazia.free()


func _testar(caminho: String) -> void:
	print(caminho)
	var cena := load(caminho) as PackedScene
	if cena == null:
		_checar(false, "carrega a cena")
		return
	var fase := cena.instantiate()
	add_child(fase)
	_mortes = 0
	var cab := fase.get_node_or_null(^"Caboclo") as BaseJogador
	var capi := fase.get_node_or_null(^"Capivara") as BaseJogador
	_checar(fase is Fase, "raiz usa fases/fase.gd")
	_checar(cab != null and capi != null, "tem Caboclo e Capivara")
	_checar(_achar(fase, func(n: Node) -> bool: return n is CameraDupla), "tem CameraDupla")
	_checar(_achar(fase, func(n: Node) -> bool: return n is Chegada), "tem Chegada")
	var avisos: PackedStringArray = (fase as Fase)._get_configuration_warnings() if fase is Fase else PackedStringArray()
	_checar(avisos.is_empty(), "sem avisos de montagem %s" % str(avisos))
	for i in 180:
		await get_tree().physics_frame
	if cab and capi:
		_checar(cab.is_on_floor() and capi.is_on_floor(), "os dois começam no chão")
	_checar(_mortes == 0, "ninguém morre parado por 3 s")
	fase.queue_free()
	await get_tree().process_frame


func _achar(raiz: Node, teste: Callable) -> bool:
	if teste.call(raiz):
		return true
	for filho in raiz.get_children():
		if _achar(filho, teste):
			return true
	return false


func _checar(ok: bool, descricao: String) -> void:
	print(("  ok      " if ok else "  FALHOU  ") + descricao)
	if not ok:
		_falhas += 1
