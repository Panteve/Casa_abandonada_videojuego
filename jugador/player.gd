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
@export_range(0.0, 0.2, 0.005, "suffix:m") var sacudida_desplazamiento: float = 0.03
@export_range(0.0, 10.0, 0.1, "suffix:°") var sacudida_giro: float = 1.5
@export_range(1.0, 60.0, 0.5) var sacudida_rapidez: float = 18.0
@export_range(0.5, 4.0, 0.1) var sacudida_curva: float = 2.0
@export_range(1.0, 30.0, 0.5) var rapidez_giro_forzado: float = 8.0
## Sube o baja el punto al que mira la cámara (si no queda justo en los ojos del fantasma).
@export_range(-1.0, 1.0, 0.01, "suffix:m") var ajuste_altura_ojos: float = 0.0
@export_group("")

var _ruido := FastNoiseLite.new()
var _mirada_forzada: Node3D = null
## En el final bueno el jugador ya no se mueve ni mira (la pantalla se funde).
var controles_bloqueados := false
var _esqueleto_ojos: Skeleton3D = null
var _hueso_ojos: int = -1
var _hueso_coronilla: int = -1
var _sacudida: float = 0.0
var _tiempo_sacudida: float = 0.0

var aguante: float = 1.0
var corriendo: bool = false
var _agotado: bool = false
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
	_ruido.frequency = 0.5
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
	get_tree().change_scene_to_file("res://ui/menus/game_over/game_over.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if _mirada_forzada or controles_bloqueados:
		return    # ya no controla la cámara
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-80), deg_to_rad(80))


func _input(event: InputEvent) -> void:
	if _mirada_forzada or controles_bloqueados:
		return    # ni linterna ni interactuar: ya no hay nada que hacer

	if event.is_action_pressed("interactuar"):
		interactor.interactuar()

	if event.is_action_pressed("linterna"):
		luz.alternar()


func _physics_process(delta: float) -> void:
	
	if not is_on_floor():
		velocity += get_gravity() * delta

	var direccion := lector.leer_direccion()
	if _mirada_forzada:
		direccion = Vector3.ZERO
		_girar_hacia_forzado(delta)
	elif controles_bloqueados:
		direccion = Vector3.ZERO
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


func forzar_mirada(objetivo: Node3D) -> void:
	_mirada_forzada = objetivo
	_preparar_ojos(objetivo)


## Busca dónde están los ojos del fantasma: el hueso de la cabeza si el modelo tiene esqueleto;
## si no, un poco por debajo de lo más alto del modelo.
func _preparar_ojos(objetivo: Node3D) -> void:
	_esqueleto_ojos = null
	_hueso_ojos = -1
	_hueso_coronilla = -1
	for esq: Skeleton3D in objetivo.find_children("*", "Skeleton3D", true, false):
		for i in esq.get_bone_count():
			var nombre := esq.get_bone_name(i).to_lower()
			if "headtop" in nombre:
				_hueso_coronilla = i       # mixamorig:HeadTop_End: lo más alto de la cabeza
			elif "head" in nombre or "cabeza" in nombre:
				_hueso_ojos = i            # mixamorig:Head: la base de la cabeza
		if _hueso_ojos >= 0:
			_esqueleto_ojos = esq
			return


func _punto_ojos() -> Vector3:
	if _esqueleto_ojos and is_instance_valid(_esqueleto_ojos) and _hueso_ojos >= 0:
		var t := _esqueleto_ojos.global_transform
		var base := t * _esqueleto_ojos.get_bone_global_pose(_hueso_ojos).origin
		if _hueso_coronilla >= 0:
			# Los ojos quedan a un poco menos de la mitad entre la base y la coronilla.
			var coronilla := t * _esqueleto_ojos.get_bone_global_pose(_hueso_coronilla).origin
			return base.lerp(coronilla, 0.45) + Vector3.UP * ajuste_altura_ojos
		return base + Vector3.UP * (0.1 + ajuste_altura_ojos)
	# Sin hueso de cabeza: el punto más alto de las mallas, bajado un 12 % de la altura.
	var caja := AABB()
	var primera := true
	for malla: MeshInstance3D in _mirada_forzada.find_children("*", "MeshInstance3D", true, false):
		var aabb := malla.global_transform * malla.get_aabb()
		caja = aabb if primera else caja.merge(aabb)
		primera = false
	if primera:
		return _mirada_forzada.global_position
	var centro := caja.get_center()
	return Vector3(centro.x, caja.end.y - caja.size.y * 0.12 + ajuste_altura_ojos, centro.z)


func _girar_hacia_forzado(delta: float) -> void:
	if not is_instance_valid(_mirada_forzada):
		return
	var hacia := _punto_ojos() - camera.global_position
	var giro := atan2(-hacia.x, -hacia.z)    # el frente del jugador es -Z
	var plano := Vector2(hacia.x, hacia.z).length()
	var inclinacion := clampf(atan2(hacia.y, plano), deg_to_rad(-80), deg_to_rad(80))
	var t := 1.0 - exp(-delta * rapidez_giro_forzado)
	rotation.y = lerp_angle(rotation.y, giro, t)
	head.rotation.x = lerpf(head.rotation.x, inclinacion, t)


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
