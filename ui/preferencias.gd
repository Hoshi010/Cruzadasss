class_name Preferencias
extends RefCounted
## Volume, tela cheia e efeitos de tela, guardados entre uma partida e outra (user://preferencias.cfg).

static var arquivo: String = "user://preferencias.cfg"
## Volumes de 0 a 1.
static var musica: float = 0.7
static var efeitos: float = 0.8
static var tela_cheia: bool = false
## Tremor de tela, ondulação de calor, grão e aberração nos golpes.
static var efeitos_tela: bool = true


static func carregar() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(arquivo) != OK:
		return
	musica = clampf(float(cfg.get_value("audio", "musica", musica)), 0.0, 1.0)
	efeitos = clampf(float(cfg.get_value("audio", "efeitos", efeitos)), 0.0, 1.0)
	tela_cheia = bool(cfg.get_value("tela", "tela_cheia", tela_cheia))
	efeitos_tela = bool(cfg.get_value("tela", "efeitos", efeitos_tela))


static func salvar() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "musica", musica)
	cfg.set_value("audio", "efeitos", efeitos)
	cfg.set_value("tela", "tela_cheia", tela_cheia)
	cfg.set_value("tela", "efeitos", efeitos_tela)
	cfg.save(arquivo)


static func aplicar_audio() -> void:
	Audio.definir_volume(Audio.BARRAMENTO_MUSICA, musica)
	Audio.definir_volume(Audio.BARRAMENTO_SFX, efeitos)


static func aplicar_tela_cheia() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var modo := DisplayServer.WINDOW_MODE_FULLSCREEN if tela_cheia else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != modo:
		DisplayServer.window_set_mode(modo)
