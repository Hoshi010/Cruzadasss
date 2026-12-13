class_name Controles
extends RefCounted
## Monta a tabela de controles a partir do Input Map (Projeto > Configurações > Mapa de Entrada).
## Se alguém trocar uma tecla lá, o menu mostra a tecla nova sem mexer aqui.

## O que aparece na tabela: [título, ação esquerda, ação direita (ou ""), texto da ação].
const LINHAS := {
	"Matuto (P1)": [
		[&"p1_esquerda", &"p1_direita", "Andar"],
		[&"p1_cima", &"", "Pular"],
		[&"p1_acao", &"", "Pegar e arremessar"],
		[&"p1_ataque", &"", "Facão"],
	],
	"Capivara (P2)": [
		[&"p2_esquerda", &"p2_direita", "Andar"],
		[&"p2_cima", &"", "Pular"],
		[&"p2_baixo", &"", "Mergulhar"],
	],
	"Os dois": [
		[&"reiniciar", &"", "Reiniciar a fase"],
		[&"pausar", &"", "Pausar"],
		[&"tela_cheia", &"", "Tela cheia"],
	],
}

const NOMES_TECLAS := {
	"Left": "seta esquerda", "Right": "seta direita", "Up": "seta p/ cima", "Down": "seta p/ baixo",
	"Escape": "Esc", "Space": "Espaço", "Enter": "Enter",
}

const NOMES_BOTOES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "Back", JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "direcional", JOY_BUTTON_DPAD_DOWN: "direcional",
	JOY_BUTTON_DPAD_LEFT: "direcional", JOY_BUTTON_DPAD_RIGHT: "direcional",
}


## Preenche `grade` (GridContainer de 3 colunas) com: ação | teclado | controle.
static func preencher(grade: GridContainer) -> void:
	for filho in grade.get_children():
		filho.queue_free()
	grade.columns = 3
	for titulo in LINHAS:
		_celula(grade, titulo, true)
		_celula(grade, "Teclado", true)
		_celula(grade, "Controle", true)
		for linha in LINHAS[titulo]:
			_celula(grade, linha[2])
			_celula(grade, _teclado(linha[0], linha[1]))
			_celula(grade, _controle(linha[0]))


static func _teclado(acao: StringName, par: StringName) -> String:
	var a := nome_tecla(acao)
	if par == &"":
		return a
	var b := nome_tecla(par)
	if a == "seta esquerda" and b == "seta direita":
		return "setas"
	return "%s  %s" % [a, b]


## Nome da primeira tecla ligada à ação ("A", "seta p/ cima", "Esc"...).
static func nome_tecla(acao: StringName) -> String:
	if not InputMap.has_action(acao):
		return "-"
	for e in InputMap.action_get_events(acao):
		if e is InputEventKey:
			var codigo: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
			var nome := OS.get_keycode_string(codigo)
			return NOMES_TECLAS.get(nome, nome)
	return "-"


## Nome do botão do controle ligado à ação (alavanca conta como "alavanca").
static func nome_botao(acao: StringName) -> String:
	return _controle(acao)


## Substitui marcadores como {p1_cima}, {p1_andar}, {p2_andar}, {p1_acao}, {p1_ataque},
## {p2_cima}, {p2_baixo}, {reiniciar} pela tecla ou botão real do Input Map.
static func formatar_dica(texto: String, usando_controle: bool = false) -> String:
	var pares := {
		"{p1_andar}": _controle(&"p1_esquerda") if usando_controle else _teclado(&"p1_esquerda", &"p1_direita"),
		"{p2_andar}": _controle(&"p2_esquerda") if usando_controle else _teclado(&"p2_esquerda", &"p2_direita"),
	}
	var saida := texto
	for chave: String in pares:
		saida = saida.replace(chave, pares[chave])
	var acoes: Array[StringName] = [
		&"p1_esquerda", &"p1_direita", &"p1_cima", &"p1_baixo", &"p1_acao", &"p1_ataque",
		&"p2_esquerda", &"p2_direita", &"p2_cima", &"p2_baixo", &"p2_acao",
		&"reiniciar", &"pausar", &"tela_cheia",
	]
	for acao in acoes:
		var marcador := "{%s}" % String(acao)
		if saida.contains(marcador):
			var rotulo := _controle(acao) if usando_controle else nome_tecla(acao)
			saida = saida.replace(marcador, rotulo)
	return saida


## Nome do botão do controle ligado à ação (alavanca conta como "alavanca").
static func _controle(acao: StringName) -> String:
	if not InputMap.has_action(acao):
		return "-"
	for e in InputMap.action_get_events(acao):
		if e is InputEventJoypadButton and NOMES_BOTOES.has(e.button_index):
			var nome: String = NOMES_BOTOES[e.button_index]
			return "alavanca ou direcional" if nome == "direcional" else nome
	return "-"


static func _celula(grade: GridContainer, texto: String, destaque: bool = false) -> void:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.add_theme_font_size_override(&"font_size", 36 if destaque else 30)
	if not destaque:
		rotulo.add_theme_color_override(&"font_color", Color(0.3, 0.28, 0.26))
	grade.add_child(rotulo)
