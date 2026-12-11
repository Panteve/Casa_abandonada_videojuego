extends Area3D
## Zona invisible en la puerta del sótano. Si el jugador la cruza llevando la llave maestra,
## empieza la persecución final. Solo funciona una vez.

@export var llave: Item = preload("res://recogibles/datos/llaves/llave_maestra.tres")
@export var pensamiento := "¿Qué fue eso…? ¡Tengo que salir ya!"
@export var objetivo := "Tengo que llegar a la puerta principal. Sin detenerme."

@export_group("Sonido")
## Lo que oye Camila detrás de ella justo antes de pensar "¿Qué fue eso?".
@export var sonido_golpe: StringName = &"madera"
@export var volumen_golpe := 14.0
## Metros detrás de ella donde suena el golpe.
@export_range(0.5, 10.0, 0.5, "suffix:m") var distancia_golpe: float = 3.0
## Golpe de tensión que acompaña (2D). Vacío = ninguno.
@export var sonido_tension: StringName = &"suspenso"
@export var volumen_tension := 20.0

var _usado := false
var _jugador: Node3D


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
	_jugador = body
	presencia.persecucion_empezo.connect(_on_persecucion_empezo, CONNECT_ONE_SHOT)
	presencia.iniciar_persecucion()


func _on_persecucion_empezo() -> void:
	if is_instance_valid(_jugador):
		var atras := _jugador.global_transform.basis.z    # +Z del jugador es su espalda
		atras.y = 0.0
		var donde := _jugador.global_position + atras.normalized() * distancia_golpe
		if sonido_golpe != &"":
			Sonidos.reproducir_3d(sonido_golpe, donde, volumen_golpe)
	if sonido_tension != &"":
		Sonidos.reproducir(sonido_tension, volumen_tension)
	Pensamientos.decir(pensamiento)
	Pensamientos.fijar_objetivo(objetivo)
