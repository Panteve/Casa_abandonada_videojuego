class_name Candado
extends Node3D
## Candado de combinación. Las ruedas (hijas) se giran una por una; cuando marcan
## `combinacion`, el candado se abre y aparece lo que guarda (la llave maestra).

signal resuelto

## Combinación correcta, un dígito por rueda, de izquierda a derecha.
@export var combinacion: String = "418"
## Objeto que aparece al abrir (por ejemplo la llave). Queda oculto e intocable hasta entonces.
@export var premio: CollisionObject3D
## Si hay un cajón o baúl en este grupo, se abre al resolver.
@export var grupo_cajon: StringName = &"cajon_sotano"
@export var color_abierto: Color = Color("#B8860B")

@export_group("Pensamientos")
@export var pensamiento_resuelto := "¡Se abrió! ¡La llave maestra!"
@export var objetivo_resuelto := "Con esta llave puedo salir por la puerta principal."

var abierto := false

var _ruedas: Array[RuedaCandado] = []
var _capa_premio := 0


func _ready() -> void:
	for hijo in find_children("*", "RuedaCandado", true, false):
		_ruedas.append(hijo)
		hijo.cambio.connect(_on_rueda_cambio)
	if _ruedas.size() != combinacion.length():
		push_warning("Candado: hay %d ruedas y la combinación tiene %d dígitos." % [_ruedas.size(), combinacion.length()])
	if premio:
		_capa_premio = premio.collision_layer
		premio.collision_layer = 0
		premio.hide()


func _on_rueda_cambio(_valor: int) -> void:
	if abierto:
		return
	var actual := ""
	for rueda in _ruedas:
		actual += str(rueda.valor)
	if actual == combinacion:
		_abrir()


func _abrir() -> void:
	abierto = true
	for rueda in _ruedas:
		rueda.bloqueada = true
		rueda.marcar(color_abierto)
	if premio:
		premio.show()
		premio.collision_layer = _capa_premio
	var cajon := get_tree().get_first_node_in_group(grupo_cajon) as Cajon
	if cajon:
		cajon.abrir()
	resuelto.emit()
	Pensamientos.decir(pensamiento_resuelto)
	Pensamientos.fijar_objetivo(objetivo_resuelto)
