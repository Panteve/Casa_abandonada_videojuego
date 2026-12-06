class_name ManiquiManager
extends Node3D
## El maniquí que cambia de lugar. Empieza en la primera posición y, cada vez que una
## ZonaManiqui lo pide, pasa a la siguiente (hasta la tercera).
## Nunca se mueve a la vista: espera a que el jugador no esté mirando ni el lugar donde está
## ni el lugar al que va. Al moverse cruje la madera, y la primera vez que el jugador lo ve
## en su nuevo sitio, Camila lo comenta.

@export var maniqui: Node3D
@export var posiciones: Array[Marker3D]

@export_group("Susto")
## Sonido del catálogo de Sonidos que suena donde aparece (vacío = ninguno).
@export var sonido_al_moverse: StringName = &"madera"
@export var volumen_sonido := -4.0
## Lo que piensa Camila la primera vez que lo ve en un sitio nuevo (vacío = nada).
@export var pensamiento_al_verlo := "¿Eso estaba ahí antes?"
## Solo cuenta como "lo vio" si está a esta distancia o menos.
@export_range(1.0, 30.0, 0.5, "suffix:m") var distancia_para_verlo: float = 10.0
## Altura (desde el marcador) del punto que se revisa para saber si se ve el maniquí.
@export_range(0.0, 2.0, 0.05, "suffix:m") var altura_revision: float = 0.6

var aparicion_actual: int = 1
var _pendiente := 0                 # aparición a la que tiene que ir (0 = ninguna)
var _esperando_que_lo_vea := false
var _ya_comento := false
var _camara: Camera3D
var _jugador: Node3D
var _cuerpos_maniqui: Array[RID] = []


func _ready() -> void:
	colocar_maniqui()
	for cuerpo: CollisionObject3D in maniqui.find_children("*", "CollisionObject3D", true, false):
		_cuerpos_maniqui.append(cuerpo.get_rid())
	_buscar_jugador.call_deferred()
	set_process(false)


func _buscar_jugador() -> void:
	var interactor := get_tree().get_first_node_in_group("interactor")
	if interactor:
		_jugador = interactor.get_parent() as Node3D
		_camara = _jugador.get_node_or_null("Head/Camera3D") as Camera3D


## La pide una ZonaManiqui. `numero` es la aparición que activa esa zona (2 o 3); con 0 pasa
## a la siguiente, sea cual sea. Devuelve false si todavía no le toca (para respetar el orden).
func pedir_aparicion(numero: int = 0) -> bool:
	var objetivo := aparicion_actual + 1 if numero <= 0 else numero
	if objetivo != aparicion_actual + 1 or objetivo > posiciones.size():
		return false
	_pendiente = objetivo
	set_process(true)
	return true


## Se deja por compatibilidad con la versión anterior de las zonas.
func siguiente_aparicion() -> void:
	pedir_aparicion(0)


func _process(_delta: float) -> void:
	if _pendiente > 0:
		var actual := posiciones[aparicion_actual - 1].global_position
		var nueva := posiciones[_pendiente - 1].global_position
		if not _se_ve(actual) and not _se_ve(nueva):
			aparicion_actual = _pendiente
			_pendiente = 0
			colocar_maniqui()
			if sonido_al_moverse != &"":
				Sonidos.reproducir_3d(sonido_al_moverse, nueva, volumen_sonido)
			_esperando_que_lo_vea = not _ya_comento and pensamiento_al_verlo != ""
	elif _esperando_que_lo_vea:
		var aqui := posiciones[aparicion_actual - 1].global_position
		if _se_ve(aqui) and _camara.global_position.distance_to(aqui) <= distancia_para_verlo:
			_esperando_que_lo_vea = false
			_ya_comento = true
			Pensamientos.decir(pensamiento_al_verlo)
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


# Pone el maniquí en la posición de la aparición actual.
func colocar_maniqui() -> void:
	var posicion := posiciones[aparicion_actual - 1]
	maniqui.global_transform = posicion.global_transform
	maniqui.show()
