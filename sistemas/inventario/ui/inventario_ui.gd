class_name InventarioUI
extends CanvasLayer

@export var estilo_normal: StyleBox        # borde de la casilla normal
@export var estilo_seleccionado: StyleBox  # borde de la casilla seleccionada

@export_group("Animaciones")
## Temblor cuando el inventario está lleno.
@export var temblor_fuerza: float = 4.0
@export var temblor_duracion: float = 0.25
@export var color_lleno: Color = Color(1.0, 0.8, 0.8)

@onready var fila: Control = $Control/Fila
@onready var casillas: Array[Node] = $Control/Fila.get_children()

var _tween_temblor: Tween

var inventario: Inventario


func _ready() -> void:
	inventario = get_parent().get_node("Inventario")   # hermano del jugador
	inventario.cambio_slots.connect(_actualizar)
	inventario.lleno.connect(_temblar)
	inventario.cambio_seleccion.connect(func(_i: int) -> void: _actualizar())
	_actualizar()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: inventario.seleccionar(0)
			KEY_2: inventario.seleccionar(1)
			KEY_3: inventario.seleccionar(2)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			inventario.seleccionar(posmod(inventario.seleccionado - 1, Inventario.TAMANO))
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			inventario.seleccionar(posmod(inventario.seleccionado + 1, Inventario.TAMANO))


func _actualizar() -> void:
	for i in casillas.size():
		var casilla: PanelContainer = casillas[i]
		var nombre: Label = casilla.get_node("Margen/Columna/Nombre")
		var icono: TextureRect = casilla.get_node("Margen/Columna/Icono")

		var item: Item = inventario.slots[i] if i < inventario.slots.size() else null
		nombre.text = _nombre_de(item) if item else ""
		icono.texture = _icono_de(item)
		icono.visible = icono.texture != null

		var estilo := estilo_seleccionado if i == inventario.seleccionado else estilo_normal
		casilla.add_theme_stylebox_override("panel", estilo)


func _nombre_de(item: Item) -> String:
	var n = item.get("nombre")      # campo del item, toca cambiarlo depende del item
	return str(n) if n != null else item.resource_name

func _icono_de(item: Object) -> Texture2D:
	if item == null:
		return null

	# Si el objeto sabe generar su propio icono (fragmentos), se usa.
	if item.has_method("obtener_icono"):
		return item.obtener_icono()

	# Si no, se lee la propiedad "icono" sin depender del tipo.
	var textura = item.get("icono")
	return textura if textura is Texture2D else null


func _temblar() -> void:
	if _tween_temblor and _tween_temblor.is_running():
		return
	var base_x := fila.position.x
	var pasos := 4
	var t := temblor_duracion / pasos
	_tween_temblor = create_tween()
	fila.modulate = color_lleno
	for i in pasos:
		var fuerza := temblor_fuerza * (1.0 - float(i) / pasos)  
		var lado := 1.0 if i % 2 == 0 else -1.0
		_tween_temblor.tween_property(fila, "position:x", base_x + fuerza * lado, t)
	_tween_temblor.tween_property(fila, "position:x", base_x, t)
	_tween_temblor.parallel().tween_property(fila, "modulate", Color.WHITE, temblor_duracion)
