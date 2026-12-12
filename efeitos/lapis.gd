class_name Lapis
extends RefCounted
## Estilo a lápis: liga o material "lapis" (efeitos/lapis.gdshader) nos desenhos.
##
## A fase chama aplicar_em() na hora que começa e de novo para cada nó que nasce
## depois (partículas, espinhos). Só recebe o material quem ainda não tem um: os
## bonecos e as camadas do cenário trazem o deles. O que fica dentro de CanvasLayer
## (menus, títulos) fica de fora. Para deixar um nó sem lápis: meta "sem_lapis" = true.

const PERSONAGEM := preload("res://efeitos/lapis_personagem.tres")
const PECA := preload("res://efeitos/lapis_peca.tres")
const FUNDO := preload("res://efeitos/lapis_fundo.tres")
## Peça que mata (inimigo, cacto, espinho): o vermelho do desenho fica vermelho.
const PERIGO := preload("res://efeitos/lapis_perigo.tres")
## Quadros por segundo das animações do cenário (igual à fervura do traço).
const FPS := 12.0
const _META_QUADRO := &"_quadro_lapis"


## Põe `material` em `raiz` e em tudo dentro dela que ainda não tem material.
static func aplicar_em(raiz: Node, material: Material) -> void:
	if raiz is CanvasLayer or raiz.has_meta(&"sem_lapis"):
		return
	if material == PECA and _e_perigo(raiz):
		material = PERIGO
	if raiz is CanvasItem and not raiz is Boneco:
		var item := raiz as CanvasItem
		if item.material == null:
			item.material = material
	for filho in raiz.get_children():
		aplicar_em(filho, material)


## Cópia do material de fundo com outros valores (ex.: camada distante mais clara).
static func fundo(valores: Dictionary) -> ShaderMaterial:
	var m := FUNDO.duplicate() as ShaderMaterial
	for chave: String in valores:
		m.set_shader_parameter(chave, valores[chave])
	return m


## Fica dentro de um CanvasLayer? (UI não recebe o lápis automático.)
static func em_camada_de_tela(no: Node) -> bool:
	var pai := no.get_parent()
	while pai:
		if pai is CanvasLayer:
			return true
		pai = pai.get_parent()
	return false


static func _e_perigo(no: Node) -> bool:
	return no.scene_file_path.begins_with("res://inimigos/") \
		or no.is_in_group(&"perigos") or no.is_in_group(&"inimigos")


## Papel e tinta padrão (manhã).
const PAPEL_PADRAO := Color(0.91, 0.89, 0.85)
const GRAFITE_PADRAO := Color(0.13, 0.12, 0.12)


## Troca o papel e a tinta das peças, perigos e bonecos (o horário da fase manda).
## Os materiais são compartilhados: muda em todos de uma vez.
static func usar_paleta(papel: Color, grafite: Color, cor: float) -> void:
	for m: ShaderMaterial in [PECA, PERIGO, PERSONAGEM]:
		m.set_shader_parameter(&"papel", papel)
		m.set_shader_parameter(&"grafite", grafite)
		m.set_shader_parameter(&"cor_original", cor)


## Tempo em degraus de 1/FPS s.
static func relogio() -> float:
	return floorf(Time.get_ticks_msec() * 0.001 * FPS) / FPS


## Para animar em FPS baixo: chame no _process e use o valor como delta. Devolve 0
## enquanto o quadro não muda (aí não precisa redesenhar) e o tempo acumulado quando muda.
static func passo(no: Node) -> float:
	var agora := relogio()
	var antes: float = no.get_meta(_META_QUADRO, agora)
	no.set_meta(_META_QUADRO, agora)
	return agora - antes
