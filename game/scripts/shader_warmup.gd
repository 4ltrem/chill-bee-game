# Implements 0.3.3 item 17 (C17 fix round, game/reports/builds/0.3.3/report.md): draws every material the zooms first show once,
# while a cover (the web loader or the WelcomeOverlay) still hides the game, so the Compatibility renderer compiles its shaders then
# and not on the first swipe or crank. Instances are tiny, a few frames in front of the camera, then freed. Loaded by preload (no class_name).
extends Node3D

signal finished

const MATERIALS: Array[String] = [
	"cell_capped", "cell_uncapped", "cell_extracted", "comb_melting", "honey_level", "jar_amber", "glass", "steel", "steel_dark",
	"wood", "rim_grey", "rim_mark", "crank_arm", "crank_handle", "spigot",
]
const FRAMES: int = 3
const DISTANCE: float = 1.5     # metres in front of the camera
const TINY: float = 0.02        # drawn almost to a point; the shader still compiles


## Starts the warm-up; `camera` places the instances in its view. Safe headless and without the scenes (those are skipped).
func start(camera: Camera3D) -> void:
	if camera == null or not camera.is_inside_tree():
		notify_web()
		finished.emit()
		queue_free()
		return
	camera.add_child(self)
	position = Vector3(0.0, 0.0, -DISTANCE)
	scale = Vector3.ONE * TINY
	for file_name: String in MATERIALS:
		var mat: Material = CellFlight.material(file_name)
		if mat == null:
			continue
		var cell: Node3D = CellFlight.make_cell(mat)   # scraped, flying, pile and bucket cells use these materials on the cell mesh
		if cell != null:
			add_child(cell)
		var level := MeshInstance3D.new()              # honey level and other flat meshes (a box and a cylinder cover the usual mesh shaders)
		level.mesh = CylinderMesh.new()
		level.material_override = mat
		add_child(level)
	var jar: Node3D = preload("res://scripts/jar_flight.gd").make_jar()   # jar fill and lid, both shown so the hidden meshes draw too
	if jar != null:
		add_child(jar)
		JarFill.set_fraction(jar, 1.0)
	_finish.call_deferred()


func _finish() -> void:
	for i in FRAMES:
		await get_tree().process_frame
	if is_inside_tree():
		get_parent().remove_child(self)
	notify_web()
	finished.emit()
	queue_free()


## Tells web/shell.html the game may be uncovered (it also gives up after about 5 s). A no-op off the web.
static func notify_web() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("if (window.chillBeeWarmed) { window.chillBeeWarmed(); }", true)
