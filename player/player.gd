extends CharacterBody3D
## Coordina al jugador. Movimiento y mirada viven aquí; el resto está en nodos hijos:
## Interactor (qué tengo delante), LectorNotas, LuzJugador (tecla y batería), Inventario y Presencia.

@export var speed:float = 2.5
@export var aceleracion: float = 10.0
@export var friccion: float = 8.0
@export var mouse_sensitivity: float = 0.003
@export var bob_frecuencia: float = 2.2
@export var bob_amplitud: float = 0.05
@export var objetivo_inicial := "Tengo que salir de la cocina."

var _bob_tiempo: float = 0.0

@onready var luz: LuzJugador = $Head/Camera3D/SpotLight3D
@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var lector: LectorEntrada = $LectorEntrada
@onready var interactor: Interactor = $Interactor
@onready var notas: LectorNotas = $LectorNotas
@onready var presencia: Presencia = $Presencia
@onready var pasos: AudioStreamPlayer = $Pasos


func _actualizar_pasos() -> void:
	var caminando := is_on_floor() and Vector2(velocity.x, velocity.z).length() > 0.5
	if caminando and not pasos.playing:
		pasos.play()
	elif not caminando and pasos.playing:
		pasos.stop()


var _punto_reinicio: Vector3


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	_punto_reinicio = global_position
	Pensamientos.objetivo = ""    # partida nueva: se olvida el objetivo de la anterior
	Pensamientos.fijar_objetivo.call_deferred(objetivo_inicial)
	presencia.aviso.connect(_on_presencia_aviso)
	presencia.alcanzado.connect(_on_presencia_alcanzado)
	Sonidos.bucle_iniciar("lluvia", -40.0)
	Sonidos.bucle_iniciar("ambiente_casa", -25.0)


func _on_presencia_aviso() -> void:
	print("La presencia se acerca...")


func _on_presencia_alcanzado() -> void:
	Sonidos.detener_todo()
	get_tree().change_scene_to_file("res://ui/game_over/game_over.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-80), deg_to_rad(80))


func _input(event: InputEvent) -> void:

	if event.is_action_pressed("abrir"):
		interactor.usar()

	if event.is_action_pressed("interactuar"):
		interactor.interactuar()

	if event.is_action_pressed("linterna"):
		luz.alternar()


func _physics_process(delta: float) -> void:
	
	if not is_on_floor():
		velocity += get_gravity() * delta

	var direccion := lector.leer_direccion()
	var direction := transform.basis * direccion
	var objetivo := direction * speed
	var ritmo := aceleracion if direction.length() > 0.1 else friccion

	velocity.x = move_toward(velocity.x, objetivo.x, ritmo * delta)
	velocity.z = move_toward(velocity.z, objetivo.z, ritmo * delta)

	move_and_slide()
	_actualizar_pasos()
	_bob(delta)


func _bob(delta: float) -> void:
	var vel_h := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and vel_h > 0.1:
		_bob_tiempo += delta * vel_h
		camera.position.y = sin(_bob_tiempo * bob_frecuencia) * bob_amplitud
		camera.position.x = cos(_bob_tiempo * bob_frecuencia * 0.5) * bob_amplitud * 0.5
	else:
		camera.position = camera.position.lerp(Vector3.ZERO, delta * 10.0)
