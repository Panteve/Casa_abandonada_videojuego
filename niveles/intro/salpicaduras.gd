extends Control
## Manchas rojas que saltan sobre la pantalla cuando la presencia golpea (como en el video de referencia).
## Se llama a iniciar() una sola vez; las manchas "crecen" en 0.2 s y se quedan.

var progreso := 0.0:
	set(valor):
		progreso = valor
		queue_redraw()

var _gotas: Array[Dictionary] = []


func iniciar(cantidad := 120) -> void:
	_gotas.clear()
	var escala := size.y / 648.0
	for i in cantidad:
		_gotas.append({
			"pos": Vector2(randf() * size.x, randf() * size.y),
			"radio": randf_range(4.0, 34.0) * escala,
			"color": Color(randf_range(0.4, 0.8), 0.0, randf_range(0.0, 0.05), randf_range(0.75, 1.0)),
		})
	for i in 5:     # unas pocas manchas grandes
		_gotas.append({
			"pos": Vector2(randf() * size.x, randf() * size.y),
			"radio": randf_range(60.0, 130.0) * escala,
			"color": Color(0.35, 0.0, 0.0, 0.85),
		})
	create_tween().tween_property(self, "progreso", 1.0, 0.22).from(0.0)


func _draw() -> void:
	for g in _gotas:
		draw_circle(g["pos"], g["radio"] * progreso, g["color"])
