class_name SonsProvisorios
extends RefCounted
## Efeitos sonoros PROVISÓRIOS, gerados em código quando o jogo abre (nenhum arquivo de som).
## Servem para o jogo não ficar mudo até chegarem os sons de verdade.
##
## Para trocar um som, registre o novo com o mesmo nome depois do Audio carregar, ou
## troque a linha correspondente em registrar_todos():
##   Audio.registrar_sfx(&"pulo", preload("res://audio/equipe/pulo.ogg"))
##
## Nomes usados pelo jogo:
##   pulo, pulo_capivara, morte, facao, arremesso, pegar, golpe, espinho, agua,
##   botao, porteira, chegada, ui_mover, ui_ok

const TAXA := 22050

enum Onda { SENO, QUADRADA, TRIANGULO }


static func registrar_todos() -> void:
	Audio.registrar_sfx(&"pulo", _tom(220.0, 440.0, 0.12, Onda.QUADRADA, 0.22))
	Audio.registrar_sfx(&"pulo_capivara", _tom(330.0, 620.0, 0.10, Onda.QUADRADA, 0.20))
	Audio.registrar_sfx(&"morte", _tom(520.0, 90.0, 0.5, Onda.QUADRADA, 0.26, 0.15, 0.3))
	Audio.registrar_sfx(&"facao", _tom(1800.0, 500.0, 0.13, Onda.SENO, 0.32, 0.8, 0.7))
	Audio.registrar_sfx(&"arremesso", _tom(520.0, 180.0, 0.2, Onda.TRIANGULO, 0.3, 0.4, 0.3))
	Audio.registrar_sfx(&"pegar", _tom(300.0, 480.0, 0.07, Onda.SENO, 0.3))
	Audio.registrar_sfx(&"golpe", _tom(180.0, 60.0, 0.18, Onda.SENO, 0.5, 0.5, 0.2))
	Audio.registrar_sfx(&"espinho", _tom(900.0, 700.0, 0.06, Onda.SENO, 0.25, 0.9, 0.8))
	Audio.registrar_sfx(&"agua", _tom(300.0, 120.0, 0.35, Onda.SENO, 0.4, 1.0, 0.25))
	Audio.registrar_sfx(&"botao", _tom(1200.0, 800.0, 0.05, Onda.SENO, 0.3))
	Audio.registrar_sfx(&"porteira", _tom(70.0, 55.0, 0.45, Onda.SENO, 0.5, 0.6, 0.04))
	Audio.registrar_sfx(&"chegada", _arpejo([523.25, 659.25, 783.99, 1046.5], 0.09, 0.3))
	Audio.registrar_sfx(&"ui_mover", _tom(880.0, 880.0, 0.035, Onda.SENO, 0.18))
	Audio.registrar_sfx(&"ui_ok", _tom(660.0, 990.0, 0.08, Onda.TRIANGULO, 0.25))


## Um som que vai de `f_ini` a `f_fim` Hz em `duracao` s, com ataque curto e queda suave.
## `ruido` (0 a 1) mistura chiado; `brilho` (0 a 1) deixa o chiado agudo (1) ou abafado (0).
static func _tom(f_ini: float, f_fim: float, duracao: float, onda: Onda, volume: float,
		ruido: float = 0.0, brilho: float = 0.5) -> AudioStreamWAV:
	return _wav(_amostras(f_ini, f_fim, duracao, onda, volume, ruido, brilho))


## Notas em sequência (a última dura o triplo). Usado no "chegaram os dois".
static func _arpejo(notas: Array, duracao_nota: float, volume: float) -> AudioStreamWAV:
	var dados := PackedByteArray()
	for i in notas.size():
		var duracao := duracao_nota * (3.0 if i == notas.size() - 1 else 1.0)
		dados.append_array(_amostras(notas[i], notas[i], duracao, Onda.TRIANGULO, volume, 0.0, 0.5))
	return _wav(dados)


static func _amostras(f_ini: float, f_fim: float, duracao: float, onda: Onda, volume: float,
		ruido: float, brilho: float) -> PackedByteArray:
	var total := int(duracao * TAXA)
	var dados := PackedByteArray()
	dados.resize(total * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var fase := 0.0
	var chiado := 0.0
	var suavizar := lerpf(0.03, 0.9, brilho)
	var ataque := 0.005 * TAXA
	for i in total:
		var p := float(i) / total
		var f := f_ini * pow(f_fim / f_ini, p)  # varredura exponencial soa mais natural
		fase = fmod(fase + f / TAXA, 1.0)
		var v: float
		match onda:
			Onda.QUADRADA:
				v = 0.6 if fase < 0.5 else -0.6
			Onda.TRIANGULO:
				v = 4.0 * absf(fase - 0.5) - 1.0
			_:
				v = sin(TAU * fase)
		if ruido > 0.0:
			chiado = lerpf(chiado, rng.randf_range(-1.0, 1.0), suavizar)
			v = lerpf(v, chiado * 1.6, ruido)
		var envelope := minf(1.0, i / ataque) * pow(1.0 - p, 1.5)
		dados.encode_s16(i * 2, int(clampf(v * envelope * volume, -1.0, 1.0) * 32767.0))
	return dados


static func _wav(dados: PackedByteArray) -> AudioStreamWAV:
	var som := AudioStreamWAV.new()
	som.format = AudioStreamWAV.FORMAT_16_BITS
	som.mix_rate = TAXA
	som.stereo = false
	som.data = dados
	return som
