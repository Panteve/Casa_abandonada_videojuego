class_name Jugador
extends CharacterBody3D
## El cuerpo del jugador: se mueve y conecta sus piezas.
## Cada pieza hace una sola cosa: Aguante (correr), Vista (mirar), Interactor (usar),
## la cámara (efectos_camara.gd), Pasos (sonido) y la linterna (luz_jugador.gd).

## presencia.gd lee esta variable por su nombre para no ir más lento que el jugador.
@export var speed: float = 2.5
@export var aceleracion: float = 10.0
@export var friccion: float = 8.0
## Segundos que se apaga la linterna cuando se acaba el aguante (0 = no se apaga).
@export_range(0.0, 5.0, 0.1, "suffix:s") var corte_luz_al_agotarse: float = 1.5

## En el final bueno el jugador ya no se mueve ni mira (la pantalla se funde).
var controles_bloqueados := false

@onready var luz: LuzJugador = $Head/Camera3D/SpotLight3D
@onready var lector: LectorEntrada = $LectorEntrada
@onready var interactor: Interactor = $Interactor
@onready var aguante: AguanteJugador = $Aguante
@onready var vista: VistaJugador = $Vista
## La leen vineta.gd, efectos_camara.gd y el nivel.
@onready var presencia: Presencia = $Presencia


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	aguante.agotado.connect(_on_agotado)


func puede_actuar() -> bool:
	return not controles_bloqueados and not vista.mirando_forzado()


## Lo llaman presencia.gd y final_salida.gd.
func forzar_mirada(objetivo: Node3D) -> void:
	vista.forzar_mirada(objetivo)


func _input(event: InputEvent) -> void:
	if not puede_actuar():
		return    # ni linterna ni interactuar: ya no hay nada que hacer
	if event.is_action_pressed("interactuar"):
		interactor.interactuar()
	if event.is_action_pressed("linterna"):
		luz.alternar()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	var direccion := lector.leer_direccion() if puede_actuar() else Vector3.ZERO
	aguante.actualizar(delta, Input.is_action_pressed("correr"), direccion.z < -0.1 and is_on_floor())

	var direction := transform.basis * direccion
	var objetivo := direction * (aguante.velocidad_correr if aguante.corriendo else speed)
	var ritmo := aceleracion if direction.length() > 0.1 else friccion
	velocity.x = move_toward(velocity.x, objetivo.x, ritmo * delta)
	velocity.z = move_toward(velocity.z, objetivo.z, ritmo * delta)
	move_and_slide()


func _on_agotado() -> void:
	Sonidos.reproducir("respiracion", -14.0)
	if corte_luz_al_agotarse > 0.0:
		luz.cortar_por_cansancio(corte_luz_al_agotarse)
