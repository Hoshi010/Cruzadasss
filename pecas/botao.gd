@tool
class_name Botao
extends Area2D
## Botão de pressão no chão. Apertado por matuto, capivara, caixa, tronco ou pedra.
##
## Liga com porteiras pelo `id` (mesmo texto nos dois). Origem no centro da base,
## em cima do chão.

## Mesmo id da(s) porteira(s) que este botão controla.
@export var id: StringName = &"a"
## Ligado: uma pisada basta e ele fica apertado para sempre.
## Desligado: só fica apertado enquanto tiver algo em cima.
@export var fica_apertado: bool = false

var ativo: bool = false
var _em_cima: Array[Node2D] = []


func _ready() -> void:
	queue_redraw()
	if Engine.is_editor_hint():
		return
	body_entered.connect(_ao_entrar)
	body_exited.connect(_ao_sair)


func _ao_entrar(corpo: Node2D) -> void:
	if corpo is BaseJogador or corpo is ObjetoFisico:
		_em_cima.append(corpo)
		_atualizar()


func _ao_sair(corpo: Node2D) -> void:
	_em_cima.erase(corpo)
	_atualizar()


func _atualizar() -> void:
	var novo := not _em_cima.is_empty() or (fica_apertado and ativo)
	if novo == ativo:
		return
	ativo = novo
	Audio.tocar_sfx(&"botao", 0.0)
	if ativo:
		Particulas.brilho(get_parent(), global_position + Vector2(0, -12))
	queue_redraw()
	Eventos.botao_mudou.emit(id, ativo, self)


func _draw() -> void:
	draw_rect(Rect2(-32, -6, 64, 6), Color(0.3, 0.3, 0.32))
	var altura_placa := 3.0 if ativo else 10.0
	var cor := Color(0.35, 0.85, 0.35) if ativo else Color(0.9, 0.3, 0.25)
	draw_rect(Rect2(-24, -6 - altura_placa, 48, altura_placa), cor)
