class_name Particulas
extends RefCounted
## Efeitos de partículas de uma vez só (aparecem, terminam e somem sozinhos).
## CPUParticles2D: funciona igual no Windows e na Web.
##
##   Particulas.poeira(get_parent(), global_position)
##   Particulas.respingo(get_parent(), ponto_na_superficie, Particulas.COR_AGUA)
##
## `onde` é o nó que recebe as partículas (normalmente a fase).

const COR_POEIRA := Color(0.86, 0.76, 0.58)
const COR_AGUA := Color(0.72, 0.88, 1.0)
const COR_LAMA := Color(0.42, 0.29, 0.16)
const COR_FAISCA := Color(1.0, 0.92, 0.6)

static var _bolinha: Texture2D
static var _quadrado: Texture2D
static var _pena: Texture2D


## Nuvenzinha de areia nos pés (passo, pulo, aterrissagem). forca 1 = aterrissagem média.
static func poeira(onde: Node, posicao: Vector2, forca: float = 1.0) -> void:
	var p := _nova(onde, posicao, roundi(6 + 8 * forca), 0.55)
	p.texture = bolinha()
	p.z_index = 2
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(14 * forca, 2)
	p.direction = Vector2.UP
	p.spread = 80.0
	p.initial_velocity_min = 30.0 * forca
	p.initial_velocity_max = 110.0 * forca
	p.gravity = Vector2(0, 60)
	p.damping_min = 120.0
	p.damping_max = 200.0
	p.scale_amount_min = 0.35 * forca
	p.scale_amount_max = 0.8 * forca
	p.scale_amount_curve = _curva(0.6, 1.0, 1.4)
	p.color_ramp = _sumindo(COR_POEIRA, 0.85)
	p.emitting = true


## Gotas subindo e caindo (entrar ou sair da água ou da lama).
static func respingo(onde: Node, posicao: Vector2, cor: Color, forca: float = 1.0) -> void:
	var p := _nova(onde, posicao, roundi(10 + 12 * forca), 0.75)
	p.texture = bolinha()
	p.z_index = 3
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(18, 2)
	p.direction = Vector2.UP
	p.spread = 35.0
	p.initial_velocity_min = 160.0 * forca
	p.initial_velocity_max = 420.0 * forca
	p.gravity = Vector2(0, 1400)
	p.scale_amount_min = 0.18
	p.scale_amount_max = 0.42
	p.color_ramp = _sumindo(cor, 0.95)
	p.emitting = true


## Bolhas subindo (capivara mergulhada).
static func bolhas(onde: Node, posicao: Vector2) -> void:
	var p := _nova(onde, posicao, 3, 1.1)
	p.texture = bolinha()
	p.z_index = 3
	p.explosiveness = 0.3
	p.direction = Vector2.UP
	p.spread = 15.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 80.0
	p.gravity = Vector2(0, -60)
	p.scale_amount_min = 0.12
	p.scale_amount_max = 0.3
	p.color_ramp = _sumindo(Color(0.9, 0.97, 1.0), 0.8)
	p.emitting = true


## Pedaços voando e caindo (inimigo derrotado, cacto cortado). Sorteia entre as cores.
static func pedacos(onde: Node, posicao: Vector2, cores: Array[Color]) -> void:
	var p := _nova(onde, posicao, 16, 0.9)
	p.texture = quadrado()
	p.z_index = 20
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 10.0
	p.direction = Vector2.UP
	p.spread = 70.0
	p.initial_velocity_min = 220.0
	p.initial_velocity_max = 480.0
	p.gravity = Vector2(0, 1500)
	p.angular_velocity_min = -720.0
	p.angular_velocity_max = 720.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.1
	p.color_initial_ramp = _sorteio(cores)
	p.color_ramp = _sumindo(Color.WHITE, 1.0, 0.75)
	p.emitting = true
	_lampejo(onde, posicao)


## Penas caindo devagar, balançando (carcará).
static func penas(onde: Node, posicao: Vector2, cores: Array[Color]) -> void:
	var p := _nova(onde, posicao, 14, 1.6)
	p.texture = pena()
	p.z_index = 20
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 12.0
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 300.0
	p.gravity = Vector2(0, 160)
	p.damping_min = 180.0
	p.damping_max = 260.0
	p.angular_velocity_min = -240.0
	p.angular_velocity_max = 240.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.tangential_accel_min = -40.0
	p.tangential_accel_max = 40.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	p.color_initial_ramp = _sorteio(cores)
	p.color_ramp = _sumindo(Color.WHITE, 1.0, 0.7)
	p.emitting = true
	_lampejo(onde, posicao)


## Faíscas rápidas (facão acertando). `direcao` é para onde elas espirram.
static func faiscas(onde: Node, posicao: Vector2, direcao: Vector2) -> void:
	var p := _nova(onde, posicao, 10, 0.3)
	p.texture = bolinha()
	p.z_index = 21
	p.direction = direcao.normalized()
	p.spread = 50.0
	p.initial_velocity_min = 260.0
	p.initial_velocity_max = 560.0
	p.gravity = Vector2(0, 900)
	p.damping_min = 300.0
	p.damping_max = 500.0
	p.scale_amount_min = 0.12
	p.scale_amount_max = 0.25
	p.color_ramp = _sumindo(COR_FAISCA, 1.0)
	p.emitting = true


## Clarão redondo rápido no ponto do golpe.
static func _lampejo(onde: Node, posicao: Vector2) -> void:
	var p := _nova(onde, posicao, 1, 0.18)
	p.texture = bolinha()
	p.z_index = 19
	p.explosiveness = 1.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_max = 0.0
	p.scale_amount_min = 2.2
	p.scale_amount_max = 2.2
	p.scale_amount_curve = _curva(0.4, 1.0, 1.2)
	p.color_ramp = _sumindo(Color(1.0, 0.97, 0.85), 0.9)
	p.emitting = true


# --- Peças comuns ------------------------------------------------------------------

static func _nova(onde: Node, posicao: Vector2, quantidade: int, vida: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = maxi(quantidade, 1)
	p.lifetime = vida
	p.local_coords = false
	p.emitting = false
	p.finished.connect(p.queue_free)
	# top_level: a posição vale direto no mundo.
	p.top_level = true
	p.position = posicao
	# Entra no fim do quadro: o efeito pode nascer enquanto a fase monta ou desmonta os
	# filhos (aí o nó fica "ocupado"). Se a fase já saiu, a partícula é descartada.
	var ref: WeakRef = weakref(onde)  # referência fraca: a fase pode ser liberada antes
	var colocar := func() -> void:
		var destino: Node = ref.get_ref() as Node
		if destino and destino.is_inside_tree():
			destino.add_child(p)
		else:
			p.free()
	colocar.call_deferred()
	return p


static func _curva(inicio: float, meio: float, fim: float) -> Curve:
	var c := Curve.new()
	c.max_value = 3.0
	c.add_point(Vector2(0.0, inicio))
	c.add_point(Vector2(0.3, meio))
	c.add_point(Vector2(1.0, fim))
	return c


## Cor que vai sumindo até transparente. `segura` = fração da vida com cor cheia.
static func _sumindo(cor: Color, alfa: float, segura: float = 0.0) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(cor, alfa))
	g.set_color(1, Color(cor, 0.0))
	if segura > 0.0:
		g.add_point(segura, Color(cor, alfa))
	return g


## Gradiente "em degraus": cada partícula sorteia uma das cores.
static func _sorteio(cores: Array[Color]) -> Gradient:
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var lista: Array[Color] = cores.duplicate()
	if lista.is_empty():
		lista.append(Color.GRAY)
	g.set_color(0, lista[0])
	g.set_offset(1, 1.0)
	g.set_color(1, lista[lista.size() - 1])
	for i in range(1, lista.size()):
		g.add_point(float(i) / lista.size(), lista[i])
	return g


static func bolinha() -> Texture2D:
	if _bolinha == null:
		_bolinha = Fumaca.textura_bolinha()
	return _bolinha


static func quadrado() -> Texture2D:
	if _quadrado == null:
		var img := Image.create(10, 10, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_quadrado = ImageTexture.create_from_image(img)
	return _quadrado


static func pena() -> Texture2D:
	if _pena == null:
		var img := Image.create(20, 8, false, Image.FORMAT_RGBA8)
		for x in 20:
			for y in 8:
				# Elipse alongada com ponta fina: uma pena simples.
				var u := (x - 9.5) / 10.0
				var v := (y - 3.5) / (4.0 * (1.0 - absf(u) * 0.6))
				var dentro := u * u + v * v <= 1.0
				img.set_pixel(x, y, Color(1, 1, 1, 1.0 if dentro else 0.0))
		_pena = ImageTexture.create_from_image(img)
	return _pena
