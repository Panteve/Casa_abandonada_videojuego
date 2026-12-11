extends Control
## Pantalla del final malo (miró atrás al salir). Las frases aparecen una por una sobre negro
## y luego los botones. "Volver a jugar" empieza la casa desde el principio.

@export_multiline var frases: PackedStringArray = [
	"Miraste atrás.",
	"La casa se quedó con las dos.",
]
@export_file("*.tscn") var escena_juego := "res://niveles/casa/casa.tscn"
@export_file("*.tscn") var escena_menu := "res://ui/menus/menu_principal/menu_principal.tscn"

@export_group("Tiempos")
@export_range(0.0, 3.0, 0.1, "suffix:s") var espera_inicial: float = 0.8
@export_range(0.1, 3.0, 0.1, "suffix:s") var aparecer: float = 1.4
@export_range(0.0, 5.0, 0.1, "suffix:s") var entre_frases: float = 1.2

@onready var lineas: VBoxContainer = $Centro/Columna/Lineas
@onready var molde: Label = $Centro/Columna/Lineas/Molde
@onready var botones: Control = $Centro/Columna/Botones
@onready var boton_jugar: Button = $Centro/Columna/Botones/VolverAJugar
@onready var boton_menu: Button = $Centro/Columna/Botones/Menu


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	molde.hide()
	botones.modulate.a = 0.0
	botones.hide()

	for boton in [boton_jugar, boton_menu]:
		boton.focus_mode = Control.FOCUS_NONE
		boton.pressed.connect(func() -> void: Sonidos.reproducir_ui("clic_boton"))
	boton_jugar.pressed.connect(_ir_a.bind(escena_juego))
	boton_menu.pressed.connect(_ir_a.bind(escena_menu))

	Sonidos.bucle_iniciar("ambiente_casa", -20.0)    # la casa, por dentro
	_secuencia()


func _secuencia() -> void:
	var tween := create_tween()
	tween.tween_interval(espera_inicial)
	for frase in frases:
		var etiqueta := molde.duplicate() as Label
		etiqueta.text = frase
		etiqueta.modulate.a = 0.0
		etiqueta.show()
		lineas.add_child(etiqueta)
		tween.tween_property(etiqueta, "modulate:a", 1.0, aparecer)
		tween.tween_interval(entre_frases)
	tween.tween_callback(botones.show)
	tween.tween_property(botones, "modulate:a", 1.0, aparecer)


func _ir_a(escena: String) -> void:
	Sonidos.detener_todo()
	Carga.ir_a(escena)
