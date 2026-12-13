@tool
extends Boneco
## Desenho animado da cobra: uma cascavel do sertão, com losangos e chocalho.
## Rasteja em ondas; ao avistar alguém, enrola, ergue a cabeça e balança o chocalho;
## no bote, estica reta com a boca aberta.

const COURO := Color(0.74, 0.6, 0.34)
const LOSANGO := Color(0.44, 0.31, 0.16)
const BARRIGA := Color(0.9, 0.82, 0.6)
const CHOCALHO := Color(0.88, 0.8, 0.62)
const OLHO := Color(0.95, 0.8, 0.2)
const BOCA := Color(0.75, 0.25, 0.25)
const LINGUA := Color(0.85, 0.2, 0.3)

const SEGMENTOS := 12
## Do rabo ao pescoço (x).
const RABO_X := -32.0
const PESCOCO_X := 16.0

var _lingua: float = 0.0
var _proxima_lingua: float = 1.0
var _erguer: float = 0.0  # 0 rastejando, 1 armada para o bote


func _ready() -> void:
	super()
	molejo_ligado = true
	inclinar_max = 0.0
	achatar_max = 0.3


func _atualizar(delta: float) -> void:
	_proxima_lingua -= delta
	if _proxima_lingua <= 0.0:
		_proxima_lingua = randf_range(0.8, 1.8)
		_lingua = 0.3
	_lingua = maxf(_lingua - delta, 0.0)
	var armada := _estado() == Cobra.Estado.PREPARANDO
	_erguer = move_toward(_erguer, 1.0 if armada else 0.0, delta * (6.0 if armada else 3.0))


func _estado() -> int:
	return ler(&"estado", Cobra.Estado.PATRULHA)


func _rotacao_extra() -> float:
	if _estado() == Cobra.Estado.BOTE:
		return clampf(atan2(vel_local.y, maxf(absf(vel_local.x), 1.0)), -0.6, 0.6)
	return 0.0


func cores_restos() -> Array[Color]:
	return [COURO, LOSANGO, BARRIGA]


func _montar() -> void:
	var estado := _estado()
	var bote := estado == Cobra.Estado.BOTE
	var rastejando := estado == Cobra.Estado.PATRULHA
	var onda := t * 9.0 if rastejando else t * 2.0
	var forca_onda := 5.0 if rastejando else 1.5

	# Pontos do corpo, do rabo ao pescoço.
	var pontos: Array[Vector2] = []
	for i in SEGMENTOS:
		var f := float(i) / (SEGMENTOS - 1)
		var deitado := Vector2(lerpf(RABO_X, PESCOCO_X, f), -6.0 - maxf(0.0, sin(f * 7.0 - onda)) * forca_onda)
		# Armada: enrola em S e ergue o pescoço.
		var s := Vector2(lerpf(-20.0, 4.0, f) + sin(f * TAU) * 8.0, -6.0 - f * f * 26.0)
		if bote:
			deitado = Vector2(lerpf(-40.0, 20.0, f), -9.0)
		pontos.append(deitado.lerp(s, _erguer))

	var pescoco: Vector2 = pontos[SEGMENTOS - 1]
	var direcao_cabeca := (pescoco - pontos[SEGMENTOS - 2]).normalized()
	var giro_cabeca := direcao_cabeca.angle() * 0.6 + (0.25 * _erguer)
	var cabeca := pescoco + Vector2(8, -2).rotated(giro_cabeca)

	# Chocalho: no rabo; vibra armada.
	var rabo: Vector2 = pontos[0]
	var vibra := sin(t * 70.0) * 3.0 * _erguer
	var ponta_rabo := rabo + Vector2(-6, -4 - 14.0 * _erguer) + Vector2(vibra, 0)
	for k in 3:
		var p := rabo.lerp(ponta_rabo, 0.4 + k * 0.3)
		circulo(p, 3.6 - k * 0.5, CHOCALHO)
	camada()

	# Corpo: cápsulas finas no rabo, grossas perto da cabeça.
	for i in SEGMENTOS - 1:
		var f := float(i) / (SEGMENTOS - 1)
		capsula(pontos[i], pontos[i + 1], lerpf(3.0, 7.5, f), COURO)
	# Cabeça triangular de víbora.
	var boca_aberta := 0.6 if bote else (0.15 * _erguer)
	var cima := PackedVector2Array([Vector2(-8, -5), Vector2(2, -8), Vector2(12, -5), Vector2(15, -1),
		Vector2(6, 1), Vector2(-8, 3)])
	var baixo := PackedVector2Array([Vector2(-6, 1), Vector2(6, 1), Vector2(13, 3), Vector2(4, 6), Vector2(-6, 5)])
	poligono(girar(_mover(baixo, cabeca), cabeca + Vector2(-6, 1), giro_cabeca + boca_aberta), COURO)
	poligono(girar(_mover(cima, cabeca), cabeca, giro_cabeca), COURO)
	camada()

	# Losangos nas costas.
	for i in range(1, SEGMENTOS - 1, 2):
		var a: Vector2 = pontos[i]
		var b: Vector2 = pontos[i + 1]
		var meio := (a + b) * 0.5
		var r := lerpf(2.0, 4.5, float(i) / SEGMENTOS)
		poligono(PackedVector2Array([meio + Vector2(-r, -r * 0.6), meio + Vector2(0, -r * 1.4),
			meio + Vector2(r, -r * 0.6), meio + Vector2(0, r * 0.2)]), LOSANGO, false)
	# Olho com pupila em fenda.
	var olho := cabeca + Vector2(4, -3).rotated(giro_cabeca)
	circulo(olho, 2.6, OLHO, false)
	linha(olho + Vector2(0, -2), olho + Vector2(0, 2), 1.3, Color.BLACK)
	if boca_aberta > 0.3:
		var canto := cabeca + Vector2(-2, 1).rotated(giro_cabeca)
		var presa := cabeca + Vector2(11, -1).rotated(giro_cabeca)
		linha(canto, presa, 3.0, BOCA)
		linha(presa, presa + Vector2(0, 4).rotated(giro_cabeca), 1.6, Color.WHITE)
	elif _lingua > 0.0:
		var ponta := cabeca + Vector2(15, 0).rotated(giro_cabeca)
		var fim := ponta + Vector2(7 + sin(t * 50.0) * 2.0, 0).rotated(giro_cabeca)
		linha(ponta, fim, 1.4, LINGUA)
		linha(fim, fim + Vector2(3, -2).rotated(giro_cabeca), 1.2, LINGUA)
		linha(fim, fim + Vector2(3, 2).rotated(giro_cabeca), 1.2, LINGUA)


func _mover(pontos: PackedVector2Array, para: Vector2) -> PackedVector2Array:
	var p := PackedVector2Array()
	for ponto in pontos:
		p.append(ponto + para)
	return p
