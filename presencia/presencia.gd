class_name Presencia
extends Node
## La presencia: cuando la linterna se apaga, el fantasma aparece a la espalda del jugador
## y lo sigue hasta alcanzarlo. Aquí están solo las reglas y el movimiento.
## El modelo es fantasma.gd y lo que se siente (latido, color) es efectos_presencia.gd.

signal aparecio
signal se_fue
## La luz la espantó estando a esta cercanía (0 = lejos, 1 = encima).
signal espantada(cercania: float)
signal aviso
signal alcanzado
## Pasó el retraso y arrancó la persecución final.
signal persecucion_empezo

enum Estado {
	DORMIDA,                ## Linterna encendida: no está.
	ACECHANDO,              ## Linterna apagada: sigue al jugador.
	SENTENCIA,              ## Sin batería y muy cerca: ya no hay escape.
	ESPERANDO_PERSECUCION,  ## Cruzó el sótano con la llave: arranca en un momento.
	PERSECUCION,            ## Lo persigue sin importar la luz.
	TERMINADA,              ## El jugador salió de la casa: no vuelve.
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
@export_range(0.05, 5.0, 0.05, "suffix:m/s") var velocidad: float = 0.5
@export var multiplicador_moviendose: float = 1.25
@export_range(1.0, 3.0, 0.05) var ventaja_sobre_jugador: float = 1.2
@export_range(0.5, 15.0, 0.5, "suffix:m") var distancia_aviso: float = 3.0
@export_range(0.2, 3.0, 0.1, "suffix:m") var distancia_atrapa: float = 1.0

@export_group("Sin batería")
@export_range(1.0, 20.0, 0.5, "suffix:m") var distancia_sentencia: float = 5.0
@export_range(0.0, 3.0, 0.05, "suffix:s") var espera_sentencia: float = 0.6
@export_range(1.0, 20.0, 0.5, "suffix:m/s") var velocidad_sentencia: float = 7.0

@export_group("Persecución final")
@export var retraso_persecucion: float = 0.5
@export_range(1.0, 30.0, 0.5, "suffix:m") var distancia_persecucion: float = 7.0
@export_range(0.5, 5.0, 0.05, "suffix:m/s") var velocidad_persecucion: float = 2.0
@export_group("")

var estado := Estado.DORMIDA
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


func _ready() -> void:
	_jugador = get_parent() as Jugador
	set_process(false)
	_crear_fantasma()
	_preparar.call_deferred()


func _preparar() -> void:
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
	persecucion_empezo.emit()


## Para cuando el jugador escapa por la puerta principal.
func terminar_persecucion() -> void:
	_irse(Estado.DORMIDA)


## Para el final: se apaga y ya no reacciona a la linterna.
func terminar_para_siempre() -> void:
	_irse(Estado.TERMINADA)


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

	var v := _velocidad(delta)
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
		_irse()
		alcanzado.emit()


func _velocidad(delta: float) -> float:
	match estado:
		Estado.SENTENCIA:
			_espera_sentencia -= delta
			return 0.0 if _espera_sentencia > 0.0 else velocidad_sentencia
		Estado.PERSECUCION:
			return velocidad_persecucion
	# Acechando: si el jugador se mueve, va un poco más rápido que él (sin contar si corre).
	var vel_jugador := minf(Vector2(_jugador.velocity.x, _jugador.velocity.z).length(), _jugador.speed)
	if vel_jugador > 0.5:
		return maxf(velocidad * multiplicador_moviendose, vel_jugador * ventaja_sobre_jugador)
	return velocidad


## Sin batería y la presencia ya está encima: se acabó. Voltea la cámara del jugador hacia ella,
## la deja quieta un instante para que la vea y luego se lanza.
func _sentenciar() -> void:
	estado = Estado.SENTENCIA
	_espera_sentencia = espera_sentencia
	_jugador.forzar_mirada(_fantasma)
	Sonidos.reproducir("grito")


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
