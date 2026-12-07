##ANEXO IA: necesito hacer una escena introductoria donde el pj se mueva y la presencia lo ataque, 
##podrias ayudarme explicandome como hacerla paso a paso 

class_name IntroBosque
extends Node3D
## Introducción: Camila camina de noche por un bosque oscuro, solo con la linterna, ve la casa
## a lo lejos, siente que algo la sigue, se voltea y la presencia está justo detrás de ella.
## Jumpscare, corte a negro y pasa al juego.
##
## El aspecto (niebla, luz, casa, linterna) está en intro.tscn y se ajusta en el Inspector.
## Este script hace la secuencia y planta los árboles.

signal terminada

@export_file("*.tscn") var escena_siguiente := "res://niveles/casa/casa.tscn"

@export_group("Caminata")
@export_range(0.5, 4.0, 0.1, "suffix:m/s") var velocidad := 1.6
@export_range(10.0, 90.0, 1.0, "suffix:m") var distancia := 46.0
@export_range(1.2, 2.0, 0.05, "suffix:m") var altura_ojos := 1.65
@export_range(0.0, 8.0, 0.1, "suffix:m") var curva := 2.2         ## cuánto serpentea el sendero

@export_group("Presencia")
@export_range(0.8, 4.0, 0.1, "suffix:m") var distancia_fantasma := 1.6   ## pegada a la espalda de Camila
@export_range(0.0, 4.0, 0.1, "suffix:s") var pausa_antes_de_girar := 1.6
@export_range(0.5, 6.0, 0.1, "suffix:s") var duracion_giro := 2.6
@export_range(0.5, 0.99, 0.01) var momento_susto := 0.82            ## en qué parte del giro la ve y suena el jumpscare
@export_range(-1.0, 1.0, 0.05, "suffix:m") var altura_fantasma := -0.3   ## negativo = pisa el suelo (el modelo flota un poco)

@export_group("Sonido")
@export var sonido_ambiente: StringName = &"grillos"
@export var sonido_pasos: StringName = &"pasos_pasto"
@export var sonido_suspenso: StringName = &"suspenso_intro"
@export var sonido_susto: StringName = &"jumpscare"
@export_range(0.0, 6.0, 0.1, "suffix:s") var suspenso_antes_de_parar := 1.5   ## cuánto antes de detenerse empieza el suspenso

@export_group("Bosque")
@export var arboles_por_tramo := 16
@export var semilla := 7
@export_range(15.0, 80.0, 1.0, "suffix:m") var visible_hasta := 24.0   ## más lejos de esto no se dibujan árboles (no se ven de todas formas)

const ARBOL := "res://assets/modelos/escenario/arbol_tronco.res"    # tronco ligero (5 600 triángulos, gris)
const LARGO_TRAMO := 17.5     # el bosque se parte en tramos para dibujar solo los cercanos
const Z_INICIO := 25.0
const Z_FIN := -115.0

var _d := 0.0                    # metros recorridos
var _t := 0.0
var _caminando := false
var _suspenso_iniciado := false
var _tembloroso := false         # la linterna titila cuando siente algo
var _saliendo := false
var _giro := 0.0                 # 0 = mira adelante, PI = mira atrás (hacia la presencia)
var _cabeceo := 0.0              # inclinación extra de la cámara (golpe)
var _temblor := 0.0
var _fov_base := 70.0
var _energia_linterna := 2.5

signal _caminata_terminada

@onready var jugador: Node3D = $Jugador
@onready var cabeza: Node3D = $Jugador/Cabeza
@onready var camara: Camera3D = $Jugador/Cabeza/Camara
@onready var linterna: SpotLight3D = $Jugador/Cabeza/Camara/Linterna
@onready var fantasma: Fantasma = $Fantasma
@onready var luz_casa: OmniLight3D = $Casa/LuzCasa
@onready var fade: ColorRect = $Capa/Fade
@onready var destello: ColorRect = $Capa/Destello
@onready var salpicaduras: Control = $Capa/Salpicaduras
@onready var pista: Label = $Capa/Pista

var _ruido := FastNoiseLite.new()


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_ruido.seed = semilla
	_ruido.frequency = 0.9
	_fov_base = camara.fov
	_energia_linterna = linterna.light_energy
	fade.modulate.a = 1.0
	destello.modulate.a = 0.0
	fantasma.hide()
	_crear_bosque()
	_secuencia()


# ---------- Secuencia ----------

func _secuencia() -> void:
	Sonidos.bucle_iniciar(sonido_ambiente, -8.0)
	create_tween().tween_property(fade, "modulate:a", 0.0, 2.5)

	# 1. Camina por el bosque (con la linterna: todo lo demás está a oscuras)
	Sonidos.bucle_iniciar(sonido_pasos, -3.0)
	_caminando = true
	await _caminata_terminada
	Sonidos.bucle_detener(sonido_pasos)
	if _saliendo:
		return

	# 2. Se detiene: silencio, la linterna titila, algo respira detrás
	_tembloroso = true
	if not await _esperar(pausa_antes_de_girar):
		return
	Sonidos.bucle_iniciar("latido", -16.0)
	Sonidos.reproducir("respiracion", -8.0)
	_colocar_fantasma()
	if not await _esperar(1.1):
		return

	# 3. Se voltea. La presencia está justo detrás: la ve en cuanto la linterna la alcanza
	fantasma.show()
	fantasma.mostrar()
	Sonidos.bucle_ajustar("latido", -10.0, 1.15)
	var giro := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	giro.tween_property(self, "_giro", PI, duracion_giro)
	if not await _esperar(duracion_giro * momento_susto):
		return

	# 4. Jumpscare
	_golpe()
	if not await _esperar(1.0):
		return

	# 5. Corte a negro y al juego
	create_tween().tween_property(fade, "modulate:a", 1.0, 0.25)
	Sonidos.detener_todo()
	if not await _esperar(1.8):
		return
	_ir_al_juego()


func _golpe() -> void:
	pista.hide()
	Sonidos.detener_todo()                     # corta el suspenso, los grillos y el latido de golpe
	Sonidos.reproducir(sonido_susto, 2.0)
	_tembloroso = false
	linterna.light_energy = _energia_linterna
	# La presencia se lanza a la cara
	var hacia := camara.global_position - fantasma.global_position
	hacia.y = 0.0
	create_tween().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN).tween_property(
			fantasma, "global_position", fantasma.global_position + hacia.normalized() * (hacia.length() - 0.75), 0.12)
	# Impacto
	destello.modulate.a = 0.9
	create_tween().tween_property(destello, "modulate:a", 0.45, 0.6)
	salpicaduras.iniciar()
	_temblor = 1.0
	create_tween().tween_property(self, "_temblor", 0.0, 0.7)
	_cabeceo = -0.4
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(self, "_cabeceo", -0.9, 0.9)
	camara.fov = _fov_base + 22.0
	create_tween().tween_property(camara, "fov", _fov_base, 0.5)


func _ir_al_juego() -> void:
	Sonidos.detener_todo()
	terminada.emit()
	if escena_siguiente != "":
		get_tree().change_scene_to_file(escena_siguiente)


func _esperar(segundos: float) -> bool:
	await get_tree().create_timer(segundos).timeout
	return not _saliendo


# ---------- Cada fotograma ----------

func _process(delta: float) -> void:
	_t += delta
	if _caminando:
		var rampa := clampf(_t / 1.5, 0.0, 1.0)             # arranca suave
		_d = minf(_d + velocidad * rampa * delta, distancia)
		# Poco antes de parar empieza a crecer el suspenso: llega a su punto fuerte al voltearse
		if not _suspenso_iniciado and _d >= distancia - velocidad * suspenso_antes_de_parar:
			_suspenso_iniciado = true
			Sonidos.reproducir(sonido_suspenso, -3.0)
		if _d >= distancia:
			_caminando = false
			_caminata_terminada.emit()
	_mover_jugador()
	_animar_luces()


func _x_sendero(z: float) -> float:
	return curva * sin(z * 0.06)


func _mover_jugador() -> void:
	var z := -_d
	jugador.position = Vector3(_x_sendero(z), 0.0, z)
	jugador.rotation.y = _guia(z) + _mirar_alrededor() + _giro
	var paso := _d * 3.6
	var moviendo := 1.0 if _caminando else 0.0
	cabeza.position.y = altura_ojos + sin(paso) * 0.04 * moviendo
	cabeza.rotation.z = sin(paso * 0.5) * 0.012 * moviendo
	cabeza.rotation.x = sin(_t * 0.37) * 0.03 + _cabeceo
	if _temblor > 0.001:
		var s := _t * 40.0
		cabeza.position += Vector3(_ruido.get_noise_2d(s, 0.0), _ruido.get_noise_2d(0.0, s), 0.0) * 0.12 * _temblor
		cabeza.rotation.z += _ruido.get_noise_2d(s, 50.0) * 0.12 * _temblor


## Hacia dónde sigue el sendero en esa z.
func _guia(z: float) -> float:
	var dx := _x_sendero(z - 1.0) - _x_sendero(z)
	return atan2(-dx, 1.0)


func _mirar_alrededor() -> float:
	return sin(_t * 0.5) * 0.10 * (1.0 if _giro < 0.01 else 0.0)


func _animar_luces() -> void:
	luz_casa.light_energy = 0.9 + _ruido.get_noise_1d(_t * 6.0) * 0.35
	if _tembloroso:
		# La linterna titila: algo no está bien
		var r := _ruido.get_noise_1d(_t * 18.0)
		linterna.light_energy = _energia_linterna * (0.15 if r > 0.55 else 1.0 + r * 0.15)


# ---------- Ayudas ----------

## Justo detrás de Camila, mirándola. Todavía oculta: aparece al empezar el giro.
func _colocar_fantasma() -> void:
	var z := jugador.position.z
	var adelante := Vector3(-sin(_guia(z)), 0.0, -cos(_guia(z)))
	fantasma.global_position = jugador.position - adelante * distancia_fantasma + Vector3.UP * altura_fantasma
	fantasma.mirar_hacia(jugador.position)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _saliendo:
		_saliendo = true
		_caminando = false
		Sonidos.detener_todo()
		var t := create_tween()
		t.tween_property(fade, "modulate:a", 1.0, 0.4)
		t.tween_callback(_ir_al_juego)
		get_viewport().set_input_as_handled()


# ---------- Bosque ----------

## Planta los árboles con arbol_tronco.res: el tronco de tree.glb, gris y sin hojas (5 600
## triángulos por árbol en vez de 45 000). El bosque se reparte en tramos y Godot dibuja solo los cercanos.
func _crear_bosque() -> void:
	var tronco := load(ARBOL) as Mesh
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var bosque := Node3D.new()
	bosque.name = "Bosque"
	add_child(bosque)
	var z0 := Z_INICIO
	while z0 > Z_FIN:
		var z1 := z0 - LARGO_TRAMO
		var zc := (z0 + z1) * 0.5
		var lista: Array[Transform3D] = []
		var intentos := 0
		while lista.size() < arboles_por_tramo and intentos < 500:
			intentos += 1
			var z := azar.randf_range(z1, z0)
			var x := azar.randf_range(-24.0, 24.0)
			if z < 8.0 and z > -distancia - 12.0 and absf(x - _x_sendero(z)) < 3.2:
				continue                          # el sendero queda libre
			if z < -60.0 and z > -95.0 and absf(x) < 13.0:
				continue                          # claro delante de la casa
			var escala := azar.randf_range(0.9, 1.5)
			var b := Basis(Vector3.UP, azar.randf_range(0.0, TAU)) * Basis.from_scale(Vector3.ONE * escala)
			lista.append(Transform3D(b, Vector3(x, 0.0, z - zc)))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = tronco
		mm.instance_count = lista.size()
		for i in lista.size():
			mm.set_instance_transform(i, lista[i])
		var nodo := MultiMeshInstance3D.new()
		nodo.multimesh = mm
		nodo.position = Vector3(0.0, 0.0, zc)
		nodo.visibility_range_end = visible_hasta
		bosque.add_child(nodo)
		z0 = z1
