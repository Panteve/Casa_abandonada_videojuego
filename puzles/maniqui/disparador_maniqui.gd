class_name DisparadorManiqui
extends Node
## Va como hijo del ManiquiManager. Cuando `origen` emite `senal` (por ejemplo, un fragmento
## con "recogido" o el cuadro con "retrato_completado"), el maniquí aparece en `destino`.
## Cada disparador funciona una sola vez.

@export var origen: Node
@export var senal: StringName = &"recogido"
@export var destino: Marker3D
## Al aparecer, gira hacia el jugador. Apágalo para usar el giro del marcador (ej. acostado).
@export var mirar_al_jugador := true

var _usado := false


func conectar(manager: ManiquiManager) -> void:
	if origen == null or destino == null or not origen.has_signal(senal):
		push_warning("DisparadorManiqui '%s': falta el origen, la señal o el destino." % name)
		return
	# La lambda acepta hasta 3 argumentos para servir con cualquier señal.
	origen.connect(senal, func(_a = null, _b = null, _c = null) -> void:
		if _usado:
			return
		_usado = true
		manager.mover_a(destino, mirar_al_jugador)
	)
