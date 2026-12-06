extends Control

@export_file("*.tscn") var escena_juego := "res://niveles/casa/casa.tscn"             
@export_file("*.tscn") var escena_menu := "res://ui/menus/menu_principal/menu_principal.tscn"
@export var duracion_fade := 1.5     # segundos que tarda en aparecer el texto
@export var duracion_screamer := 2.5

@onready var imagen_screamer: TextureRect = $ImagenScreamer
@onready var centro: Control = $Centro
@onready var boton_reintentar: Button = $Centro/Columna/Botones/Reintentar
@onready var boton_menu: Button = $Centro/Columna/Botones/Menu


func _ready() -> void:
	get_tree().paused = false                      # por si se llega aquí desde una pausa
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE    
	
	centro.modulate.a = 0.0
	centro.hide()
	
	imagen_screamer.show()

	for boton in [boton_reintentar, boton_menu]:
		boton.focus_mode = Control.FOCUS_NONE
		boton.pressed.connect(func() -> void: Sonidos.reproducir_ui("clic_boton"))

	boton_reintentar.pressed.connect(_ir_a.bind("res://niveles/casa/casa.tscn"))
	boton_menu.pressed.connect(_ir_a.bind("res://ui/menus/menu_principal/menu_principal.tscn"))

	centro.modulate.a = 0.0
	create_tween().tween_property(centro, "modulate:a", 1.0, duracion_fade)
	
	await _mostrar_screamer()
	
func _mostrar_screamer() -> void:
	# Detener sonidos anteriores
	Sonidos.detener_todo()

	# Mostrar imagen aterradora
	imagen_screamer.show()

	await get_tree().create_timer(duracion_screamer).timeout

	# Ocultar screamer
	imagen_screamer.hide()

	# Iniciar música de Game Over
	Sonidos.bucle_iniciar("musica_game_over", -6.0)

	# Mostrar interfaz
	centro.show()

	var tween = create_tween()
	tween.tween_property(centro, "modulate:a", 1.0, duracion_fade)

func _ir_a(escena: String) -> void:
	Sonidos.detener_todo()
	get_tree().change_scene_to_file(escena)
