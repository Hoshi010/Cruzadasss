shader_type canvas_item;
render_mode blend_add;
// Raios de luz saindo do sol ou da lua, desenhados no céu (atrás das montanhas e das
// casas). Feixes em leque feitos de traços finos que tremem no ritmo do lápis.
// Quem liga e regula é o CeuCenario (cenario/ceu.gd).

// Centro do sol ou da lua, nas coordenadas do céu (px).
uniform vec2 origem = vec2(960.0, 200.0);
uniform float forca : hint_range(0.0, 1.0) = 0.0;
uniform vec3 cor : source_color = vec3(1.0, 0.94, 0.78);
uniform float fps = 12.0;

varying vec2 local;

float acaso(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(acaso(i), acaso(i + vec2(1.0, 0.0)), f.x),
		mix(acaso(i + vec2(0.0, 1.0)), acaso(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	local = VERTEX;
}

void fragment() {
	float quadro = floor(TIME * fps);
	float t = quadro / max(fps, 1.0);
	vec2 d = local - origem;
	float ang = atan(d.y, d.x);
	float dist = length(d) / 1080.0;
	// Feixes largos que mudam devagar, cada um feito de traços finos que tremem.
	float feixe = ruido(vec2(ang * 7.0, t * 0.12)) * ruido(vec2(ang * 19.0 + 3.7, t * 0.09 + 5.0));
	feixe = smoothstep(0.12, 0.5, feixe);
	float traco = step(0.45, fract(ang * 260.0 + acaso(vec2(floor(ang * 260.0), quadro)) * 0.6));
	float luz = feixe * exp(-dist * 1.5) * (0.55 + 0.45 * traco) + 0.6 * exp(-dist * 6.0);
	COLOR = vec4(cor * luz * forca * 0.4, 1.0);
}
