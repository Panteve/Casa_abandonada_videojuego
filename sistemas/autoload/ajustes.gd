extends Node
## Ajustes del jugador que se guardan entre partidas (autoload "Ajustes").

const RUTA := "user://ajustes.cfg"

const SENS_MIN := 0.2
const SENS_MAX := 2.0

var sensibilidad := 1.0:
	set(valor):
		sensibilidad = clampf(valor, SENS_MIN, SENS_MAX)
		_guardar()


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(RUTA) == OK:
		sensibilidad = clampf(float(cfg.get_value("juego", "sensibilidad", 1.0)), SENS_MIN, SENS_MAX)


func _guardar() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("juego", "sensibilidad", sensibilidad)
	cfg.save(RUTA)
