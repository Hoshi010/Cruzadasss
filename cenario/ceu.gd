@tool
class_name CeuCenario
extends Node2D
## Céu parado na tela: degradê, sol ou lua, estrelas piscando e estrela cadente.
## Coordenadas de TELA (0..1920, 0..1080); o horizonte fica em y = HORIZONTE.

enum Astro { NENHUM, SOL, SOL_POENTE, LUA }

const HORIZONTE := 900.0
## Faixa coberta, maior que a tela para janelas mais largas ou mais altas.
const X0 := -1600.0
const LARGURA := 5120.0

var degrade: Gradient
var astro: Astro = Astro.NENHUM
var astro_pos: Vector2 = Vector2.ZERO
var astro_raio: float = 50.0
var astro_cor: Color = Color.WHITE
var halo_cor: Color = Color(1, 1, 1, 0.3)
var cor_estrela: Color = Color.WHITE
var estrelas: bool = false
## Quanto o sol do poente desce (px) e em quantos segundos.
var descida_poente: float = 130.0
var tempo_poente: float = 240.0

var _textura_degrade: GradientTexture2D
var _brilho: Texture2D
var _estrelas: Array = []  # [posição, raio, fase, velocidade]
var _t: float = 0.0
var _cadente_t: float = -1.0
var _proxima_cadente: float = 3.0
var _cadente_de: Vector2
var _cadente_dir: Vector2
var _rng := RandomNumberGenerator.new()


func configurar(semente: int) -> void:
	_rng.seed = semente
	_textura_degrade = GradientTexture2D.new()
	_textura_degrade.gradient = degrade
	_textura_degrade.fill_from = Vector2(0, 0)
	_textura_degrade.fill_to = Vector2(0, 1)
	_textura_degrade.width = 4
	_textura_degrade.height = 256
	_brilho = Fumaca.textura_bolinha()
	_estrelas.clear()
	if estrelas:
		for i in 190:
			var pos := Vector2(_rng.randf_range(X0 + 1200.0, X0 + LARGURA - 1200.0), _rng.randf_range(-300.0, 760.0))
			_estrelas.append([pos, _rng.randf_range(0.8, 2.3), _rng.randf() * TAU, _rng.randf_range(0.8, 3.0)])
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if estrelas:
		_atualizar_cadente(delta)
	if estrelas or astro == Astro.SOL_POENTE:
		queue_redraw()


func _atualizar_cadente(delta: float) -> void:
	if _cadente_t >= 0.0:
		_cadente_t += delta
		if _cadente_t > 0.9:
			_cadente_t = -1.0
			_proxima_cadente = _t + _rng.randf_range(5.0, 11.0)
	elif _t >= _proxima_cadente:
		_cadente_t = 0.0
		_cadente_de = Vector2(_rng.randf_range(200.0, 1700.0), _rng.randf_range(40.0, 300.0))
		_cadente_dir = Vector2(_rng.randf_range(-1.0, 1.0), 0.45).normalized()


func _draw() -> void:
	if degrade == null:
		return
	var topo := degrade.get_color(0)
	var base := degrade.get_color(degrade.get_point_count() - 1)
	draw_rect(Rect2(X0, -2000.0, LARGURA, 2000.0), topo)
	draw_texture_rect(_textura_degrade, Rect2(X0, 0.0, LARGURA, HORIZONTE), false)
	draw_rect(Rect2(X0, HORIZONTE, LARGURA, 2500.0), base)
	for e in _estrelas:
		var brilho: float = 0.45 + 0.55 * (0.5 + 0.5 * sin(_t * e[3] + e[2]))
		draw_circle(e[0], e[1], Color(cor_estrela, brilho))
	if _cadente_t >= 0.0:
		var cabeca := _cadente_de + _cadente_dir * _cadente_t * 900.0
		var forca := sin(_cadente_t / 0.9 * PI)
		for i in 8:
			var a := cabeca - _cadente_dir * i * 18.0
			var b := cabeca - _cadente_dir * (i + 1) * 18.0
			draw_line(a, b, Color(cor_estrela, forca * (1.0 - i / 8.0)), 2.5 - i * 0.2)
	match astro:
		Astro.SOL:
			_halo(astro_pos, astro_raio * 3.2)
			draw_circle(astro_pos, astro_raio, astro_cor)
		Astro.SOL_POENTE:
			var pos := astro_pos + Vector2(0, descida_poente * minf(_t / tempo_poente, 1.0))
			_halo(pos, astro_raio * 3.6)
			draw_circle(pos, astro_raio, astro_cor)
		Astro.LUA:
			_halo(astro_pos, astro_raio * 3.0)
			draw_circle(astro_pos, astro_raio, astro_cor)
			var cratera := astro_cor.darkened(0.12)
			draw_circle(astro_pos + Vector2(-12, -8), astro_raio * 0.22, cratera)
			draw_circle(astro_pos + Vector2(14, 10), astro_raio * 0.16, cratera)
			draw_circle(astro_pos + Vector2(4, -18), astro_raio * 0.1, cratera)


func _halo(centro: Vector2, raio: float) -> void:
	draw_texture_rect(_brilho, Rect2(centro - Vector2(raio, raio), Vector2(raio, raio) * 2.0), false, halo_cor)
