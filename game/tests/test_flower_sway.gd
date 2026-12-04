extends "res://tests/test_juice.gd"

# Quinn: 0.3.5 item 11 (flower sway), written from game/specs/0.3.5-juice-pass.md, contract line T11.1.
# Spec names used: material flower_default.tres (shader parameters flower_sway_amplitude, flower_sway_speed), config flower_sway_amplitude /
# flower_sway_speed / juice_enabled, the Reduce motion setting (settings node, group settings_ui: set_reduce_motion(on)).
# Every number is read from the config; the material is the one the planted flower patches (group flower_patch, child Blossoms) really draw with.


## The sway ShaderMaterials the flower patches of main draw their blossoms with (empty when none).
func _fs_materials() -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for patch: Node in get_nodes_in_group("flower_patch"):
		var blossoms: Node = patch.find_child("Blossoms", true, false)
		if blossoms == null:
			continue
		for head: Node in blossoms.get_children():
			var mi: MeshInstance3D = head as MeshInstance3D
			if mi != null and mi.material_override is ShaderMaterial:
				out.append(mi.material_override as ShaderMaterial)
	return out


## True when every flower material holds `expected` as its sway amplitude; the count of materials is returned in `n`.
func _fs_all_amplitude(expected: float, L: String, what: String) -> void:
	var mats: Array[ShaderMaterial] = _fs_materials()
	ck(not mats.is_empty(), "%s step %s: the farm has flower blossoms drawn with a shader material" % [L, what])
	for mat in mats:
		near(float(mat.get_shader_parameter("flower_sway_amplitude")), expected, "%s step %s: the flower material's sway amplitude" % [L, what])


# goal T11.1
## Reduce motion on: every flower's sway amplitude is 0; off again: the config amplitude; juice_enabled false from the start: 0 too (shots stay still).
func t_flower_sway_amplitude_is_zero_with_reduce_motion_on_twice() -> void:
	var m: Node = await _jc_main(true)
	if m == null:
		_fin()
		return
	var amp: float = float(cv("flower_sway_amplitude"))
	var ui: Node = null
	for n in get_nodes_in_group("settings_ui"):
		ui = n
	ck(ui != null and amp > 0.0, "step open: the settings node exists and the config sway amplitude is above 0 (%s)" % str(amp))
	if ui == null:
		_fin()
		return
	for run in [1, 2]:
		var L: String = "run %d" % run
		ui.call("set_reduce_motion", false)
		await _frames(3)
		_fs_all_amplitude(amp, L, "reduce motion off")
		near(float(_fs_materials()[0].get_shader_parameter("flower_sway_speed")), float(cv("flower_sway_speed")), "%s step reduce motion off: the sway speed is the config value" % L)
		ui.call("set_reduce_motion", true)
		await _frames(3)
		_fs_all_amplitude(0.0, L, "reduce motion on")
		ui.call("set_reduce_motion", false)
		await _frames(3)
		_fs_all_amplitude(amp, L, "reduce motion back off")
	ui.call("set_reduce_motion", false)
	_fin()


# goal T11.1
## juice_enabled false: the flower material's sway amplitude is 0 even with Reduce motion off.
func t_flower_sway_amplitude_is_zero_with_juice_disabled_twice() -> void:
	var m: Node = await _jc_main(false)
	if m == null:
		_fin()
		return
	ck(float(cv("flower_sway_amplitude")) > 0.0, "step open: the config sway amplitude is above 0, so a 0 below comes from juice_enabled")
	for run in [1, 2]:
		await _frames(3)
		_fs_all_amplitude(0.0, "run %d" % run, "juice_enabled false")
	_fin()
