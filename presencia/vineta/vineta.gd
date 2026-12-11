extends CanvasLayer

@export var velocidad: float = 3.0
## Qué tan fuerte se cierra la viñeta con la presencia encima (1 = máximo del shader).
@export_range(0.0, 1.0, 0.05) var fuerza: float = 0.6

@onready var rect: ColorRect = $ColorRect

var _intensidad := 0.0


func _process(delta: float) -> void:
	var objetivo := 0.0
	var presencia = get_parent().get("presencia")
	if presencia:
		objetivo = presencia.cercania * fuerza

	_intensidad = move_toward(_intensidad, objetivo, delta * velocidad)
	rect.material.set_shader_parameter("intensidad", _intensidad)
