shader_type canvas_item;
// Desenho a lápis: troca a cor de cada pixel por grafite sobre papel.
// O tom (claro/escuro) vira mancha cinza + hachuras cruzadas; o que é vermelho
// continua vermelho (destaque de perigo). As linhas "fervem": mudam um pouco
// algumas vezes por segundo, como desenho redesenhado à mão.
// As hachuras ficam presas ao desenho (coordenadas locais), não à tela.

uniform vec4 papel : source_color = vec4(0.91, 0.89, 0.85, 1.0);
uniform vec4 grafite : source_color = vec4(0.13, 0.12, 0.12, 1.0);
uniform vec4 vermelho : source_color = vec4(0.70, 0.11, 0.09, 1.0);
// 0 = o vermelho também vira grafite (cenário: o pôr do sol não vira alerta).
uniform float realce_vermelho : hint_range(0.0, 1.0) = 1.0;
// Lápis de cor: quanto do matiz original tinge o papel e a tinta (0 = só grafite).
uniform float cor_original : hint_range(0.0, 1.0) = 0.0;
// Quadros por segundo da fervura das linhas.
uniform float fervura_fps = 10.0;
// Tira tom de tudo (personagens claros sobre fundo escuro).
uniform float clarear : hint_range(-0.5, 0.8) = 0.0;
uniform float contraste : hint_range(0.3, 3.0) = 1.0;
// Quanto do tom vira mancha lisa (o resto é só hachura).
uniform float mancha : hint_range(0.0, 1.0) = 0.5;
// Distância entre linhas da hachura (px) e grossura do traço.
uniform float espacamento = 5.0;
uniform float grossura = 1.3;
uniform float angulo = 0.55;
// Quanto as linhas tremem (px).
uniform float tremor = 0.9;
// Fundo: as linhas fazem curvas (campo de fluxo) e ondulam devagar.
uniform float fluxo = 0.0;
uniform float escala_fluxo = 0.004;
uniform float ondular = 0.0;
// Balanço dos vértices (px), para cenário que "respira".
uniform float balanco = 0.0;

varying vec2 local;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// 1 em cima de um traço da hachura, 0 fora. Traços quebrados e tremidos.
float linhas(vec2 p, float ang, float esp, float larg, float semente) {
	vec2 d = vec2(cos(ang), sin(ang));
	float ao_longo = dot(p, d);
	float s = dot(p, vec2(-d.y, d.x));
	s += (ruido(vec2(ao_longo * 0.035, s * 0.07) + semente) - 0.5) * tremor * 2.0;
	float fileira = floor(s / esp);
	float dist = abs(fract(s / esp) - 0.5) * esp;
	// Cada fileira é feita de traços com falhas, que mudam a cada fervura.
	float quebra = ruido(vec2(ao_longo * 0.025 + fileira * 3.7, fileira * 1.3 + semente * 0.37));
	float w = larg * (0.55 + 0.6 * ruido(vec2(ao_longo * 0.08, fileira + semente)));
	w *= smoothstep(0.22, 0.42, quebra);
	return 1.0 - smoothstep(w * 0.5, w * 0.5 + 0.9, dist);
}

// Tempo em degraus (fervura_fps por segundo): tudo que mexe no desenho anda no
// mesmo ritmo baixo do lápis, como animação feita quadro a quadro.
float tempo_lapis() {
	return floor(TIME * fervura_fps) / max(fervura_fps, 1.0);
}

void vertex() {
	local = VERTEX;
	if (balanco > 0.0) {
		vec2 q = VERTEX * 0.003;
		float t = tempo_lapis();
		VERTEX += (vec2(ruido(q + t * 0.12), ruido(q + 17.0 + t * 0.1)) - 0.5) * 2.0 * balanco;
	}
}

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	float vermelhidao = clamp((c.r - max(c.g, c.b)) * 3.0 - 0.5, 0.0, 1.0) * realce_vermelho;
	float tom = clamp((1.0 - lum - clarear) * contraste, 0.0, 1.0);
	if (vermelhidao > 0.0) {
		tom = max(tom, 0.55 * vermelhidao);
	}

	float quadro = floor(TIME * fervura_fps);
	float semente = hash(vec2(quadro, 3.1)) * 40.0;

	vec2 p = local;
	if (fluxo > 0.0) {
		float t = tempo_lapis();
		vec2 q = p * escala_fluxo + vec2(t * ondular * 0.05, t * ondular * 0.03);
		p += (vec2(ruido(q), ruido(q + 9.3)) - 0.5) * fluxo;
	}

	float h1 = linhas(p, angulo, espacamento, grossura, semente) * smoothstep(0.18, 0.36, tom);
	float h2 = linhas(p, angulo + 1.15, espacamento * 1.1, grossura, semente + 11.0) * smoothstep(0.48, 0.66, tom);
	float h3 = linhas(p, angulo - 0.7, espacamento * 0.9, grossura, semente + 23.0) * smoothstep(0.72, 0.88, tom);

	float tinta = tom * mancha;
	tinta = 1.0 - (1.0 - tinta) * (1.0 - h1 * 0.75) * (1.0 - h2 * 0.75) * (1.0 - h3 * 0.8);
	// Bem escuro vira traço cheio (contornos, olhos).
	tinta = max(tinta, smoothstep(0.8, 0.93, tom));
	// Grão do grafite.
	tinta *= 0.88 + 0.24 * hash(floor(local * 0.7) + quadro);

	vec3 cor_tinta = mix(grafite.rgb, vermelho.rgb, vermelhidao);
	vec3 desenho = mix(papel.rgb, cor_tinta, clamp(tinta, 0.0, 1.0));
	if (cor_original > 0.0) {
		// Matiz no brilho máximo: o tom continua vindo do lápis, a cor vem do desenho.
		vec3 matiz = c.rgb / max(max(c.r, max(c.g, c.b)), 0.05);
		desenho = mix(desenho, desenho * mix(vec3(1.0), matiz, 0.85), cor_original);
	}
	COLOR = vec4(desenho, c.a);
}
