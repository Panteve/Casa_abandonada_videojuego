class_name Relato
extends Control
## Pantalla de texto narrado (prólogo y epílogo): todas las frases aparecen juntas, de una vez,
## con un desvanecido. Al final puede mostrar una "página final" (por ejemplo, los controles)
## que espera un clic, y después cambia de escena.
##
## Espacio, Enter o clic: continúa.  Esc: salta todo.

@export_multiline var frases: PackedStringArray = []
## Texto que queda fijo al final hasta que el jugador haga clic (vacío = no hay).
## Si el nodo "Pagina" no es una etiqueta sino un diseño propio (como los controles del
## prólogo), se muestra ese diseño y este texto no se usa.
@export_multiline var pagina_final := ""
@export_file("*.tscn") var escena_siguiente := ""
## Bucle del catálogo de Sonidos que suena de fondo (vacío = ninguno).
@export var musica: StringName = &""
@export var volumen_musica := -12.0

@export_group("Tiempos")
@export_range(0.0, 3.0, 0.05, "suffix:s") var espera_inicial: float = 0.8
@export_range(0.05, 3.0, 0.05, "suffix:s") var aparecer: float = 0.8
@export_range(0.05, 3.0, 0.05, "suffix:s") var desvanecer: float = 0.4
## Cuánto se queda el texto en pantalla: un mínimo, más un poco por cada letra.
@export_range(0.5, 20.0, 0.1, "suffix:s") var minimo_en_pantalla: float = 4.0
@export_range(0.0, 0.2, 0.005, "suffix:s") var por_letra: float = 0.04

@onready var lineas: VBoxContainer = $Lineas
@onready var molde: Label = $Lineas/Molde    # cada frase es una copia de esta etiqueta
@onready var pagina: Control = $Pagina
@onready var pista: Label = $Pista

var _visible := false
var _tween: Tween
var _en_pagina_final := false
var _saliendo := false


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	molde.hide()
	lineas.modulate.a = 0.0
	pagina.modulate.a = 0.0
	if pagina is Label:
		(pagina as Label).text = pagina_final
	if musica != &"":
		Sonidos.bucle_iniciar(musica, volumen_musica)
	await get_tree().create_timer(espera_inicial).timeout
	_mostrar_frases()


func _mostrar_frases() -> void:
	if _saliendo:
		return
	var letras := 0
	for frase in frases:
		var etiqueta := molde.duplicate() as Label
		etiqueta.text = frase
		etiqueta.show()
		lineas.add_child(etiqueta)
		letras += frase.length()
	_visible = true
	_nuevo_tween()
	_tween.tween_property(lineas, "modulate:a", 1.0, aparecer)
	_tween.tween_interval(minimo_en_pantalla + letras * por_letra)
	_tween.tween_callback(_mostrar_pagina_final)


func _mostrar_pagina_final() -> void:
	if pagina is Label and pagina_final.strip_edges() == "":
		_salir()
		return
	_en_pagina_final = true
	pista.text = "Haz clic para empezar"
	_nuevo_tween()
	_tween.tween_property(lineas, "modulate:a", 0.0, desvanecer)
	_tween.tween_property(pagina, "modulate:a", 1.0, aparecer)


func _salir() -> void:
	if _saliendo:
		return
	_saliendo = true
	_nuevo_tween()
	_tween.tween_property(self, "modulate:a", 0.0, desvanecer)
	_tween.tween_callback(func() -> void:
		Sonidos.detener_todo()
		if escena_siguiente != "":
			get_tree().change_scene_to_file(escena_siguiente)
	)


func _nuevo_tween() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()


# Se usa _input y no _unhandled_input: los nodos de la pantalla (Control) se quedaban con el clic.
func _input(event: InputEvent) -> void:
	if _saliendo:
		return
	if event.is_action_pressed("ui_cancel"):
		_salir()
	elif _es_avanzar(event):
		if _en_pagina_final:
			_salir()
		elif _visible:
			_mostrar_pagina_final()
	else:
		return
	get_viewport().set_input_as_handled()


func _es_avanzar(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		return b.pressed and b.button_index == MOUSE_BUTTON_LEFT
	return event.is_action_pressed("ui_accept")
