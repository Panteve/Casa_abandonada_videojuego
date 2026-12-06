class_name EfectosCamara
extends Camera3D
## Lo que la cámara hace sola: se balancea al caminar, abre el FOV al correr
## y tiembla cuando la presencia está cerca.

@export var bob_frecuencia: float = 2.2
@export var bob_amplitud: float = 0.05
@export_range(0.0, 20.0, 0.5) var fov_extra: float = 6.0

@export_group("Sacudida por la presencia")
@export_range(0.0, 0.2, 0.005, "suffix:m") var sacudida_desplazamiento: float = 0.03
@export_range(0.0, 10.0, 0.1, "suffix:°") var sacudida_giro: float = 1.5
@export_range(1.0, 60.0, 0.5) var sacudida_rapidez: float = 18.0
@export_range(0.5, 4.0, 0.1) var sacudida_curva: float = 2.0
@export_group("")

var _ruido := FastNoiseLite.new()
var _sacudida: float = 0.0
var _tiempo_sacudida: float = 0.0
var _bob_tiempo: float = 0.0
var _fov_base: float = 75.0

@onready var jugador: Jugador = owner as Jugador


func _ready() -> void:
	_fov_base = fov
	_ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ruido.seed = randi()
	_ruido.frequency = 0.5


func _physics_process(delta: float) -> void:
	var fov_meta := _fov_base + (fov_extra if jugador.aguante.corriendo else 0.0)
	fov = lerpf(fov, fov_meta, 1.0 - exp(-delta * 6.0))
	_bob(delta)
	_sacudir(delta)


func _bob(delta: float) -> void:
	var vel_h := Vector2(jugador.velocity.x, jugador.velocity.z).length()
	if jugador.is_on_floor() and vel_h > 0.1:
		_bob_tiempo += delta * vel_h
		position.y = sin(_bob_tiempo * bob_frecuencia) * bob_amplitud
		position.x = cos(_bob_tiempo * bob_frecuencia * 0.5) * bob_amplitud * 0.5
	else:
		position = position.lerp(Vector3.ZERO, delta * 10.0)


func _sacudir(delta: float) -> void:
	var meta := 0.0
	var presencia := jugador.presencia
	if presencia and presencia.activa:
		meta = pow(presencia.cercania, sacudida_curva)
	_sacudida = lerpf(_sacudida, meta, 1.0 - exp(-delta * 5.0))
	if _sacudida < 0.001:
		h_offset = 0.0
		v_offset = 0.0
		rotation.z = 0.0
		return
	_tiempo_sacudida += delta * sacudida_rapidez
	var t := _tiempo_sacudida
	h_offset = _ruido.get_noise_2d(t, 0.0) * sacudida_desplazamiento * _sacudida
	v_offset = _ruido.get_noise_2d(0.0, t) * sacudida_desplazamiento * _sacudida
	rotation.z = deg_to_rad(_ruido.get_noise_2d(t, 100.0) * sacudida_giro * _sacudida)
