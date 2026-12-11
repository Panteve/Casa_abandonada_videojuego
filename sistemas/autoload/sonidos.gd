extends Node
## Autoload "Sonidos": un solo lugar para todos los sonidos del juego.
##
## Uso desde cualquier script (sin nodos ni rutas):
##   Sonidos.reproducir("clic_linterna")                 # 2D: se oye igual en todas partes
##   Sonidos.reproducir_3d("puerta_abrir", global_position)   # 3D: sale de un punto
##   Sonidos.reproducir_ui("clic_boton")                 # 2D que suena también en pausa
##   Sonidos.bucle_iniciar("latido")  /  Sonidos.bucle_detener("latido")
##   Sonidos.bucle_ajustar("latido", -6.0, 1.3)          # volumen en dB y velocidad
##
## Para agregar un sonido nuevo: una línea en CATALOGO. El archivo se busca con
## extensión .ogg, .mp3 o .wav, así que no importa cuál uses. Si el archivo todavía no
## existe, el juego NO falla: avisa una vez en la consola y sigue.

const CARPETA := "res://assets/audio/"
const EXTENSIONES := [".ogg", ".mp3", ".wav"]
const VOCES_2D := 8     # sonidos 2D que pueden sonar a la vez
## Bucles de ambiente que siguen sonando con el juego en pausa (notas, menú de pausa).
const BUCLES_SIN_PAUSA := ["lluvia"]

## nombre -> ruta dentro de CARPETA, SIN extensión.
## Cuando consigas un sonido nuevo: súbelo a la subcarpeta que toque de assets/audio y agrega UNA línea aquí.
const CATALOGO := {
	# Presencia
	"latido": "sfx/presencia/latidos",
	"respiracion": "sfx/jugador/respiracion_agitada",
	"grito": "sfx/sustos/jumpscare",    
	"jumpscare_2": "sfx/sustos/jumpscare_2",    
	"suspenso": "sfx/sustos/suspenso",    
	"jumpscare": "sfx/sustos/jumpscare",    
	"maniqui_visto": "sfx/sustos/maniqui",    
	"arcade": "sfx/mundo/arcade_prendiendo",    
	# Linterna y batería
	"clic_linterna": "sfx/jugador/click_linterna",
	"pila": "sfx/jugador/insertar_bateria",
	"linterna_baja_bateria": "sfx/jugador/linterna_baja_bateria",    
	"linterna_sin_bateria": "sfx/jugador/linterna_sin_bateria",    
	# Puertas
	"puerta_abrir": "sfx/mundo/dragon-studio-opening-door-450444",
	"portazo": "sfx/mundo/portazo",    # finales; si no existe se usa "madera"
	"arrastre": "sfx/jugador/arrastre",    # final malo; si no existe se usan los pasos en pasto
	"manija_trabada": "sfx/mundo/puerta_bloqueada",
	"madera": "sfx/mundo/madera",
	"abrir_cofre": "sfx/mundo/abrir_cofre",
	"clave_cofre": "sfx/mundo/clave_cofre",
	"comoda_abrir": "sfx/mundo/comoda_abrir",
	"gabinete_abrir": "sfx/mundo/gabinete_abrir",
	"boton_puzzle": "sfx/mundo/boton_puzzle",
	# Objetos e inventario
	"recoger": "sfx/mundo/item_pickup",
	"clic_casilla": "sfx/mundo/click",
	# Ambiente
	"ambiente_casa": "ambiente/ambiente",
	"lluvia": "ambiente/lluvia",
	"grillos": "ambiente/grillos",    
	"pasos_pasto": "ambiente/grass_steps",    
	"suspenso_intro": "ambiente/suspenso_intro_corto",  
	"pasos": "sfx/jugador/koiroylers-perfect-footsteps-351921",
	"musica_game_over": "musica/atmosferico",
	"musica_menu_principal": "musica/musica_menu_principal",
	# Interfaz
	"clic_boton": "sfx/mundo/click",
	"musica_menu": "musica/atmosferico",
}

var _cache := {}          # nombre -> AudioStream (o null si no existe)
var _avisados := {}       # para avisar una sola vez por sonido faltante
var _voces: Array[AudioStreamPlayer] = []
var _voz_ui: AudioStreamPlayer
var _bucles := {}         # nombre -> AudioStreamPlayer


func _ready() -> void:
	for i in VOCES_2D:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voces.append(p)
	_voz_ui = AudioStreamPlayer.new()
	_voz_ui.process_mode = Node.PROCESS_MODE_ALWAYS   # suena aunque el juego esté en pausa
	add_child(_voz_ui)


# ---------- Sonidos cortos ----------

## 2D: se oye igual sin importar dónde esté el jugador. pitch_aleatorio=0.1 varía ±10 %.
func reproducir(nombre: String, volumen_db := 0.0, pitch_aleatorio := 0.0) -> void:
	var stream := _obtener(nombre)
	if stream == null:
		return
	var voz := _voz_libre()
	_configurar(voz, stream, volumen_db, pitch_aleatorio)
	voz.play()


## 2D que también suena durante la pausa (botones de menú, game over).
func reproducir_ui(nombre: String, volumen_db := 0.0) -> void:
	var stream := _obtener(nombre)
	if stream == null:
		return
	_configurar(_voz_ui, stream, volumen_db, 0.0)
	_voz_ui.play()


## 3D: sale de una posición del mundo y se oye más fuerte de cerca.
## Ejemplo: Sonidos.reproducir_3d("manija_trabada", global_position)
func reproducir_3d(nombre: String, posicion: Vector3, volumen_db := 0.0,
		pitch_aleatorio := 0.0) -> void:
	var stream := _obtener(nombre)
	if stream == null:
		return
	var escena := get_tree().current_scene
	if escena == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = volumen_db    
	p.pitch_scale = 1.0 + randf_range(-pitch_aleatorio, pitch_aleatorio)
	p.unit_size = 20.0
	p.max_db = 24.0            
	p.attenuation_filter_cutoff_hz = 20500 
	escena.add_child(p)
	p.global_position = posicion
	p.finished.connect(p.queue_free)     # se borra solo al terminar
	p.play()


# ---------- Bucles (latido, lluvia, zumbido de batería...) ----------

func bucle_iniciar(nombre: String, volumen_db := 0.0) -> void:
	if _bucles.has(nombre) and _bucles[nombre].playing:
		return                            # ya está sonando: no se duplica
	var stream := _obtener(nombre)
	if stream == null:
		return
	var p: AudioStreamPlayer = _bucles.get(nombre)
	if p == null:
		p = AudioStreamPlayer.new()
		if nombre in BUCLES_SIN_PAUSA:
			p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_bucles[nombre] = p
	var copia := stream.duplicate()       # copia: no se altera el recurso compartido
	if "loop" in copia:
		copia.loop = true                 # .ogg y .mp3
	elif "loop_mode" in copia:
		copia.loop_mode = AudioStreamWAV.LOOP_FORWARD   # .wav
		copia.loop_end = copia.data.size() / 2          # 16 bits mono; en estéreo, /4
	p.stream = copia
	p.volume_db = volumen_db
	p.pitch_scale = 1.0
	p.play()


func bucle_detener(nombre: String) -> void:
	var p: AudioStreamPlayer = _bucles.get(nombre)
	if p != null:
		p.stop()


## Cambia el volumen (dB) y la velocidad del bucle mientras suena.
## Ejemplo del latido: más fuerte y rápido cuanto más cerca está el fantasma.
func bucle_ajustar(nombre: String, volumen_db: float, velocidad := 1.0) -> void:
	var p: AudioStreamPlayer = _bucles.get(nombre)
	if p != null:
		p.volume_db = volumen_db
		p.pitch_scale = velocidad


## El AudioStream de un sonido del catálogo (null si falta), para usarlo en un reproductor propio.
func obtener(nombre: String) -> AudioStream:
	return _obtener(nombre)


## ¿Hay archivo para este sonido? No avisa en la consola (sirve para tener un respaldo).
func existe(nombre: String) -> bool:
	if not CATALOGO.has(nombre):
		return false
	for ext in EXTENSIONES:
		if ResourceLoader.exists(CARPETA + CATALOGO[nombre] + ext):
			return true
	return false


func bucle_sonando(nombre: String) -> bool:
	return _bucles.has(nombre) and _bucles[nombre].playing


## Para solo los bucles (latido, lluvia, ambiente...) y deja terminar los sonidos sueltos,
## por ejemplo el grito al morir mientras se pasa al Game Over.
func detener_bucles() -> void:
	for p in _bucles.values():
		p.stop()


## Para todo: útil al cambiar de escena (por ejemplo, al ir al game over).
func detener_todo() -> void:
	for p in _voces:
		p.stop()
	for p in _bucles.values():
		p.stop()


# ---------- Interno ----------

func _obtener(nombre: String) -> AudioStream:
	if _cache.has(nombre):
		return _cache[nombre]
	var stream: AudioStream = null
	if not CATALOGO.has(nombre):
		_avisar(nombre, "Sonidos: '%s' no está en CATALOGO." % nombre)
	else:
		for ext in EXTENSIONES:
			var ruta: String = CARPETA + CATALOGO[nombre] + ext
			if ResourceLoader.exists(ruta):
				stream = load(ruta)
				break
		if stream == null:
			_avisar(nombre, "Sonidos: falta el archivo de '%s' (%s%s.ogg/.mp3/.wav)."
					% [nombre, CARPETA, CATALOGO[nombre]])
	_cache[nombre] = stream
	return stream


func _voz_libre() -> AudioStreamPlayer:
	for p in _voces:
		if not p.playing:
			return p
	return _voces[0]       # todas ocupadas: se reutiliza la primera


func _configurar(p: AudioStreamPlayer, stream: AudioStream, volumen_db: float,
		pitch_aleatorio: float) -> void:
	p.stream = stream
	p.volume_db = volumen_db
	p.pitch_scale = 1.0 + randf_range(-pitch_aleatorio, pitch_aleatorio)


func _avisar(nombre: String, mensaje: String) -> void:
	if not _avisados.has(nombre):
		_avisados[nombre] = true
		push_warning(mensaje)
