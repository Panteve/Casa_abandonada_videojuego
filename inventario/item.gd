class_name Item
extends Resource

@export var nombre: String = ""
@export var icono: Texture2D


@export_enum("normal", "nota", "llave", "cuchillo", "fragmento") var tipo: String = "normal"

@export_multiline var contenido: String = ""

# Identificador del fragmento del retrato.
@export var id_fragmento: int = -1

# Solo para fragmentos: imagen completa del retrato y cuadrícula.
@export var textura_retrato: Texture2D
@export var columnas: int = 3
@export var filas: int = 2


func obtener_icono() -> Texture2D:
	# Si ya tiene un icono asignado a mano, se respeta.
	if icono != null:
		return icono

	# Si es un fragmento, se genera el recorte automáticamente.
	if tipo == "fragmento" and textura_retrato != null and id_fragmento >= 0:
		var col := id_fragmento % columnas
		var fila := floori(float(id_fragmento) / columnas)
		var tam := textura_retrato.get_size()
		var ancho := tam.x / columnas
		var alto := tam.y / filas

		var atlas := AtlasTexture.new()
		atlas.atlas = textura_retrato
		atlas.region = Rect2(col * ancho, fila * alto, ancho, alto)
		icono = atlas   # se guarda para no recalcularlo
		return icono

	return null
