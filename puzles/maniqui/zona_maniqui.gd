extends Area3D
## Zona invisible (por ejemplo, en una puerta) que hace que el maniquí cambie de lugar.

@export var activar_al_salir: bool = false
@export var manager: ManiquiManager
## Qué aparición del maniquí activa esta zona (2 o 3). Si el jugador llega aquí antes de
## tiempo, no pasa nada y la zona sigue esperando. 0 = la siguiente, sin importar el orden.
@export_range(0, 3) var aparicion: int = 0

var ya_activada: bool = false


func _ready() -> void:
	collision_layer = 0    # que el rayo de interactuar la atraviese
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if not activar_al_salir:
		activar_zona(body)


func _on_body_exited(body: Node3D) -> void:
	if activar_al_salir:
		activar_zona(body)


func activar_zona(body: Node3D) -> void:
	if ya_activada or not body.is_in_group("jugador"):
		return
	if manager.pedir_aparicion(aparicion):
		ya_activada = true
