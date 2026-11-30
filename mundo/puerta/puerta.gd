class_name Puerta
extends AnimatableBody3D

@export var llave_requerida: Item
@export var cuadro_que_abre: CuadroRetrato
@export_range(-180.0, 180.0, 1.0, "suffix:°") var angulo_apertura: float = -110.0
@export_range(0.1, 5.0, 0.1, "suffix:s") var duracion: float = 1.5
@onready var sonido: AudioStreamPlayer3D = $SonidoPuerta

var abierta: bool = false
var _rotacion_cerrada: float = 0.0


func _ready() -> void:
	_rotacion_cerrada = rotation.y
	if cuadro_que_abre != null:
		cuadro_que_abre.retrato_completado.connect(abrir)


func puede_abrir_con(item: Item) -> bool:
	if llave_requerida == null or item == null:
		return false
	return item == llave_requerida


func usar(interactor: Interactor) -> void:
	if abierta:
		return
	var item := interactor.item_seleccionado()
	if puede_abrir_con(item):
		interactor.consumir_seleccionado()
		abrir()


func abrir() -> void:
	if abierta:
		return
	abierta = true
	sonido.play()

	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "rotation:y", _rotacion_cerrada + deg_to_rad(angulo_apertura), duracion)
	tween.finished.connect(sonido.stop)
