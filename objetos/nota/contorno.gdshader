shader_type spatial;
// Se pinta encima del objeto (material_overlay) y solo deja ver un borde en las orillas
// de su UV. Sin sombreado, así que la linterna no lo tapa.
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(0.96, 0.85, 0.55, 1.0);
uniform float grosor = 0.04;   // ancho del borde, en proporción del objeto (0.04 = 4 %)
uniform float alfa = 1.0;

void fragment() {
	float orilla = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	float borde = 1.0 - smoothstep(grosor * 0.6, grosor, orilla);
	ALBEDO = color.rgb;
	ALPHA = color.a * borde * alfa;
}
