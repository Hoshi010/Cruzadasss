shader_type canvas_item;
// Letras dos menus no traço do jogo: cada canto de letra treme um pouco e é redesenhado
// a 12 quadros por segundo, como o contorno dos personagens. Não muda a cor.

// Quanto cada canto pode sair do lugar (px).
uniform float forca : hint_range(0.0, 4.0) = 1.1;
// Quadros por segundo da tremida (igual ao lápis).
uniform float fps = 12.0;

float acaso(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	float quadro = floor(TIME * fps);
	vec2 celula = floor(VERTEX * 0.25);
	vec2 tremida = vec2(acaso(celula + quadro * 1.37), acaso(celula.yx + quadro * 2.11)) - 0.5;
	VERTEX += tremida * 2.0 * forca;
}
