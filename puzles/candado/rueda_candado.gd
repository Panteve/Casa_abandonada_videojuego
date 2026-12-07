class_name RuedaCandado
extends Area3D
## Una rueda del candado. Cada vez que el jugador interactúa, sube un número (9 vuelve a 0).

signal cambio(valor: int)

@export_range(0, 9) var valor: int = 0

@onready var etiqueta: Label3D = $Numero

var bloqueada := false


func _ready() -> void:
	_mostrar()


func interactuar(_interactor: Interactor) -> void:
	if bloqueada:
		return
	Sonidos.reproducir("clave_cofre")
	valor = (valor + 1) % 10
	_mostrar()
	var tween := create_tween()
	etiqueta.scale = Vector3(1, 0.6, 1)
	tween.tween_property(etiqueta, "scale", Vector3.ONE, 0.12)
	cambio.emit(valor)


func marcar(color: Color) -> void:
	etiqueta.modulate = color


func _mostrar() -> void:
	etiqueta.text = str(valor)
