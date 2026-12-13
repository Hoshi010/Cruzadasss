@tool
extends Boneco
## Desenho animado do escorpião amarelo do sertão: seis patas no passo de tripé, pinça
## que abre e fecha e o rabo erguido em arco com o ferrão escuro balançando.

const CASCO := Color(0.8, 0.6, 0.26)
const CASCO_CLARO := Color(0.9, 0.72, 0.36)
const PATA := Color(0.66, 0.47, 0.2)
const PONTA := Color(0.34, 0.2, 0.1)

const PASSADA := 4.0


func _ready() -> void:
	super()
	meia_passada = PASSADA
	inclinar_max = 0.0


func cores_restos() -> Array[Color]:
	return [CASCO, CASCO_CLARO, PONTA]


func _montar() -> void:
	var rapidez := clampf(absf(vel_local.x) / 60.0, 0.0, 1.0)
	var sobe := absf(sin(fase_passo)) * 1.2 * rapidez
	var y := -9.0 - sobe

	# Patas do outro lado (atrás do corpo).
	for i in 3:
		_pata(Vector2(-6 + i * 7, y + 2), i, fase_passo + PI + i * PI, rapidez, PATA.darkened(0.25))
	camada()

	# Corpo em gomos (do rabo para a cabeça).
	poligono(elipse(Vector2(-12, y), 6, 4.5, 12), CASCO)
	poligono(elipse(Vector2(-4, y - 0.5), 7.5, 5.5, 12), CASCO_CLARO)
	poligono(elipse(Vector2(7, y), 9, 6, 14), CASCO)
	camada()

	# Rabo: arco alto que passa por cima das costas; o ferrão balança.
	var angulo := -1.75 + sin(t * 2.6) * 0.1
	var ponto := Vector2(-16, y - 1)
	var gomos: Array[Vector2] = [ponto]
	for k in 5:
		angulo += 0.5 + sin(t * 2.6 + k * 0.6) * 0.04
		ponto += polar(angulo, 7.0)
		gomos.append(ponto)
	for k in 5:
		capsula(gomos[k], gomos[k + 1], 3.6 - k * 0.35, CASCO_CLARO if k % 2 == 0 else CASCO)
	var ferrao_dir := polar(angulo + 0.8, 1.0)
	var ponta := gomos[5]
	circulo(ponta, 3.2, PONTA)
	poligono(PackedVector2Array([ponta + ferrao_dir.orthogonal() * 2.0, ponta + ferrao_dir * 7.0,
		ponta - ferrao_dir.orthogonal() * 2.0]), PONTA)
	camada()

	# Patas de cá e a pinça na frente.
	for i in 3:
		_pata(Vector2(-4 + i * 7, y + 3), i, fase_passo + i * PI, rapidez, PATA)
	var abre := 0.3 + sin(t * 4.0) * 0.22
	var ombro := Vector2(13, y + 1)
	var punho := ombro + Vector2(8, 1)
	capsula(ombro, punho, 2.4, CASCO)
	poligono(girar(PackedVector2Array([punho + Vector2(-1, -1), punho + Vector2(8, -3),
		punho + Vector2(9, -1), punho + Vector2(2, 1)]), punho, -abre), CASCO_CLARO)
	poligono(girar(PackedVector2Array([punho + Vector2(-1, 1), punho + Vector2(8, 1),
		punho + Vector2(7, 3), punho + Vector2(0, 3)]), punho, abre), CASCO_CLARO)
	camada()

	# Olhinhos.
	circulo(Vector2(12, y - 4), 1.3, Color.BLACK, false)
	circulo(Vector2(9, y - 4.5), 1.1, Color.BLACK, false)


## Pata com joelho alto. As da frente apontam para a frente, as de trás para trás.
func _pata(raiz: Vector2, indice: int, fase: float, rapidez: float, cor: Color) -> void:
	var abre := (indice - 1) * 7.0
	var pe := Vector2(raiz.x + abre + sin(fase) * PASSADA * rapidez, -maxf(0.0, cos(fase)) * 3.0 * rapidez)
	var joelho := Vector2(raiz.x + abre * 0.6, raiz.y - 5.0)
	capsula(raiz, joelho, 1.4, cor)
	capsula(joelho, pe, 1.2, cor)
