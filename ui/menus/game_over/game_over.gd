extends Control

@export_file("*.tscn") var escena_juego := "res://niveles/casa/casa.tscn"             
@export_file("*.tscn") var escena_menu := "res://ui/menus/menu_principal/menu_principal.tscn"
@export var duracion_fade := 1.5     # segundos que tarda en aparecer el texto
## La frase cambia según cómo murió (Presencia.causa_muerte); la segunda línea es la misma.
@export var frase_oscuridad := "Te quedaste a oscuras."
@export var frase_persecucion := "No llegaste a la puerta."
@export var frase_final := "La casa se quedó con otra más."

@onready var imagen_screamer: TextureRect = $ImagenScreamer
@onready var centro: Control = $Centro
@onready var boton_reintentar: Button = $Centro/Columna/Botones/Reintentar
@onready var boton_menu: Button = $Centro/Columna/Botones/Menu
@onready var titulo: Label = $Centro/Columna/Titulo
@onready var botones: Control = $Centro/Columna/Botones


func _ready() -> void:
	get_tree().paused = false                      # por si se llega aquí desde una pausa
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE    
	
	centro.modulate.a = 0.0
	centro.hide()
	
	imagen_screamer.hide()    # el susto pasa en el juego (presencia.gd); aquí ya no hay imagen
	_preparar_frases()

	for boton in [boton_reintentar, boton_menu]:
		boton.focus_mode = Control.FOCUS_NONE
		boton.pressed.connect(func() -> void: Sonidos.reproducir_ui("clic_boton"))

	boton_reintentar.pressed.connect(_ir_a.bind("res://niveles/casa/casa.tscn"))
	boton_menu.pressed.connect(_ir_a.bind("res://ui/menus/menu_principal/menu_principal.tscn"))

	await _mostrar_screamer()
	
func _mostrar_screamer() -> void:
	# Detener los bucles del juego (el grito, que es un sonido suelto, termina solo)
	Sonidos.detener_bucles()

	# Iniciar música de Game Over
	Sonidos.bucle_iniciar("musica_game_over", -6.0)

	# Primero las frases, luego los botones
	botones.modulate.a = 0.0
	centro.show()
	var tween := create_tween()
	tween.tween_property(centro, "modulate:a", 1.0, duracion_fade)
	tween.tween_interval(1.0)
	tween.tween_property(botones, "modulate:a", 1.0, 0.8)


## En vez de "GAME OVER": una frase sobre cómo murió y, debajo, la línea de la casa.
func _preparar_frases() -> void:
	titulo.text = frase_persecucion if Presencia.causa_muerte == "persecucion" else frase_oscuridad
	titulo.add_theme_font_size_override("font_size", 56)
	titulo.add_theme_color_override("font_color", Color(0.96, 0.96, 0.86))
	var segunda := Label.new()
	segunda.text = frase_final
	segunda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	segunda.add_theme_font_size_override("font_size", 32)
	segunda.add_theme_color_override("font_color", Color(0.545098, 0, 0))
	titulo.add_sibling(segunda)

func _ir_a(escena: String) -> void:
	Sonidos.detener_todo()
	Carga.ir_a(escena)
