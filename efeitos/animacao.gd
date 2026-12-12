class_name Animacao
extends RefCounted
## Encaixe da arte animada. Vale para personagens e inimigos.
##
## Para usar: dentro do nó "Visual" do personagem/inimigo, crie um AnimatedSprite2D
## chamado "Animacao" e dê a ele um SpriteFrames com animações de nomes iguais aos
## estados (lista em docs/GUIA_LEVEL_DESIGN.md, seção "Arte animada").
## - Com o "Animacao" presente, o desenho feito por código (Boneco) some, mas o molejo
##   dele (esticar no pulo, achatar na queda, inclinar correndo) passa para o sprite.
##   Ajuste o `offset` do sprite para os pés ficarem na origem: o molejo gira e estica
##   a partir dali.
## - O lado para onde olha já é cuidado pelo Visual (scale.x); desenhe olhando para a DIREITA.
## - Animação que não existir é ignorada: dá para entregar aos poucos.

const NOME_NO := ^"Animacao"


## Acha o AnimatedSprite2D "Animacao" dentro do visual e esconde o desenho provisório.
static func preparar(visual: Node2D) -> AnimatedSprite2D:
	if visual == null:
		return null
	var anim := visual.get_node_or_null(NOME_NO) as AnimatedSprite2D
	if anim == null:
		return null
	for filho in visual.get_children():
		if filho is Polygon2D:
			filho.hide()
		elif filho is Boneco:
			(filho as Boneco).usar_sprite(anim)
	return anim


## Toca a animação `nome` se ela existir. Retorna true se tocou.
## Animação sem laço que já acabou fica parada no último quadro (não recomeça), a não
## ser com `recomecar` (ações como o facão, que podem repetir).
static func tocar(anim: AnimatedSprite2D, nome: StringName, recomecar: bool = false) -> bool:
	if anim == null or anim.sprite_frames == null or not anim.sprite_frames.has_animation(nome):
		return false
	if recomecar:
		anim.stop()
		anim.play(nome)
	elif anim.animation != nome:
		anim.play(nome)
	elif not anim.is_playing() and anim.sprite_frames.get_animation_loop(nome):
		anim.play(nome)
	return true
