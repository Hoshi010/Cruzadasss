extends Node
## Áudio global (autoload "Audio").
##
## Uso:
##   Audio.registrar_sfx(&"pulo", preload("res://audio/terceiros/pulo.ogg"))
##   Audio.tocar_sfx(&"pulo")
##   Audio.tocar_musica(preload("res://audio/equipe/tema.ogg"))
## Sons ainda não registrados são ignorados em silêncio (só um aviso no console).
## Enquanto os sons de verdade não chegam, audio/sons_provisorios.gd gera sons simples em código.

const BARRAMENTO_MUSICA := &"Musica"
const BARRAMENTO_SFX := &"SFX"

const MUSICAS := {
	&"menu": preload("res://audio/musicas/menu.wav"),
	&"manha": preload("res://audio/musicas/manha.wav"),
	&"por_do_sol": preload("res://audio/musicas/por_do_sol.wav"),
	&"noite": preload("res://audio/musicas/noite.wav"),
}

## Quantos efeitos podem tocar ao mesmo tempo.
@export var vozes_sfx: int = 8

var _sfx: Dictionary[StringName, AudioStream] = {}
var _vozes: Array[AudioStreamPlayer] = []
var _proxima_voz: int = 0
var _musica: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # música continua tocando no pause
	_garantir_barramento(BARRAMENTO_MUSICA)
	_garantir_barramento(BARRAMENTO_SFX)
	Preferencias.carregar()
	Preferencias.aplicar_audio()

	_musica = AudioStreamPlayer.new()
	_musica.bus = BARRAMENTO_MUSICA
	_musica.volume_db = -4.0
	add_child(_musica)

	for i in vozes_sfx:
		var voz := AudioStreamPlayer.new()
		voz.bus = BARRAMENTO_SFX
		add_child(voz)
		_vozes.append(voz)

	SonsProvisorios.registrar_todos()
	Eventos.fase_concluida.connect(tocar_sfx.bind(&"chegada", 0.0))


func registrar_sfx(nome: StringName, som: AudioStream) -> void:
	_sfx[nome] = som


func tocar_sfx(nome: StringName, variacao_tom: float = 0.05) -> void:
	if not _sfx.has(nome):
		push_warning("Audio: efeito '%s' ainda não registrado." % nome)
		return
	var voz := _vozes[_proxima_voz]
	_proxima_voz = (_proxima_voz + 1) % _vozes.size()
	voz.stream = _sfx[nome]
	voz.pitch_scale = randf_range(1.0 - variacao_tom, 1.0 + variacao_tom)
	voz.play()


func tocar_musica(musica: AudioStream) -> void:
	if musica is AudioStreamWAV:
		var wav := musica as AudioStreamWAV
		if wav.loop_mode == AudioStreamWAV.LOOP_DISABLED and wav.data.size() > 0:
			var bytes_por_quadro := (2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1) * (2 if wav.stereo else 1)
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = wav.data.size() / maxi(bytes_por_quadro, 1)
	if _musica.stream == musica and _musica.playing:
		return
	_musica.stream = musica
	_musica.play()


## Toca uma das trilhas registradas pelo nome: &"menu", &"manha", &"por_do_sol" ou &"noite".
func tocar_musica_nome(nome: StringName) -> void:
	if MUSICAS.has(nome):
		tocar_musica(MUSICAS[nome])


func parar_musica() -> void:
	_musica.stop()


## Volume de 0.0 a 1.0 (para sliders do menu).
func definir_volume(barramento: StringName, valor: float) -> void:
	var i := AudioServer.get_bus_index(barramento)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(clampf(valor, 0.0001, 1.0)))
		AudioServer.set_bus_mute(i, valor <= 0.001)


func _garantir_barramento(nome: StringName) -> void:
	if AudioServer.get_bus_index(nome) >= 0:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, nome)
	AudioServer.set_bus_send(i, &"Master")



## Para todos os efeitos e a música.
func parar_tudo() -> void:
	for voz in _vozes:
		voz.stop()
	_musica.stop()
