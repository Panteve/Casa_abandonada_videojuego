extends Area3D
## Zona invisible en la puerta del sótano. Si el jugador la cruza llevando la llave maestra,
## empieza la persecución final. Solo funciona una vez.

@export var llave: Item = preload("res://recogibles/datos/llaves/llave_maestra.tres")
@export var pensamiento := "¿Qué fue eso…? ¡Tengo que salir ya!"
@export var objetivo := "Tengo que llegar a la puerta principal. Sin detenerme."

var _usado := false


func _ready() -> void:
	collision_layer = 0    # que el rayo de interacción no la detecte
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _usado:
		return
	var presencia := body.get_node_or_null("Presencia") as Presencia
	var inventario := body.get_node_or_null("Inventario") as Inventario
	if presencia == null or inventario == null:
		return
	if not inventario.slots.has(llave):
		return
	_usado = true
	presencia.persecucion_empezo.connect(_on_persecucion_empezo, CONNECT_ONE_SHOT)
	presencia.iniciar_persecucion()


func _on_persecucion_empezo() -> void:
	Pensamientos.decir(pensamiento)
	Pensamientos.fijar_objetivo(objetivo)
