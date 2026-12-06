class_name SustoLuzSonido
extends Node3D
## Susto de un solo uso: cuando `origen` emite `senal`, se prende una luz que titila (por
## ejemplo, la pantalla de una máquina vieja que se enciende sola) y suena un sonido 3D aquí.
## La luz es un hijo Light3D de este nodo; ya existe en la escena y empieza con energía 0.

@export var origen: Node
@export var senal: StringName = &"recogido"
## Espera desde la señal hasta que pasa el susto.
@export_range(0.0, 10.0, 0.1, "suffix:s") var retraso: float = 0.6

@export_group("Luz")
@export var luz: Light3D
@export_range(0.0, 16.0, 0.1) var energia: float = 2.0
## Qué tanto titila (0 = fija, 1 = mucho).
@export_range(0.0, 1.0, 0.05) var titileo: float = 0.4

@export_group("Pantalla")
## Malla que se ilumina sola junto con la luz (por ejemplo, la pantalla de la arcade).
## Es una ruta para poder apuntar a una malla dentro de un modelo importado.
@export var pantalla: NodePath
@export var color_pantalla: Color = Color(0.35, 0.85, 1.0)
@export_range(0.0, 16.0, 0.1) var brillo_pantalla: float = 2.5

@export_group("Sonido")
## Sonido del catálogo de Sonidos (vacío = ninguno).
@export var sonido: StringName = &"arcade"
@export var volumen := 0.0

var _usado := false
var _tiempo := 0.0
var _material_pantalla: StandardMaterial3D


func _ready() -> void:
	# Todo existe desde que carga el nivel, "apagado" con energía 0: así Godot compila sus
	# shaders al cargar y no hay tirón cuando se prende. Prender = solo subir la energía.
	if luz:
		luz.visible = true
		luz.light_energy = 0.0
	var malla := get_node_or_null(pantalla) as GeometryInstance3D
	if malla:
		_material_pantalla = StandardMaterial3D.new()
		_material_pantalla.albedo_color = Color.BLACK
		_material_pantalla.emission_enabled = true
		_material_pantalla.emission = color_pantalla
		_material_pantalla.emission_energy_multiplier = 0.0
		malla.material_override = _material_pantalla
	set_process(false)
	if origen and origen.has_signal(senal):
		origen.connect(senal, func(_a = null, _b = null, _c = null) -> void: _disparar())
	else:
		push_warning("SustoLuzSonido '%s': falta el origen o la señal." % name)


func _disparar() -> void:
	if _usado:
		return
	_usado = true
	await get_tree().create_timer(retraso, false).timeout
	if not is_inside_tree():
		return
	if sonido != &"":
		Sonidos.reproducir_3d(sonido, global_position, volumen)
	set_process(luz != null or _material_pantalla != null)


func _process(delta: float) -> void:
	_tiempo += delta
	# Titileo irregular, como una pantalla vieja.
	var ruido := sin(_tiempo * 23.0) * sin(_tiempo * 7.1) + sin(_tiempo * 51.0) * 0.3
	var factor := clampf(1.0 + ruido * titileo, 0.05, 2.0)
	if luz:
		luz.light_energy = energia * factor
	if _material_pantalla:
		_material_pantalla.emission_energy_multiplier = brillo_pantalla * factor
