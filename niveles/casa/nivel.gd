extends Node3D
## Reglas y ambientación del nivel de la casa: dónde empiezas, qué se oye y cuándo pierdes.

@export var objetivo_inicial := "Tengo que salir de la cocina."

@onready var jugador: Jugador = $CharacterBody3D


func _ready() -> void:
	Pensamientos.objetivo = ""
	Pensamientos.fijar_objetivo.call_deferred(objetivo_inicial)
	Sonidos.bucle_iniciar("lluvia", -40.0)
	Sonidos.bucle_iniciar("ambiente_casa", -25.0)
	jugador.presencia.alcanzado.connect(_on_presencia_alcanzado)


func _on_presencia_alcanzado() -> void:
	Sonidos.detener_todo()
	get_tree().change_scene_to_file("res://ui/menus/game_over/game_over.tscn")
