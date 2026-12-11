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
## Volumen (dB) de los pasos en el pasto, afuera de la casa.
@export_range(-30.0, 10.0, 0.5, "suffix:dB") var volumen_pasos_pasto: float = -3.0

@export_group("Final malo")
## Segundos que ella se queda quieta en la puerta, en silencio, antes de que la casa te arrastre.
@export_range(0.2, 5.0, 0.1, "suffix:s") var quieta_en_puerta: float = 1.6
## La casa la jala a tirones: cuántos. Cada uno es más fuerte y más largo que el anterior.
@export_range(1, 8) var tirones: int = 4
## Duración de un tirón (el primero dura esto; el último, un poco menos: va más rápido).
@export_range(0.1, 1.0, 0.01, "suffix:s") var duracion_tiron: float = 0.32
## Pausa entre tirones, en la que Camila se frena e intenta echarse para atrás.
@export_range(0.0, 1.5, 0.05, "suffix:s") var pausa_resistencia: float = 0.5
## Cuánto retrocede al resistirse en cada pausa.
@export_range(0.0, 0.5, 0.01, "suffix:m") var retroceso_resistencia: float = 0.12
## Cuánto baja la cabeza con cada tirón (como si se fuera de bruces).
@export_range(0.0, 0.5, 0.01, "suffix:m") var caida_cabeza: float = 0.15
## A qué distancia de ella queda Camila al final (muy cerca = la ve desde abajo, entre los brazos).
@export_range(0.5, 4.0, 0.05, "suffix:m") var distancia_final: float = 1.7
## Segundos cara a cara con ella antes del portazo.
@export_range(0.0, 3.0, 0.05, "suffix:s") var cara_a_cara: float = 0.6
## Cuántos grados se abre el FOV mientras la arrastra (efecto vértigo).
@export_range(0.0, 60.0, 1.0, "suffix:°") var vertigo: float = 30.0
## Inclinación de la cabeza al final del arrastre.
@export_range(0.0, 30.0, 1.0, "suffix:°") var inclinacion: float = 14.0
## Segundos en negro y en silencio después del portazo.
@export_range(0.0, 5.0, 0.1, "suffix:s") var negro_final: float = 1.8
## Cuánto se mete hacia la casa desde el centro del marco (para que se vea dentro, en la oscuridad).
@export_range(0.0, 3.0, 0.05, "suffix:m") var adentro_de_la_puerta: float = 0.15
## Altura de la presencia respecto a los pies del jugador (más negativo = más abajo).
@export_range(-2.0, 1.0, 0.05, "suffix:m") var altura_en_puerta: float = -0.95
## Sube (o baja) el punto al que mira Camila sobre la cara de ella.
@export_range(-0.5, 0.5, 0.01, "suffix:m") var ajuste_mirada: float = 0.12
## Qué tan rápido la cámara sigue la cara durante el arrastre (más alto = no se queda atrás).
@export_range(1.0, 60.0, 1.0) var rapidez_mirada: float = 25.0
@export_file("*.tscn") var escena_final_malo := "res://ui/menus/final_malo/final_malo.tscn"

@export_group("Final bueno")
@export_file("*.tscn") var escena_epilogo := "res://ui/narrativa/epilogo/epilogo.tscn"
## Sol bajo de amanecer al fondo del camino, entre la niebla: le dice al jugador hacia dónde ir.
@export var posicion_luz_salida := Vector3(-30.0, 8.0, -6.0)
@export var color_luz_salida: Color = Color(1.0, 0.78, 0.5)
@export_range(0.0, 8.0, 0.1) var energia_luz_salida: float = 1.5
@export_range(0.5, 20.0, 0.1, "suffix:m") var tamano_resplandor: float = 8.0
## Al llegar: segundos quieta, oyendo cómo la casa se cierra detrás de ella.
@export_range(0.0, 5.0, 0.1, "suffix:s") var escuchar_la_casa: float = 2.2
## Fundido a un gris claro (amanecer) y luego a negro antes del epílogo.
@export var color_amanecer: Color = Color(0.86, 0.87, 0.9)
@export_range(0.5, 8.0, 0.1, "suffix:s") var fundido_amanecer: float = 3.5
## Qué tan despacio levanta la mirada hacia el sol mientras amanece (más bajo = más lento).
@export_range(0.2, 10.0, 0.1) var rapidez_mirar_sol: float = 1.2

@export_group("Pruebas")
## Solo en el editor (o en exportaciones de depuración): la tecla L lleva a Camila junto a la
## puerta principal, ya abierta, para probar los finales sin jugar todo. En la versión final no hace nada.
@export var atajo_activo := true
@export var atajo_posicion := Vector3(1.2, 0.9, -7.0)

const ESCENA_FANTASMA := preload("res://presencia/fantasma.tscn")

var _jugador: CharacterBody3D
var _camara: Camera3D
var _afuera := false
var _terminado := false
var _gracia := 0.0
var _niebla_puesta := false
var _centro_puerta := Vector3.ZERO    # centro del hueco (el nodo de la puerta está en la bisagra)
var _hacia_adentro := Vector3.ZERO    # perpendicular a la pared, apuntando hacia la casa
var _centro_sol: Node3D    # punto vacío en el centro del sol, para que Camila lo mire
var _entorno: Environment    # se crea al cargar el nivel, no en main.tscn (el editor se veía oscuro)


func _ready() -> void:
	for zona in [umbral, meta]:
		zona.collision_layer = 0    # que el rayo de interacción no las detecte
	umbral.body_entered.connect(_on_umbral)
	_crear_entorno()
	_crear_luz_salida()
	if puerta and puerta.has_signal("se_abrio"):
		puerta.connect("se_abrio", _poner_niebla)    # la niebla entra apenas se abre la puerta
	meta.body_entered.connect(_on_meta)
	_centro_puerta = _medir_centro_puerta()
	_hacia_adentro = _medir_hacia_adentro()
	set_process(false)


## Dirección perpendicular a la puerta cerrada (su eje Z), del lado contrario al umbral de afuera.
func _medir_hacia_adentro() -> Vector3:
	if puerta == null:
		return Vector3.ZERO
	var normal := puerta.global_basis.z
	normal.y = 0.0
	normal = normal.normalized()
	if normal.dot(_centro_puerta - umbral.global_position) < 0.0:
		normal = -normal
	return normal


## Centro del hueco de la puerta, medido con la puerta todavía cerrada.
func _medir_centro_puerta() -> Vector3:
	if puerta == null:
		return Vector3.ZERO
	var caja := AABB()
	var primera := true
	for malla: MeshInstance3D in puerta.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = malla.global_transform * malla.get_aabb()
		caja = b if primera else caja.merge(b)
		primera = false
	return puerta.global_position if primera else caja.get_center()


func _unhandled_key_input(event: InputEvent) -> void:
	if not atajo_activo or not OS.is_debug_build() or _afuera:
		return
	var tecla := event as InputEventKey
	if tecla and tecla.pressed and not tecla.echo and tecla.physical_keycode == KEY_L:
		_atajo_al_final()
		get_viewport().set_input_as_handled()


## Atajo de pruebas: deja a Camila adentro, mirando la puerta principal abierta.
func _atajo_al_final() -> void:
	var jugador := get_tree().get_first_node_in_group("jugador") as CharacterBody3D
	if jugador == null:
		return
	jugador.velocity = Vector3.ZERO
	jugador.global_position = atajo_posicion
	if puerta:
		var hacia := _centro_puerta - atajo_posicion
		jugador.global_rotation = Vector3(0.0, atan2(-hacia.x, -hacia.z), 0.0)    # el jugador mira hacia -Z
		if puerta.has_method("abrir"):
			puerta.call("abrir")
	var cabeza := jugador.get_node_or_null("Head") as Node3D
	if cabeza:
		cabeza.rotation.x = 0.0
	Pensamientos.fijar_objetivo("[Prueba] Sal por la puerta principal.")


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
	var pasos := _jugador.get_node_or_null("Pasos") as PasosJugador
	if pasos:
		pasos.cambiar_sonido(Sonidos.obtener("pasos_pasto"), volumen_pasos_pasto)    # afuera se pisa pasto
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
	var hacia := _centro_puerta + Vector3.UP * 1.2 - _camara.global_position
	frente.y = 0.0
	hacia.y = 0.0
	if frente.length() < 0.01 or hacia.length() < 0.01:
		return false
	return rad_to_deg(frente.angle_to(hacia)) <= angulo_mirar


# La niebla queda activada desde que carga el nivel, pero con densidad 0 (invisible):
# así sus shaders se compilan al cargar y no hay un tirón cuando aparece al final.
# Un sol bajo de amanecer al fondo del camino: luz cálida y un resplandor grande y suave.
# El resplandor no lo tapa la niebla del todo, para que se vea desde la puerta.
func _crear_luz_salida() -> void:
	var luz := OmniLight3D.new()
	luz.name = "LuzSalida"
	luz.light_color = color_luz_salida
	luz.light_energy = energia_luz_salida
	luz.omni_range = 22.0    # alta, como un sol: alcanza a aclarar el camino
	luz.shadow_enabled = false
	add_child(luz)
	luz.position = posicion_luz_salida
	# Sin mallas: así la mirada forzada apunta justo a su centro (no al borde del resplandor)
	_centro_sol = Node3D.new()
	_centro_sol.name = "CentroSol"
	add_child(_centro_sol)
	_centro_sol.position = posicion_luz_salida

	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 color : source_color = vec4(1.0, 0.8, 0.5, 1.0);
uniform float intensidad = 0.55;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1],
			INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = color.rgb;
	ALPHA = clamp(exp(-r * r * 5.0) * intensidad, 0.0, 1.0);
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("color", color_luz_salida)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * tamano_resplandor
	var resplandor := MeshInstance3D.new()
	resplandor.name = "Resplandor"
	resplandor.mesh = quad
	resplandor.material_override = material
	resplandor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	luz.add_child(resplandor)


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
# No es un screamer: ella se queda quieta en la puerta, todo se calla y la casa arrastra a
# Camila de vuelta hacia adentro. Portazo, negro y pantalla de final malo.

func _final_malo() -> void:
	_terminado = true
	_jugador.controles_bloqueados = true
	_jugador.set_physics_process(false)    # el arrastre mueve al jugador; que la física no pelee
	_jugador.velocity = Vector3.ZERO
	var pasos := _jugador.get_node_or_null("Pasos") as PasosJugador
	if pasos:
		pasos.set_physics_process(false)    # sin esto, con la velocidad congelada seguía "caminando"
		pasos.stop()
	Pensamientos.limpiar()
	_ocultar_hud()    # como en la intro: solo la escena, sin interfaz

	# 1. Silencio de golpe: se corta la lluvia y solo queda el latido
	Sonidos.detener_todo()
	Sonidos.bucle_iniciar("latido", -6.0)
	Sonidos.bucle_iniciar("respiracion", 0.0)    # la ve y se le corta el aire
	Sonidos.bucle_ajustar("respiracion", 0.0, 1.05)

	# 2. Ella está en la puerta, quieta, mirándola
	var fantasma := ESCENA_FANTASMA.instantiate() as Fantasma
	get_parent().add_child(fantasma)
	fantasma.hacer_visible_en_oscuridad(1.0, false)    # opaca: aquí ya no es una sombra
	# En el centro del marco, un poco hacia adentro, derecho (perpendicular a la pared)
	var en_puerta := _centro_puerta + _hacia_adentro * adentro_de_la_puerta
	en_puerta.y = _jugador.global_position.y + altura_en_puerta
	fantasma.global_position = en_puerta
	fantasma.mirar_hacia(_jugador.global_position)
	fantasma.mostrar_pose(Fantasma.ANIMACION, 0.0)    # sin moverse
	var vista := _jugador.get_node_or_null("Vista") as VistaJugador
	if vista:
		vista.ajuste_altura_ojos += ajuste_mirada
		vista.rapidez_giro_forzado = rapidez_mirada
	_jugador.forzar_mirada(fantasma)

	var camara := _camara as Camera3D
	camara.set_physics_process(false)    # efectos_camara.gd no debe tocar el FOV durante el arrastre

	var tween := create_tween()
	tween.tween_interval(quieta_en_puerta)

	# 3. La casa la jala hacia ella a tirones. Cada tirón: el cuerpo se va de golpe, la cabeza
	#    cae y se ladea, los pies raspan el pasto. Entre tirones se frena y trata de echarse
	#    atrás. Cada tirón es más fuerte que el anterior; el último la deja frente a ella.
	var desde := _jugador.global_position
	var hasta := en_puerta - _hacia_adentro * distancia_final    # de frente, centrada en el marco
	hasta.y = desde.y
	var recorrido := hasta - desde
	var cam_base := camara.position
	var fov_base := camara.fov
	tween.tween_callback(func() -> void: Sonidos.bucle_ajustar("latido", -2.0, 1.5))
	for i in tirones:
		var fuerza := float(i + 1) / tirones                  # 0..1: cada tirón más fuerte
		var punto := desde + recorrido * pow(fuerza, 1.3)     # los últimos recorren más
		var dur := duracion_tiron * lerpf(1.0, 0.65, fuerza)
		var lado := 1.0 if i % 2 == 0 else -1.0               # la cabeza se ladea a un lado y al otro
		var ladeo := deg_to_rad(inclinacion) * lerpf(0.4, 1.0, fuerza) * lado
		var ultimo := i == tirones - 1
		# En el último la cabeza vuelve a su altura: queda de frente a la cara, no mirando hacia arriba
		var altura_cabeza := cam_base.y if ultimo else cam_base.y - caida_cabeza * lerpf(0.5, 1.0, fuerza)
		if ultimo:
			ladeo *= 0.5

		# El tirón
		tween.tween_callback(func() -> void:
			Sonidos.bucle_iniciar(_sonido_arrastre(), 0.0)
			Sonidos.bucle_ajustar(_sonido_arrastre(), 0.0, 1.0 if Sonidos.existe("arrastre") else 1.7)
			# cada tirón la respiración es más fuerte (el tono casi no cambia: más rápido suena a ardilla)
			Sonidos.bucle_ajustar("respiracion", 2.0 + 6.0 * fuerza, 1.05 + 0.05 * fuerza)
		)
		tween.tween_property(_jugador, "global_position", punto, dur) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(camara, "position:y", altura_cabeza, dur * 0.6) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(camara, "rotation:z", ladeo, dur) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(camara, "fov", fov_base + vertigo * fuerza, dur)

		if ultimo:
			break    # el último no se frena: la deja frente a ella
		# La resistencia: se frena, retrocede un poco y endereza la cabeza
		var atras := punto - recorrido.normalized() * retroceso_resistencia
		var pausa := pausa_resistencia * lerpf(1.0, 0.5, fuerza)    # cada vez aguanta menos
		tween.tween_callback(func() -> void: Sonidos.bucle_detener(_sonido_arrastre()))
		tween.tween_property(_jugador, "global_position", atras, pausa) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.parallel().tween_property(camara, "position:y", cam_base.y - caida_cabeza * 0.3 * fuerza, pausa) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.parallel().tween_property(camara, "rotation:z", ladeo * 0.35, pausa) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Un instante cara a cara, en silencio
	tween.tween_callback(func() -> void: Sonidos.bucle_detener(_sonido_arrastre()))
	tween.tween_interval(cara_a_cara)

	# 4. Portazo y negro instantáneo (sin fundido)
	tween.tween_callback(func() -> void:
		Sonidos.detener_todo()
		Sonidos.reproducir("portazo" if Sonidos.existe("portazo") else "madera", 8.0)
		_negro_instantaneo()
	)
	tween.tween_interval(negro_final)
	tween.tween_callback(func() -> void:
		Sonidos.detener_todo()
		get_tree().change_scene_to_file(escena_final_malo)
	)


## El sonido de los pies arrastrados: "arrastre" si existe el archivo; si no, los pasos en pasto acelerados.
func _sonido_arrastre() -> String:
	return "arrastre" if Sonidos.existe("arrastre") else "pasos_pasto"


## Esconde la interfaz del jugador (inventario, batería y mira) para las escenas finales.
func _ocultar_hud() -> void:
	for nombre in ["InventarioUI", "BateriaHUD", "Mira"]:
		var capa := _jugador.get_node_or_null(nombre) as CanvasLayer
		if capa:
			capa.set_process(false)    # la mira se vuelve a mostrar sola cada cuadro
			capa.hide()


func _negro_instantaneo() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 100
	add_child(capa)
	var negro := ColorRect.new()
	negro.color = Color.BLACK
	negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(negro)


# --- Final bueno: llegó sin mirar atrás ---

func _on_meta(body: Node3D) -> void:
	if not _afuera or _terminado or body != _jugador:
		return
	_terminado = true
	_jugador.controles_bloqueados = true
	Pensamientos.limpiar()
	_ocultar_hud()

	var capa := CanvasLayer.new()
	capa.layer = 100
	add_child(capa)
	var velo := ColorRect.new()
	velo.color = Color(color_amanecer, 0.0)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(velo)

	var tween := create_tween()
	# 1. Se detiene. La lluvia baja y, a lo lejos, detrás de ella, la casa se cierra sola:
	#    Inés se quedó adentro conteniéndola. No se ve, solo se oye.
	tween.tween_method(func(v: float) -> void: Sonidos.bucle_ajustar("lluvia", v), -18.0, -26.0, 1.0)
	tween.tween_callback(func() -> void:
		var donde := _centro_puerta if puerta else _jugador.global_position
		Sonidos.reproducir_3d("portazo" if Sonidos.existe("portazo") else "madera", donde, 12.0)
	)
	# En cuanto se cierra la puerta, levanta la mirada hacia el sol
	tween.tween_callback(func() -> void:
		var vista := _jugador.get_node_or_null("Vista") as VistaJugador
		if vista and _centro_sol:
			vista.ajuste_altura_ojos = 0.0
			vista.rapidez_giro_forzado = rapidez_mirar_sol
			_jugador.forzar_mirada(_centro_sol)
	)
	tween.tween_interval(escuchar_la_casa)

	# 2. Amanece: fundido a gris claro mientras la lluvia se apaga del todo
	tween.tween_property(velo, "color:a", 1.0, fundido_amanecer) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_method(func(v: float) -> void: Sonidos.bucle_ajustar("lluvia", v), -26.0, -45.0, fundido_amanecer)
	tween.tween_interval(0.8)

	# 3. Al negro del epílogo, sin corte brusco
	tween.tween_property(velo, "color", Color.BLACK, 1.5)
	tween.tween_callback(func() -> void:
		Sonidos.detener_todo()
		get_tree().change_scene_to_file(escena_epilogo)
	)
