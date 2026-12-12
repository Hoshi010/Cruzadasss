class_name Fase
extends Node2D
## Script raiz de toda fase.
##
## - Quem cair abaixo de `limite_queda_y` morre (e a fase reinicia).
## O level designer: crie a fase como Node2D com este script, coloque
## Caboclo, Capivara, CameraDupla e o terreno dentro.

## Nome que aparece embaixo de "Fase X" quando a fase começa (vazio = só o número).
@export var nome: String = ""

## Altura (y, em px) abaixo da qual o personagem morre de queda.
@export var limite_queda_y: float = 1600.0


func _physics_process(_delta: float) -> void:
	for no in get_tree().get_nodes_in_group(&"jogadores"):
		var jogador := no as BaseJogador
		if jogador and jogador.esta_vivo() and jogador.global_position.y > limite_queda_y:
			jogador.morrer()
