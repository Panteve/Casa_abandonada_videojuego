class_name Presencia
extends Node

signal aparecio
signal se_fue
signal espantada(cercania: float)
signal aviso
signal alcanzado
signal persecucion_empezo

enum Estado {
	DORMIDA,                ## Linterna encendida: no está.
	ACECHANDO,              ## Linterna apagada: sigue al jugador.
	SENTENCIA,              ## Sin batería y muy cerca: ya no hay escape.
	ESPERANDO_PERSECUCION,  ## Cruzó el sótano con la llave: arranca en un momento.
	PERSECUCION,            ## Lo persigue sin importar la luz.
	TERMINADA,              ## El jugador salió de la casa: no vuelve.
	ATRAPANDO,              ## Lo alcanzó: susto en el mundo y luego Game Over.
}

@export_group("Fantasma")
@export var escena_fantasma: PackedScene = preload("res://presencia/fantasma.tscn")
@export var animacion: StringName = &"Take 001"
@export var visible_en_oscuridad := true
@export_range(0.0, 1.0) var opacidad := 0.75
@export var desfase_altura: float = -0.75

@export_group("Movimiento")
@export_range(1.0, 30.0, 0.5, "suffix:m") var distancia_aparicion: float = 10.0
@export_range(1.5, 30.0, 0.5, "suffix:m") var distancia_aparicion_cansancio: float = 5.0
## Con la linterna apagada viene siempre a esta velocidad, se mueva o no el jugador.
@export_range(0.05, 5.0, 0.05, "suffix:m/s") var velocidad: float = 2.0
@export_range(0.5, 15.0, 0.5, "suffix:m") var distancia_aviso: float = 3.0
@export_range(0.2, 3.0, 0.1, "suffix:m") var distancia_atrapa: float = 1.0

@export_group("Sin batería")
@export_range(1.0, 20.0, 0.5, "suffix:m") var distancia_sentencia: float = 5.0
@export_range(0.0, 3.0, 0.05, "suffix:s") var espera_sentencia: float = 0.6
@export_range(1.0, 20.0, 0.5, "suffix:m/s") var velocidad_sentencia: float = 7.0

@export_group("Persecución final")
@export var retraso_persecucion: float = 0.5
@export_range(1.0, 30.0, 0.5, "suffix:m") var distancia_persecucion: float = 6.0
## Velocidad mínima: con el jugador quieto, lo alcanza a esta velocidad.
@export_range(0.5, 5.0, 0.05, "suffix:m/s") var velocidad_persecucion: float = 2.2
## Siempre pegada a la espalda: más lejos que esto acelera hasta alcanzarlo...
@export_range(2.0, 15.0, 0.5, "suffix:m") var distancia_maxima_persecucion: float = 5.0
@export_range(0.5, 6.0, 0.1, "suffix:m/s") var arranque_alcanzar: float = 2.5
## ...y más cerca que esto afloja un poco, para que avanzando sin parar se pueda escapar.
@export_range(1.2, 10.0, 0.1, "suffix:m") var distancia_minima_persecucion: float = 2.5
@export_range(0.5, 1.0, 0.05) var aflojar_cerca: float = 0.85

@export_subgroup("Mirar atrás")
## Si el jugador voltea a verla durante la persecución, se le acerca más rápido un momento.
@export_range(10.0, 60.0, 1.0, "suffix:°") var angulo_mirar_atras: float = 30.0
@export_range(0.5, 8.0, 0.1, "suffix:m/s") var aceleron_al_mirarla: float = 3.0
@export_range(0.2, 5.0, 0.1, "suffix:s") var duracion_aceleron: float = 2.0
## El acelerón se corta al llegar a esta distancia: asusta, pero no la atrapa por sí solo.
@export_range(1.2, 6.0, 0.1, "suffix:m") var distancia_fin_aceleron: float = 2.0
@export_range(0.5, 10.0, 0.5, "suffix:s") var pausa_entre_acelerones: float = 3.0
@export var sonido_aceleron: StringName = &"jumpscare_2"
@export var volumen_aceleron := -4.0

@export_subgroup("Ambiente")
## La casa reacciona: golpes de madera cerca del jugador cada tanto.
@export var sonido_golpes: StringName = &"madera"
@export var volumen_golpes := 8.0
@export_range(0.5, 10.0, 0.1, "suffix:s") var golpes_min: float = 2.5
@export_range(0.5, 15.0, 0.1, "suffix:s") var golpes_max: float = 5.0
@export_range(1.0, 10.0, 0.5, "suffix:m") var distancia_golpes: float = 4.0
## Sonidos que suenan en bucle mientras dura la persecución (latido y respiración).
## Arrancan un poco después de que aparece, para dejar un instante de silencio.
@export_range(0.0, 5.0, 0.1, "suffix:s") var retraso_latido: float = 1.0
@export var volumen_respiracion := -6.0
@export var velocidad_respiracion := 1.05
## El latido nunca baja de esta cercanía durante la persecución (0..1).
@export_range(0.0, 1.0, 0.05) var latido_minimo: float = 0.6
@export_group("Atrapar (jumpscare)")
## El susto pasa en el mundo, como en la intro: se le mete en la cara, la cabeza se va,
## la cámara tiembla, destello rojo y salpicaduras. Después, negro y Game Over.
## Primero queda frente a su cara y va bajando hasta quedar a su altura (solo el latido)…
@export_range(0.5, 3.0, 0.05, "suffix:m") var distancia_mirarla: float = 1.1
## Cuánto baja durante la pausa (el modelo queda alto: así la cara llega a la altura de los ojos).
@export_range(0.0, 1.5, 0.05, "suffix:m") var bajar_al_atrapar: float = 0.4
@export_range(0.0, 4.0, 0.05, "suffix:s") var mirar_su_cara: float = 1.0
## La linterna titila y se apaga en esta parte de la pausa (0..1), antes del golpe.
@export_range(0.0, 1.0, 0.05) var apagar_linterna_en: float = 0.75
## …y luego el golpe:
@export var sonido_atrapar: StringName = &"grito"
@export var volumen_atrapar := 2.0
@export_range(0.05, 1.0, 0.01, "suffix:s") var embestida: float = 0.12
## Qué tan pegada a la cámara queda la cara.
@export_range(0.2, 2.0, 0.05, "suffix:m") var distancia_cara: float = 0.6
@export var color_destello: Color = Color(0.45, 0.0, 0.0)
@export_range(0.0, 1.0, 0.05) var temblor: float = 1.0
@export_range(0.0, 60.0, 1.0, "suffix:°") var golpe_fov: float = 22.0
## Segundos que dura el susto antes del corte a negro.
@export_range(0.2, 3.0, 0.05, "suffix:s") var duracion_susto: float = 0.9
## Segundos en negro antes de ir al Game Over.
@export_range(0.0, 3.0, 0.05, "suffix:s") var negro_atrapar: float = 0.5
@export_group("")

var estado := Estado.DORMIDA
## Cómo murió el jugador la última vez ("oscuridad" o "persecucion"). La lee el Game Over.
static var causa_muerte := "oscuridad"
## Qué tan cerca está, de 0 (lejos) a 1 (encima). Lo leen la cámara, la viñeta y los efectos.
var cercania := 0.0
## Si el fantasma está afuera y moviéndose.
var activa: bool:
	get:
		return estado in [Estado.ACECHANDO, Estado.SENTENCIA, Estado.PERSECUCION]

var _jugador: Jugador
var _fantasma: Fantasma
var _luz: LuzJugador
var _aviso_emitido := false
var _espera_sentencia := 0.0
var _espera_aceleron := 0.0
var _aceleron := 0.0          # segundos que le quedan de acercarse más rápido
var _espera_latido := 0.0
var _espera_golpe := 0.0
var _camara: Camera3D


func _ready() -> void:
	_jugador = get_parent() as Jugador
	set_process(false)
	_crear_fantasma()
	_preparar.call_deferred()


func _preparar() -> void:
	_camara = _jugador.get_node_or_null("Head/Camera3D") as Camera3D
	_luz = _jugador.luz
	if _luz == null:
		return
	_luz.cambio_encendida.connect(_on_linterna_cambio)
	if not _luz.encendida:
		_aparecer(Estado.ACECHANDO)


func _on_linterna_cambio(encendida: bool) -> void:
	match estado:
		Estado.DORMIDA:
			if not encendida:
				_aparecer(Estado.ACECHANDO)
		Estado.ACECHANDO:
			if encendida:
				espantada.emit(cercania)
				_irse()
		# En sentencia, persecución o terminada la luz ya no le importa.


# --- Persecución final y final del juego (los llaman umbral_persecucion.gd y final_salida.gd) ---

func iniciar_persecucion() -> void:
	if estado in [Estado.ESPERANDO_PERSECUCION, Estado.PERSECUCION, Estado.TERMINADA]:
		return
	_irse(Estado.ESPERANDO_PERSECUCION)
	await get_tree().create_timer(retraso_persecucion, false).timeout
	if not is_inside_tree() or estado != Estado.ESPERANDO_PERSECUCION:
		return
	_aparecer(Estado.PERSECUCION)
	_empezar_ambiente_persecucion()
	persecucion_empezo.emit()


## Para cuando el jugador escapa por la puerta principal.
func terminar_persecucion() -> void:
	_irse(Estado.DORMIDA)


## Para el final: se apaga y ya no reacciona a la linterna.
func terminar_para_siempre() -> void:
	_irse(Estado.TERMINADA)


# --- Tensión de la persecución: sonido desde el primer segundo, linterna, golpes y mirar atrás ---

func _empezar_ambiente_persecucion() -> void:
	_espera_latido = retraso_latido
	if _luz:
		_luz.titilar_siempre = true
	_espera_golpe = randf_range(golpes_min, golpes_max)
	_espera_aceleron = 1.0    # un respiro al empezar antes de castigar por mirarla
	_aceleron = 0.0


func _terminar_ambiente_persecucion() -> void:
	_aceleron = 0.0
	Sonidos.bucle_detener("respiracion")
	if _luz:
		_luz.titilar_siempre = false


func _tension_persecucion(delta: float, _distancia: float) -> void:
	# Latido y respiración: un instante después de que aparece
	if _espera_latido > 0.0:
		_espera_latido -= delta
		if _espera_latido <= 0.0:
			Sonidos.bucle_iniciar("latido", -10.0)
			Sonidos.bucle_iniciar("respiracion", volumen_respiracion)
			Sonidos.bucle_ajustar("respiracion", volumen_respiracion, velocidad_respiracion)

	# La casa reacciona: golpes de madera alrededor del jugador
	_espera_golpe -= delta
	if _espera_golpe <= 0.0:
		_espera_golpe = randf_range(golpes_min, maxf(golpes_min, golpes_max))
		if sonido_golpes != &"":
			var dir := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
			Sonidos.reproducir_3d(sonido_golpes, _jugador.global_position + dir * distancia_golpes,
					volumen_golpes, 0.15)

	# Mirar atrás: si la ve, se le acerca más rápido durante un momento
	_aceleron = maxf(0.0, _aceleron - delta)
	_espera_aceleron -= delta
	if _espera_aceleron > 0.0 or _camara == null or _fantasma == null:
		return
	var frente := -_camara.global_transform.basis.z
	var hacia := _fantasma.global_position - _camara.global_position
	frente.y = 0.0
	hacia.y = 0.0
	if hacia.length() < 0.01 or rad_to_deg(frente.angle_to(hacia)) > angulo_mirar_atras:
		return
	_espera_aceleron = pausa_entre_acelerones
	_aceleron = duracion_aceleron
	if sonido_aceleron != &"":
		Sonidos.reproducir(sonido_aceleron, volumen_aceleron)


# --- Aparecer, moverse e irse ---

func _aparecer(nuevo: Estado) -> void:
	if not is_inside_tree():
		return
	estado = nuevo
	_aviso_emitido = false
	if _fantasma:
		# Aparece a la espalda del jugador (+Z local es "atrás").
		var atras := _jugador.global_transform.basis.z
		atras.y = 0.0
		var distancia := distancia_aparicion
		if estado == Estado.PERSECUCION:
			distancia = distancia_persecucion
		elif _luz and _luz.corte_cansancio:
			distancia = distancia_aparicion_cansancio    # se agotó corriendo: sale más cerca
		_fantasma.global_position = _jugador.global_position + atras.normalized() * distancia \
				+ Vector3.UP * desfase_altura
		_fantasma.mirar_hacia(_jugador.global_position)
		_fantasma.mostrar(animacion)
	set_process(true)
	aparecio.emit()


func _irse(siguiente := Estado.DORMIDA) -> void:
	if estado == Estado.PERSECUCION:
		_terminar_ambiente_persecucion()
	estado = siguiente
	set_process(false)
	_aviso_emitido = false
	cercania = 0.0
	if _fantasma:
		_fantasma.ocultar()
	se_fue.emit()


func _process(delta: float) -> void:
	if _fantasma == null:
		return
	var objetivo := _jugador.global_position
	var hacia := objetivo - _fantasma.global_position
	hacia.y = 0.0
	var distancia := hacia.length()

	if estado == Estado.ACECHANDO and _luz and _luz.bateria <= 0.0 and distancia <= distancia_sentencia:
		_sentenciar()

	if estado == Estado.PERSECUCION:
		_tension_persecucion(delta, distancia)

	var v := _velocidad(delta, distancia)
	if distancia > 0.001:
		_fantasma.global_position += hacia / distancia * minf(v * delta, distancia)
	_fantasma.global_position.y = objetivo.y + desfase_altura
	_fantasma.mirar_hacia(objetivo)

	var lejos := distancia_persecucion if estado == Estado.PERSECUCION else distancia_aparicion
	cercania = clampf(1.0 - distancia / lejos, 0.0, 1.0)

	if not _aviso_emitido and distancia <= distancia_aviso:
		_aviso_emitido = true
		aviso.emit()
	if distancia <= distancia_atrapa:
		_atrapar()


func _velocidad(delta: float, distancia := 0.0) -> float:
	match estado:
		Estado.SENTENCIA:
			_espera_sentencia -= delta
			return 0.0 if _espera_sentencia > 0.0 else velocidad_sentencia
		Estado.PERSECUCION:
			# Siempre pegada a la espalda: lejos acelera, cerca afloja, quieto lo alcanza.
			var vel_real := Vector2(_jugador.velocity.x, _jugador.velocity.z).length()
			if _aceleron > 0.0 and distancia <= distancia_fin_aceleron:
				_aceleron = 0.0    # ya llegó a su espalda: no la atrapa por mirarla
			if _aceleron > 0.0:
				return maxf(velocidad_persecucion, vel_real) + aceleron_al_mirarla    # la miró: se le viene encima
			if distancia > distancia_maxima_persecucion:
				return maxf(velocidad_persecucion, vel_real + arranque_alcanzar)
			if distancia < distancia_minima_persecucion:
				return maxf(velocidad_persecucion, vel_real * aflojar_cerca)
			return maxf(velocidad_persecucion, vel_real)
	# Acechando: velocidad constante, se mueva o no el jugador.
	return velocidad


# --- Atrapar: el jumpscare pasa en el mundo (mismos efectos que la intro) ---

const SALPICADURAS := preload("res://niveles/intro/salpicaduras.gd")


func _atrapar() -> void:
	causa_muerte = "persecucion" if estado == Estado.PERSECUCION else "oscuridad"
	if estado == Estado.PERSECUCION:
		_terminar_ambiente_persecucion()
	estado = Estado.ATRAPANDO
	set_process(false)
	_jugador.controles_bloqueados = true

	# 1. Queda frente a ella. El grito arranca ya; Camila ahoga un jadeo y contiene la respiración.
	Sonidos.detener_todo()
	if sonido_atrapar != &"":
		Sonidos.reproducir(sonido_atrapar, volumen_atrapar)
	Sonidos.bucle_iniciar("respiracion", 4.0)
	Sonidos.bucle_ajustar("respiracion", 4.0, 1.1)
	Sonidos.bucle_iniciar("latido", 0.0)
	Sonidos.bucle_ajustar("latido", 0.0, 1.6)
	var camara := _camara
	if _fantasma and camara:
		_fantasma.show()
		var hacia := camara.global_position - _fantasma.global_position
		hacia.y = 0.0
		var frente := camara.global_position - hacia.normalized() * distancia_mirarla
		frente.y = _fantasma.global_position.y
		_fantasma.global_position = frente
		_fantasma.mirar_hacia(_jugador.global_position)
		var vista := _jugador.get_node_or_null("Vista") as VistaJugador
		if vista:
			vista.rapidez_giro_forzado = 10.0
		_jugador.forzar_mirada(_fantasma)

	var tween := create_tween()
	tween.tween_interval(0.45)
	tween.tween_callback(func() -> void: Sonidos.bucle_detener("respiracion"))    # deja de respirar

	# Ella baja despacio hasta quedar cara a cara (sin acercarse)
	if _fantasma:
		create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT) \
				.tween_property(_fantasma, "global_position:y",
						_fantasma.global_position.y - bajar_al_atrapar, mirar_su_cara)

	# La linterna titila y, justo antes del golpe, se apaga: solo queda ella
	if _luz:
		_luz.titilar_siempre = true
		var luz := create_tween()
		luz.tween_interval(mirar_su_cara * apagar_linterna_en)
		luz.tween_callback(func() -> void:
			_luz.titilar_siempre = false
			_luz.apagar()
		)

	var golpe := create_tween()
	golpe.tween_interval(mirar_su_cara)
	golpe.tween_callback(_golpe_atrapar)


## 2. El golpe: se le mete en la cara (el grito ya viene sonando) con los mismos efectos que la intro.
func _golpe_atrapar() -> void:
	Sonidos.detener_bucles()    # se corta el latido; el grito sigue

	var camara := _camara
	if _fantasma and camara:
		var vista := _jugador.get_node_or_null("Vista") as VistaJugador
		if vista:
			vista.rapidez_giro_forzado = 40.0    # se clava en su cara, sin suavizado
		var hacia := camara.global_position - _fantasma.global_position
		hacia.y = 0.0
		var destino := _fantasma.global_position + hacia.normalized() * maxf(hacia.length() - distancia_cara, 0.0)
		create_tween().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN) \
				.tween_property(_fantasma, "global_position", destino, embestida)

	# Capa de efectos encima de todo el HUD
	var capa := CanvasLayer.new()
	capa.layer = 90
	_jugador.add_child(capa)
	var salpicaduras := SALPICADURAS.new() as Control
	salpicaduras.set_anchors_preset(Control.PRESET_FULL_RECT)
	salpicaduras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(salpicaduras)
	var destello := ColorRect.new()
	destello.color = color_destello
	destello.set_anchors_preset(Control.PRESET_FULL_RECT)
	destello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	destello.modulate.a = 0.9
	capa.add_child(destello)
	var negro := ColorRect.new()
	negro.color = Color.BLACK
	negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	negro.hide()
	capa.add_child(negro)
	salpicaduras.call_deferred("iniciar")          # cuando ya tenga el tamaño de la pantalla
	create_tween().tween_property(destello, "modulate:a", 0.45, 0.6)

	# La cabeza se va, la cámara tiembla y el FOV da un golpe
	if camara:
		camara.set_physics_process(false)          # que efectos_camara.gd no pise estos efectos
		var fov_base := camara.fov
		var base := camara.position
		camara.fov = fov_base + golpe_fov
		create_tween().tween_property(camara, "fov", fov_base, 0.5)
		camara.rotation.x = -0.4
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(camara, "rotation:x", -0.9, duracion_susto)
		create_tween().tween_method(func(t: float) -> void:
			var fuerza := (1.0 - t) * temblor
			camara.position = base + Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * 0.12 * fuerza
			camara.rotation.z = randf_range(-1.0, 1.0) * 0.12 * fuerza
		, 0.0, 1.0, 0.7)

	# Corte seco a negro y al Game Over
	var tween := create_tween()
	tween.tween_interval(duracion_susto)
	tween.tween_callback(func() -> void:
		Sonidos.detener_bucles()    # el grito sigue sonando hasta el Game Over
		negro.show()
	)
	tween.tween_interval(negro_atrapar)
	tween.tween_callback(func() -> void:
		if _fantasma:
			_fantasma.ocultar()
		alcanzado.emit()
	)


## Sin batería y la presencia ya está encima: se acabó. Voltea la cámara del jugador hacia ella,
## la deja quieta un instante para que la vea y luego se lanza.
func _sentenciar() -> void:
	estado = Estado.SENTENCIA
	_espera_sentencia = espera_sentencia
	_jugador.forzar_mirada(_fantasma)
	Sonidos.reproducir("suspenso", 40.0)


#PROMPT: Como podria hacer una mecanica para que la escena del fantasma siga al jugador
#cada vez que apago la linterna
func _crear_fantasma() -> void:
	if escena_fantasma == null:
		push_warning("Presencia: falta la escena del fantasma.")
		return
	_fantasma = escena_fantasma.instantiate() as Fantasma
	if _fantasma == null:
		push_warning("Presencia: la escena del fantasma no tiene el script fantasma.gd.")
		return
	_fantasma.top_level = true
	add_child(_fantasma)
	_fantasma.hide()
	if visible_en_oscuridad:
		_fantasma.hacer_visible_en_oscuridad(opacidad)
