class_name Capivara
extends BaseJogador
## Capivara (P2): baixa e larga.
##
## Parte A (agora): andar e pular baixo (2 tiles). As costas (nó "Costas") são uma
##   plataforma só por cima: o caboclo atravessa ela de lado, mas pode pousar em cima.
## Parte B (próxima): nadar em água funda, andar na lama, passar em túnel,
##   empurrar caixa/tronco, levar o caboclo nas costas (só em terra; na água os dois morrem).
## Os números de pulo ficam no capivara.tscn (Inspector).


func _ready() -> void:
	super()
	add_to_group(&"capivara")
