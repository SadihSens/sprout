@tool
extends EditorScenePostImport
## Script de post-importación: elimina luces y cámaras que el FBX trae de su visor.
## Uso (una sola vez): selecciona modelos/sonic/sonic.fbx en el FileSystem,
## en la pestaña Import busca "Import Script > Path", elige este archivo y pulsa Reimport.


func _post_import(escena: Node) -> Object:
	for clase in ["Light3D", "Camera3D"]:
		for nodo in escena.find_children("*", clase, true, false):
			nodo.get_parent().remove_child(nodo)
			nodo.free()
	return escena
