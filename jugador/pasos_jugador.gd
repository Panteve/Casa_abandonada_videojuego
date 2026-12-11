class_name PasosJugador
extends AudioStreamPlayer
## Suena mientras el jugador camina por el piso, y más rápido cuando corre.

@export_range(1.0, 2.0, 0.05) var ritmo_correr: float = 1.35

@onready var jugador: Jugador = owner as Jugador


func _physics_process(_delta: float) -> void:
	var caminando := jugador.is_on_floor() and Vector2(jugador.velocity.x, jugador.velocity.z).length() > 0.5
	if caminando and not playing:
		play()
	elif not caminando and playing:
		stop()
	pitch_scale = ritmo_correr if jugador.aguante.corriendo else 1.0


## Cambia el sonido de los pasos según el suelo (por ejemplo, pasto al salir de la casa).
func cambiar_sonido(nuevo: AudioStream, volumen_db := volume_db) -> void:
	if nuevo == null:
		return
	var sonaba := playing
	stream = nuevo
	volume_db = volumen_db
	if sonaba:
		play()
