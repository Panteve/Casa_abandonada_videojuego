extends Control

@export_file("*.tscn") var escena_juego := "res://main.tscn"             
@export_file("*.tscn") var escena_menu := "res://ui/menu_principal/menu_principal.tscn"
@export var duracion_fade := 1.5     # segundos que tarda en aparecer el texto

@onready var centro: Control = $Centro
@onready var boton_reintentar: Button = $Centro/Columna/Botones/Reintentar
@onready var boton_menu: Button = $Centro/Columna/Botones/Menu


func _ready() -> void:
	get_tree().paused = false                      # por si se llega aquí desde una pausa
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE    

	for boton in [boton_reintentar, boton_menu]:
		boton.focus_mode = Control.FOCUS_NONE

	boton_reintentar.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://main.tscn"))
	boton_menu.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://ui/menu_principal/menu_principal.tscn"))

	centro.modulate.a = 0.0
	create_tween().tween_property(centro, "modulate:a", 1.0, duracion_fade)
