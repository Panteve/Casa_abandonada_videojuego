class_name Destello
extends Node3D
## Hace que el objeto padre brille suave y despacio para que se encuentre en la oscuridad.
## Solo brilla cerca del jugador y brilla más con la linterna apagada.

@export var color: Color = Color(1.0, 0.85, 0.6)
@export_range(0.0, 4.0, 0.05) var intensidad_maxima: float = 1.6
@export_range(0.0, 4.0, 0.05) var intensidad_minima: float = 0.5
@export_range(0.5, 10.0, 0.1, "suffix:s") var periodo: float = 2.5
@export_range(1.0, 20.0, 0.5, "suffix:m") var distancia_maxima: float = 6.0
## Cuánto brilla con la linterna encendida, comparado con apagada (0 = nada, 1 = igual).
@export_range(0.0, 1.0, 0.05) var con_linterna: float = 0.5
## Oscurece el color del papel para que la linterna no lo deje blanco (1 = color original).
@export_range(0.1, 1.0, 0.05) var reflejo_luz: float = 0.55

@export_group("Contorno")
@export var contorno := true
@export var color_contorno: Color = Color(1.0, 0.82, 0.35)
## Ancho del borde, en proporción del objeto (0.04 = 4 %).
@export_range(0.01, 0.2, 0.005) var grosor_contorno: float = 0.07
## Qué tan visible queda el borde en el punto más bajo del pulso (1 = no pulsa).
@export_range(0.0, 1.0, 0.05) var contorno_minimo: float = 0.6

var _materiales: Array[BaseMaterial3D] = []
var _contornos: Array[ShaderMaterial] = []
var _malla: MeshInstance3D    # para medir la distancia desde donde se ve el objeto
var _jugador: Node3D
var _luz: LuzJugador
var _tiempo := 0.0


func _ready() -> void:
	_tiempo = randf() * periodo    # para que no pulsen todas al mismo tiempo
	_preparar_materiales.call_deferred()


func _preparar_materiales() -> void:
	var padre := get_parent()
	for malla: MeshInstance3D in padre.find_children("*", "MeshInstance3D", true, false):
		if malla.mesh == null:
			continue
		# Si la malla usa material_override (como los fragmentos del retrato), ese es el que se ve.
		if malla.material_override is BaseMaterial3D:
			malla.material_override = _preparar(malla.material_override)
		else:
			for i in malla.mesh.get_surface_count():
				var base := malla.get_active_material(i) as BaseMaterial3D
				if base == null:
					continue
				malla.set_surface_override_material(i, _preparar(base))
		if contorno:
			malla.material_overlay = _crear_contorno()
		if _malla == null:
			_malla = malla

	_luz = get_tree().get_first_node_in_group("linterna") as LuzJugador
	if _luz:
		_jugador = _luz.owner as Node3D


func _preparar(base: BaseMaterial3D) -> BaseMaterial3D:
	var m := base.duplicate() as BaseMaterial3D
	m.emission_enabled = true
	m.emission = color
	m.emission_texture = base.albedo_texture
	m.emission_energy_multiplier = 0.0
	m.roughness = 1.0                       # mate: que la linterna no saque reflejo blanco
	m.metallic_specular = 0.1
	m.albedo_color = Color(m.albedo_color * reflejo_luz, m.albedo_color.a)
	_materiales.append(m)
	return m


func _process(delta: float) -> void:
	if _materiales.is_empty():
		return
	_tiempo += delta

	var pulso := 0.5 + 0.5 * sin(_tiempo * TAU / periodo)
	var energia := lerpf(intensidad_minima, intensidad_maxima, pulso)

	# Cerca (hasta la mitad de distancia_maxima) se ve completo; de ahí se desvanece.
	var cerca := 1.0
	if _jugador:
		var centro := _malla.global_transform * _malla.get_aabb().get_center()
		var d := centro.distance_to(_jugador.global_position)
		cerca = clampf((distancia_maxima - d) / (distancia_maxima * 0.5), 0.0, 1.0)
	energia *= cerca
	if _luz and _luz.encendida:
		energia *= con_linterna

	for m in _materiales:
		m.emission_energy_multiplier = energia
	# El contorno sigue el pulso y la distancia, pero no le afecta la linterna.
	var alfa := lerpf(contorno_minimo, 1.0, pulso) * cerca
	for c in _contornos:
		c.set_shader_parameter("alfa", alfa)


func _crear_contorno() -> ShaderMaterial:
	var c := ShaderMaterial.new()
	c.shader = preload("res://sistemas/interaccion/contorno_uv.gdshader")
	c.set_shader_parameter("color", color_contorno)
	c.set_shader_parameter("grosor", grosor_contorno)
	_contornos.append(c)
	return c
