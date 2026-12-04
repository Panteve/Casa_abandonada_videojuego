class_name Interactor
extends Node

signal apuntando_cambio(interactuable: bool)
## El objeto interactuable al que apunta la mira (null si ninguno). Lo usa Resaltado.
signal objetivo_cambio(objetivo: Object)


@onready var rayo: RayCast3D = $"../Head/Camera3D/RayCast3D"
@onready var inventario: Inventario = $"../Inventario"
@onready var notas: LectorNotas = $"../LectorNotas"
@onready var luz: LuzJugador = $"../Head/Camera3D/SpotLight3D"


var apuntando := false
var _objetivo_actual: Object = null


func _ready() -> void:
	add_to_group("interactor")
	rayo.add_exception(get_parent())

func _process(_delta: float) -> void:
	var o := objetivo()
	var ahora := es_interactuable(o)
	if ahora != apuntando:
		apuntando = ahora
		apuntando_cambio.emit(ahora)
	var actual: Object = o if ahora else null
	if actual != _objetivo_actual:
		_objetivo_actual = actual
		objetivo_cambio.emit(actual)

func es_interactuable(o: Object) -> bool:
	return o != null and (o.has_method("interactuar") or o.has_method("leer") or o.has_method("usar"))

func objetivo() -> Object:
	return rayo.get_collider() if rayo.is_colliding() else null

func item_seleccionado() -> Item:
	return inventario.slots[inventario.seleccionado]

func consumir_seleccionado() -> void:
	inventario.quitar(inventario.seleccionado)

## Todo va con el clic izquierdo: recoger/interactuar, leer o usar el objeto seleccionado.
func interactuar() -> void:
	var o := objetivo()
	if o != null and o.has_method("interactuar"):
		o.call("interactuar", self)
	elif o != null and o.has_method("leer"):
		o.call("leer", self)
	elif o != null and o.has_method("usar"):
		o.call("usar", self)    # puertas, gabinete: usa el objeto seleccionado del inventario

func usar() -> void:
	var o := objetivo()
	if o != null and o.has_method("usar"):
		o.call("usar", self)
