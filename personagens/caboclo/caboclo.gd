class_name Caboclo
extends BaseJogador
## Caboclo (P1): alto, chapéu de couro.
##
## Parte A (agora): andar e pular alto (4 tiles).
## Parte B (próxima): escalar, pegar/arremessar (F), facão (G),
##   morrer em água funda e na lama, não caber em túnel, montar na capivara pulando em cima dela.
## Os números de pulo ficam no caboclo.tscn (Inspector).


func _ready() -> void:
	super()
	add_to_group(&"caboclo")
