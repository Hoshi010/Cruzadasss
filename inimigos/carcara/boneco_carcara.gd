@tool
extends Boneco
## Desenho animado do carcará: boné preto, cara laranja, pescoço claro, bico de gancho.
## Bate asa e plana; no aviso abre as asas e bate rápido; no mergulho fecha as asas,
## aponta para baixo e estica as garras.

const PENA := Color(0.33, 0.23, 0.15)
const PENA_CLARA := Color(0.52, 0.4, 0.27)
const PESCOCO := Color(0.94, 0.89, 0.76)
const BONE := Color(0.13, 0.09, 0.06)
const CARA := Color(0.95, 0.52, 0.24)
const BICO := Color(0.6, 0.68, 0.74)
const PONTA_BICO := Color(0.98, 0.86, 0.4)
const PERNA := Color(0.98, 0.8, 0.3)

var _batida: float = 0.0
var _mergulho: float = 0.0  # 0 voando, 1 asas fechadas


func _ready() -> void:
	super()
	molejo_ligado = true
	inclinar_max = 0.0


func _esta_no_chao() -> bool:
	return false  # sempre no ar: sem poeira nem aterrissagem


func _ao_saltar() -> void:
	pass


func _estado() -> int:
	return ler(&"estado", Carcara.Estado.VOANDO)


func _atualizar(delta: float) -> void:
	var estado := _estado()
	var velocidade_asa := 11.0
	match estado:
		Carcara.Estado.AVISO:
			velocidade_asa = 22.0
		Carcara.Estado.SAINDO:
			velocidade_asa = 15.0
	# Planar: entre uma rajada de batidas e outra, segura as asas abertas.
	var ciclo := fmod(t + _semente, 1.6)
	if estado == Carcara.Estado.VOANDO and ciclo > 1.0:
		_batida = lerp_angle(_batida, PI * 0.35, 1.0 - exp(-8.0 * delta))
	else:
		_batida += delta * velocidade_asa
	_mergulho = move_toward(_mergulho, 1.0 if estado == Carcara.Estado.MERGULHO else 0.0, delta * 6.0)


func _rotacao_extra() -> float:
	if _estado() == Carcara.Estado.MERGULHO:
		return clampf(atan2(vel_local.y, maxf(vel_local.x, 1.0)), -1.3, 1.3) * _mergulho
	return clampf(vel_local.y / 900.0, -0.3, 0.3)


func cores_restos() -> Array[Color]:
	return [PENA, PENA_CLARA, PESCOCO]


func soltar_restos(posicao: Vector2) -> void:
	Particulas.penas(mundo(), posicao, cores_restos())


func _montar() -> void:
	var aviso := _estado() == Carcara.Estado.AVISO
	var asa := sin(_batida)
	var abertura := 1.0 - _mergulho

	# Asa de lá (mais escura, atrás do corpo).
	poligono(_asa(Vector2(2, -6), asa * 0.85 + (0.4 if aviso else 0.0), abertura, -4.0), PENA.darkened(0.25))
	camada()

	# Cauda em leque, corpo, garras.
	poligono(PackedVector2Array([Vector2(-20, -4), Vector2(-40, -9), Vector2(-44, -1), Vector2(-40, 7),
		Vector2(-20, 4)]), PENA)
	linha(Vector2(-41, -6), Vector2(-42, 5), 3.0, PESCOCO)
	poligono(PackedVector2Array([Vector2(-24, -3), Vector2(-10, -11), Vector2(10, -11), Vector2(20, -5),
		Vector2(16, 5), Vector2(0, 9), Vector2(-18, 5)]), PENA)
	# Peito rajado claro.
	poligono(PackedVector2Array([Vector2(6, -6), Vector2(18, -4), Vector2(14, 5), Vector2(2, 6)]), PESCOCO, false)
	for k in 3:
		linha(Vector2(5 + k * 4, -2 + k), Vector2(9 + k * 4, -2 + k), 1.4, PENA_CLARA)
	var garras := Vector2(4, 8).lerp(Vector2(14, 16), _mergulho)
	capsula(Vector2(2, 5), garras, 2.2, PERNA)
	linha(garras, garras + Vector2(4, 2), 1.6, BONE)
	linha(garras, garras + Vector2(1, 4), 1.6, BONE)

	# Cabeça.
	var cabeca := Vector2(20, -10) + (Vector2(2, 4) if aviso else Vector2.ZERO)
	circulo(cabeca, 9.0, PESCOCO)
	poligono(PackedVector2Array([cabeca + Vector2(-9, -2), cabeca + Vector2(-6, -8), cabeca + Vector2(2, -10),
		cabeca + Vector2(9, -5), cabeca + Vector2(4, -3)]), BONE, false)
	poligono(PackedVector2Array([cabeca + Vector2(3, -3), cabeca + Vector2(9, -4), cabeca + Vector2(9, 2),
		cabeca + Vector2(4, 1)]), CARA, false)
	# Bico em gancho.
	poligono(PackedVector2Array([cabeca + Vector2(7, -4), cabeca + Vector2(15, -3), cabeca + Vector2(17, 1),
		cabeca + Vector2(14, 3), cabeca + Vector2(13, 0), cabeca + Vector2(7, 1)]), BICO)
	camada()
	circulo(cabeca + Vector2(15, 1), 1.6, PONTA_BICO, false)
	circulo(cabeca + Vector2(4, -4), 1.8, Color.BLACK, false)
	if aviso:
		linha(cabeca + Vector2(1, -8), cabeca + Vector2(7, -6), 2.0, BONE)  # cara brava

	# Asa de cá.
	poligono(_asa(Vector2(0, -6), asa + (0.4 if aviso else 0.0), abertura, 0.0), PENA_CLARA)
	camada()


## Asa vista de lado: sobe e desce com `batida` (-1 a 1). Fechada, deita para trás.
## O bordo de trás sai do bordo da frente deslocado pela normal: nunca se cruza.
func _asa(ombro: Vector2, batida: float, abertura: float, recuo: float) -> PackedVector2Array:
	var subida := batida * 26.0 * abertura
	var ponta := ombro + Vector2(-22 + recuo, -subida - 4.0).lerp(Vector2(-36, -2), 1.0 - abertura)
	var d := (ponta - ombro).normalized()
	var n := d.orthogonal()
	if n.y < 0.0:
		n = -n  # bordo de trás sempre "para baixo" da asa
	var cotovelo := ombro.lerp(ponta, 0.45) - n * 3.0
	return PackedVector2Array([ombro - n * 2.0, cotovelo, ponta, ponta + n * 4.0 - d * 3.0,
		ponta.lerp(cotovelo, 0.5) + n * 9.0, cotovelo + n * 11.0, ombro + n * 9.0])
