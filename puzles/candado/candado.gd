class_name Candado
extends Node3D

signal resuelto

## Combinación correcta, un dígito por rueda, de izquierda a derecha.
@export var combinacion: String = "418"
## Si hay un cajón o baúl en este grupo, se abre al resolver.
@export var grupo_cajon: StringName = &"cajon_sotano"
@export var color_abierto: Color = Color("#B8860B")
## Al abrirse, el candado se suelta y cae al piso (como el del modelo del cofre).
@export var caer_al_abrir := true
## Si no encuentra el piso debajo, cae esta distancia.
@export var caida_por_defecto := 0.6

@export_group("Pensamientos")
@export var pensamiento_resuelto := "¡Se abrió! ¿Qué hay en el cofre?"
@export var objetivo_resuelto := "Con esta llave puedo salir por la puerta principal."

var abierto := false

var _ruedas: Array[RuedaCandado] = []


func _ready() -> void:
	for hijo in find_children("*", "RuedaCandado", true, false):
		_ruedas.append(hijo)
		hijo.cambio.connect(_on_rueda_cambio)
	if _ruedas.size() != combinacion.length():
		push_warning("Candado: hay %d ruedas y la combinación tiene %d dígitos." % [_ruedas.size(), combinacion.length()])


func _on_rueda_cambio(_valor: int) -> void:
	if abierto:
		return
	var actual := ""
	for rueda in _ruedas:
		actual += str(rueda.valor)
	if actual == combinacion:
		_abrir()


func _abrir() -> void:
	abierto = true
	for rueda in _ruedas:
		rueda.bloqueada = true
		rueda.marcar(color_abierto)
	var contenedor := get_tree().get_first_node_in_group(grupo_cajon)
	if contenedor and contenedor.has_method("abrir"):
		contenedor.abrir()
	resuelto.emit()
	Pensamientos.decir(pensamiento_resuelto)
	if caer_al_abrir:
		_caer()
	Pensamientos.fijar_objetivo(objetivo_resuelto)


## Se suelta: un pequeño tirón, cae girando hasta el piso y rebota un poco.
func _caer() -> void:
	var desde := global_position
	var consulta := PhysicsRayQueryParameters3D.create(desde, desde + Vector3.DOWN * 3.0, 1)
	var choque := get_world_3d().direct_space_state.intersect_ray(consulta)
	var piso_y := desde.y - caida_por_defecto
	if not choque.is_empty():
		piso_y = choque.position.y + 0.06     # medio cuerpo del candado
	var abajo := Vector3(desde.x, piso_y, desde.z)
	var lado := 1.0 if randf() < 0.5 else -1.0

	var tween := create_tween()
	tween.tween_interval(0.35)                                     # se ven las ruedas doradas
	tween.tween_property(self, "global_position:y", desde.y + 0.03, 0.08)   # tirón al soltarse
	tween.tween_property(self, "global_position", abajo, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(self, "rotation:z", rotation.z + lado * deg_to_rad(80.0), 0.45)
	tween.parallel().tween_property(self, "rotation:x", rotation.x - deg_to_rad(70.0), 0.45)
	tween.tween_property(self, "global_position:y", piso_y + 0.04, 0.08)    # rebote
	tween.tween_property(self, "global_position:y", piso_y, 0.1)
