@tool
extends Boneco
## Desenho animado do matuto: gibão e chapéu de couro, bigode, facão na bainha.
## Pernas e braços de dois ossos; a pose sai do estado e da velocidade do corpo.

const PELE := Color(0.64, 0.43, 0.28)
const PELE_ESCURA := Color(0.52, 0.33, 0.2)
const CAMISA := Color(0.9, 0.86, 0.74)
const CALCA := Color(0.34, 0.32, 0.28)
const CALCA_ESCURA := Color(0.27, 0.25, 0.22)
const GIBAO := Color(0.58, 0.35, 0.16)
const GIBAO_ESCURO := Color(0.45, 0.26, 0.11)
const BOTA := Color(0.29, 0.17, 0.08)
const CHAPEU := Color(0.55, 0.33, 0.13)
const CHAPEU_ESCURO := Color(0.4, 0.23, 0.09)
const DOURADO := Color(1.0, 0.82, 0.35)
const PELO := Color(0.15, 0.09, 0.05)
const LAMINA := Color(0.86, 0.9, 0.95)
const CABO := Color(0.36, 0.2, 0.1)

const COXA := 27.0
const CANELA := 27.0
const BRACO := 23.0
const ANTEBRACO := 22.0
## Meia passada (px) e altura do passo.
const PASSADA := 17.0
const ERGUER_PE := 12.0

## Golpe do facão: do alto atrás até a frente embaixo (radianos, 0 = para a frente).
const GOLPE_INICIO := -2.1
const GOLPE_FIM := 1.0
const DURACAO_GOLPE := 0.22
const DURACAO_ARREMESSO := 0.28
const RAIO_LAMINA := 38.0
const COMPRIMENTO_LAMINA := 44.0

var _chapeu_y: float = 0.0
var _chapeu_vel: float = 0.0
var _chapeu_giro: float = 0.0


func _ready() -> void:
	super()
	meia_passada = PASSADA


func _ao_acao_do_corpo(nome: StringName) -> void:
	match nome:
		&"facao":
			tocar_acao(nome, DURACAO_GOLPE)
		&"arremesso":
			tocar_acao(nome, DURACAO_ARREMESSO)


func _ao_aterrissar(vy: float) -> void:
	super(vy)
	_chapeu_vel += minf(vy, 1400.0) * 0.12  # o chapéu quica um tico depois do corpo


func _ao_saltar() -> void:
	super()
	_chapeu_vel -= 60.0


func _ao_pisar() -> void:
	if _passos % 2 == 0:
		Particulas.poeira(mundo(), global_position + Vector2(-8.0 * signf(get_parent().scale.x), 0), 0.35)


func _atualizar(delta: float) -> void:
	# Mola do chapéu: atrasa um pouco em relação à cabeça.
	_chapeu_vel += (-_chapeu_y * 260.0 - _chapeu_vel * 11.0) * delta
	_chapeu_y = clampf(_chapeu_y + _chapeu_vel * delta, -10.0, 10.0)
	var giro_alvo := clampf(-vel_local.x / 3000.0 + vel_local.y / 9000.0, -0.15, 0.15)
	_chapeu_giro = lerpf(_chapeu_giro, giro_alvo, 1.0 - exp(-8.0 * delta))


func _montar() -> void:
	var estado: StringName = ler(&"estado", &"parado")
	var morto := estado == &"morto"
	var afundando := estado == &"afundando"
	var segurando := ler(&"segurando") != null
	var rapidez := clampf(absf(vel_local.x) / 384.0, 0.0, 1.0) * (1.0 - peso_ar)
	var respiro := sin(t * 2.2 + _semente) * 1.2

	# --- Quadril e pernas
	var balanco := -absf(cos(fase_passo)) * 4.0 * rapidez + 2.0 * rapidez
	var quadril := Vector2(0, -50.0 + balanco + respiro * 0.3)
	var pe_frente := _pe(fase_passo, rapidez, 6.0)
	var pe_tras := _pe(fase_passo + PI, rapidez, -6.0)
	var subindo := vel_local.y < 0.0
	var ar_frente := quadril + (Vector2(14, 30) if subindo else Vector2(9, 49))
	var ar_tras := quadril + (Vector2(-9, 44) if subindo else Vector2(-8, 50))
	pe_frente = pe_frente.lerp(ar_frente, peso_ar)
	pe_tras = pe_tras.lerp(ar_tras, peso_ar)
	if afundando:
		pe_frente = quadril + Vector2(10 + sin(t * 18.0) * 6.0, 46)
		pe_tras = quadril + Vector2(-10 + cos(t * 18.0) * 6.0, 46)

	# --- Tronco e cabeça
	var ombro := quadril + Vector2(2.0 + rapidez * 3.0, -46.0 + respiro * 0.4)
	var cabeca := ombro + Vector2(4.0 + rapidez * 2.0, -18.0 + respiro * 0.2)
	var ombro_frente := ombro + Vector2(4, 4)
	var ombro_tras := ombro + Vector2(-5, 4)

	# --- Mãos
	var maos := _maos(ombro_frente, ombro_tras, rapidez, segurando, afundando or morto)
	var golpeando := acao() == &"facao"
	var angulo_golpe := 0.0
	if golpeando:
		var p := ease(acao_t(), 0.35)  # rápido no começo, freia no fim
		angulo_golpe = lerpf(GOLPE_INICIO, GOLPE_FIM, p)
		maos[0] = ombro_frente + polar(angulo_golpe, RAIO_LAMINA)

	# Camada de trás: braço e perna de trás, bainha.
	_braco(ombro_tras, maos[1], GIBAO_ESCURO, PELE_ESCURA)
	_perna(quadril + Vector2(-3, 0), pe_tras, CALCA_ESCURA)
	if not golpeando:
		_bainha(quadril)
	camada()

	# Camada do corpo: perna da frente, tronco, cabeça.
	_perna(quadril + Vector2(3, 0), pe_frente, CALCA)
	_tronco(quadril, ombro)
	_cabeca(cabeca, morto)
	camada()

	_chapeu(cabeca + Vector2(-1, -12.0 + _chapeu_y * 0.6))
	camada()

	# Camada da frente: braço da frente e facão.
	if golpeando:
		_rastro(ombro_frente, angulo_golpe)
	_braco(ombro_frente, maos[0], GIBAO, PELE)
	if golpeando:
		_facao(maos[0], angulo_golpe)


## Pé no ciclo da caminhada: vai para a frente erguido, volta pelo chão.
func _pe(fase: float, rapidez: float, parado_x: float) -> Vector2:
	var andando := Vector2(sin(fase) * PASSADA, -maxf(0.0, cos(fase)) * ERGUER_PE)
	return Vector2(parado_x, 0).lerp(andando, rapidez)


func _maos(frente: Vector2, tras: Vector2, rapidez: float, segurando: bool, agitando: bool) -> Array[Vector2]:
	if segurando:
		var arremessando := acao() == &"arremesso"
		var alto := Vector2(6, -44)
		if arremessando:
			alto = alto.lerp(Vector2(40, -8), ease(acao_t(), 0.5))
		return [frente + alto, tras + alto + Vector2(-10, 0)]
	if agitando:
		return [frente + Vector2(14 + sin(t * 20.0) * 8.0, -38),
			tras + Vector2(-12 + cos(t * 20.0) * 8.0, -36)]
	if acao() == &"arremesso":
		var p := ease(acao_t(), 0.5)
		return [frente + Vector2(6, -40).lerp(Vector2(42, -4), p), tras + Vector2(-4, 40)]
	var balanco := sin(fase_passo) * 15.0 * rapidez
	var parado_frente := frente + Vector2(3 - balanco, 41 + sin(t * 2.2) * 0.8)
	var parado_tras := tras + Vector2(-2 + balanco, 41)
	var no_ar := vel_local.y < 0.0
	var ar_frente := frente + (Vector2(18, 18) if no_ar else Vector2(24, -18))
	var ar_tras := tras + (Vector2(-16, 20) if no_ar else Vector2(-22, -14))
	return [parado_frente.lerp(ar_frente, peso_ar), parado_tras.lerp(ar_tras, peso_ar)]


func _perna(raiz: Vector2, pe: Vector2, cor: Color) -> void:
	var juntas := ik(raiz, pe, COXA, CANELA, -1.0)
	capsula(raiz, juntas[0], 8.0, cor)
	capsula(juntas[0], juntas[1], 7.0, cor)
	poligono(PackedVector2Array([juntas[1] + Vector2(-7, -8), juntas[1] + Vector2(6, -7),
		juntas[1] + Vector2(13, -2), juntas[1] + Vector2(13, 2), juntas[1] + Vector2(-7, 2)]), BOTA)


func _braco(ombro: Vector2, mao: Vector2, cor: Color, pele: Color) -> void:
	var juntas := ik(ombro, mao, BRACO, ANTEBRACO, 1.0)
	capsula(ombro, juntas[0], 6.5, cor)
	capsula(juntas[0], juntas[1], 5.5, cor)
	circulo(juntas[1], 5.5, pele)


func _tronco(quadril: Vector2, ombro: Vector2) -> void:
	var q := quadril
	var o := ombro
	poligono(PackedVector2Array([q + Vector2(-15, 4), q + Vector2(15, 4), o + Vector2(17, 2),
		o + Vector2(14, -4), o + Vector2(-14, -4), o + Vector2(-17, 2)]), GIBAO)
	# Camisa aparecendo na gola, aberta na frente.
	poligono(PackedVector2Array([o + Vector2(4, -4), o + Vector2(14, -4), o + Vector2(15, 14),
		o + Vector2(10, 22)]), CAMISA, false)
	# Costuras do gibão e o cinto com fivela.
	linha(o + Vector2(-8, 4), q + Vector2(-8, -4), 2.0, GIBAO_ESCURO)
	linha(o + Vector2(2, 6), q + Vector2(3, -4), 2.0, GIBAO_ESCURO)
	poligono(PackedVector2Array([q + Vector2(-15, -3), q + Vector2(15, -3), q + Vector2(15, 4),
		q + Vector2(-15, 4)]), CHAPEU_ESCURO, false)
	poligono(PackedVector2Array([q + Vector2(6, -4), q + Vector2(13, -4), q + Vector2(13, 5),
		q + Vector2(6, 5)]), DOURADO, false)


func _cabeca(c: Vector2, morto: bool) -> void:
	circulo(c + Vector2(-3, 13), 6.0, PELE_ESCURA)  # pescoço
	circulo(c, 14.5, PELE)
	circulo(c + Vector2(-6, 0), 3.5, PELE_ESCURA, false)  # orelha
	circulo(c + Vector2(15, 2), 5.0, PELE)  # nariz
	# Costeleta e cabelo atrás.
	poligono(PackedVector2Array([c + Vector2(-13, -6), c + Vector2(-4, -8), c + Vector2(-6, 6),
		c + Vector2(-12, 4)]), PELO, false)
	# Bigodão.
	poligono(PackedVector2Array([c + Vector2(5, 7), c + Vector2(18, 5), c + Vector2(19, 10),
		c + Vector2(12, 9), c + Vector2(7, 13), c + Vector2(4, 11)]), PELO, false)
	var olho := c + Vector2(8, -2)
	if morto:
		linha(olho + Vector2(-3, -3), olho + Vector2(3, 3), 2.0, PELO)
		linha(olho + Vector2(-3, 3), olho + Vector2(3, -3), 2.0, PELO)
	elif piscar > 0.5:
		linha(olho + Vector2(-3, 0), olho + Vector2(3, 0), 2.0, PELO)
	else:
		circulo(olho, 3.0, PELO, false)
		circulo(olho + Vector2(1.0, -1.0), 1.1, Color.WHITE, false)
	# Sobrancelha grossa.
	linha(c + Vector2(3, -8), c + Vector2(12, -7), 3.0, PELO)


## Chapéu de couro: aba larga, copa redonda e a meia-lua virada na frente com a estrela.
func _chapeu(base: Vector2) -> void:
	var giro := _chapeu_giro
	var aba := girar(elipse(base, 31, 6, 18), base, giro)
	poligono(aba, CHAPEU_ESCURO)
	var copa := PackedVector2Array()
	for i in 11:
		var a := PI + PI * i / 10.0
		copa.append(base + Vector2(cos(a) * 16.0, sin(a) * 19.0 - 1.0))
	poligono(girar(copa, base, giro), CHAPEU)
	var lua := PackedVector2Array()
	for i in 9:
		var a := -PI * 0.5 + PI * 0.75 * i / 8.0
		lua.append(base + Vector2(10 + cos(a) * 12.0, -4 + sin(a) * 15.0))
	lua.append(base + Vector2(14, 2))
	lua.append(base + Vector2(8, 2))
	poligono(girar(lua, base, giro), CHAPEU)
	var estrela_c := base + Vector2(14, -6)
	var estrela := PackedVector2Array()
	for i in 10:
		var r := 5.0 if i % 2 == 0 else 2.2
		estrela.append(estrela_c + polar(-PI * 0.5 + TAU * i / 10.0, r))
	poligono(girar(estrela, base, giro), DOURADO, false)
	linha(base + Vector2(-15, -3).rotated(giro), base + Vector2(15, -3).rotated(giro), 2.0, CHAPEU_ESCURO)


func _bainha(quadril: Vector2) -> void:
	var a := quadril + Vector2(-6, -1)
	var b := quadril + Vector2(-12, 24)
	capsula(a, b, 4.0, GIBAO_ESCURO)
	capsula(a, a + Vector2(3, -9), 3.0, CABO)


func _facao(mao: Vector2, angulo: float) -> void:
	var dir := polar(angulo, 1.0)
	var lado := Vector2(-dir.y, dir.x)
	var ponta := mao + dir * COMPRIMENTO_LAMINA
	poligono(PackedVector2Array([mao + lado * 3.0, ponta + lado * 5.0, ponta + dir * 6.0,
		ponta - lado * 1.0, mao - lado * 3.0]), LAMINA)
	capsula(mao - dir * 6.0, mao + dir * 2.0, 3.5, CABO)


## Rastro brilhante por onde a ponta do facão passou.
func _rastro(ombro: Vector2, angulo: float) -> void:
	var inicio := maxf(GOLPE_INICIO, angulo - 1.6)
	var passos := 10
	var dentro := RAIO_LAMINA + 8.0
	var fora := RAIO_LAMINA + COMPRIMENTO_LAMINA + 4.0
	var pontos := PackedVector2Array()
	var cores := PackedColorArray()
	for i in passos + 1:
		var a := lerpf(inicio, angulo, float(i) / passos)
		pontos.append(ombro + polar(a, fora))
		cores.append(Color(1.0, 0.97, 0.85, 0.75 * float(i) / passos))
	for i in range(passos, -1, -1):
		var a := lerpf(inicio, angulo, float(i) / passos)
		pontos.append(ombro + polar(a, dentro))
		cores.append(Color(1.0, 0.9, 0.6, 0.0))
	degrade(pontos, cores)
