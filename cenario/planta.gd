@tool
class_name PlantaCenario
extends Node2D
## Silhueta de planta da caatinga que balança com o vento.
## Origem no PÉ da planta; ela cresce para cima.

enum Tipo { MANDACARU, XIQUE_XIQUE, MATO, ARBUSTO }

var tipo: Tipo = Tipo.MATO
var altura: float = 100.0
var cor: Color = Color.BLACK
## Multiplica o balanço (camadas da frente balançam mais).
var balanco: float = 1.0
var _fase: float = 0.0
var _t: float = 0.0
var _galhos: Array = []  # formas sorteadas na configuração


func configurar(novo_tipo: Tipo, nova_altura: float, nova_cor: Color, rng: RandomNumberGenerator) -> void:
	tipo = novo_tipo
	altura = nova_altura
	cor = nova_cor
	# Fase pela posição: o vento passa como uma onda pela paisagem.
	_fase = -position.x * 0.004 + rng.randf() * 0.4
	_galhos.clear()
	match tipo:
		Tipo.MATO:
			for i in rng.randi_range(7, 11):
				_galhos.append(Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(0.45, 1.0)))
		Tipo.ARBUSTO:
			for i in rng.randi_range(5, 7):
				_galhos.append(Vector3(rng.randf_range(-0.45, 0.45), rng.randf_range(-0.75, -0.3), rng.randf_range(0.2, 0.32)))
		Tipo.XIQUE_XIQUE:
			for i in rng.randi_range(3, 5):
				_galhos.append(Vector2(rng.randf_range(-0.35, 0.35), rng.randf_range(0.5, 1.0)))
		Tipo.MANDACARU:
			_galhos.append(rng.randf_range(0.35, 0.5))  # altura do braço esquerdo
			_galhos.append(rng.randf_range(0.5, 0.65))  # altura do braço direito
	queue_redraw()


func _process(_delta: float) -> void:
	var delta := Lapis.passo(self)  # anima a 12 quadros/s, como o lápis
	if delta <= 0.0:
		return
	_t += delta
	var onda := sin(_t * 1.6 + _fase) + 0.3 * sin(_t * 3.7 + _fase * 2.0)
	match tipo:
		Tipo.MATO:
			skew = onda * 0.12 * balanco
		Tipo.ARBUSTO:
			rotation = onda * deg_to_rad(1.4) * balanco
		_:
			rotation = onda * deg_to_rad(0.5) * balanco  # cacto quase não balança


func _draw() -> void:
	match tipo:
		Tipo.MANDACARU:
			_desenhar_mandacaru()
		Tipo.XIQUE_XIQUE:
			var w := altura * 0.16
			for g in _galhos:
				var topo := Vector2(g.x * altura, -altura * g.y)
				_tubo(Vector2(g.x * altura * 0.3, 0), topo, w)
		Tipo.MATO:
			for g in _galhos:
				draw_line(Vector2(g.x * altura * 0.2, 0), Vector2(g.x * altura, -altura * g.y), cor, 3.0, true)
		Tipo.ARBUSTO:
			draw_line(Vector2(0, 0), Vector2(0, -altura * 0.35), cor, altura * 0.08)
			for g in _galhos:
				draw_circle(Vector2(g.x * altura, g.y * altura), g.z * altura, cor)


func _desenhar_mandacaru() -> void:
	var w := altura * 0.15
	_tubo(Vector2(0, 0), Vector2(0, -altura), w)
	# Braço esquerdo: sai para o lado e sobe.
	var y1: float = -altura * _galhos[0]
	var cotovelo1 := Vector2(-w * 1.6, y1)
	_tubo(Vector2(0, y1), cotovelo1, w * 0.8)
	_tubo(cotovelo1, cotovelo1 + Vector2(0, -altura * 0.3), w * 0.8)
	# Braço direito.
	var y2: float = -altura * _galhos[1]
	var cotovelo2 := Vector2(w * 1.5, y2)
	_tubo(Vector2(0, y2), cotovelo2, w * 0.75)
	_tubo(cotovelo2, cotovelo2 + Vector2(0, -altura * 0.25), w * 0.75)


## Segmento com pontas arredondadas.
func _tubo(de: Vector2, ate: Vector2, largura_tubo: float) -> void:
	draw_line(de, ate, cor, largura_tubo)
	draw_circle(de, largura_tubo * 0.5, cor)
	draw_circle(ate, largura_tubo * 0.5, cor)
