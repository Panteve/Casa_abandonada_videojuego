class_name Inventario
extends Node

signal cambio_slots
signal cambio_seleccion(indice: int)
signal lleno

const TAMANO := 3

@export var pensamiento_lleno := "No puedo cargar más cosas."

var slots: Array[Item] = []
var seleccionado: int = 0


func _ready() -> void:
	slots.resize(TAMANO)


func agregar(item: Item) -> bool:
	for i in TAMANO:
		if slots[i] == null:
			slots[i] = item
			cambio_slots.emit()
			return true
	lleno.emit()
	Pensamientos.decir(pensamiento_lleno)
	return false


func quitar(indice: int) -> Item:
	var item := slots[indice]
	slots[indice] = null
	cambio_slots.emit()
	return item


func seleccionar(indice: int) -> void:
	seleccionado = clampi(indice, 0, TAMANO - 1)
	cambio_seleccion.emit(seleccionado)
	
func buscar_fragmento(id: int) -> int:
	for i in range(TAMANO):
		var item := slots[i]

		if item != null:
			if item.tipo == "fragmento" and item.id_fragmento == id:
				return i

	return -1
