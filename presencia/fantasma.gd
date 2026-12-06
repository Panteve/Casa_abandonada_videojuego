class_name Fantasma
extends Node3D
## El modelo del fantasma (va en fantasma.tscn). No decide nada solo: quien lo crea
## (la presencia, una aparición o el final) le dice cuándo mostrarse, adónde mirar y cómo verse.

const ANIMACION := &"Take 001"

var _anim: AnimationPlayer
var _materiales: Array[BaseMaterial3D] = []


func _ready() -> void:
	var anims := find_children("*", "AnimationPlayer", true, false)
	if not anims.is_empty():
		_anim = anims[0] as AnimationPlayer


func mostrar(animacion: StringName = ANIMACION, en_bucle := true) -> void:
	show()
	if _anim and _anim.has_animation(animacion):
		if en_bucle:
			_anim.get_animation(animacion).loop_mode = Animation.LOOP_LINEAR
		_anim.play(animacion)


## Muestra una sola pose de la animación, quieta. Sin esto el modelo quedaría en pose de T.
func mostrar_pose(animacion: StringName, segundo: float) -> void:
	show()
	if _anim and _anim.has_animation(animacion):
		_anim.play(animacion)
		_anim.seek(segundo, true)
		_anim.pause()


func ocultar() -> void:
	hide()
	if _anim:
		_anim.stop()


func mirar_hacia(punto: Vector3) -> void:
	var dir := punto - global_position
	if Vector2(dir.x, dir.z).length() > 0.01:
		global_rotation.y = atan2(dir.x, dir.z)    # el modelo mira hacia +Z


#PROMPT: Necesito que el fantasma se vea en la oscuridad
## Cambia sus materiales para que se vea aunque no haya luz. Con transparencia,
## su opacidad se puede cambiar después con set_opacidad().
func hacer_visible_en_oscuridad(opacidad: float = 1.0, con_transparencia := true) -> void:
	_materiales.clear()
	for malla: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if malla.mesh == null:
			continue
		for i in malla.mesh.get_surface_count():
			var base := malla.get_active_material(i) as BaseMaterial3D
			if base == null:
				continue
			var m := base.duplicate() as BaseMaterial3D
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			if con_transparencia:
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color.a = opacidad
			malla.set_surface_override_material(i, m)
			_materiales.append(m)


func set_opacidad(valor: float) -> void:
	for m in _materiales:
		m.albedo_color.a = valor


func get_opacidad(por_defecto := 1.0) -> float:
	return _materiales[0].albedo_color.a if not _materiales.is_empty() else por_defecto
