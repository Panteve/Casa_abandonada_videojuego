@tool
class_name Aparicion
extends Node3D

const ESCENA_FANTASMA := preload("res://presencia/presencia.tscn")

@export_group("Disparo")
@export var origen: Node
@export var senal: StringName = &"se_abrio"
@export var zona: Area3D
@export_range(0.0, 5.0, 0.05, "suffix:s") var retraso: float = 0.8

@export_group("Aparición")
@export_range(0.2, 10.0, 0.1, "suffix:s") var duracion: float = 2.0
@export var esperar_a_que_se_vea := true
@export_range(0.0, 20.0, 0.5, "suffix:m") var distancia_minima: float = 4.0
@export_range(0.0, 1.0, 0.05) var opacidad: float = 0.75
@export var animacion: StringName = &"Take 001"
## Segundo de la animación en el que se congela la pose (el fantasma no se mueve).
@export_range(0.0, 10.0, 0.05, "suffix:s") var pose_congelada: float = 0.0
## Lo que tarda en aparecer y en desaparecer.
@export_range(0.0, 1.0, 0.01, "suffix:s") var aparecer_en: float = 0.15
@export_range(0.0, 1.0, 0.01, "suffix:s") var desaparecer_en: float = 0.1
## Mientras se muestra, si el jugador se acerca a esta distancia se esfuma de inmediato.
@export_range(0.0, 20.0, 0.5, "suffix:m") var distancia_desaparecer: float = 3.0
@export var sonido: StringName = &"susurro"

var _fantasma: Node3D
var _anim: AnimationPlayer
var _materiales: Array[BaseMaterial3D] = []
var _jugador: Node3D
var _camara: Camera3D
var _armada := false
var _usada := false
var _espera := 0.0
var _mostrando := false
var _tween: Tween


func _ready() -> void:
	_fantasma = ESCENA_FANTASMA.instantiate() as Node3D
	add_child(_fantasma)
	if Engine.is_editor_hint():
		return    # en el editor solo sirve de vista previa
	_preparar_materiales()
	_fantasma.hide()
	var anims := _fantasma.find_children("*", "AnimationPlayer", true, false)
	if not anims.is_empty():
		_anim = anims[0] as AnimationPlayer
	if origen and origen.has_signal(senal):
		origen.connect(senal, armar)
	if zona:
		zona.collision_layer = 0    # que el rayo de interacción no la detecte
		zona.body_entered.connect(_on_zona_entrada)
	_buscar_jugador.call_deferred()
	set_process(false)


func _buscar_jugador() -> void:
	var interactor := get_tree().get_first_node_in_group("interactor")
	if interactor:
		_jugador = interactor.get_parent() as Node3D
		_camara = _jugador.get_node_or_null("Head/Camera3D") as Camera3D


func _on_zona_entrada(body: Node3D) -> void:
	if body == _jugador:
		armar()


func armar() -> void:
	if _usada or _armada:
		return
	_armada = true
	_espera = retraso
	set_process(true)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _mostrando:
		var d := _jugador.global_position.distance_to(global_position)
		if d <= distancia_desaparecer:
			_desaparecer_ya()
		return
	if not _armada:
		return
	_espera -= delta
	if _espera > 0.0 or _jugador == null:
		return
	if not esperar_a_que_se_vea or _se_ve():
		_aparecer()


func _punto_cara() -> Vector3:
	return global_position + Vector3.UP * 1.4


func _se_ve() -> bool:
	if _camara == null:
		return true
	var cara := _punto_cara()
	var desde := _camara.global_position
	if desde.distance_to(cara) < distancia_minima:
		return false
	if not _camara.is_position_in_frustum(cara):
		return false
	# ¿Hay una pared en medio?
	var consulta := PhysicsRayQueryParameters3D.create(desde, cara)
	consulta.exclude = [_jugador.get_rid()]
	var choque := get_world_3d().direct_space_state.intersect_ray(consulta)
	return choque.is_empty()


func _aparecer() -> void:
	_armada = false
	_usada = true
	_mostrando = true    # sigue procesando para revisar si el jugador se acerca

	var hacia := _jugador.global_position - global_position
	if Vector2(hacia.x, hacia.z).length() > 0.01:
		_fantasma.global_rotation.y = atan2(hacia.x, hacia.z)    # el modelo mira hacia +Z
	_fijar_opacidad(0.0)
	_fantasma.show()
	if _anim and _anim.has_animation(animacion):
		# Se reproduce solo para tomar la pose y se congela: sin esto quedaría en pose de T.
		_anim.play(animacion)
		_anim.seek(pose_congelada, true)
		_anim.pause()
	if sonido != &"":
		Sonidos.reproducir_3d(sonido, _punto_cara(), -6.0)

	_tween = create_tween()
	_tween.tween_method(_fijar_opacidad, 0.0, opacidad, aparecer_en)
	_tween.tween_interval(duracion)
	_tween.tween_method(_fijar_opacidad, opacidad, 0.0, desaparecer_en)
	_tween.tween_callback(_terminar)


## El jugador se acercó: se corta la espera y se esfuma ya.
func _desaparecer_ya() -> void:
	_mostrando = false
	if _tween:
		_tween.kill()
	var actual := _materiales[0].albedo_color.a if not _materiales.is_empty() else opacidad
	_tween = create_tween()
	_tween.tween_method(_fijar_opacidad, actual, 0.0, desaparecer_en)
	_tween.tween_callback(_terminar)


func _terminar() -> void:
	_mostrando = false
	set_process(false)
	_fantasma.hide()
	if _anim:
		_anim.stop()


func _fijar_opacidad(valor: float) -> void:
	for m in _materiales:
		m.albedo_color.a = valor

func _preparar_materiales() -> void:
	for malla: MeshInstance3D in _fantasma.find_children("*", "MeshInstance3D", true, false):
		if malla.mesh == null:
			continue
		for i in malla.mesh.get_surface_count():
			var base := malla.get_active_material(i) as BaseMaterial3D
			if base == null:
				continue
			var m := base.duplicate() as BaseMaterial3D
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			malla.set_surface_override_material(i, m)
			_materiales.append(m)
