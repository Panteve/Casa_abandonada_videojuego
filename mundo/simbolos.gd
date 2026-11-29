extends MeshInstance3D
## Símbolo de la sala: se ve solo a oscuras. Con la linterna encendida, en su lugar
## aparece su número romano (el orden en que va en el panel).

@export var numero: String = ""
@export var color_numero: Color = Color(0.45, 0.08, 0.06)
@export var tamano_numero: int = 96

var _etiqueta: Label3D


func _ready() -> void:
	add_to_group("simbolos")
	if numero != "":
		_crear_numero.call_deferred()
	_conectar.call_deferred()


# El número va como hermano del símbolo: si fuera hijo, se escondería junto con él.
func _crear_numero() -> void:
	_etiqueta = Label3D.new()
	_etiqueta.text = numero
	_etiqueta.font_size = tamano_numero
	_etiqueta.pixel_size = 0.005
	_etiqueta.modulate = color_numero
	_etiqueta.outline_size = 0
	_etiqueta.shaded = true          # solo se ve donde llega la luz de la linterna
	_etiqueta.double_sided = false
	get_parent().add_child(_etiqueta)
	_etiqueta.global_transform = global_transform.translated_local(Vector3(0, 0, 0.01))
	_etiqueta.visible = not visible


func _conectar() -> void:
	var luz := get_tree().get_first_node_in_group("linterna") as LuzJugador
	if luz == null:
		return
	luz.cambio_encendida.connect(func(encendida: bool) -> void: alternar_visibilidad(not encendida))
	alternar_visibilidad(not luz.encendida)


func alternar_visibilidad(visibilidad: bool) -> void:
	visible = visibilidad
	if _etiqueta:
		_etiqueta.visible = not visibilidad
