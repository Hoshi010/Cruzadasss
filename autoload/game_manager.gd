extends Node
## Fluxo do jogo (autoload "GameManager").
##
## - Guarda a ordem das fases.
## - Qualquer morte reinicia a FASE INTEIRA (decisão da equipe).
## - Os dois chegaram ao ponto B -> próxima fase.
## - Depois da última fase -> tela de fim (o final ainda vai ser decidido).
## - R reinicia a fase; Esc pausa.

## Ordem das fases. O level designer adiciona as fases dele aqui.
var fases: Array[String] = [
	"res://fases/teste_01.tscn",
	"res://fases/teste_02.tscn",
	"res://fases/teste_03.tscn",
]

## Tela mostrada depois da última fase (placeholder até a equipe decidir o final).
var cena_fim: String = "res://ui/fim_placeholder.tscn"

## Tempo entre a morte e o reinício, para o jogador ver o que aconteceu.
var espera_apos_morte: float = 0.5

## Duração de cada metade do fade (escurecer / clarear).
var duracao_fade: float = 0.25

var indice_atual: int = 0
var _trocando_cena: bool = false
var _fade: ColorRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_criar_fade()
	Eventos.jogador_morreu.connect(_ao_jogador_morrer)
	Eventos.fase_concluida.connect(_ao_concluir_fase)
	# Se a fase foi aberta direto pelo editor (F6), descobre qual é o índice dela.
	var cena := get_tree().current_scene
	if cena and fases.has(cena.scene_file_path):
		indice_atual = fases.find(cena.scene_file_path)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"reiniciar") and not get_tree().paused:
		reiniciar_fase()
	elif evento.is_action_pressed(&"pausar"):
		# Pause simples por enquanto; o menu de pausa entra na seção 2.8 do plano.
		get_tree().paused = not get_tree().paused


func carregar_fase(indice: int) -> void:
	if indice >= fases.size():
		indice_atual = 0  # na tela de fim, R recomeça da primeira fase
		_trocar_cena(cena_fim)
		return
	indice_atual = indice
	_trocar_cena(fases[indice], indice)


func reiniciar_fase() -> void:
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


func _trocar_cena(caminho: String, indice: int = -1) -> void:
	if _trocando_cena:
		return
	if not ResourceLoader.exists(caminho):
		push_error("GameManager: cena '%s' não existe." % caminho)
		return
	_trocando_cena = true
	await _animar_fade(1.0)
	get_tree().paused = false
	get_tree().change_scene_to_file(caminho)
	await get_tree().scene_changed
	_trocando_cena = false
	if indice >= 0:
		Eventos.fase_iniciada.emit(indice)
	await _animar_fade(0.0)


func _criar_fade() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 100  # acima de tudo
	add_child(camada)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(_fade)


func _animar_fade(alvo: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", alvo, duracao_fade)
	await tween.finished
