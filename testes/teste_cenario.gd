extends Node
## Confere o fundo parallax (cenario/cenario.tscn) nos três horários e nas fases de teste.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://testes/teste_cenario.tscn

const CENA := preload("res://cenario/cenario.tscn")
const FASES := {
	"res://fases/teste_01.tscn": Cenario.Tema.MANHA,
	"res://fases/teste_02.tscn": Cenario.Tema.POR_DO_SOL,
	"res://fases/teste_03.tscn": Cenario.Tema.NOITE,
}

var _falhas: int = 0


func _ready() -> void:
	for tema in Cenario.Tema.values():
		await _testar_tema(tema)
	for caminho in FASES:
		var fase := (load(caminho) as PackedScene).instantiate()
		var cenario := fase.get_node_or_null(^"Cenario") as Cenario
		_checar(cenario != null and cenario.tema == FASES[caminho],
			"%s usa o horário certo" % caminho.get_file())
		fase.free()
	print("\n%s (%d falha(s))" % ["TUDO OK" if _falhas == 0 else "FALHOU", _falhas])
	# Som tocando na hora de fechar deixa aviso de vazamento: para tudo e espera um pouco.
	Audio.parar_tudo()
	await get_tree().create_timer(0.1, true).timeout
	get_tree().quit(1 if _falhas > 0 else 0)


func _testar_tema(tema: Cenario.Tema) -> void:
	var nome: String = Cenario.Tema.keys()[tema]
	print(nome)
	var cenario := CENA.instantiate() as Cenario
	cenario.tema = tema
	cenario.tingir_fase = true  # desligado por padrão no estilo a lápis; aqui testa a tinta
	add_child(cenario)
	await get_tree().process_frame
	var camadas: Array[Parallax2D] = []
	for filho in cenario.get_children():
		if filho is Parallax2D:
			camadas.append(filho)
	_checar(camadas.size() >= 6, "tem 6 ou mais camadas de profundidade (%d)" % camadas.size())
	var escalas_ok := true
	for i in range(1, camadas.size()):
		if camadas[i].scroll_scale.x < camadas[i - 1].scroll_scale.x or camadas[i].z_index < camadas[i - 1].z_index:
			escalas_ok = false
	_checar(escalas_ok, "camadas mais perto andam mais rápido e ficam na frente")
	var frente := cenario.get_node(^"Frente") as Parallax2D
	_checar(frente.z_index > 0 and frente.scroll_scale.x > 1.0, "camada da frente passa na frente do jogo")
	var abaixo_do_chao := true
	for planta in frente.get_children():
		if planta is PlantaCenario and planta.position.y - planta.altura < Cenario.CHAO + 60.0:
			abaixo_do_chao = false
	_checar(abaixo_do_chao, "a frente fica abaixo da linha do chão (não tapa quem joga)")
	var serra := cenario.get_node(^"SerraLonge").get_child(0) as SilhuetaCenario
	_checar(absf(serra.altura_em(0.0) - serra.altura_em(Cenario.LARGURA)) < 0.5, "serra emenda sem degrau ao repetir")
	# Coisas vivas: guarda o estado e confere que mudou depois de alguns quadros.
	var bando := cenario.get_node(^"Bichos").get_child(0) as BandoCenario
	var catavento := _achar(cenario, func(n: Node) -> bool: return n is CataventoCenario) as CataventoCenario
	var planta := _achar(cenario.get_node(^"Vegetacao"), func(n: Node) -> bool: return n is PlantaCenario) as PlantaCenario
	var t_bando := bando._t
	var angulo := catavento._angulo
	var giro := planta.rotation + planta.skew
	# O cenário anda em degraus de 1/12 s: espera alguns degraus.
	await get_tree().create_timer(0.3).timeout
	_checar(bando._t > t_bando and catavento._angulo > angulo and not is_equal_approx(planta.rotation + planta.skew, giro),
		"bichos voam, catavento gira e plantas balançam")
	var nuvens := cenario.get_node_or_null(^"Nuvens") as Parallax2D
	_checar(nuvens != null and nuvens.scroll_offset.x != 0.0, "nuvens andam sozinhas")
	_checar(is_equal_approx(fposmod(bando._t * Lapis.FPS + 0.5, 1.0), 0.5),
		"bichos andam em degraus de 1/12 s (FPS baixo do lápis)")
	var luz := cenario.get_node_or_null(^"Luz") as CanvasModulate
	match tema:
		Cenario.Tema.MANHA:
			_checar(luz != null and luz.color == Color.WHITE, "manhã não escurece a fase")
			_checar(bando.tipo == BandoCenario.Tipo.ASA_BRANCA, "manhã tem asa-branca")
		Cenario.Tema.POR_DO_SOL:
			_checar(luz != null and luz.color.b < luz.color.r, "pôr do sol deixa a fase alaranjada")
			_checar(bando.tipo == BandoCenario.Tipo.URUBU, "pôr do sol tem urubus")
		Cenario.Tema.NOITE:
			_checar(luz != null and luz.color.r < 0.7, "noite escurece a fase")
			_checar(bando.tipo == BandoCenario.Tipo.MORCEGO, "noite tem morcegos")
			var ceu := cenario.get_node(^"Ceu").get_child(0) as CeuCenario
			_checar(ceu.estrelas and ceu._estrelas.size() > 100, "noite tem céu estrelado")
			_checar(_achar(cenario, func(n: Node) -> bool: return n is VagalumesCenario) != null, "noite tem vaga-lumes")
	cenario.queue_free()
	await get_tree().process_frame


func _achar(no: Node, condicao: Callable) -> Node:
	if condicao.call(no):
		return no
	for filho in no.get_children():
		var achado := _achar(filho, condicao)
		if achado:
			return achado
	return null


func _checar(ok: bool, texto: String) -> void:
	print("  %s  %s" % ["ok    " if ok else "FALHOU", texto])
	if not ok:
		_falhas += 1
