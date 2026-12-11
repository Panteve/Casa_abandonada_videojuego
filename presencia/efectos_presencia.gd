class_name EfectosPresencia
extends Node

@export var saturacion_minima: float = 0.0
@export_range(0.0, 1.0, 0.05) var cercania_suspiro: float = 0.4
@export_range(0.0, 120.0, 1.0, "suffix:s") var pausa_suspiro: float = 20.0

var _env: Environment
var _saturacion_base := 0.8
var _ultimo_suspiro := -INF

@onready var presencia: Presencia = get_parent() as Presencia


func _ready() -> void:
	set_process(false)
	presencia.aparecio.connect(_on_aparecio)
	presencia.se_fue.connect(_on_se_fue)
	presencia.espantada.connect(_on_espantada)
	_buscar_entorno.call_deferred()


func _buscar_entorno() -> void:
	var nodo := get_tree().root.find_child("WorldEnvironment", true, false)
	if nodo is WorldEnvironment and nodo.environment:
		_env = nodo.environment
		_saturacion_base = _env.adjustment_saturation


func _on_aparecio() -> void:
	# En la persecución el latido lo arranca la presencia, un instante después de aparecer
	if presencia.estado != Presencia.Estado.PERSECUCION:
		Sonidos.bucle_iniciar("latido", -20.0)
	set_process(true)


func _on_se_fue() -> void:
	Sonidos.bucle_detener("latido")
	set_process(false)
	_aplicar_color(0.0)


func _on_espantada(cercania: float) -> void:
	var ahora := Time.get_ticks_msec() / 1000.0
	if cercania >= cercania_suspiro and ahora - _ultimo_suspiro >= pausa_suspiro:
		_ultimo_suspiro = ahora
		Sonidos.reproducir("respiracion", -20.0)


func _process(_delta: float) -> void:
	var c := presencia.cercania
	if presencia.estado == Presencia.Estado.PERSECUCION:
		c = maxf(c, presencia.latido_minimo)    # en la persecución el corazón va a mil desde el inicio
	if presencia.estado == Presencia.Estado.SENTENCIA:
		Sonidos.bucle_ajustar("latido", 0.0, 1.6)    # ya no hay escape: latido a tope
	else:
		Sonidos.bucle_ajustar("latido", lerpf(-20.0, 0.0, c), lerpf(0.9, 1.4, c))
	_aplicar_color(c)


func _aplicar_color(cercania: float) -> void:
	if _env:
		_env.adjustment_saturation = lerpf(_saturacion_base, saturacion_minima, cercania)
