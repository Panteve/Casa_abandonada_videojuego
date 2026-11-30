
extends CanvasLayer

@onready var fondo: Sprite2D = $Control/papel
@onready var panel: Panel = $Control/papel/Panel
@onready var titulo: Label = $Control/papel/Panel/Titulo
@onready var contenido: RichTextLabel = $Control/papel/Panel/Contenido

var abierta: bool = false


func _ready() -> void:
	visible = false


func abrir_nota(nombre: String, texto: String) -> void:
	titulo.text = nombre
	contenido.text = texto

	visible = true
	abierta = true

	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func cerrar_nota() -> void:
	get_tree().paused = false
	
	visible = false
	abierta = false

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if abierta and event.is_action_pressed("interactuar"):
		cerrar_nota()
		get_viewport().set_input_as_handled()
