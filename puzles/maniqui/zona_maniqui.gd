extends Area3D
## Zona invisible que, al entrar (o al salir) el jugador, hace aparecer el maniquí en `destino`.
## Es la otra forma de mover el maniquí, además de los DisparadorManiqui (por eventos).

@export var activar_al_salir: bool = false
@export var manager: ManiquiManager
@export var destino: Marker3D
## Al aparecer, gira hacia el jugador. Apágalo para usar el giro del marcador (ej. acostado).
@export var mirar_al_jugador := true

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
	ya_activada = true
	manager.mover_a(destino, mirar_al_jugador)
