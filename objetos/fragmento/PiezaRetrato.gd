class_name PiezaRetrato
extends MeshInstance3D

@export var textura: Texture2D
@export var columnas: int = 3
@export var filas: int = 2
@export var tamano_total := Vector2(1.4, 1)   # tamaño del cuadro completo, en metros
@export var indice: int = 0
@export var posicionar_en_cuadro: bool = false   # true solo en las piezas del cuadro


func _ready() -> void:
	var padre := get_parent()
	var item = padre.get("item") if padre != null else null
	if item != null and item.get("tipo") == "fragmento":
		textura = item.get("textura_retrato")
		columnas = item.get("columnas")
		filas = item.get("filas")
		indice = item.get("id_fragmento")	
		
	configurar(indice)


func configurar(i: int) -> void:
	var col := i % columnas
	var fila := floori(float(i) / columnas)

	# Tamaño de cada trozo.
	var quad := QuadMesh.new()
	quad.size = Vector2(tamano_total.x / columnas, tamano_total.y / filas)
	mesh = quad

	# Material que enseña solo su porción de la imagen.
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = textura
	mat.uv1_scale = Vector3(1.0 / columnas, 1.0 / filas, 1.0)
	mat.uv1_offset = Vector3(float(col) / columnas, float(fila) / filas, 0.0)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED   # visible por ambas caras
	material_override = mat

	# Colocar la pieza en su hueco dentro del cuadro.
	if posicionar_en_cuadro:
		position = Vector3(
			(col - (columnas - 1) / 2.0) * quad.size.x,
			((filas - 1) / 2.0 - fila) * quad.size.y,
			0.005   # ligeramente delante del fondo para evitar parpadeo
		)
		
