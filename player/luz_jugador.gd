class_name LuzJugador
extends SpotLight3D

signal bateria_cambio(porcentaje: float)
## Se emite cada vez que la linterna se enciende o se apaga (también al agotarse la batería).
signal cambio_encendida(encendida: bool)

@export var rango := 8.0
## Dónde va la linterna respecto a la cámara (derecha, arriba, adelante), como si estuviera en la mano.
## Al no salir de los ojos, los objetos proyectan sombras visibles.
@export var desfase := Vector3(0.2, -0.08, 0.0)
## A qué distancia delante de la cámara apunta el centro del haz (para que coincida con la mira).
@export var distancia_punteria := 2.5
@export var duracion := 120.0      # segundos de batería con la linterna encendida
@export var umbral_baja := 0.25    # por debajo de este porcentaje la luz se va debilitando

## De cerca la luz baja: si hay algo a menos de distancia_normal, se atenúa hasta energia_cercana.
@export var distancia_cercana := 0.2
@export var distancia_normal := 0.8
@export_range(0.05, 1.0, 0.05) var energia_cercana := 0.75

var bateria := 0.0                 # segundos que le quedan
var _factor_cerca := 1.0
var energia_base := 1.0

@export_group("Haz")
## Textura del patrón del haz (centro fuerte, anillo y borde suave). Se genera sola si está vacía.
@export var usar_patron := true
@export_range(0.0, 5.0, 0.05) var suavidad_borde := 1.5

@export_group("Batería baja")
## Por debajo de umbral_baja la linterna parpadea de vez en cuando.
@export var parpadear := true
@export var pausa_min := 1.5
@export var pausa_max := 5.0

var _parpadeo := 1.0
var _proximo_parpadeo := 0.0
var encendida := false             # estado real de la linterna (visible es solo el efecto)

func _ready() -> void:
	position = desfase
	# Apunta hacia el punto que está delante de la mira, no derecho desde la mano.
	basis = Basis.looking_at(Vector3(0, 0, -distancia_punteria) - desfase)
	spot_angle_attenuation = suavidad_borde
	if usar_patron and light_projector == null:
		light_projector = _crear_patron()
	spot_range = rango
	# spot_attenuation se ajusta en el inspector: 2 es lo físico (encandila de cerca), valores bajos reparten la luz más pareja.
	energia_base = light_energy
	bateria = duracion
	encendida = visible


func _process(delta: float) -> void:
	if not encendida:
		return                      # apagada: no gasta batería
	bateria = maxf(0.0, bateria - delta)
	if bateria <= 0.0:
		apagar()                    # se acabo la batería
	_factor_cerca = lerpf(_factor_cerca, _medir_cercania(), clampf(delta * 10.0, 0.0, 1.0))
	_actualizar_parpadeo(delta)
	_actualizar()


## Con poca batería, cada tantos segundos la luz se corta un instante (a veces dos veces seguidas).
func _actualizar_parpadeo(delta: float) -> void:
	if not parpadear or bateria / duracion >= umbral_baja:
		_parpadeo = 1.0
		return
	_proximo_parpadeo -= delta
	if _proximo_parpadeo > 0.0:
		return
	_proximo_parpadeo = randf_range(pausa_min, pausa_max)
	var cortes := 1 if randf() < 0.6 else 2
	var tween := create_tween()
	for i in cortes:
		tween.tween_callback(func() -> void: _parpadeo = randf_range(0.05, 0.3))
		tween.tween_interval(randf_range(0.04, 0.12))
		tween.tween_callback(func() -> void: _parpadeo = 1.0)
		tween.tween_interval(randf_range(0.05, 0.15))


## Patrón típico de linterna: centro intenso, un anillo más débil alrededor y borde que se desvanece.
func _crear_patron() -> Texture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.5, 0.62, 0.85, 1.0])
	g.colors = PackedColorArray([
		Color(1, 1, 1), Color(0.9, 0.9, 0.9), Color(0.5, 0.5, 0.5),
		Color(0.62, 0.62, 0.62), Color(0.2, 0.2, 0.2), Color(0, 0, 0),
	])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	return t


## Choca con cualquier cuerpo (todas las capas), menos el jugador y las áreas.
func _medir_cercania() -> float:
	var desde := global_position
	var hasta := desde - global_basis.z * distancia_normal
	var consulta := PhysicsRayQueryParameters3D.create(desde, hasta, 0xFFFFFFFF)
	if owner is CollisionObject3D:
		consulta.exclude = [owner.get_rid()]
	var choque := get_world_3d().direct_space_state.intersect_ray(consulta)
	if choque.is_empty():
		return 1.0
	var d := desde.distance_to(choque.position)
	var t := clampf((d - distancia_cercana) / (distancia_normal - distancia_cercana), 0.0, 1.0)
	return lerpf(energia_cercana, 1.0, t)


## No enciende si no hay batería.
func encender() -> void:
	if encendida or bateria <= 0.0:
		return
	_fijar(true)


func apagar() -> void:
	if not encendida:
		return
	_fijar(false)


func alternar() -> void:
	if encendida:
		apagar()
	else:
		encender()


func _fijar(valor: bool) -> void:
	encendida = valor
	visible = valor
	cambio_encendida.emit(valor)


## cuando se recarga la pila se suman 60segs
func recargar(segundos: float) -> void:
	bateria = minf(duracion, bateria + segundos)
	_actualizar()

func _actualizar() -> void:
	var porcentaje := bateria / duracion
	# con poca batería la luz se debilita de a poco, la iluminacion no va a bajar de 15%
	light_energy = energia_base * clampf(porcentaje / umbral_baja, 0.15, 1.0) * _factor_cerca * _parpadeo
	bateria_cambio.emit(porcentaje)
