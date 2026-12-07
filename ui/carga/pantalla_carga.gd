extends CanvasLayer
## Pantalla de carga (autoload "Carga"). Para cambiar de escena con ella:
##     Carga.ir_a("res://ruta/escena.tscn")
## Funde a negro, carga la escena en segundo plano con barra de progreso y funde de vuelta.

## Tiempo mínimo en pantalla, para que no parpadee cuando la escena carga rápido.
@export_range(0.0, 5.0, 0.1, "suffix:s") var duracion_minima := 1.5
@export_range(0.05, 2.0, 0.05, "suffix:s") var duracion_fade := 0.4
@export var consejos: PackedStringArray = [
	"La linterna se apaga si te quedas sin aguante.",
	"No mires atrás cuando salgas de la casa.",
	"Las pilas se agotan: úsalas con cuidado.",
	"Algo cambia de lugar cuando no lo miras.",
	"Si la luz parpadea, ella está cerca.",
	"Escucha con atención: el sonido te avisa.",
]

@onready var raiz: Control = $Raiz
@onready var titulo: Label = $Raiz/Centro/Columna/Titulo
@onready var barra: ProgressBar = $Raiz/Centro/Columna/Barra
@onready var consejo: Label = $Raiz/Centro/Columna/Consejo

var _cargando := false
var _tiempo_puntos := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS    # funciona aunque el juego esté en pausa
	raiz.hide()
	raiz.modulate.a = 0.0


func _process(delta: float) -> void:
	if not raiz.visible:
		return
	_tiempo_puntos += delta
	titulo.text = "CARGANDO" + ".".repeat(int(_tiempo_puntos * 2.0) % 4)


func ir_a(ruta: String) -> void:
	if _cargando:
		return
	_cargando = true
	Sonidos.detener_todo()
	get_tree().paused = false
	consejo.text = consejos[randi() % consejos.size()] if not consejos.is_empty() else ""
	barra.value = 0.0
	_tiempo_puntos = 0.0
	raiz.modulate.a = 0.0
	raiz.show()
	var entrada := create_tween()
	entrada.tween_property(raiz, "modulate:a", 1.0, duracion_fade)
	await entrada.finished

	var escena: PackedScene = null
	if ResourceLoader.load_threaded_request(ruta) == OK:
		var inicio := Time.get_ticks_msec()
		var progreso: Array = []
		while true:
			var estado := ResourceLoader.load_threaded_get_status(ruta, progreso)
			var real: float = progreso[0] if not progreso.is_empty() else 0.0
			var tiempo := (Time.get_ticks_msec() - inicio) / 1000.0
			barra.value = minf(real, tiempo / maxf(duracion_minima, 0.01)) * 100.0
			if estado == ResourceLoader.THREAD_LOAD_LOADED:
				if tiempo >= duracion_minima:
					escena = ResourceLoader.load_threaded_get(ruta) as PackedScene
					break
			elif estado != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				break    # falló: se usa el cambio normal de abajo
			await get_tree().process_frame

	barra.value = 100.0
	if escena:
		get_tree().change_scene_to_packed(escena)
	else:
		get_tree().change_scene_to_file(ruta)
	await get_tree().process_frame
	await get_tree().process_frame

	var salida := create_tween()
	salida.tween_property(raiz, "modulate:a", 0.0, duracion_fade)
	await salida.finished
	raiz.hide()
	_cargando = false
