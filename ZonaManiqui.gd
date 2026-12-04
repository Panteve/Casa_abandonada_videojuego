
extends Area3D

enum TipoActivacion {
	PRIMERA_APARICION,
	SIGUIENTE_APARICION
}

@export var tipo: TipoActivacion

@export var activar_al_salir: bool = false

@export var manager: ManiquiManager

var ya_activada: bool = false


func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body):
	if activar_al_salir:
		return

	activar_zona(body)


func _on_body_exited(body):
	if not activar_al_salir:
		return

	activar_zona(body)


func activar_zona(body):
	if not body.is_in_group("jugador"):
		return

	if ya_activada:
		return

	ya_activada = true

	if tipo == TipoActivacion.PRIMERA_APARICION:
		manager.primera_aparicion()
	else:
		manager.siguiente_aparicion()
