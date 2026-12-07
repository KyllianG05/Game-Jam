// Effet « ordinateur qui meurt » : lignes qui se décalent, couleurs qui se séparent,
// lignes de balayage façon vieil écran. `intensite` va de 0 (propre) à 1 (catastrophe).
shader_type canvas_item;

uniform sampler2D ecran : hint_screen_texture, filter_nearest;
uniform float intensite : hint_range(0.0, 1.0) = 0.0;

float hasard(float n) {
	return fract(sin(n) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;

	// Bandes horizontales qui sautent de côté, de plus en plus souvent.
	float bande = floor(uv.y * 60.0);
	float instant = floor(TIME * 14.0);
	float actif = step(1.0 - intensite * 0.35, hasard(bande * 3.17 + instant));
	uv.x += (hasard(bande + instant * 7.0) - 0.5) * 0.06 * intensite * actif;

	// Séparation des couleurs (aberration chromatique).
	float ab = 0.006 * intensite;
	vec3 c;
	c.r = texture(ecran, uv + vec2(ab, 0.0)).r;
	c.g = texture(ecran, uv).g;
	c.b = texture(ecran, uv - vec2(ab, 0.0)).b;

	// Lignes de balayage, légères en permanence.
	float balayage = 0.93 + 0.07 * sin(SCREEN_UV.y * 360.0 * 3.14159);
	c *= balayage;

	COLOR = vec4(c, 1.0);
}
