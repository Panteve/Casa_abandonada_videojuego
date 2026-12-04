extends CharacterBody3D

@export var speed:float = 2.5
@export var aceleracion: float = 10.0
@export var friccion: float = 8.0
@export var mouse_sensitivity: float = 0.003
@export var bob_frecuencia: float = 2.2
@export var bob_amplitud: float = 0.05
@export var objetivo_inicial := "Tengo que salir de la cocina."

@export_group("Correr")
@export var velocidad_correr: float = 3.5
@export_range(0.5, 15.0, 0.1, "suffix:s") var duracion_correr: float = 3.5
@export_range(0.5, 20.0, 0.1, "suffix:s") var recuperacion: float = 5.0
@export_range(0.0, 5.0, 0.1, "suffix:s") var espera_recuperar: float = 0.8
@export_range(0.0, 1.0, 0.05) var aguante_para_volver: float = 0.4
@export_range(0.0, 20.0, 0.5) var fov_extra: float = 6.0
@export_range(1.0, 2.0, 0.05) var ritmo_pasos_correr: float = 1.35
@export_range(0.0, 5.0, 0.1, "suffix:s") var corte_luz_al_agotarse: float = 1.5

@export_group("Sacudida por la presencia")
## Cuánto se desplaza la cámara con la presencia encima (en metros).
@export_range(0.0, 0.2, 0.005, "suffix:m") var sacudida_desplazamiento: float = 0.03
## Cuánto se ladea la cámara con la presencia encima.
@export_range(0.0, 10.0, 0.1, "suffix:°") var sacudida_giro: float = 1.5
## Qué tan rápido tiembla (más alto = más nervioso).
@export_range(1.0, 60.0, 0.5) var sacudida_rapidez: float = 18.0
## Curva: 1 = crece parejo con la cercanía; 2 = casi nada lejos y fuerte al final.
@export_range(0.5, 4.0, 0.1) var sacudida_curva: float = 2.0
@export_group("")

var _ruido := FastNoiseLite.new()
var _sacudida: float = 0.0
var _tiempo_sacudida: float = 0.0

var aguante: float = 1.0
var corriendo: bool = false
var _agotado: bool = false
## Después de agotarse hay que soltar Shift para volver a correr.
var _esperar_soltar: bool = false
var _espera: float = 0.0
var _fov_base: float = 75.0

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
	_fov_base = camera.fov
	_ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ruido.seed = randi()
	_ruido.frequency = 0.5    # con sacudida_rapidez 18 da unos 9 temblores por segundo
	Pensamientos.objetivo = ""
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
	_actualizar_correr(delta, direccion)
	var objetivo := direction * (velocidad_correr if corriendo else speed)
	var ritmo := aceleracion if direction.length() > 0.1 else friccion

	velocity.x = move_toward(velocity.x, objetivo.x, ritmo * delta)
	velocity.z = move_toward(velocity.z, objetivo.z, ritmo * delta)

	move_and_slide()
	_actualizar_pasos()
	_bob(delta)
	_sacudir(delta)


func _actualizar_correr(delta: float, direccion: Vector3) -> void:
	var shift := Input.is_action_pressed("correr")
	if not shift:
		_esperar_soltar = false
	var quiere := shift and direccion.z < -0.1 and is_on_floor()
	corriendo = quiere and not _agotado and not _esperar_soltar and aguante > 0.0

	if corriendo:
		aguante = maxf(aguante - delta / duracion_correr, 0.0)
		_espera = espera_recuperar
		if aguante <= 0.0:
			_agotado = true
			_esperar_soltar = true
			corriendo = false
			Sonidos.reproducir("respiracion", -14.0)
			if corte_luz_al_agotarse > 0.0:
				luz.cortar_por_cansancio(corte_luz_al_agotarse)
	elif _espera > 0.0:
		_espera -= delta
	else:
		aguante = minf(aguante + delta / recuperacion, 1.0)
		if _agotado and aguante >= aguante_para_volver:
			_agotado = false

	var fov_meta := _fov_base + (fov_extra if corriendo else 0.0)
	camera.fov = lerpf(camera.fov, fov_meta, 1.0 - exp(-delta * 6.0))
	pasos.pitch_scale = ritmo_pasos_correr if corriendo else 1.0


## La cámara tiembla más mientras más cerca está la presencia. Usa h_offset/v_offset y el
## giro en Z de la cámara, así no choca con el balanceo de los pasos (posición) ni con el mouse.
func _sacudir(delta: float) -> void:
	var meta := 0.0
	if presencia and presencia.activa:
		meta = pow(presencia.cercania, sacudida_curva)
	_sacudida = lerpf(_sacudida, meta, 1.0 - exp(-delta * 5.0))
	if _sacudida < 0.001:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		camera.rotation.z = 0.0
		return
	_tiempo_sacudida += delta * sacudida_rapidez
	var t := _tiempo_sacudida
	camera.h_offset = _ruido.get_noise_2d(t, 0.0) * sacudida_desplazamiento * _sacudida
	camera.v_offset = _ruido.get_noise_2d(0.0, t) * sacudida_desplazamiento * _sacudida
	camera.rotation.z = deg_to_rad(_ruido.get_noise_2d(t, 100.0) * sacudida_giro * _sacudida)


func _bob(delta: float) -> void:
	var vel_h := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and vel_h > 0.1:
		_bob_tiempo += delta * vel_h
		camera.position.y = sin(_bob_tiempo * bob_frecuencia) * bob_amplitud
		camera.position.x = cos(_bob_tiempo * bob_frecuencia * 0.5) * bob_amplitud * 0.5
	else:
		camera.position = camera.position.lerp(Vector3.ZERO, delta * 10.0)
