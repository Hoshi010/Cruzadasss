@tool
extends Boneco
## Desenho animado da capivara: corpão, cabeça quadrada, olhar sonolento, perninhas curtas.
## Trota em diagonal, nada remando, mastiga quando fica parada, gira quando é arremessada.

const PELO := Color(0.6, 0.42, 0.25)
const PELO_ESCURO := Color(0.47, 0.32, 0.18)
const BARRIGA := Color(0.7, 0.53, 0.34)
const FOCINHO := Color(0.4, 0.26, 0.15)
const NARIZ := Color(0.16, 0.1, 0.06)
const OLHO := Color(0.12, 0.07, 0.04)

const PASSADA := 11.0
const ERGUER_PE := 6.0
const PERNA := 15.0
## Centro do corpo (onde ela gira quando arremessada).
const CENTRO := Vector2(2, -30)

var _giro: float = 0.0
var _mastigar: float = 0.0
var _proxima_mastigada: float = 3.0
var _orelha: float = 0.0
var _proxima_orelha: float = 2.0
var _tempo_bolha: float = 0.0


func _ready() -> void:
	super()
	meia_passada = PASSADA
	achatar_max = 0.34
	inclinar_max = 4.0


func _esta_no_chao() -> bool:
	if ler(&"_na_agua") != null:
		return true  # nadando conta como "chão": nada de pose de pulo
	return corpo.is_on_floor()


func _ao_pisar() -> void:
	if _passos % 3 == 0 and ler(&"_na_agua") == null:
		Particulas.poeira(mundo(), global_position + Vector2(-26.0 * signf(get_parent().scale.x), 0), 0.3)


func _atualizar(delta: float) -> void:
	var estado: StringName = ler(&"estado", &"parado")
	if estado == &"arremessada":
		_giro += delta * 13.0
	else:
		_giro = lerp_angle(_giro, 0.0, 1.0 - exp(-14.0 * delta))
	# Mastigar de vez em quando, parada.
	_proxima_mastigada -= delta
	if _proxima_mastigada <= 0.0:
		_proxima_mastigada = randf_range(3.0, 7.0)
		_mastigar = 1.2
	_mastigar = maxf(_mastigar - delta, 0.0)
	# Orelha que mexe sozinha.
	_proxima_orelha -= delta
	if _proxima_orelha <= 0.0:
		_proxima_orelha = randf_range(1.5, 4.0)
		_orelha = 1.0
	_orelha = maxf(_orelha - delta * 5.0, 0.0)
	# Bolhas quando mergulhada.
	if corpo and corpo.has_method(&"submersa") and corpo.submersa():
		_tempo_bolha -= delta
		if _tempo_bolha <= 0.0:
			_tempo_bolha = randf_range(0.35, 0.8)
			Particulas.bolhas(mundo(), global_position + Vector2(40.0 * signf(get_parent().scale.x), -44))


func _transformacao_extra() -> Transform2D:
	if absf(_giro) < 0.001:
		return Transform2D.IDENTITY
	return Transform2D(_giro, CENTRO) * Transform2D(0.0, -CENTRO)


func cores_restos() -> Array[Color]:
	return [PELO, PELO_ESCURO, BARRIGA]


func _montar() -> void:
	var estado: StringName = ler(&"estado", &"parado")
	var morto := estado == &"morto"
	var nadando := estado == &"nadando"
	var no_colo := estado == &"carregada"
	var voando := estado == &"arremessada"
	var surpresa := no_colo or voando
	var empurrando: bool = ler(&"empurrando", false)
	var com_cavaleiro := ler(&"cavaleiro") != null
	var rapidez := clampf(absf(vel_local.x) / 300.0, 0.0, 1.0)
	var respiro := sin(t * 1.8 + _semente) * 1.0
	var peso := 3.0 if com_cavaleiro else 0.0

	var balanco := -absf(cos(fase_passo)) * 3.0 * rapidez
	var c := CENTRO + Vector2(0, balanco + respiro * 0.4 + peso)
	var largura := 44.0 + respiro * 0.3
	var altura := 22.0 - peso * 0.6 + respiro * 0.3

	# Pernas: [raiz x, fase extra, é de trás?]. Trote em diagonal.
	var pernas := [[-26.0, 0.0, false], [22.0, PI, false], [-18.0, PI, true], [30.0, 0.0, true]]
	var pes: Array[Vector2] = []
	for p: Array in pernas:
		var raiz := Vector2(p[0] as float, c.y + 16.0)
		var fase: float = fase_passo + p[1]
		var pe: Vector2
		if nadando:
			var remo: float = t * 9.0 + p[1]
			pe = raiz + Vector2(cos(remo) * 9.0, PERNA * 0.7 + sin(remo) * 5.0)
		elif surpresa or not no_chao:
			var abre := 1.0 if (p[0] as float) > 0.0 else -1.0
			pe = raiz + Vector2(abre * 9.0 + sin(t * 14.0 + p[1]) * (3.0 if no_colo else 0.0), PERNA - 2.0)
		else:
			var passo := Vector2(sin(fase) * PASSADA, -maxf(0.0, cos(fase)) * ERGUER_PE)
			pe = Vector2(raiz.x, 0) + passo * rapidez
		pes.append(pe)

	# Camada de trás: pernas do outro lado.
	for i in [2, 3]:
		var raiz := Vector2(pernas[i][0] as float, c.y + 14.0)
		capsula(raiz, pes[i], 6.0, PELO_ESCURO)
	camada()

	# Corpo, pernas da frente e cabeça (fundidos num contorno só).
	for i in [0, 1]:
		var raiz := Vector2(pernas[i][0] as float, c.y + 14.0)
		capsula(raiz, pes[i], 6.5, PELO)
	poligono(_corpo(c, largura, altura), PELO)
	poligono(elipse(c + Vector2(4, 9), largura * 0.68, altura * 0.42, 14), BARRIGA, false)
	# Pelagem: risquinhos.
	for k in 4:
		var x := -26.0 + k * 13.0
		linha(c + Vector2(x, -12 + absf(x) * 0.1), c + Vector2(x - 4, -6 + absf(x) * 0.1), 1.5, PELO_ESCURO)

	# Cabeça: gira no "pescoço" (acena andando, abaixa empurrando).
	var aceno := sin(fase_passo * 2.0) * 0.06 * rapidez + sin(t * 1.3) * 0.02
	if empurrando:
		aceno += 0.28
	if nadando:
		aceno -= 0.12
	var pescoco := c + Vector2(28, -10)
	var cabeca := PackedVector2Array([Vector2(-8, -12), Vector2(10, -16), Vector2(26, -13),
		Vector2(32, -6), Vector2(32, 6), Vector2(26, 10), Vector2(4, 12), Vector2(-8, 8)])
	var focinho := PackedVector2Array([Vector2(18, -14), Vector2(26, -13), Vector2(32, -6),
		Vector2(32, 6), Vector2(26, 10), Vector2(18, 10)])
	poligono(_na_cabeca(cabeca, pescoco, aceno), PELO)
	poligono(_na_cabeca(focinho, pescoco, aceno), FOCINHO, false)
	camada()

	# Orelha (contorno próprio, por cima da cabeça).
	var giro_orelha := -0.5 * _orelha * sin(_orelha * 18.0)
	var orelha := _na_cabeca(elipse(Vector2(0, -15), 5.5, 4.5, 10, -0.4 + giro_orelha), pescoco, aceno)
	poligono(orelha, PELO_ESCURO)
	camada()

	# Detalhes do rosto.
	var nariz := _ponto(Vector2(29, -6), pescoco, aceno)
	circulo(nariz, 2.6, NARIZ, false)
	var boca_a := _ponto(Vector2(22, 6), pescoco, aceno)
	var mexe := sin(t * 16.0) * 1.6 if _mastigar > 0.0 and not surpresa else 0.0
	var boca_b := _ponto(Vector2(30, 5 + mexe), pescoco, aceno)
	linha(boca_a, boca_b, 2.0, NARIZ)
	var olho := _ponto(Vector2(10, -5), pescoco, aceno)
	if morto:
		linha(olho + Vector2(-3, -3), olho + Vector2(3, 3), 2.0, OLHO)
		linha(olho + Vector2(-3, 3), olho + Vector2(3, -3), 2.0, OLHO)
	elif surpresa:
		circulo(olho, 5.0, Color.WHITE)
		circulo(olho + Vector2(1, 0), 2.4, OLHO, false)
	elif piscar > 0.5:
		linha(olho + Vector2(-4, 0), olho + Vector2(4, 1), 2.0, OLHO)
	else:
		# Olhar sonolento: meio olho, com a pálpebra em cima.
		circulo(olho, 3.4, OLHO, false)
		poligono(elipse(olho + Vector2(0, -2.6), 4.4, 2.8, 10), PELO, false)
		linha(olho + Vector2(-4, -1), olho + Vector2(4, 0), 1.6, OLHO)
	if empurrando:
		# Gotinha de esforço.
		circulo(_ponto(Vector2(2, -22), pescoco, aceno) + Vector2(0, sin(t * 6.0) * 2.0), 2.5, Color(0.75, 0.9, 1.0))


## Corpo: elipse com o lombo mais reto (onde o matuto pisa).
func _corpo(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		var y := sin(a) * ry
		if y < 0.0:
			y *= 0.9 + 0.1 * absf(cos(a))  # achata o topo
		p.append(c + Vector2(cos(a) * rx, y))
	return p


func _na_cabeca(pontos: PackedVector2Array, pescoco: Vector2, giro: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for ponto in pontos:
		p.append(_ponto(ponto, pescoco, giro))
	return p


func _ponto(local: Vector2, pescoco: Vector2, giro: float) -> Vector2:
	return pescoco + local.rotated(giro)
