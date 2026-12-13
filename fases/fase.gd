@tool
class_name Fase
extends Node2D
## Script raiz de toda fase.
##
## - Quem cair abaixo de `limite_queda_y` morre (e a fase reinicia).
## - Põe o pós-processamento da tela (cor do horário, raios de luz, papel, vinheta, grão).
## - Desenha tudo a lápis: terreno, peças e partículas recebem o material de lápis
##   (efeitos/lapis.gd), inclusive o que nascer durante o jogo.
## - No editor, mostra um aviso amarelo na raiz quando falta algo para a fase funcionar
##   (personagens, câmera, início, chegada, cenário, limite da câmera antes da chegada).
## O level designer: crie a fase como Node2D com este script, coloque
## Matuto, Capivara, CameraDupla e o terreno dentro.

## Nome que aparece embaixo de "Fase X" quando a fase começa (vazio = só o número).
@export var nome: String = ""

## Altura (y, em px) abaixo da qual o personagem morre de queda.
@export var limite_queda_y: float = 1600.0

## Cor do horário, vinheta, raios de luz, papel e grão na tela (efeitos/pos_processo.gd). Desligue para
## ver a fase "crua".
@export var pos_processamento: bool = true

## Tudo a lápis (grafite e hachura). Desligue para ver as cores cruas.
@export var lapis: bool = true


func _ready() -> void:
	if Engine.is_editor_hint():
		# Refaz os avisos quando o level designer põe ou tira peças.
		child_entered_tree.connect(_avisos_mudaram.unbind(1))
		child_exiting_tree.connect(_avisos_mudaram.unbind(1))
		return
	if pos_processamento:
		add_child(PosProcesso.new())
	add_child(HudFase.new())
	_tocar_musica_horario()
	if lapis:
		Lapis.aplicar_em(self, Lapis.PECA)
		get_tree().node_added.connect(_ao_nascer_no)


func _ao_nascer_no(no: Node) -> void:
	if no is CanvasItem and is_ancestor_of(no) and not Lapis.em_camada_de_tela(no):
		Lapis.aplicar_em(no, Lapis.PECA)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	for no in get_tree().get_nodes_in_group(&"jogadores"):
		var jogador := no as BaseJogador
		if jogador and jogador.esta_vivo() and jogador.global_position.y > limite_queda_y:
			jogador.morrer()


func _get_configuration_warnings() -> PackedStringArray:
	var avisos := PackedStringArray()
	var matutos := _achar(func(n: Node) -> bool: return n is Matuto)
	var capivaras := _achar(func(n: Node) -> bool: return n is Capivara)
	if matutos.size() != 1 or capivaras.size() != 1:
		avisos.append("A fase precisa de exatamente um Matuto e uma Capivara (pasta personagens).")
	var cameras := _achar(func(n: Node) -> bool: return n is CameraDupla)
	if cameras.size() != 1:
		avisos.append("Falta a câmera: uma Camera2D com o script camera/camera_dupla.gd.")
	if _achar(func(n: Node) -> bool: return n is Inicio).is_empty():
		avisos.append("Falta o ponto A: arraste pecas/inicio.tscn para o começo da fase.")
	var chegadas := _achar(func(n: Node) -> bool: return n is Chegada)
	if chegadas.is_empty():
		avisos.append("Falta o ponto B: arraste pecas/chegada.tscn para o fim da fase.")
	elif cameras.size() == 1:
		var camera := cameras[0] as Camera2D
		var chegada := chegadas[0] as Node2D
		if chegada.global_position.x > camera.limit_right:
			avisos.append("A chegada está depois do limit_right da câmera (%d): aumente o limit_right." % camera.limit_right)
	if _achar(func(n: Node) -> bool: return n is Cenario).is_empty():
		avisos.append("Sem fundo: arraste cenario/cenario.tscn para dentro e escolha o horário.")
	return avisos


func _avisos_mudaram() -> void:
	update_configuration_warnings.call_deferred()


func _tocar_musica_horario() -> void:
	var cenarios := _achar(func(n: Node) -> bool: return n is Cenario)
	if cenarios.is_empty():
		Audio.tocar_musica_nome(&"manha")
		return
	var c := cenarios[0] as Cenario
	match c.tema:
		Cenario.Tema.POR_DO_SOL:
			Audio.tocar_musica_nome(&"por_do_sol")
		Cenario.Tema.NOITE:
			Audio.tocar_musica_nome(&"noite")
		_:
			Audio.tocar_musica_nome(&"manha")


func _achar(condicao: Callable, no: Node = self) -> Array[Node]:
	var achados: Array[Node] = []
	for filho in no.get_children():
		if condicao.call(filho):
			achados.append(filho)
		achados.append_array(_achar(condicao, filho))
	return achados
