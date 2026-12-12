shader_type canvas_item;
// Pós-processamento da tela inteira, no estilo do lápis. Só mexe na cor (nada de
// distorcer a imagem: os bonecos ficam inteiros):
// - cor e vinheta de cada horário (o cenário escolhe);
// - papel: fibras e manchas paradas na tela;
// - moldura de lápis: borda rabiscada e redesenhada a cada quadro do lápis;
// - grão do grafite e, nos golpes, clarão e separação de cores.
// Valores ajustáveis no PosProcesso e por horário em cenario.gd (POS_TEMA).

uniform sampler2D tela : hint_screen_texture, filter_linear;
// Quadros por segundo do que mexe (igual ao lápis).
uniform float fps = 12.0;
uniform float vinheta : hint_range(0.0, 1.0) = 0.38;
uniform vec3 cor_vinheta : source_color = vec3(0.22, 0.09, 0.05);
uniform vec3 luz_quente : source_color = vec3(1.04, 0.98, 0.88);
uniform vec3 sombra_fria : source_color = vec3(0.10, 0.07, 0.16);
uniform float saturacao : hint_range(0.0, 2.0) = 1.1;
uniform float contraste : hint_range(0.5, 1.5) = 1.06;
// Textura do papel (fibras e manchas).
uniform float papel : hint_range(0.0, 1.0) = 0.6;
// Borda rabiscada da tela.
uniform float moldura : hint_range(0.0, 1.0) = 0.6;
uniform float grao : hint_range(0.0, 0.2) = 0.035;
uniform float aberracao : hint_range(0.0, 0.03) = 0.0;
uniform float lampejo : hint_range(0.0, 1.0) = 0.0;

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

void fragment() {
	vec2 uv = SCREEN_UV;
	float quadro = floor(TIME * fps);
	float t = quadro / max(fps, 1.0);

	// Aberração cromática (só no golpe): separa vermelho e azul a partir do centro.
	vec2 desvio = (uv - 0.5) * aberracao;
	vec3 cor;
	cor.r = texture(tela, uv + desvio).r;
	cor.g = texture(tela, uv).g;
	cor.b = texture(tela, uv - desvio).b;

	// Cor do horário: luzes e sombras puxadas para tons diferentes, contraste.
	float lum = dot(cor, vec3(0.299, 0.587, 0.114));
	cor = mix(cor + sombra_fria * 0.12 * (1.0 - lum), cor * luz_quente, lum);
	cor = mix(vec3(lum), cor, saturacao);
	cor = (cor - 0.5) * contraste + 0.5;

	// Papel: fibras compridas nos dois sentidos e manchas grandes, parados na tela.
	vec2 px = FRAGCOORD.xy;
	float fibra = 0.5 * ruido(px * vec2(0.9, 0.05)) + 0.5 * ruido(px * vec2(0.05, 0.8));
	float mancha = smoothstep(0.55, 0.95, ruido(px * 0.0035 + 11.0));
	cor *= 1.0 - papel * (0.07 * fibra + 0.07 * mancha);

	// Vinheta na cor do horário.
	vec2 centro = (SCREEN_UV - 0.5) * vec2(1.25, 1.0);
	float borda = smoothstep(0.32, 0.85, length(centro));
	cor = mix(cor, cor * cor_vinheta * 2.2, borda * vinheta);

	// Moldura de lápis: faixa irregular nas beiradas com hachura, redesenhada no ritmo do lápis.
	vec2 b = min(SCREEN_UV, 1.0 - SCREEN_UV) * vec2(1.778, 1.0);
	float beira = min(b.x, b.y);
	float largura = 0.03 + 0.025 * ruido(SCREEN_UV * 22.0 + quadro * 1.7);
	float faixa = 1.0 - smoothstep(0.0, largura, beira);
	float hachura = step(0.55, fract((px.x + px.y) * 0.16 + acaso(vec2(quadro, 2.0))));
	cor = mix(cor, cor * cor_vinheta * 1.6, faixa * moldura * (0.45 + 0.55 * hachura));

	// Clarão do golpe.
	cor = mix(cor, vec3(1.0, 0.96, 0.86), lampejo * 0.35);

	// Grão do grafite: muda no ritmo do lápis.
	float n = acaso(floor(px * 0.5) + quadro * 7.31) - 0.5;
	cor += n * grao;

	COLOR = vec4(clamp(cor, 0.0, 1.0), 1.0);
}
