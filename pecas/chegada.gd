@tool
class_name Chegada
extends Node2D
## Ponto B. A fase só termina com OS DOIS vivos dentro do retângulo.
##
## Canto superior esquerdo na posição do nó; a borda de baixo deve ficar no chão.

const TAMANHO_TILE := 64

@export var tamanho_tiles: Vector2i = Vector2i(3, 3):
	set(valor):
		tamanho_tiles = Vector2i(maxi(valor.x, 1), maxi(valor.y, 1))
		queue_redraw()

var _concluiu: bool = false


func retangulo_global() -> Rect2:
	return Rect2(global_position, Vector2(tamanho_tiles * TAMANHO_TILE))


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _concluiu:
		return
	if _dentro(&"matuto") and _dentro(&"capivara"):
		_concluiu = true
		Particulas.comemoracao(get_parent(), global_position + Vector2(tamanho_tiles * TAMANHO_TILE) * 0.5)
		Eventos.fase_concluida.emit()


func _dentro(grupo: StringName) -> bool:
	var jogador := get_tree().get_first_node_in_group(grupo) as BaseJogador
	if jogador == null or not jogador.esta_vivo():
		return false
	# Um pixel acima dos pés: quem está em pé na borda de baixo conta como dentro.
	return retangulo_global().has_point(jogador.global_position + Vector2(0, -1))


func _draw() -> void:
	var tamanho := Vector2(tamanho_tiles * TAMANHO_TILE)
	draw_rect(Rect2(Vector2.ZERO, tamanho), Color(1.0, 0.95, 0.4, 0.18))
	draw_rect(Rect2(Vector2.ZERO, tamanho), Color(0.85, 0.6, 0.1), false, 3.0)
	# Mastro e bandeira.
	var base := Vector2(tamanho.x * 0.5, tamanho.y)
	draw_line(base, base + Vector2(0, -tamanho.y + 8), Color(0.35, 0.22, 0.1), 4.0)
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(2, -tamanho.y + 8), base + Vector2(46, -tamanho.y + 24),
		base + Vector2(2, -tamanho.y + 40)]), Color(0.9, 0.25, 0.2))
