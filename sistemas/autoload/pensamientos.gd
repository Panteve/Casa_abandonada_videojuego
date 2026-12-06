extends CanvasLayer
## Autoload "Pensamientos": muestra lo que piensa Camila como una línea corta abajo en pantalla.
## Desde cualquier script:
##   Pensamientos.decir("Cerrada con llave.")
##   Pensamientos.fijar_objetivo("Tengo que salir de la cocina.")
## Con la acción "objetivo" (Tab) se vuelve a ver el objetivo actual.
## Un pensamiento nuevo reemplaza al que está en pantalla. Los objetivos esperan a que
## termine el pensamiento actual, para no tapar lo que acaba de pasar.

@export var color: Color = Color(0.96, 0.96, 0.86)
@export var tamano_letra: int = 22
@export var tiempo_base: float = 2.0         # segundos mínimos en pantalla
@export var tiempo_por_palabra: float = 0.25
@export var tiempo_maximo: float = 6.0
## Un mismo texto no se repite si ya salió hace menos de esto.
@export var espera_repetir: float = 1.5

var objetivo := ""

var _etiqueta: Label
var _tween: Tween
var _objetivo_pendiente := ""
var _mostrando := false
var _ultima_vez: Dictionary = {}    # texto -> momento en que salió


func _ready() -> void:
	layer = 5    # encima del inventario y del HUD, debajo del menú de pausa
	# Al cambiar de escena (menú principal, game over, reintentar) se borra todo.
	if get_tree().has_signal("scene_changed"):
		get_tree().connect("scene_changed", limpiar)
	else:
		push_warning("Pensamientos: esta versión de Godot no tiene scene_changed; los textos no se borrarán al cambiar de escena.")

	var fuente := FontVariation.new()
	fuente.base_font = ThemeDB.fallback_font
	fuente.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.2, 1), Vector2.ZERO)   # cursiva

	_etiqueta = Label.new()
	_etiqueta.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_etiqueta.anchor_left = 0.15
	_etiqueta.anchor_right = 0.85
	_etiqueta.offset_left = 0
	_etiqueta.offset_right = 0
	_etiqueta.offset_top = -175
	_etiqueta.offset_bottom = -135      # justo encima del inventario
	_etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_etiqueta.add_theme_font_override("font", fuente)
	_etiqueta.add_theme_font_size_override("font_size", tamano_letra)
	_etiqueta.add_theme_color_override("font_color", color)
	_etiqueta.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_etiqueta.add_theme_constant_override("shadow_offset_x", 2)
	_etiqueta.add_theme_constant_override("shadow_offset_y", 2)
	_etiqueta.modulate.a = 0.0
	add_child(_etiqueta)


## Borra el pensamiento en pantalla, lo pendiente y el objetivo.
func limpiar() -> void:
	if _tween:
		_tween.kill()
	_etiqueta.modulate.a = 0.0
	_etiqueta.text = ""
	_mostrando = false
	_objetivo_pendiente = ""
	objetivo = ""


## Muestra un pensamiento de inmediato; si había otro en pantalla, lo reemplaza.
func decir(texto: String) -> void:
	if texto.is_empty() or _repetido(texto):
		return
	_mostrar(texto)


## Cambia el objetivo actual. Si hay un pensamiento en pantalla, sale cuando ese termine.
func fijar_objetivo(texto: String) -> void:
	if texto.is_empty() or texto == objetivo:
		return
	objetivo = texto
	if _mostrando:
		_objetivo_pendiente = texto
	else:
		_mostrar(texto)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("objetivo"):
		if objetivo != "" and not (_mostrando and _etiqueta.text == objetivo):
			_objetivo_pendiente = ""
			_mostrar(objetivo)
		get_viewport().set_input_as_handled()


func _repetido(texto: String) -> bool:
	if _mostrando and _etiqueta.text == texto:
		return true
	var ahora := Time.get_ticks_msec() / 1000.0
	return _ultima_vez.has(texto) and ahora - _ultima_vez[texto] < espera_repetir


func _mostrar(texto: String) -> void:
	if _tween:
		_tween.kill()
	_mostrando = true
	_etiqueta.text = texto

	var palabras := texto.split(" ", false).size()
	var duracion := minf(tiempo_base + palabras * tiempo_por_palabra, tiempo_maximo)
	_tween = create_tween()
	_tween.tween_property(_etiqueta, "modulate:a", 1.0, 0.15)
	_tween.tween_interval(duracion)
	_tween.tween_property(_etiqueta, "modulate:a", 0.0, 0.5)
	_tween.tween_callback(_al_terminar)


func _al_terminar() -> void:
	_mostrando = false
	_ultima_vez[_etiqueta.text] = Time.get_ticks_msec() / 1000.0
	if _objetivo_pendiente != "":
		var siguiente := _objetivo_pendiente
		_objetivo_pendiente = ""
		_mostrar(siguiente)
