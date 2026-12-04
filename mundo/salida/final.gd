class_name FinalSalida
extends Node3D


@export var puerta: Node3D
@onready var umbral: Area3D = $Umbral
@onready var meta: Area3D = $Meta

@export_group("Niebla")
@export var color_niebla: Color = Color(0.30, 0.33, 0.38)
@export_range(0.0, 1.5, 0.05) var claridad_fondo: float = 0.85
@export_range(0.0, 1.0, 0.005) var densidad_niebla: float = 0.12
@export_range(0.0, 10.0, 0.1, "suffix:s") var aparicion_niebla: float = 3.0

@export_group("No mires atrás")
@export_range(0.0, 5.0, 0.1, "suffix:s") var gracia: float = 1.5
@export_range(10.0, 90.0, 1.0, "suffix:°") var angulo_mirar: float = 55.0
@export var objetivo_afuera := "No mires atrás. Sigue el camino."

@export_group("Final bueno")
@export_multiline var epilogo := "Camila no miró atrás.\n\nCuando salió el sol, la casa seguía en silencio.\n\nNadie volvió a ver a la abuela Inés."
@export_file("*.tscn") var escena_menu := "res://ui/menu_principal/menu_principal.tscn"

const ESCENA_FANTASMA := preload("res://presencia/presencia.tscn")
const ESCENA_GAME_OVER := "res://ui/game_over/game_over.tscn"

var _jugador: CharacterBody3D
var _camara: Camera3D
var _afuera := false
var _terminado := false
var _gracia := 0.0
var _niebla_puesta := false
var _entorno: Environment    # se crea al cargar el nivel, no en main.tscn (el editor se veía oscuro)


func _ready() -> void:
	for zona in [umbral, meta]:
		zona.collision_layer = 0    # que el rayo de interacción no las detecte
	umbral.body_entered.connect(_on_umbral)
	_crear_entorno()
	if puerta and puerta.has_signal("se_abrio"):
		puerta.connect("se_abrio", _poner_niebla)    # la niebla entra apenas se abre la puerta
	meta.body_entered.connect(_on_meta)
	set_process(false)


func _on_umbral(body: Node3D) -> void:
	if _afuera or not body.has_node("Presencia"):
		return
	_afuera = true
	_jugador = body as CharacterBody3D
	_camara = _jugador.get_node("Head/Camera3D") as Camera3D
	_gracia = gracia

	(_jugador.get_node("Presencia") as Presencia).terminar_para_siempre()
	Sonidos.bucle_detener("ambiente_casa")
	Sonidos.bucle_detener("latido")
	Sonidos.bucle_ajustar("lluvia", -18.0)    # afuera la lluvia se oye más
	Pensamientos.fijar_objetivo(objetivo_afuera)
	_poner_niebla()
	set_process(true)


func _process(delta: float) -> void:
	if _terminado:
		return
	_gracia -= delta
	if _gracia <= 0.0 and _mirando_la_casa():
		_final_malo()


func _mirando_la_casa() -> bool:
	if puerta == null or _camara == null:
		return false
	var frente := -_camara.global_transform.basis.z
	var hacia := puerta.global_position + Vector3.UP * 1.2 - _camara.global_position
	frente.y = 0.0
	hacia.y = 0.0
	if frente.length() < 0.01 or hacia.length() < 0.01:
		return false
	return rad_to_deg(frente.angle_to(hacia)) <= angulo_mirar


# La niebla queda activada desde que carga el nivel, pero con densidad 0 (invisible):
# así sus shaders se compilan al cargar y no hay un tirón cuando aparece al final.
func _crear_entorno() -> void:
	_entorno = Environment.new()
	_entorno.background_mode = Environment.BG_COLOR
	_entorno.background_color = Color.BLACK
	_entorno.fog_enabled = true
	_entorno.fog_light_color = color_niebla
	_entorno.fog_density = 0.0
	var mundo := WorldEnvironment.new()
	mundo.name = "WorldEnvironment"
	mundo.environment = _entorno
	add_child(mundo)


func _poner_niebla() -> void:
	if _niebla_puesta or _entorno == null:
		return
	_niebla_puesta = true
	var tween := create_tween().set_parallel()
	tween.tween_property(_entorno, "fog_density", densidad_niebla, aparicion_niebla)
	tween.tween_property(_entorno, "background_color", color_niebla * claridad_fondo, aparicion_niebla)


# --- Final malo: miró atrás ---

func _final_malo() -> void:
	_terminado = true
	var fantasma := ESCENA_FANTASMA.instantiate() as Node3D
	get_parent().add_child(fantasma)
	_volver_visible(fantasma)
	var salida := puerta.global_position
	salida.y = _jugador.global_position.y - 0.75    
	fantasma.global_position = salida
	var hacia := _jugador.global_position - salida
	fantasma.global_rotation.y = atan2(hacia.x, hacia.z)  
	var anims := fantasma.find_children("*", "AnimationPlayer", true, false)
	if not anims.is_empty():
		(anims[0] as AnimationPlayer).play(&"Take 001")

	_jugador.forzar_mirada(fantasma)
	Sonidos.reproducir("grito")

	var destino := _jugador.global_position + (salida - _jugador.global_position).normalized() * 0.6
	destino.y = salida.y
	var tween := create_tween()
	tween.tween_interval(0.7)    # un instante para verla en la puerta
	tween.tween_property(fantasma, "global_position", destino, 0.35) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		Sonidos.detener_todo()
		get_tree().change_scene_to_file(ESCENA_GAME_OVER)
	)


func _volver_visible(fantasma: Node3D) -> void:
	for malla: MeshInstance3D in fantasma.find_children("*", "MeshInstance3D", true, false):
		if malla.mesh == null:
			continue
		for i in malla.mesh.get_surface_count():
			var base := malla.get_active_material(i) as BaseMaterial3D
			if base == null:
				continue
			var m := base.duplicate() as BaseMaterial3D
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			malla.set_surface_override_material(i, m)


# --- Final bueno: llegó sin mirar atrás ---

func _on_meta(body: Node3D) -> void:
	if not _afuera or _terminado or body != _jugador:
		return
	_terminado = true
	_jugador.controles_bloqueados = true
	Pensamientos.limpiar()

	var capa := CanvasLayer.new()
	capa.layer = 100
	add_child(capa)
	var negro := ColorRect.new()
	negro.color = Color(0, 0, 0, 0)
	negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(negro)
	var texto := Label.new()
	texto.text = epilogo
	texto.set_anchors_preset(Control.PRESET_FULL_RECT)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.add_theme_font_size_override("font_size", 28)
	texto.modulate.a = 0.0
	capa.add_child(texto)

	var tween := create_tween()
	tween.tween_property(negro, "color:a", 1.0, 2.5)
	tween.parallel().tween_method(func(v: float) -> void: Sonidos.bucle_ajustar("lluvia", v), -18.0, -40.0, 2.5)
	tween.tween_property(texto, "modulate:a", 1.0, 1.5)
	tween.tween_interval(6.0)
	tween.tween_property(texto, "modulate:a", 0.0, 1.5)
	tween.tween_callback(func() -> void:
		Sonidos.detener_todo()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file(escena_menu)
	)
