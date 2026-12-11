shader_type spatial;
// Contorno para muebles interactuables (técnica de "casco invertido"): se dibuja la misma
// malla un poco inflada y solo por dentro, así queda un borde alrededor del objeto.
// A diferencia de objetos/nota/contorno.gdshader no depende de las UV, que en los modelos
// de Sketchfab vienen en atlas y dibujarían el borde en cualquier parte.
render_mode unshaded, cull_front, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.9, 0.7, 1.0);
uniform float grosor = 0.012;   // ancho del borde en metros (no le afecta la escala del modelo)
uniform float alfa = 0.0;
// Desde esta distancia (m) el borde engorda con la lejanía para que siga viéndose del
// mismo ancho en pantalla. 0 = grosor fijo en metros (se vuelve finito de lejos).
uniform float distancia_ref = 0.0;

void vertex() {
	// Se infla en espacio de vista para que el grosor sea igual aunque el modelo esté escalado.
	vec3 n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float g = grosor;
	if (distancia_ref > 0.0) {
		g *= max(1.0, -v.z / distancia_ref);
	}
	v.xyz += n * g;
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	ALBEDO = color.rgb;
	ALPHA = color.a * alfa;
}
