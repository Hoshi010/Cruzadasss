shader_type canvas_item;
// Pós-processamento da tela inteira: cor quente do sertão, vinheta, ondulação de calor,
// grão de filme e aberração cromática nos golpes. Valores ajustáveis no PosProcesso.

uniform sampler2D tela : hint_screen_texture, filter_linear;
uniform float vinheta : hint_range(0.0, 1.0) = 0.38;
uniform vec3 cor_vinheta : source_color = vec3(0.22, 0.09, 0.05);
uniform vec3 luz_quente : source_color = vec3(1.04, 0.98, 0.88);
uniform vec3 sombra_fria : source_color = vec3(0.10, 0.07, 0.16);
uniform float saturacao : hint_range(0.0, 2.0) = 1.1;
uniform float contraste : hint_range(0.5, 1.5) = 1.06;
uniform float calor : hint_range(0.0, 0.01) = 0.0016;
uniform float grao : hint_range(0.0, 0.2) = 0.035;
uniform float aberracao : hint_range(0.0, 0.03) = 0.0;
uniform float lampejo : hint_range(0.0, 1.0) = 0.0;

float acaso(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;

	// Ar quente: ondula na horizontal, mais forte na parte de baixo da tela (perto do chão).
	float baixo = smoothstep(0.35, 1.0, uv.y);
	uv.x += sin(uv.y * 90.0 + TIME * 3.1) * calor * baixo;
	uv.y += sin(uv.x * 60.0 + TIME * 2.3) * calor * 0.4 * baixo;

	// Aberração cromática: separa vermelho e azul a partir do centro.
	vec2 desvio = (uv - 0.5) * aberracao;
	vec3 cor;
	cor.r = texture(tela, uv + desvio).r;
	cor.g = texture(tela, uv).g;
	cor.b = texture(tela, uv - desvio).b;

	// Cor: luzes mais quentes, sombras puxadas para o roxo, um pouco mais de contraste.
	float lum = dot(cor, vec3(0.299, 0.587, 0.114));
	cor = mix(cor + sombra_fria * 0.12 * (1.0 - lum), cor * luz_quente, lum);
	cor = mix(vec3(lum), cor, saturacao);
	cor = (cor - 0.5) * contraste + 0.5;

	// Vinheta quente nas bordas.
	vec2 centro = (SCREEN_UV - 0.5) * vec2(1.25, 1.0);
	float borda = smoothstep(0.32, 0.85, length(centro));
	cor = mix(cor, cor * cor_vinheta * 2.2, borda * vinheta);

	// Clarão do golpe.
	cor = mix(cor, vec3(1.0, 0.96, 0.86), lampejo * 0.35);

	// Grão: muda 24 vezes por segundo, como película.
	float n = acaso(floor(FRAGCOORD.xy * 0.5) + floor(TIME * 24.0) * 7.31) - 0.5;
	cor += n * grao;

	COLOR = vec4(clamp(cor, 0.0, 1.0), 1.0);
}
