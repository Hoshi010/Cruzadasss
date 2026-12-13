class_name Fumaca
extends CPUParticles2D
## Nuvem de fumaça que aparece uma vez e se apaga sozinha (morte de personagem).
## CPUParticles2D: funciona igual no Windows e na Web. Nuvenzinhas rabiscadas
## (efeitos/tracos/nuvem.svg) que andam a 12 quadros por segundo, como o lápis.
##   Fumaca.soltar(get_parent(), global_position)

const COR := Color(0.85, 0.82, 0.78)


static func soltar(onde: Node, posicao: Vector2) -> Fumaca:
	var f := Fumaca.new()
	f.position = posicao
	onde.add_child(f)
	return f


func _ready() -> void:
	z_index = 20
	one_shot = true
	explosiveness = 0.85
	amount = 22
	lifetime = 0.75
	fixed_fps = roundi(Lapis.FPS)
	emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	emission_sphere_radius = 18.0
	direction = Vector2.UP
	spread = 180.0
	initial_velocity_min = 40.0
	initial_velocity_max = 120.0
	gravity = Vector2(0, -90)
	damping_min = 60.0
	damping_max = 100.0
	angle_min = -40.0
	angle_max = 40.0
	scale_amount_min = 0.45
	scale_amount_max = 0.8
	texture = Particulas.NUVEM
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 0.6))
	curva.add_point(Vector2(0.3, 1.0))
	curva.add_point(Vector2(1.0, 1.3))
	scale_amount_curve = curva
	var rampa := Gradient.new()
	rampa.set_color(0, COR)
	rampa.set_color(1, Color(COR, 0.0))
	color_ramp = rampa
	finished.connect(queue_free)
	emitting = true


static func textura_bolinha() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.6, Color(1, 1, 1, 0.9))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 32
	t.height = 32
	return t
