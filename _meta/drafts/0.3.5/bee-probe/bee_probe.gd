# Diagnosis probe (12/5, invisible farm bees): loads main.tscn as ui_compare_shots.gd does (show_welcome off),
# waits 1 s, prints the Bees node's state. Run: godot --path game -s ../_meta/drafts/0.3.5/bee-probe/bee_probe.gd
extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var cfg: Resource = root.get_node("Economy").get("config")
	cfg.set("show_welcome", false)
	root.get_node("Economy").call("reset")
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for k in 60:
		await process_frame
	var b: MultiMeshInstance3D = main.find_child("Bees", true, false) as MultiMeshInstance3D
	print("PROBE bees node: ", b, " visible_in_tree=", b.is_visible_in_tree(), " process_mode=", b.process_mode, " can_process=", b.can_process(), " processing=", b.is_processing())
	print("PROBE drawn=", b.call("drawn_count"), " bee_count=", root.get_node("Economy").call("bee_count"), " mm.count=", b.multimesh.instance_count, " visible_count=", b.multimesh.visible_instance_count)
	print("PROBE mesh=", b.multimesh.mesh, " surfaces=", b.multimesh.mesh.get_surface_count() if b.multimesh.mesh else -1, " mesh_aabb=", b.multimesh.mesh.get_aabb() if b.multimesh.mesh else AABB())
	print("PROBE mm_aabb=", b.multimesh.get_aabb(), " global_xf=", b.global_transform)
	for i in mini(3, b.multimesh.instance_count):
		print("PROBE inst ", i, " ", b.multimesh.get_instance_transform(i))
	print("PROBE home=", b.get("_home"), " targets=", b.get("_targets"))
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	if cam != null and b.multimesh.instance_count > 0:
		var p: Vector3 = b.to_global(b.multimesh.get_instance_transform(0).origin)
		print("PROBE cam=", cam.get_path(), " inst0 world=", p, " screen=", cam.unproject_position(p), " behind=", cam.is_position_behind(p))
	for c in b.get_children():
		print("PROBE child ", c.name, " ", c.get_class(), " surfaces=", (c as MultiMeshInstance3D).multimesh.mesh.get_surface_count())
	var bee: Node = (load("res://scenes/props/bee.tscn") as PackedScene).instantiate()
	var found: Array = bee.find_children("*", "MeshInstance3D", true, false)
	print("PROBE bee.tscn mesh instances: ", found.size())
	for mi in found.slice(0, 2):
		var m: Mesh = (mi as MeshInstance3D).mesh
		var arr: Array = (m as PrimitiveMesh).get_mesh_arrays()
		print("PROBE ", mi.name, " ", m.get_class(), " mat=", m.get("material"), " arr.size=", arr.size(), " verts=", (arr[Mesh.ARRAY_VERTEX].size() if arr.size() > 0 and arr[Mesh.ARRAY_VERTEX] != null else -1))
	var g: Dictionary = {}
	b.call("_bake_into", g, (found[0] as MeshInstance3D).mesh, Transform3D.IDENTITY)
	for mat in g:
		print("PROBE after _bake_into: v=", (g[mat]["v"] as PackedVector3Array).size(), " i=", (g[mat]["i"] as PackedInt32Array).size())
	var d: Dictionary = {"v": PackedVector3Array()}
	(d["v"] as PackedVector3Array).append(Vector3.ONE)
	print("PROBE cast-append size=", (d["v"] as PackedVector3Array).size())
	bee.free()
	quit()
