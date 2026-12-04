
extends CanvasLayer

@onready var fondo: Sprite2D = $Control/papel
@onready var panel: Panel = $Control/papel/Panel
@onready var titulo: Label = $Control/papel/Panel/Titulo
@onready var contenido: RichTextLabel = $Control/papel/Panel/Contenido

var abierta: bool = false
## Frame en que se abrió, para que el mismo clic que la abre no la cierre.
var _frame_apertura: int = -1


func _ready() -> void:
	visible = false


func abrir_nota(nombre: String, texto: String) -> void:
	titulo.text = nombre
	contenido.text = texto

	visible = true
	abierta = true
	_frame_apertura = Engine.get_process_frames()

	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func cerrar_nota() -> void:
	get_tree().paused = false
	
	visible = false
	abierta = false

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Se usa _input (no _unhandled_input) porque el Panel y el RichTextLabel de la
## nota se tragan los clics hechos encima del papel. Así cualquier clic cierra.
func _input(event: InputEvent) -> void:
	if not abierta or Engine.get_process_frames() == _frame_apertura:
		return
	var clic: bool = false
	if event is InputEventMouseButton:
		var boton := event as InputEventMouseButton
		# La rueda también llega como botón; no debe cerrar la nota.
		clic = boton.pressed and boton.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]
	if clic or event.is_action_pressed("interactuar") or event.is_action_pressed("ui_cancel"):
		cerrar_nota()
		get_viewport().set_input_as_handled()
