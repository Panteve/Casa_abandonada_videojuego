class_name Resaltado
extends Node3D


@export var color: Color = Color(1.0, 0.9, 0.7)
@export_range(0.002, 0.05, 0.001, "suffix:m") var grosor: float = 0.012

@export_group("Aviso de cerca")
@export_range(0.0, 10.0, 0.1, "suffix:m") var distancia_aviso: float = 3.5
@export_range(0.0, 1.0, 0.05) var alfa_aviso: float = 0.35
@export_range(0.5, 10.0, 0.1, "suffix:s") var periodo: float = 2.5
## Punto más bajo del pulso (0 = desaparece del todo entre pulsos).
@export_range(0.0, 1.0, 0.05) var pulso_minimo: float = 0.0
## Desde esta distancia el borde mantiene su ancho en pantalla. 0 = grosor fijo en metros.
@export_range(0.0, 10.0, 0.1, "suffix:m") var grosor_fijo_desde: float = 0.0

@export_group("Al apuntarle")
@export_range(0.0, 1.0, 0.05) var alfa_apuntado: float = 0.9
@export_range(0.01, 1.0, 0.01, "suffix:s") var suavizado: float = 0.12

@export_group("")
@export var senal_apagar: StringName = &""
## Si se llena, solo se contornean las mallas dentro de este nodo (ej. el marco del cuadro
## sin los fragmentos). Vacío = todas las mallas del mueble.
@export var solo_en: NodePath

const SHADER := preload("res://sistemas/interaccion/contorno_mueble.gdshader")

var _materiales: Array[ShaderMaterial] = []
var _mallas: Array[MeshInstance3D] = []
var _jugador: Node3D
var _apuntado := false
var _apagado := false
var _alfa := 0.0
var _tiempo := 0.0


func _ready() -> void:
	_tiempo = randf() * periodo
	var mueble := get_parent()
	if senal_apagar != &"" and mueble.has_signal(senal_apagar):
		mueble.connect(senal_apagar, apagar)
	_preparar.call_deferred()


func _preparar() -> void:
	var mueble := get_parent()
	var raiz: Node = get_node_or_null(solo_en) if not solo_en.is_empty() else mueble
	if raiz == null:
		raiz = mueble
	for malla: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		# No pisar el brillo de objetos sueltos (notas, pilas...) que ya tienen su propio Destello.
		if malla.mesh == null or malla.material_overlay != null or _dentro_de_destello(malla, mueble):
			continue
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("color", color)
		m.set_shader_parameter("grosor", grosor)
		m.set_shader_parameter("alfa", 0.0)
		m.set_shader_parameter("distancia_ref", grosor_fijo_desde)
		malla.material_overlay = m
		_materiales.append(m)
		_mallas.append(malla)

	var interactor := get_tree().get_first_node_in_group("interactor") as Interactor
	if interactor:
		_jugador = interactor.get_parent() as Node3D
		interactor.objetivo_cambio.connect(_on_objetivo_cambio)


func _dentro_de_destello(nodo: Node, tope: Node) -> bool:
	var n := nodo
	while n != null and n != tope:
		for hijo in n.get_children():
			if hijo is Destello:
				return true
		n = n.get_parent()
	return false


func _on_objetivo_cambio(objetivo: Object) -> void:
	var nodo := objetivo as Node
	_apuntado = nodo != null and (nodo == get_parent() or get_parent().is_ancestor_of(nodo))


func apagar() -> void:
	_apagado = true


func _process(delta: float) -> void:
	if _materiales.is_empty():
		return
	_tiempo += delta

	var meta := 0.0
	if not _apagado:
		if _apuntado:
			meta = alfa_apuntado
		elif distancia_aviso > 0.0 and _jugador:
			var d := _centro().distance_to(_jugador.global_position)
			var cerca := clampf((distancia_aviso - d) / (distancia_aviso * 0.4), 0.0, 1.0)
			var pulso := lerpf(pulso_minimo, 1.0, 0.5 + 0.5 * sin(_tiempo * TAU / periodo))
			meta = alfa_aviso * pulso * cerca

	_alfa = lerpf(_alfa, meta, 1.0 - exp(-delta / suavizado))
	for m in _materiales:
		m.set_shader_parameter("alfa", _alfa)
	if _apagado and _alfa < 0.005:
		for i in _mallas.size():
			if is_instance_valid(_mallas[i]) and _mallas[i].material_overlay == _materiales[i]:
				_mallas[i].material_overlay = null
		_materiales.clear()
		set_process(false)


func _centro() -> Vector3:
	var malla := _mallas[0]
	return malla.global_transform * malla.get_aabb().get_center()
