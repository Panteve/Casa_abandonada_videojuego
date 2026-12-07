class_name VistaJugador
extends Node
## Hacia dónde mira el jugador: con el mouse y, en los sustos, la mirada forzada
## que le gira la cabeza hasta los ojos del fantasma.

@export var mouse_sensitivity: float = 0.003
@export_range(1.0, 30.0, 0.5) var rapidez_giro_forzado: float = 8.0
## Sube o baja el punto al que mira la cámara (si no queda justo en los ojos del fantasma).
@export_range(-1.0, 1.0, 0.01, "suffix:m") var ajuste_altura_ojos: float = 0.0

var _mirada_forzada: Node3D = null
var _esqueleto_ojos: Skeleton3D = null
var _hueso_ojos: int = -1
var _hueso_coronilla: int = -1

@onready var jugador: Jugador = owner as Jugador
@onready var head: Node3D = owner.get_node("Head") as Node3D
@onready var camera: Camera3D = owner.get_node("Head/Camera3D") as Camera3D


func mirando_forzado() -> bool:
	return is_instance_valid(_mirada_forzada)


func _unhandled_input(event: InputEvent) -> void:
	if mirando_forzado() or jugador.controles_bloqueados:
		return    # ya no controla la cámara
	if event is InputEventMouseMotion:
		var sens := mouse_sensitivity * Ajustes.sensibilidad
		jugador.rotate_y(-event.relative.x * sens)
		head.rotate_x(-event.relative.y * sens)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-80), deg_to_rad(80))


func _physics_process(delta: float) -> void:
	if mirando_forzado():
		_girar_hacia_forzado(delta)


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
	var hacia := _punto_ojos() - camera.global_position
	var giro := atan2(-hacia.x, -hacia.z)    # el frente del jugador es -Z
	var plano := Vector2(hacia.x, hacia.z).length()
	var inclinacion := clampf(atan2(hacia.y, plano), deg_to_rad(-80), deg_to_rad(80))
	var t := 1.0 - exp(-delta * rapidez_giro_forzado)
	jugador.rotation.y = lerp_angle(jugador.rotation.y, giro, t)
	head.rotation.x = lerpf(head.rotation.x, inclinacion, t)
