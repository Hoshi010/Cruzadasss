@tool
class_name Inicio
extends Node2D
## Ponto A. Ao abrir a fase, coloca caboclo e capivara nos marcadores filhos
## "Caboclo" e "Capivara" (arraste os marcadores para onde quiser).
## Os marcadores marcam os PÉS de cada um.


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_posicionar.call_deferred()  # espera os personagens entrarem nos grupos


func _posicionar() -> void:
	for nome in [&"Caboclo", &"Capivara"]:
		var marcador := get_node_or_null(NodePath(nome)) as Node2D
		var jogador := get_tree().get_first_node_in_group(StringName(nome.to_lower())) as BaseJogador
		if marcador and jogador:
			jogador.global_position = marcador.global_position
			jogador.velocity = Vector2.ZERO
			jogador.reset_physics_interpolation()


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	draw_line(Vector2.ZERO, Vector2(0, -96), Color(0.2, 0.6, 0.2), 4.0)
	draw_colored_polygon(PackedVector2Array([Vector2(2, -96), Vector2(40, -84), Vector2(2, -72)]),
		Color(0.25, 0.75, 0.3))
