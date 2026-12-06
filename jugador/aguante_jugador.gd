class_name AguanteJugador
extends Node
## Correr gasta aguante. Si se acaba, el jugador queda agotado y tiene que soltar Shift
## y recuperarse un poco antes de volver a correr. Avisa con la señal `agotado`.

signal agotado

@export var velocidad_correr: float = 3.5
@export_range(0.5, 15.0, 0.1, "suffix:s") var duracion_correr: float = 3.5
@export_range(0.5, 20.0, 0.1, "suffix:s") var recuperacion: float = 5.0
@export_range(0.0, 5.0, 0.1, "suffix:s") var espera_recuperar: float = 0.8
@export_range(0.0, 1.0, 0.05) var aguante_para_volver: float = 0.4

var aguante: float = 1.0
var corriendo: bool = false
var _agotado := false
var _esperar_soltar := false
var _espera := 0.0


## shift: si está presionando correr. puede: si va hacia adelante y está en el piso.
func actualizar(delta: float, shift: bool, puede: bool) -> void:
	if not shift:
		_esperar_soltar = false
	corriendo = shift and puede and not _agotado and not _esperar_soltar and aguante > 0.0

	if corriendo:
		aguante = maxf(aguante - delta / duracion_correr, 0.0)
		_espera = espera_recuperar
		if aguante <= 0.0:
			_agotado = true
			_esperar_soltar = true
			corriendo = false
			agotado.emit()
	elif _espera > 0.0:
		_espera -= delta
	else:
		aguante = minf(aguante + delta / recuperacion, 1.0)
		if _agotado and aguante >= aguante_para_volver:
			_agotado = false
