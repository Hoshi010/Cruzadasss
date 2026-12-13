extends Node
## Confere os efeitos sonoros: todo som que o código toca está registrado no Audio,
## e os sons provisórios são curtos e não estouram.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://testes/teste_sons.tscn

const PASTAS := ["res://personagens", "res://inimigos", "res://pecas", "res://ui", "res://autoload", "res://fases"]

var _falhas: int = 0


func _ready() -> void:
	var usados := {}
	var busca := RegEx.create_from_string("tocar_sfx(?:\\.bind)?\\(&\"(\\w+)\"")
	for pasta in PASTAS:
		for arquivo in _scripts(pasta):
			for achado in busca.search_all(FileAccess.get_file_as_string(arquivo)):
				usados[achado.get_string(1)] = arquivo
	var faltando: Array[String] = []
	for nome in usados:
		if not Audio._sfx.has(StringName(nome)):
			faltando.append("%s (%s)" % [nome, usados[nome].get_file()])
	_checar(usados.size() >= 10, "o código toca sons (%d nomes)" % usados.size())
	_checar(faltando.is_empty(), "todo som tocado está registrado %s" % str(faltando))

	var ruins: Array[String] = []
	for nome in Audio._sfx:
		var som := Audio._sfx[nome] as AudioStreamWAV
		if som == null:
			continue
		var duracao := som.get_length()
		var pico := 0
		for i in range(0, som.data.size(), 2):
			pico = maxi(pico, absi(som.data.decode_s16(i)))
		if duracao <= 0.0 or duracao > 1.0 or pico >= 32767 or pico < 1000:
			ruins.append("%s (%.2f s, pico %d)" % [nome, duracao, pico])
	_checar(ruins.is_empty(), "sons provisórios curtos, audíveis e sem estourar %s" % str(ruins))

	Audio.tocar_sfx(&"pulo")
	Audio.tocar_sfx(&"chegada", 0.0)
	await get_tree().create_timer(0.3).timeout
	_checar(true, "tocar sons não dá erro")
	print("\n%s (%d falha(s))" % ["TUDO OK" if _falhas == 0 else "FALHOU", _falhas])
	# Som tocando na hora de fechar deixa aviso de vazamento: para tudo e espera um pouco.
	Audio.parar_tudo()
	await get_tree().create_timer(0.1, true).timeout
	get_tree().quit(1 if _falhas > 0 else 0)


func _scripts(pasta: String) -> Array[String]:
	var lista: Array[String] = []
	var dir := DirAccess.open(pasta)
	if dir == null:
		return lista
	for arquivo in dir.get_files():
		if arquivo.ends_with(".gd"):
			lista.append(pasta.path_join(arquivo))
	for sub in dir.get_directories():
		lista.append_array(_scripts(pasta.path_join(sub)))
	return lista


func _checar(ok: bool, texto: String) -> void:
	print("  %s  %s" % ["ok    " if ok else "FALHOU", texto])
	if not ok:
		_falhas += 1
