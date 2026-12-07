@tool
class_name Aparicion
extends Node3D

const ESCENA_FANTASMA := preload("res://presencia/fantasma.tscn")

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
@export_range(0.0, 20.0, 0.5, "suffix:m") var distancia_desaparecer: float = 3.5
@export var sonido: StringName = &"susurro"

@export_group("Embestida")
## Si el jugador se acerca, en vez de esfumarse sale disparada hacia él (sin hacerle nada) y desaparece.
@export var embestir := true
## Velocidad de la embestida.
@export_range(2.0, 40.0, 0.5, "suffix:m/s") var velocidad_embestida: float = 14.0
## A qué distancia de la cámara se detiene antes de esfumarse.
@export_range(0.2, 3.0, 0.05, "suffix:m") var distancia_final: float = 0.7
## Sonido del catálogo que suena al salir disparada (vacío = usa `sonido`).
@export var sonido_embestida: StringName = &""
@export var volumen_embestida := 0.0

var _fantasma: Fantasma
var _jugador: Node3D
var _camara: Camera3D
var _armada := false
var _usada := false
var _espera := 0.0
var _mostrando := false
var _tween: Tween
var _embistiendo := false


func _ready() -> void:
	var modelo := ESCENA_FANTASMA.instantiate() as Node3D
	add_child(modelo)
	if Engine.is_editor_hint():
		return    # en el editor solo sirve de vista previa
	_fantasma = modelo as Fantasma
	_fantasma.hacer_visible_en_oscuridad(opacidad)
	_fantasma.hide()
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
			if embestir:
				_embestir()
			else:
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

	_fantasma.mirar_hacia(_jugador.global_position)
	_fantasma.set_opacidad(0.0)
	_fantasma.mostrar_pose(animacion, pose_congelada)
	if sonido != &"" and not embestir:    # con embestida el sonido suena al salir disparada
		Sonidos.reproducir_3d(sonido, _punto_cara(), -6.0)

	_tween = create_tween()
	_tween.tween_method(_fijar_opacidad, 0.0, opacidad, aparecer_en)
	_tween.tween_interval(duracion)
	_tween.tween_method(_fijar_opacidad, opacidad, 0.0, desaparecer_en)
	_tween.tween_callback(_terminar)


## El jugador se acercó: la presencia sale disparada hacia su cara, se detiene y se esfuma.
func _embestir() -> void:
	_mostrando = false
	_embistiendo = true
	if _tween:
		_tween.kill()
	var nombre := sonido_embestida if sonido_embestida != &"" else sonido
	if nombre != &"":
		Sonidos.reproducir(nombre, volumen_embestida)

	# Destino: frente a la cámara, a la altura del suelo donde apareció (el modelo nace en los pies).
	var objetivo := _camara.global_position if _camara else _jugador.global_position
	var hacia := global_position - objetivo
	hacia.y = 0.0
	var dir := hacia.normalized() if hacia.length() > 0.01 else Vector3.BACK
	var destino := objetivo + dir * distancia_final
	destino.y = global_position.y
	_fantasma.mirar_hacia(objetivo)
	var duracion_embestida := maxf(0.15, _fantasma.global_position.distance_to(destino) / velocidad_embestida)

	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_fantasma, "global_position", destino, duracion_embestida) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_method(_fijar_opacidad, _fantasma.get_opacidad(opacidad), 1.0, duracion_embestida * 0.6)
	_tween.chain().tween_interval(0.12)
	_tween.tween_method(_fijar_opacidad, 1.0, 0.0, 0.18)
	_tween.tween_callback(_terminar)


## El jugador se acercó: se corta la espera y se esfuma ya.
func _desaparecer_ya() -> void:
	_mostrando = false
	if _tween:
		_tween.kill()
	var actual := _fantasma.get_opacidad(opacidad)
	_tween = create_tween()
	_tween.tween_method(_fijar_opacidad, actual, 0.0, desaparecer_en)
	_tween.tween_callback(_terminar)


func _terminar() -> void:
	_mostrando = false
	_embistiendo = false
	_fantasma.position = Vector3.ZERO    # vuelve a su sitio por si hay que repetirla
	set_process(false)
	_fantasma.ocultar()


func _fijar_opacidad(valor: float) -> void:
	_fantasma.set_opacidad(valor)
