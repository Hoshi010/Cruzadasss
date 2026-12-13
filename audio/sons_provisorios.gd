class_name SonsProvisorios
extends RefCounted
## Registra os efeitos sonoros do jogo (gerados em audio/gerar_audio.py).
##
## Nomes usados pelo jogo:
##   pulo, pulo_capivara, morte, facao, arremesso, pegar, golpe, espinho, agua,
##   botao, porteira, chegada, ui_mover, ui_ok


static func registrar_todos() -> void:
	Audio.registrar_sfx(&"pulo", preload("res://audio/sfx/pulo.wav"))
	Audio.registrar_sfx(&"pulo_capivara", preload("res://audio/sfx/pulo_capivara.wav"))
	Audio.registrar_sfx(&"morte", preload("res://audio/sfx/morte.wav"))
	Audio.registrar_sfx(&"facao", preload("res://audio/sfx/facao.wav"))
	Audio.registrar_sfx(&"arremesso", preload("res://audio/sfx/arremesso.wav"))
	Audio.registrar_sfx(&"pegar", preload("res://audio/sfx/pegar.wav"))
	Audio.registrar_sfx(&"golpe", preload("res://audio/sfx/golpe.wav"))
	Audio.registrar_sfx(&"espinho", preload("res://audio/sfx/espinho.wav"))
	Audio.registrar_sfx(&"agua", preload("res://audio/sfx/agua.wav"))
	Audio.registrar_sfx(&"botao", preload("res://audio/sfx/botao.wav"))
	Audio.registrar_sfx(&"porteira", preload("res://audio/sfx/porteira.wav"))
	Audio.registrar_sfx(&"chegada", preload("res://audio/sfx/chegada.wav"))
	Audio.registrar_sfx(&"ui_mover", preload("res://audio/sfx/ui_mover.wav"))
	Audio.registrar_sfx(&"ui_ok", preload("res://audio/sfx/ui_ok.wav"))
