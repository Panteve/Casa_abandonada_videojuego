extends Node3D
## Fondo del menú: la imagen de la casa (casa.png) con el fantasma gigante asomando
## detrás del techo. El fantasma es 3D y se recorta en la línea del techo (nodo "Recorte").
## Este script solo coloca y anima al fantasma y la luz.

## Modelo del fantasma. Si queda vacío, se busca en las rutas de RUTAS_POR_DEFECTO.
## Si no lo encuentra, arrástralo aquí en el Inspector.
@export var escena_fantasma: PackedScene
@export var animacion: StringName = &"Take 001"
@export var altura := 18.0                 # m: tamaño del fantasma (más grande = brazos más largos)
@export var rotacion_y_grados := 0.0       # 0 = mira hacia la cámara (el modelo mira hacia +Z)
## Si está apagado, el fantasma se queda quieto en una pose (sin animación).
@export var animar := true
## Segundo de la animación del que se toma la pose cuando no se anima.
@export var pose_congelada := 0.0
## Los pies van en el nodo PuntoFantasma: muévelo en Y para subir o bajar al fantasma
## respecto al techo (los hombros deben quedar justo en la línea del techo).

@export_group("Cámara")
@export var acercamiento := 0.0            # m que se acerca y se aleja, muy despacio
@export var velocidad_acercamiento := 0.1  # más alto = más rápido

@export_group("Luz")
@export var parpadeo := 0.25               # 0 = luz fija; 1 = parpadeo fuerte

const RUTAS_POR_DEFECTO := [
	"res://assets/modelos/personajes/fantasma/fantasma_animado.glb",
	"res://presencia/presencia.tscn",
	"res://fantasma_animado.glb",
]

@onready var camara: Camera3D = $Camara
@onready var luz: DirectionalLight3D = $Luz
@onready var punto: Marker3D = $PuntoFantasma

var _tiempo := 0.0
var _camara_base := Vector3.ZERO
var _energia_base := 1.0
var _direccion_camara := Vector3.ZERO


func _ready() -> void:
	_camara_base = camara.position
	_direccion_camara = -camara.global_transform.basis.z    # hacia donde mira
	_energia_base = luz.light_energy
	_crear_fantasma()


func _process(delta: float) -> void:
	_tiempo += delta
	# La cámara avanza hacia la casa y vuelve, muy despacio, con un leve balanceo
	var avance := 0.5 - 0.5 * cos(_tiempo * velocidad_acercamiento)
	camara.position = _camara_base + _direccion_camara * (avance * acercamiento) \
			+ Vector3(sin(_tiempo * 0.31) * 0.05, sin(_tiempo * 0.23) * 0.03, 0.0)
	# Parpadeo irregular de la luz roja
	var ruido := sin(_tiempo * 7.3) * sin(_tiempo * 2.9) + sin(_tiempo * 17.0) * 0.3
	luz.light_energy = _energia_base * (1.0 + ruido * 0.35 * parpadeo)


func _crear_fantasma() -> void:
	if escena_fantasma == null:
		for ruta in RUTAS_POR_DEFECTO:
			if ResourceLoader.exists(ruta):
				escena_fantasma = load(ruta)
				break
	if escena_fantasma == null:
		push_warning("FondoFantasma: arrastra el modelo del fantasma al campo 'Escena Fantasma'.")
		return

	var fantasma := escena_fantasma.instantiate() as Node3D
	fantasma.rotation.y = deg_to_rad(rotacion_y_grados)
	add_child(fantasma)

	# Ajusta el tamaño y apoya los pies en PuntoFantasma, sin importar el tamaño original
	var caja := AABB()
	var primero := true
	for malla: MeshInstance3D in fantasma.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = malla.global_transform * malla.get_aabb()
		caja = b if primero else caja.merge(b)
		primero = false
	if not primero and caja.size.y > 0.001:
		var escala := altura / caja.size.y
		fantasma.scale *= escala    # se multiplica: presencia.tscn ya viene escalada a 0.045
		fantasma.position = punto.position - Vector3(
				caja.get_center().x * escala, caja.position.y * escala, 0.0)

	var anims := fantasma.find_children("*", "AnimationPlayer", true, false)
	if not anims.is_empty():
		var ap := anims[0] as AnimationPlayer
		if ap.has_animation(animacion):
			if animar:
				ap.get_animation(animacion).loop_mode = Animation.LOOP_LINEAR
				ap.play(animacion)
			else:
				# Se reproduce solo para tomar la pose y se congela (sin esto queda en pose de T).
				ap.play(animacion)
				ap.seek(pose_congelada, true)
				ap.pause()
