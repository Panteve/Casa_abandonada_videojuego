// Haz visible de la linterna (cono falso). Sirve en GL Compatibility, que no tiene niebla volumétrica.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.92, 0.8, 1.0);
uniform float intensidad = 0.06;
// Más alto = bordes del cono más suaves (casi no se nota el contorno).
uniform float suavidad_borde = 2.5;
// Largo del cono en metros (lo pone el script).
uniform float largo = 6.0;

varying float avance; // 0 en la linterna, 1 al final del cono

void vertex() {
	avance = clamp((largo * 0.5 - VERTEX.y) / largo, 0.0, 1.0);
}

void fragment() {
	float borde = pow(abs(dot(NORMAL, VIEW)), suavidad_borde);
	float inicio = smoothstep(0.0, 0.1, avance);       // no hace una mancha pegada al lente
	float final = pow(1.0 - avance, 1.5);              // se va apagando con la distancia
	ALBEDO = color.rgb;
	ALPHA = borde * inicio * final * intensidad;
}
