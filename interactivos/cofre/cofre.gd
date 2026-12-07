class_name Cofre
extends Node3D
## Cofre que guarda la llave maestra. Lo abre el candado al resolverse (lo busca por grupo).
## Lo que guarda (`contenido`, por ejemplo la llave maestra puesta en main.tscn) no se puede
## recoger hasta que se abre.

signal se_abrio

## Grupo con el que el candado encuentra este cofre.
@export var grupo: StringName = &"cajon_sotano"
@export var animacion: StringName = &"Chest_open"
## Objetos que están dentro del cofre. Se arrastran aquí desde la escena donde se usa el cofre.
@export var contenido: Array[CollisionObject3D] = []
## El modelo trae su propio candado (huesos LockAxis). Se esconde porque usamos el nuestro.
@export var ocultar_candado_propio := true

var abierto := false

var _anim: AnimationPlayer
var _capas: Dictionary = {}


func _ready() -> void:
	add_to_group(grupo)
	var anims := find_children("*", "AnimationPlayer", true, false)
	if not anims.is_empty():
		_anim = anims[0]
	if ocultar_candado_propio:
		_ocultar_candado_propio()
	for objeto in contenido:
		if objeto:
			_capas[objeto] = objeto.collision_layer
			objeto.collision_layer = 0


func abrir() -> void:
	if abierto:
		return
	abierto = true
	# Suena un poco después de la clave del candado (clave_cofre), cuando la tapa empieza a subir
	get_tree().create_timer(0.5).timeout.connect(func() -> void: Sonidos.reproducir_3d("abrir_cofre", global_position))
	if _anim and _anim.has_animation(animacion):
		_anim.play(animacion)
		await _anim.animation_finished
	for objeto in contenido:
		if is_instance_valid(objeto) and _capas.has(objeto):
			objeto.collision_layer = _capas[objeto]
	se_abrio.emit()


## Encoge a cero los huesos del candado del modelo y quita sus pistas de la animación,
## para que no reaparezca ni se caiga al abrir.
func _ocultar_candado_propio() -> void:
	for esqueleto: Skeleton3D in find_children("*", "Skeleton3D", true, false):
		for i in esqueleto.get_bone_count():
			if esqueleto.get_bone_name(i).begins_with("LockAxis"):
				esqueleto.set_bone_pose_scale(i, Vector3.ONE * 0.0001)   # casi cero: evita una matriz degenerada
	if _anim and _anim.has_animation(animacion):
		var anim := _anim.get_animation(animacion)
		for t in range(anim.get_track_count() - 1, -1, -1):
			if String(anim.track_get_path(t)).contains("LockAxis"):
				anim.remove_track(t)
