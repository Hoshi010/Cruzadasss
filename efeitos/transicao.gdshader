shader_type canvas_item;
// Troca de tela: riscos de grafite cruzados vão cobrindo a tela e engrossando até
// fechar tudo; depois afinam de novo e mostram a tela nova. O GameManager anda com
// a cobertura em degraus de 1/12 s, no ritmo do lápis.

// 0 = tela livre, 1 = tela toda coberta.
uniform float cobertura : hint_range(0.0, 1.0) = 0.0;
uniform vec3 grafite : source_color = vec3(0.15, 0.14, 0.13);
// Distância entre os riscos (px).
uniform float espaco = 14.0;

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

// Um sentido de hachura. `c` é a cobertura desse sentido (0 a 1): cada fileira entra
// num momento, quebrada ao longo do caminho, e todas engrossam no fim até se tocarem.
float hachura(vec2 px, vec2 direcao, float semente, float c) {
	if (c <= 0.0) {
		return 0.0;
	}
	float u = dot(px, direcao) / espaco;
	float fileira = floor(u);
	float dentro = fract(u);
	float ao_longo = dot(px, vec2(-direcao.y, direcao.x));
	float vez = acaso(vec2(fileira, semente)) * 0.6 + ruido(vec2(fileira * 0.37, ao_longo * 0.004) + semente) * 0.4;
	float largura = mix(0.2 + 0.15 * acaso(vec2(fileira, semente + 9.0)), 1.1, smoothstep(0.55, 1.0, c));
	float tremida = (ruido(vec2(ao_longo * 0.02, fileira)) - 0.5) * 0.25;
	float traco = step(abs(dentro - 0.5 + tremida), largura * 0.5);
	return traco * step(vez, c * 1.25);
}

void fragment() {
	if (cobertura <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		vec2 px = FRAGCOORD.xy;
		float a = hachura(px, normalize(vec2(1.0, 0.85)), 1.0, cobertura);
		float b = hachura(px, normalize(vec2(-1.0, 1.15)), 5.0, cobertura * 1.15 - 0.15);
		float riscos = max(a, b);
		// Grafite com textura: nunca um preto chapado.
		vec3 cor = grafite * (0.85 + 0.3 * ruido(px * 0.35));
		COLOR = vec4(cor, riscos);
	}
}
