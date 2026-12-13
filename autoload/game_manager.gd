extends Node
## Fluxo do jogo (autoload "GameManager").
##
## - Guarda a ordem das fases.
## - Qualquer morte reinicia a FASE INTEIRA (decisão da equipe).
## - Os dois chegaram ao ponto B -> próxima fase.
## - Depois da última fase -> tela de fim (o final ainda vai ser decidido).
## - R reinicia a fase; Esc (ou Start) abre o menu de pausa.
## - Mostra "Fase X" quando a fase começa.
## - F11 ou Alt+Enter liga e desliga a tela cheia.

## Ordem das fases.
var fases: Array[String] = [
	"res://fases/fase_01.tscn",
	"res://fases/fase_02.tscn",
	"res://fases/fase_03.tscn",
]

## Tela mostrada depois da última fase (agradecimento e créditos).
var cena_fim: String = "res://ui/tela_fim.tscn"

## Menu inicial (Jogar, Controles, Créditos, Sair).
var cena_menu: String = "res://ui/menu_principal.tscn"

## Tempo entre a morte e o reinício, para o jogador ver o que aconteceu.
var espera_apos_morte: float = 1.0

## Duração de cada metade da troca de tela (cobrir / descobrir). Os riscos andam em
## degraus de 1/12 s, então 0,33 s são 4 quadros do lápis.
var duracao_fade: float = 0.33

const TRANSICAO := preload("res://efeitos/transicao.gdshader")
const CENA_PAUSA := preload("res://ui/menu_pausa.tscn")
const CENA_TITULO := preload("res://ui/titulo_fase.tscn")

var indice_atual: int = 0
var tentativas_fase: int = 1
var _trocando_cena: bool = false
var _fade: ColorRect
var _pausa: MenuPausa
var _titulo: TituloFase


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_titulo = CENA_TITULO.instantiate()
	_camada(80).add_child(_titulo)
	_pausa = CENA_PAUSA.instantiate()
	_camada(90).add_child(_pausa)
	_criar_fade()
	Preferencias.carregar()  # o volume é aplicado pelo Audio, que cria os barramentos
	if not OS.has_feature("web"):  # no navegador a tela cheia só abre com um clique
		Preferencias.aplicar_tela_cheia()
	Eventos.jogador_morreu.connect(_ao_jogador_morrer)
	Eventos.fase_concluida.connect(_ao_concluir_fase)
	# Se a fase foi aberta direto pelo editor (F6), descobre qual é o índice dela.
	var cena := get_tree().current_scene
	if cena and fases.has(cena.scene_file_path):
		indice_atual = fases.find(cena.scene_file_path)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"tela_cheia"):
		alternar_tela_cheia()
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed(&"pausar"):
		if get_tree().paused:
			if not _pausa.voltar():
				continuar()
		elif _na_fase() and not _trocando_cena:
			pausar()
		elif _no_fim():
			ir_para_menu()
		else:
			return
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed(&"reiniciar") and not get_tree().paused:
		if _na_fase() or _no_fim():
			reiniciar_fase()
			get_viewport().set_input_as_handled()


func alternar_tela_cheia() -> void:
	Preferencias.tela_cheia = not Preferencias.tela_cheia
	Preferencias.aplicar_tela_cheia()
	Preferencias.salvar()


func pausar() -> void:
	get_tree().paused = true
	_titulo.esconder()  # "Fase X" não fica atrás do menu
	_pausa.abrir()


func continuar() -> void:
	_pausa.fechar()
	# Espera dois ticks: o botão que confirmou (A no controle) também é o pulo,
	# e sem isso os personagens pulariam ao voltar.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not _pausa.visible:
		get_tree().paused = false


func ir_para_menu() -> void:
	indice_atual = 0
	tentativas_fase = 1
	_trocar_cena(cena_menu)


func carregar_fase(indice: int) -> void:
	if indice >= fases.size():
		indice_atual = 0  # na tela de fim, R recomeça da primeira fase
		tentativas_fase = 1
		_trocar_cena(cena_fim)
		return
	if indice != indice_atual:
		tentativas_fase = 1
	indice_atual = indice
	_trocar_cena(fases[indice], indice)


func reiniciar_fase() -> void:
	if _no_fim():
		tentativas_fase = 1
	else:
		tentativas_fase += 1
	carregar_fase(indice_atual)


func proxima_fase() -> void:
	carregar_fase(indice_atual + 1)


func _ao_jogador_morrer(_jogador: Node) -> void:
	if _trocando_cena:
		return
	_trocando_cena = true  # evita reiniciar duas vezes se os dois morrerem juntos
	await get_tree().create_timer(espera_apos_morte, false).timeout
	_trocando_cena = false
	reiniciar_fase()


func _ao_concluir_fase() -> void:
	proxima_fase()


func _na_fase() -> bool:
	return get_tree().current_scene is Fase


func _no_fim() -> bool:
	var cena := get_tree().current_scene
	return cena != null and cena.scene_file_path == cena_fim


func _trocar_cena(caminho: String, indice: int = -1) -> void:
	if _trocando_cena:
		return
	if not ResourceLoader.exists(caminho):
		push_error("GameManager: cena '%s' não existe." % caminho)
		return
	_trocando_cena = true
	await _animar_fade(1.0)
	_pausa.fechar()
	get_tree().paused = false
	get_tree().change_scene_to_file(caminho)
	await get_tree().scene_changed
	_trocando_cena = false
	if indice >= 0:
		Eventos.fase_iniciada.emit(indice)
		var fase := get_tree().current_scene as Fase
		_titulo.mostrar(indice + 1, fase.nome if fase else "")
	await _animar_fade(0.0)


func _camada(nivel: int) -> CanvasLayer:
	var camada := CanvasLayer.new()
	camada.layer = nivel
	add_child(camada)
	return camada


## Cortina da troca de tela: riscos de grafite que fecham em papel (efeitos/transicao.gdshader).
func _criar_fade() -> void:
	_fade = ColorRect.new()
	var material := ShaderMaterial.new()
	material.shader = TRANSICAO
	_fade.material = material
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_camada(100).add_child(_fade)  # acima de tudo
	_definir_cobertura(0.0)


func _animar_fade(alvo: float) -> void:
	var inicio := _cobertura()
	var quadros := maxi(1, roundi(duracao_fade * Lapis.FPS))
	for i in quadros:
		await get_tree().create_timer(1.0 / Lapis.FPS, true, false, true).timeout
		_definir_cobertura(lerpf(inicio, alvo, float(i + 1) / quadros))


func _cobertura() -> float:
	return (_fade.material as ShaderMaterial).get_shader_parameter(&"cobertura")


func _definir_cobertura(valor: float) -> void:
	(_fade.material as ShaderMaterial).set_shader_parameter(&"cobertura", valor)
	_fade.visible = valor > 0.0
