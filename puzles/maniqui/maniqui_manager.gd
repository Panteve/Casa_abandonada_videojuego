class_name ManiquiManager
extends Node3D
## El maniquí que cambia de lugar. Empieza en `posicion_inicial` y, cada vez que pasa algo
## (lo dicen sus hijos DisparadorManiqui, o una ZonaManiqui), aparece en otro sitio.
## Nunca se mueve a la vista: espera a que el jugador no esté mirando ni el lugar donde está
## ni el lugar al que va. Al aparecer queda mirando al jugador y cruje la madera. Cada vez
## que el jugador lo ve en su nuevo sitio suena un golpe de tensión, y la primera vez Camila
## además lo comenta.

@export var maniqui: Node3D
@export var posicion_inicial: Marker3D

@export_group("Susto")
## Al aparecer, gira para quedar de frente al jugador (si no, usa el giro del marcador).
@export var mirar_al_jugador := true
## Sonido del catálogo de Sonidos que suena donde aparece (vacío = ninguno).
@export var sonido_al_moverse: StringName = &"madera"
@export var volumen_sonido := -4.0
## Sonido del catálogo que suena cada vez que el jugador lo ve en un sitio nuevo (vacío = ninguno).
@export var sonido_al_verlo: StringName = &"maniqui_visto"
@export var volumen_al_verlo := -6.0
## Lo que piensa Camila la primera vez que lo ve en un sitio nuevo (vacío = nada).
@export var pensamiento_al_verlo := "¿Eso estaba ahí antes?"
## Solo cuenta como "lo vio" si está a esta distancia o menos.
@export_range(1.0, 30.0, 0.5, "suffix:m") var distancia_para_verlo: float = 10.0
## Al aparecer se adelanta hacia el jugador hasta esta distancia (se detiene antes si hay una pared).
@export_range(0.0, 10.0, 0.5, "suffix:m") var acercamiento: float = 3.0
## Nunca aparece más cerca del jugador que esto.
@export_range(0.5, 5.0, 0.1, "suffix:m") var distancia_minima_jugador: float = 2.2
## Altura (desde el marcador) del punto que se revisa para saber si se ve el maniquí.
@export_range(0.0, 2.0, 0.05, "suffix:m") var altura_revision: float = 0.6

var _actual: Marker3D
var _pendiente: Marker3D             # a dónde tiene que ir (null = a ninguna parte)
var _pendiente_mira := true          # si al llegar gira hacia el jugador
var _esperando_que_lo_vea := false
var _ya_comento := false
var _camara: Camera3D
var _jugador: Node3D
var _cuerpos_maniqui: Array[RID] = []


func _ready() -> void:
	_actual = posicion_inicial
	_colocar(_actual, false)
	for cuerpo: CollisionObject3D in maniqui.find_children("*", "CollisionObject3D", true, false):
		_cuerpos_maniqui.append(cuerpo.get_rid())
	for hijo in get_children():
		if hijo is DisparadorManiqui:
			(hijo as DisparadorManiqui).conectar(self)
	_buscar_jugador.call_deferred()
	set_process(false)


func _buscar_jugador() -> void:
	var interactor := get_tree().get_first_node_in_group("interactor")
	if interactor:
		_jugador = interactor.get_parent() as Node3D
		_camara = _jugador.get_node_or_null("Head/Camera3D") as Camera3D


## Pide que el maniquí aparezca en `destino` en cuanto el jugador no lo esté mirando.
## Con `mirar` en false conserva el giro del marcador (por ejemplo, acostado en una cama).
func mover_a(destino: Marker3D, mirar := true) -> void:
	if destino == null or destino == _actual or not is_inside_tree():
		return
	_pendiente = destino
	_pendiente_mira = mirar
	set_process(true)


func _process(_delta: float) -> void:
	if _pendiente:
		if not _se_ve(_actual.global_position) and not _se_ve(_pendiente.global_position):
			_actual = _pendiente
			_pendiente = null
			_colocar(_actual, mirar_al_jugador and _pendiente_mira)
			if sonido_al_moverse != &"":
				Sonidos.reproducir_3d(sonido_al_moverse, _actual.global_position, volumen_sonido)
			_esperando_que_lo_vea = sonido_al_verlo != &"" or (not _ya_comento and pensamiento_al_verlo != "")
	elif _esperando_que_lo_vea:
		var aqui := maniqui.global_position
		if _se_ve(aqui) and _camara.global_position.distance_to(aqui) <= distancia_para_verlo:
			_esperando_que_lo_vea = false
			if sonido_al_verlo != &"":
				Sonidos.reproducir(sonido_al_verlo, volumen_al_verlo)    # cada vez que se movió
			if not _ya_comento and pensamiento_al_verlo != "":
				_ya_comento = true
				Pensamientos.decir(pensamiento_al_verlo)    # solo la primera vez
	else:
		set_process(false)


## ¿El jugador tiene ese punto en pantalla y sin paredes en medio?
func _se_ve(punto: Vector3) -> bool:
	if _camara == null:
		return false
	var p := punto + Vector3.UP * altura_revision
	if not _camara.is_position_in_frustum(p):
		return false
	var consulta := PhysicsRayQueryParameters3D.create(_camara.global_position, p)
	var excluir: Array[RID] = _cuerpos_maniqui.duplicate()
	if _jugador is CollisionObject3D:
		excluir.append((_jugador as CollisionObject3D).get_rid())
	consulta.exclude = excluir
	consulta.collide_with_areas = false
	return get_world_3d().direct_space_state.intersect_ray(consulta).is_empty()


## Lo acerca al jugador por el suelo sin atravesar paredes ni quedar pegado a él.
func _adelantar(marcador: Marker3D, hacia: Vector3) -> void:
	if absf(hacia.y) > 2.0:
		return    # otro piso
	var plano := Vector3(hacia.x, 0.0, hacia.z)
	var dist := plano.length()
	var paso := minf(acercamiento, dist - distancia_minima_jugador)
	if paso <= 0.0:
		return
	var dir := plano / dist
	var desde := marcador.global_position + Vector3.UP * 0.9
	var consulta := PhysicsRayQueryParameters3D.create(desde, desde + dir * (paso + 0.5))
	var excluir: Array[RID] = _cuerpos_maniqui.duplicate()
	if _jugador is CollisionObject3D:
		excluir.append((_jugador as CollisionObject3D).get_rid())
	consulta.exclude = excluir
	consulta.collide_with_areas = false
	var choque := get_world_3d().direct_space_state.intersect_ray(consulta)
	if not choque.is_empty():
		paso = minf(paso, desde.distance_to(choque.position) - 0.6)
	if paso > 0.0:
		maniqui.global_position = marcador.global_position + dir * paso


func _colocar(marcador: Marker3D, de_frente_al_jugador: bool) -> void:
	if marcador == null:
		return
	maniqui.global_transform = marcador.global_transform
	if de_frente_al_jugador and _jugador:
		var hacia := _jugador.global_position - marcador.global_position
		if Vector2(hacia.x, hacia.z).length() > 0.01:
			maniqui.global_rotation = Vector3(0.0, atan2(hacia.x, hacia.z), 0.0)    # el modelo mira hacia +Z
			_adelantar(marcador, hacia)
	maniqui.show()
