class_name LuzJugador
extends SpotLight3D

signal bateria_cambio(porcentaje: float)
## Se emite cada vez que la linterna se enciende o se apaga (también al agotarse la batería).
signal cambio_encendida(encendida: bool)

@export var rango := 8.0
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
## Cono que hace visible el rayo en el aire (polvo). Se apaga y parpadea junto con la luz.
@export var mostrar_haz := true
@export_range(0.0, 0.5, 0.005) var intensidad_haz := 0.06
## Qué parte del rango ocupa el cono visible.
@export_range(0.2, 1.0, 0.05) var largo_haz := 0.75

@export_group("Batería baja")
## Por debajo de umbral_baja la linterna parpadea de vez en cuando.
@export var parpadear := true
@export var pausa_min := 1.5
@export var pausa_max := 5.0
## Cuántos parpadeos da al agotarse la pila antes de apagarse.
@export_range(1, 10) var cortes_al_morir := 5
@export var pensamiento_sin_bateria := "No, no, no… ¡se acabó la pila!"

var _parpadeo := 1.0
var _proximo_parpadeo := 0.0
var _muriendo := false
var _aviso_baja := false           # ya sonó el aviso de batería baja
var encendida := false             # estado real de la linterna (visible es solo el efecto)
## La luz está cortada porque el jugador se agotó corriendo (la presencia lo usa para salir más cerca).
var corte_cansancio := false
## La presencia lo activa en la persecución final: la luz titila sin parar, con o sin batería baja.
var titilar_siempre := false
var _material_haz: ShaderMaterial

func _ready() -> void:
	spot_angle_attenuation = suavidad_borde
	if usar_patron and light_projector == null:
		light_projector = _crear_patron()
	spot_range = rango
	# spot_attenuation se ajusta en el inspector: 2 es lo físico (encandila de cerca), valores bajos reparten la luz más pareja.
	energia_base = light_energy
	if mostrar_haz:
		_crear_haz()
	bateria = duracion
	encendida = visible


func _process(delta: float) -> void:
	if not encendida:
		return                      # apagada: no gasta batería
	bateria = maxf(0.0, bateria - delta)
	if bateria <= 0.0 and not _muriendo:
		_morir()                    # se acabó la batería: parpadea y luego se apaga
	_factor_cerca = lerpf(_factor_cerca, _medir_cercania(), clampf(delta * 10.0, 0.0, 1.0))
	_actualizar_parpadeo(delta)
	_actualizar_aviso_baja()
	_actualizar()


## Suena una sola vez al bajar del umbral (cuando el icono se pone rojo); se rearma al recargar.
func _actualizar_aviso_baja() -> void:
	var baja := bateria > 0.0 and bateria / duracion <= umbral_baja
	if baja and not _aviso_baja:
		Sonidos.reproducir("linterna_baja_bateria")
	_aviso_baja = baja or (_aviso_baja and bateria / duracion <= umbral_baja)


## Con poca batería, cada tantos segundos la luz se corta un instante (a veces dos veces seguidas).
func _actualizar_parpadeo(delta: float) -> void:
	if _muriendo:
		return                      # durante la muerte de la pila manda _morir()
	if not titilar_siempre and (not parpadear or bateria / duracion >= umbral_baja):
		_parpadeo = 1.0
		return
	_proximo_parpadeo -= delta
	if _proximo_parpadeo > 0.0:
		return
	_proximo_parpadeo = randf_range(0.3, 1.4) if titilar_siempre else randf_range(pausa_min, pausa_max)
	var cortes := 1 if randf() < 0.6 else 2
	var tween := create_tween()
	for i in cortes:
		tween.tween_callback(func() -> void: _parpadeo = randf_range(0.05, 0.3))
		tween.tween_interval(randf_range(0.04, 0.12))
		tween.tween_callback(func() -> void: _parpadeo = 1.0)
		tween.tween_interval(randf_range(0.05, 0.15))


## La pila se agotó: la luz da varios parpadeos, cada vez con cortes más largos, y se apaga.
## Mientras tanto la linterna sigue contando como encendida (la presencia aún no aparece).
func _morir() -> void:
	_muriendo = true
	Sonidos.reproducir("linterna_sin_bateria")
	var tween := create_tween()
	for i in cortes_al_morir:
		var avance := float(i + 1) / cortes_al_morir     # 0 → 1 a lo largo de la secuencia
		tween.tween_callback(func() -> void: _parpadeo = 0.05)
		tween.tween_interval(lerpf(0.06, 0.35, avance))   # apagones cada vez más largos
		tween.tween_callback(func() -> void: _parpadeo = lerpf(0.9, 0.3, avance))
		tween.tween_interval(lerpf(0.18, 0.05, avance))   # y destellos cada vez más cortos y débiles
	tween.tween_callback(func() -> void:
		_muriendo = false
		_parpadeo = 1.0
		if bateria <= 0.0:          # si alcanzó a recargar en medio, no se apaga
			apagar()
			Pensamientos.decir(pensamiento_sin_bateria)
	)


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


## Cono abierto con la punta en la linterna, alineado con el spot (que alumbra hacia -Z).
func _crear_haz() -> void:
	var largo := spot_range * largo_haz
	var cono := CylinderMesh.new()
	cono.top_radius = 0.0
	cono.bottom_radius = tan(deg_to_rad(spot_angle)) * largo * 0.85
	cono.height = largo
	cono.radial_segments = 32
	cono.rings = 1
	cono.cap_top = false
	cono.cap_bottom = false
	_material_haz = ShaderMaterial.new()
	_material_haz.shader = preload("res://jugador/haz_linterna.gdshader")
	_material_haz.set_shader_parameter("largo", largo)
	_material_haz.set_shader_parameter("color", light_color)
	var haz := MeshInstance3D.new()
	haz.name = "Haz"
	haz.mesh = cono
	haz.material_override = _material_haz
	haz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	haz.rotation.x = deg_to_rad(90.0)      # el eje del cilindro (Y) pasa a apuntar por Z
	haz.position.z = -largo * 0.5          # la punta queda en la linterna
	add_child(haz)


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
	if corte_cansancio:
		return                      # le tiemblan las manos: no puede prenderla hasta que pase
	if encendida:
		apagar()
	else:
		encender()
		Sonidos.reproducir("clic_linterna")


## El jugador se agotó corriendo: la luz titila y se apaga un momento (le tiemblan las manos).
## Es un apagado real, así que la presencia puede aparecer a su espalda mientras dura.
func cortar_por_cansancio(segundos: float) -> void:
	if not encendida or _muriendo or corte_cansancio:
		return
	corte_cansancio = true
	var tween := create_tween()
	tween.tween_callback(_titilar.bind(0.2))
	tween.tween_interval(0.08)
	tween.tween_callback(_titilar.bind(1.0))
	tween.tween_interval(0.12)
	tween.tween_callback(apagar)
	tween.tween_interval(segundos)
	tween.tween_callback(func() -> void:
		corte_cansancio = false
		encender()                  # si la batería se acabó, encender() no hace nada
	)


func _titilar(valor: float) -> void:
	_parpadeo = valor
	_actualizar()


func _fijar(valor: bool) -> void:
	encendida = valor
	visible = valor
	cambio_encendida.emit(valor)

func reiniciar() -> void:
	bateria = 120.0
	_fijar(true)

## cuando se recarga la pila se suman 60segs
func recargar(segundos: float) -> void:
	bateria = minf(duracion, bateria + segundos)
	_actualizar()

func _actualizar() -> void:
	var porcentaje := bateria / duracion
	# con poca batería la luz se debilita de a poco, la iluminacion no va a bajar de 15%
	light_energy = energia_base * clampf(porcentaje / umbral_baja, 0.15, 1.0) * _factor_cerca * _parpadeo
	if _material_haz:
		_material_haz.set_shader_parameter("intensidad", intensidad_haz * light_energy / energia_base)
	bateria_cambio.emit(porcentaje)
