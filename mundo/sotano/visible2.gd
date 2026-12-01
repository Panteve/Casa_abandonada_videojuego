extends Node3D

@onready var puerta_sotano: MeshInstance3D = $Sketchfab_Scene/Sketchfab_model/root/GLTF_SceneRootNode/body_163/Object_221
@onready var marco: MeshInstance3D = $Sketchfab_Scene/Sketchfab_model/root/GLTF_SceneRootNode/body_163/Object_223


func _ready() -> void:
	puerta_sotano.visible = false
	marco.visible = false
