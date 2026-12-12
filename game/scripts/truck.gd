# Implements GDD 1 (Primary Game Loop: sell by truck) and 2 (bottling onto the truck) for Prototype 0.
# Holds the truck's load, the jar crate beside the centrifuge, and the trip. Jars bottled while the truck
# is away go to the crate (no limit); when the truck returns, crate jars load onto it up to its capacity.
# 0.1.2 (game/specs/0.1.2-bottling-and-sale.md): the crate shows empty jars on CrateEmpties (config crate_empty_jars_shown, unlimited supply)
# and full jars on CrateFulls. Counts change at once; the jars' flights (spigot to truck or crate, crate to truck on return) are visual:
# a jar still in the air is not drawn at its destination until it lands.
# Visual (0.1 Harvest, game/specs/0.1-harvest.md): the pickup comes from truck.tscn (wheels WheelFL/FR/RL/RR, marker BedJars); one jar
# (jar.tscn) per loaded jar on the bed, crate jars on the JarCrate node's CrateJars marker. The wheels roll from the truck's real
# movement, so the roll always matches the direction of travel.
# Every tunable is read from the config when used. Never name a member `load` (it shadows the global).
class_name Truck
extends Node3D

signal load_changed(loaded_jars: int, crate_jars: int)
signal sold   # the sale was made (0.3.5 row 3: the money is held on the truck, not credited); `departed` follows once the bed jars have landed
signal departed
signal return_leg   # 0.3.5 row 9: the away truck starts its drive back (truck_arrive sounds)
signal returned
signal paid(amount: int)   # 0.3.5 row 3: the held sale money was credited to Economy on return (the coins-to-counter juice and sale_coins follow)

const JarFlight := preload("res://scripts/jar_flight.gd")
const JAR_STEP: float = 0.34        # spacing of the crate's jars (a jar is 0.34 wide), 3 per row
const CRATE_JARS_SHOWN: int = 10   # the crate shows at most 10 jars, a count label shows the rest (spec)
const BED_JARS_SHOWN: int = 30     # most jar meshes built on the bed (the truck capacity can be raised in Dev mode)
const JAR_SCENE_PATH := "res://scenes/props/jar.tscn"
const WHEEL_NAMES: Array[String] = ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]

@export var config: GameConfig = GameConfig.live()
## The crate node (a sibling) that shows the waiting jars.
@export var crate_path: NodePath = ^"../JarCrate"
## Direction the truck drives off along the ground, in the truck's parent space.
@export var exit_direction: Vector3 = Vector3(1.0, 0.0, 0.0)

var loaded_jars: int = 0
var crate_jars: int = 0
var away: bool = false
var trip_elapsed: float = 0.0
var trip_jars: int = 0    # 12/6: jars sold this trip, shown on the bed until the return leg
var held_money: int = 0   # 0.3.5 row 3: the sale amount carried while the truck is away; credited on return

var capacity: int:
	get:
		return config.truck_capacity_jars

var _home: Vector3 = Vector3.ZERO
var _bed_jars: Array[Node3D] = []
var _crate_jar_meshes: Array[Node3D] = []
var _crate_label: Label3D
var _jar_scene: PackedScene
var _wheels: Array[Node3D] = []
var _last_global: Vector3 = Vector3.ZERO
var _crate_empty_meshes: Array[Node3D] = []
var _flying_to_bed: int = 0      # jars counted on the truck whose flight has not landed yet
var _flying_to_crate: int = 0    # jars counted in the crate whose flight has not landed yet
var _empties_marker: Node3D
var _return_leg_sent: bool = false     # row 9: return_leg emitted this trip
var _coin_meshes: Array[MeshInstance3D] = []   # row 3: the coin stack on the bed (shown while away with held money)
var _departure_pending: bool = false   # item 13: sold, waiting for the bed jars in flight to land


## 0.4 item 10 (save_game.gd): bed and crate jars and the money held for a trip. A sold load is gone from the bed (its money is the held money).
func save_state() -> Dictionary:
	return {"loaded": 0 if _departure_pending else loaded_jars, "crate": crate_jars, "held": held_money}


## Takes a saved state: the truck comes back home with its jars, and any money held for a trip is credited now.
func load_state(d: Dictionary) -> void:
	loaded_jars = clampi(int(d.get("loaded", 0)), 0, capacity)
	crate_jars = maxi(int(d.get("crate", 0)), 0)
	held_money = maxi(int(d.get("held", 0)), 0)
	away = false
	_departure_pending = false
	_return_leg_sent = false
	trip_elapsed = 0.0
	trip_jars = 0
	_flying_to_bed = 0
	_flying_to_crate = 0
	position = _home
	_pay_held()
	_changed()


## Where the truck stands at home, in world space (for framing the camera while it is away).
func home_global_position() -> Vector3:
	var parent: Node3D = get_parent() as Node3D
	if parent != null and parent.is_inside_tree():
		return parent.global_transform * _home
	return _home


func is_full() -> bool:
	return loaded_jars >= capacity


## Full and home: the Sell icon may show.
func can_sell() -> bool:
	if away or _departure_pending:
		return false
	if is_full():
		return true
	return auto_sell_owned() and loaded_jars > 0   # 0.2 item 6: with Auto-Sell owned, Sell stays pressable for a part load


## What the load is worth at the current jar value.
func load_value() -> int:
	var per_jar: float = float(config.sale_value_per_jar) + config.artisanal_value_per_level * float(UpgradeLevel.of("artisanal"))   # 0.4 item 7: same value as Economy.jar_value()
	return floori(float(loaded_jars) * per_jar)


## A bottled jar: onto the truck if it is home and not full, else into the crate. With `from` (world space, the spigot) the jar
## flies there after `delay`; without it the jar simply appears. `carrier` is the jar already at the spigot (JarFlight.fetch), which
## is the one that flies on; without one a new jar is drawn.
func receive_jar(from: Variant = null, delay: float = 0.0, carrier: Node3D = null) -> void:
	var to_bed: bool = not away and not _departure_pending and loaded_jars < capacity
	if to_bed:
		loaded_jars += 1
	else:
		crate_jars += 1
	var slot: int = (loaded_jars if to_bed else crate_jars) - 1
	var target: Node3D = _slot_node(_bed_jars if to_bed else _crate_jar_meshes, slot)
	if from is Vector3 and target != null and is_inside_tree():
		if to_bed:
			_flying_to_bed += 1
		else:
			_flying_to_crate += 1
		_fly(from as Vector3, target.global_position, delay, target, to_bed, carrier)
	elif carrier != null:
		carrier.queue_free()
	_changed()


## Where empty jars leave the crate (world space): the CrateEmpties marker, else the truck itself.
func empties_position() -> Vector3:
	if _empties_marker != null and _empties_marker.is_inside_tree():
		return _empties_marker.global_position
	return global_position if is_inside_tree() else position


func _slot_node(list: Array[Node3D], slot: int) -> Node3D:
	if slot < 0 or slot >= list.size():
		return null
	return list[slot]


## Flies one full jar to `target` (a hidden slot jar); the slot shows when it lands.
func _fly(from: Vector3, to: Vector3, delay: float, target: Node3D, to_bed: bool, carrier: Node3D = null) -> void:
	var jar_scale: float = target.global_transform.basis.get_scale().x
	var landed: Callable = func() -> void:
		if to_bed:
			_flying_to_bed = maxi(_flying_to_bed - 1, 0)
		else:
			_flying_to_crate = maxi(_flying_to_crate - 1, 0)
		_refresh_jars()
		_try_depart()
	if carrier != null:
		JarFlight.send(self, carrier, to, config.jar_fly_seconds, config.cell_fly_arc, delay, jar_scale, landed)
	else:
		JarFlight.launch(self, from, to, config.jar_fly_seconds, config.cell_fly_arc, delay, true, jar_scale, landed)


## Sells the load: the money is held on the truck (credited on its return, 0.3.5 row 3), the truck empties and is sent off.
## Returns the amount (0 if it cannot sell).
func sell() -> int:
	if not can_sell():
		return 0
	var amount: int = load_value()
	held_money += amount
	_departure_pending = true   # 0.2 item 13: the truck leaves only once every jar flying to its bed has landed
	sold.emit()
	_try_depart()
	return amount


## Item 13: sends the sold truck off once no jar is still flying to its bed.
func _try_depart() -> void:
	if not _departure_pending or _flying_to_bed > 0:
		return
	_departure_pending = false
	trip_jars = loaded_jars   # 12/6 play-test: the sold jars stay on the bed for the outbound leg (they vanished at the engine start)
	loaded_jars = 0
	away = true
	trip_elapsed = 0.0
	_return_leg_sent = false
	departed.emit()
	_changed()


## Credits the held sale money to the Economy (looked up by path so the script also compiles in --script test runs).
func _pay_held() -> int:
	var amount: int = held_money
	held_money = 0
	if amount > 0:
		var economy: Node = get_node_or_null("/root/Economy")
		if economy != null:
			economy.earn(amount)
	return amount


## Dev mode: empties the truck and brings it home (the crate is kept; held sale money is credited so none is lost).
func reset_home() -> void:
	_pay_held()
	loaded_jars = 0
	_departure_pending = false
	away = false
	trip_elapsed = 0.0
	position = _home
	_changed()


## Per-frame logic, separate from _process so it can be tested headless.
func advance(delta: float) -> void:
	if _departure_pending:
		_try_depart()
		return
	if not away:
		# 0.1.4 item 21: a home truck with room takes every waiting crate jar (Dev reset_home or a raised capacity left them behind)
		var room: int = mini(crate_jars, maxi(capacity - loaded_jars, 0))
		if room > 0:
			_load_crate_jars(room)
			_changed()
		if auto_sell_owned() and is_full():
			sell()   # 0.2 item 6: leaves by itself when the bed is full, full price, exactly as a Sell press
		return
	trip_elapsed += delta
	if not _return_leg_sent and trip_elapsed >= return_leg_start():
		_return_leg_sent = true
		return_leg.emit()
		_refresh_jars()   # row 16: the coin stack appears now
	if trip_elapsed >= trip_seconds():
		away = false
		trip_elapsed = 0.0
		var moved: int = mini(crate_jars, maxi(capacity - loaded_jars, 0))
		_load_crate_jars(moved)
		var paid_amount: int = _pay_held()   # the money lands on return; the coins fly from the truck to the counter
		returned.emit()
		if paid_amount > 0:
			paid.emit(paid_amount)
		_changed()


## Trip time at which the truck starts its drive back (the start of the last slice, as in away_fraction).
func return_leg_start() -> float:
	var wait: float = engine_wait()
	var slice: float = clampf(config.truck_slide_fraction, 0.01, 0.5)
	return wait + (trip_seconds() - wait) * (1.0 - slice)


## Seconds the departed truck sits still with its engine starting (part of the trip; at most half of it).
func engine_wait() -> float:
	return clampf(config.truck_engine_start_seconds, 0.0, trip_seconds() * 0.5)


## Away and past the engine start: the wheels roll, the dust and bounce play.
func is_driving() -> bool:
	return away and trip_elapsed >= engine_wait()


## 0 at home, 1 fully off-screen: drives off over the first slice of the trip and back over the last.
func away_fraction() -> float:
	if not away:
		return 0.0
	var trip: float = maxf(trip_seconds(), 0.001)
	var slice: float = clampf(config.truck_slide_fraction, 0.01, 0.5)
	var wait: float = engine_wait()
	if trip_elapsed < wait:
		return 0.0   # engine starting: the truck sits still
	var p: float = clampf((trip_elapsed - wait) / maxf(trip - wait, 0.001), 0.0, 1.0)   # the trip's total time is unchanged
	if p < slice:
		return p / slice
	if p > 1.0 - slice:
		return (1.0 - p) / slice
	return 1.0


## The truck is home: `moved` crate jars go onto it (counted at once; each flies from its crate slot to its bed slot).
func _load_crate_jars(moved: int) -> void:
	for k in moved:
		var crate_slot: int = crate_jars - 1
		var bed_slot: int = loaded_jars
		loaded_jars += 1
		crate_jars -= 1
		var from_node: Node3D = _slot_node(_crate_jar_meshes, crate_slot)
		var target: Node3D = _slot_node(_bed_jars, bed_slot)
		if from_node != null and target != null and is_inside_tree():
			_flying_to_bed += 1
			_fly(from_node.global_position, target.global_position, config.pile_load_stagger_seconds * float(k), target, true)


func _changed() -> void:
	_refresh_jars()
	load_changed.emit(loaded_jars, crate_jars)


# --- visuals ---

func _ready() -> void:
	_home = position
	if ResourceLoader.exists(JAR_SCENE_PATH):
		_jar_scene = load(JAR_SCENE_PATH) as PackedScene
	else:
		CellFlight.warn_once(JAR_SCENE_PATH, "%s not found (Bob builds it): no jars are drawn." % JAR_SCENE_PATH)
	for wheel_name in WHEEL_NAMES:
		var wheel: Node3D = find_child(wheel_name, true, false) as Node3D
		if wheel != null:
			_wheels.append(wheel)
	if _wheels.is_empty():
		CellFlight.warn_once("TruckWheels", "truck.gd: no WheelFL/FR/RL/RR nodes (see game/specs/0.1-harvest.md, truck.tscn).")
	_build_bed_jars()
	_build_crate_jars()
	_build_coin_stack()
	_refresh_jars()
	_last_global = global_position if is_inside_tree() else position
	_apply_delivery_look(true)


## 0.2 item 5 look: which part groups show at a Faster Delivery level (0 none; Stacks 1..4; DecalsSmall only 2; DecalsBold 3..4; FlamesTop only 4; Level5 (spoiler, ram bar) only 5, 0.3.6 item 10).
static func groups_shown(level: int) -> Dictionary:
	return {
		"Level5": level >= 5,
		"Stacks": level >= 1,
		"DecalsSmall": level == 2,
		"DecalsBold": level >= 3,
		"FlamesTop": level >= 4,
	}


## Test hook: a level >= 0 replaces the Economy's Faster Delivery level.
var delivery_level_override: int = -1
var _look_level: int = -1


func delivery_level() -> int:
	return delivery_level_override if delivery_level_override >= 0 else UpgradeLevel.of("faster_delivery")


## 0.2 item 5: trip time = truck_trip_seconds x (1 - faster_delivery_trip_cut_per_level x level), level clamped to the max.
func trip_seconds() -> float:
	var level: int = clampi(delivery_level(), 0, config.faster_delivery_max_level)
	return config.truck_trip_seconds * maxf(1.0 - config.faster_delivery_trip_cut_per_level * float(level), 0.0)


## Test hook: 1 or 0 replaces the Economy's Auto-Sell ownership (-1 = ask Economy).
var auto_sell_override: int = -1


## 0.2 item 6: Auto-Sell is owned (Economy level of "auto_sell" >= 1).
func auto_sell_owned() -> bool:
	if auto_sell_override >= 0:
		return auto_sell_override > 0
	return UpgradeLevel.of("auto_sell") >= 1


## Shows the groups for the current level (cheap: only touches nodes when the level changed).
func _apply_delivery_look(force: bool = false) -> void:
	var level: int = delivery_level()
	if level == _look_level and not force:
		return
	_look_level = level
	var shown: Dictionary = groups_shown(level)
	for group_name: String in shown:
		var node: Node3D = find_child(group_name, true, false) as Node3D
		if node != null:
			node.visible = shown[group_name]


func _new_jar() -> Node3D:
	if _jar_scene == null:
		return null
	return _jar_scene.instantiate() as Node3D


func _build_bed_jars() -> void:
	var marker: Node3D = find_child("BedJars", true, false) as Node3D
	if marker == null:
		CellFlight.warn_once("BedJars", "truck.gd: no BedJars marker (see game/specs/0.1-harvest.md, truck.tscn).")
		return
	for i in BED_JARS_SHOWN:
		var jar: Node3D = _new_jar()
		if jar == null:
			return
		jar.name = "BedJar%d" % i
		var col: int = i % 5
		var row: int = (i / 5) % 2
		var layer: int = i / 10
		jar.position = Vector3(0.4 * float(col), 0.3 * float(layer), 0.6 * float(row))
		jar.visible = false
		JarFill.set_full(jar)
		marker.add_child(jar)
		_bed_jars.append(jar)


## Row 3: placeholder coin stack on the bed (flat gold cylinders, STYLE_GUIDE gold token), hidden until the truck is away with held money.
func _build_coin_stack() -> void:
	var marker: Node3D = find_child("BedJars", true, false) as Node3D
	if marker == null:
		return
	var stack := Node3D.new()
	stack.name = "CoinStack"
	add_child(stack)
	stack.position = to_local(marker.global_position) + Vector3(0.8, 0.0, 0.3)
	# Row 16: the accepted Auto-Sell preview's coin (auto_sell.tscn Pose/Coins): coin_gold.tres cylinders, 0.07 thick, stacked 0.08 apart with a small x/z wobble
	var mesh := CylinderMesh.new()
	mesh.top_radius = config.truck_coin_radius
	mesh.bottom_radius = config.truck_coin_radius
	mesh.height = config.truck_coin_height
	mesh.material = load("res://materials/coin_gold.tres") as Material
	var wobble: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.012, -0.01), Vector2(-0.015, 0.012), Vector2(0.01, 0.008), Vector2(-0.008, -0.012)]   # the preview's Coin1..5 x/z
	var rs: float = config.truck_coin_radius / 0.12
	var hs: float = config.truck_coin_height / 0.07
	for i in maxi(config.truck_coin_stack_max, 0):
		var coin := MeshInstance3D.new()
		coin.name = "Coin%d" % i
		coin.mesh = mesh
		var column: int = i / 5
		var w: Vector2 = wobble[i % 5] * rs
		coin.position = Vector3(float(column) * (config.truck_coin_radius * 2.0 + 0.04) + w.x, 0.08 * hs * float(i % 5) + config.truck_coin_height * 0.5, w.y + 0.06 * rs * float(column % 2))
		coin.visible = false
		stack.add_child(coin)
		_coin_meshes.append(coin)


## Coin meshes shown now: one per truck_coin_value of the held money (at least one while any is held), capped by truck_coin_stack_max.
func coins_shown() -> int:
	if not away or held_money <= 0 or not _return_leg_sent:   # row 16: only on the return leg
		return 0
	var per: int = maxi(config.truck_coin_value, 1)
	return mini(maxi(ceili(float(held_money) / float(per)), 1), maxi(config.truck_coin_stack_max, 0))


func _build_crate_jars() -> void:
	var crate: Node3D = get_node_or_null(crate_path) as Node3D
	if crate == null:
		return
	_empties_marker = crate.find_child("CrateEmpties", true, false) as Node3D
	if _empties_marker == null:
		CellFlight.warn_once("CrateEmpties", "truck.gd: no CrateEmpties marker on the crate (see game/specs/0.1.2-bottling-and-sale.md, jar_crate.tscn): no empty jars are drawn.")
	else:
		for i in maxi(config.crate_empty_jars_shown, 0):
			var empty: Node3D = _new_jar()
			if empty == null:
				break
			empty.name = "CrateEmpty%d" % i
			empty.position = Vector3(JAR_STEP * float(i % 3), 0.0, JAR_STEP * float(i / 3))
			JarFill.set_fraction(empty, 0.0)
			_empties_marker.add_child(empty)
			_crate_empty_meshes.append(empty)
	var marker: Node3D = crate.find_child("CrateFulls", true, false) as Node3D
	if marker == null:
		marker = crate.find_child("CrateJars", true, false) as Node3D   # 0.1's name, until the 0.1.2 crate scene is in
	if marker == null:
		CellFlight.warn_once("CrateFulls", "truck.gd: no CrateFulls marker on the crate (see game/specs/0.1.2-bottling-and-sale.md, jar_crate.tscn).")
	else:
		for i in CRATE_JARS_SHOWN:
			var jar: Node3D = _new_jar()
			if jar == null:
				break
			jar.name = "CrateJar%d" % i
			jar.position = Vector3(JAR_STEP * float(i % 3), 0.0, JAR_STEP * float(i / 3))
			jar.visible = false
			JarFill.set_full(jar)
			marker.add_child(jar)
			_crate_jar_meshes.append(jar)
	_crate_label = Label3D.new()
	_crate_label.name = "CrateCountLabel"
	_crate_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_crate_label.pixel_size = 0.02
	_crate_label.position = Vector3(0.0, 1.4, 0.0)
	_crate_label.visible = false
	crate.add_child(_crate_label)


func _refresh_jars() -> void:
	var bed_shown: int = maxi(loaded_jars - _flying_to_bed, 0)
	if away and not _return_leg_sent:
		bed_shown = trip_jars   # outbound: the sold load rides away; the coin stack replaces it on the return leg
	bed_shown = mini(bed_shown, _bed_jars.size())
	var crate_shown: int = maxi(crate_jars - _flying_to_crate, 0)
	for i in _bed_jars.size():
		_bed_jars[i].visible = i < bed_shown
	for i in _crate_jar_meshes.size():
		_crate_jar_meshes[i].visible = i < crate_shown
	var coins: int = coins_shown()
	for i in _coin_meshes.size():
		_coin_meshes[i].visible = i < coins
	var empties: int = maxi(config.crate_empty_jars_shown, 0)
	for i in _crate_empty_meshes.size():
		_crate_empty_meshes[i].visible = i < empties
	if _crate_label != null:
		var extra: int = crate_jars - CRATE_JARS_SHOWN
		_crate_label.visible = extra > 0
		_crate_label.text = "+%d" % extra


## Places the truck for its trip and rolls the wheels by the distance it actually moved since the last call.
## Called every frame from _process; tests call it after advance().
func update_pose() -> void:
	if not is_inside_tree():
		return
	position = _home + exit_direction.normalized() * config.truck_slide_distance * away_fraction()
	roll_wheels(global_position - _last_global)
	_last_global = global_position


## Rolls every wheel for a world-space displacement of the truck. A wheel rolling without slipping turns with
## angular velocity (up x velocity) / radius; the wheel spins about its own axle (local +Y), so forward, reverse and turning
## all roll the right way.
func roll_wheels(displacement: Vector3) -> void:
	if displacement.length_squared() < 1.0e-12:
		return
	var roll: Vector3 = Vector3.UP.cross(displacement)
	for wheel in _wheels:
		var mesh_instance: MeshInstance3D = wheel as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var base_radius: float = 0.0
		if mesh_instance.mesh is CylinderMesh:
			base_radius = (mesh_instance.mesh as CylinderMesh).top_radius   # exact, and the headless renderer cannot give an AABB
		else:
			base_radius = mesh_instance.mesh.get_aabb().size.x * 0.5        # an asset-pack wheel mesh
		var radius: float = base_radius * wheel.global_transform.basis.get_scale().x
		var axle: Vector3 = wheel.global_transform.basis.y.normalized()
		wheel.rotate_object_local(Vector3.UP, roll.dot(axle) / maxf(radius, 0.001))


func _process(delta: float) -> void:
	advance(delta)
	update_pose()
	_apply_delivery_look()
	_juice_tick(delta)


# --- 0.3.5 item 6: bounce, bob, exhaust and dust (visual only: the trip reads `position`, the bob moves only the child meshes) ---

var _bob_t: float = 0.0
var _bounce_t: float = -1.0       # seconds since leaving; < 0 = no bounce running
var _puff_t: float = 0.0
var _was_away: bool = false
var _base_y: Dictionary = {}      # child Node3D -> its rest y
var _bob_applied: bool = false


func _juice_tick(delta: float) -> void:
	var juice: Juice = Juice.instance
	var allowed: bool = config.juice_enabled and (juice == null or not juice.reduce_motion)
	var driving: bool = is_driving()   # no dust, bounce or bob during the engine start
	if driving and not _was_away:
		_bounce_t = 0.0
		_bob_t = 0.0
		_puff_t = 0.0
		if allowed:
			_dust(juice)
	_was_away = driving
	var offset: float = 0.0
	if allowed and driving:
		_bob_t += delta
		offset = config.truck_bob_amplitude * sin(TAU * _bob_t / maxf(config.truck_bob_seconds, 0.01))
		_puff_t += delta
		if _puff_t >= config.truck_exhaust_puff_seconds:
			_puff_t = 0.0
			_exhaust(juice)
	if _bounce_t >= 0.0:
		_bounce_t += delta
		var length: float = maxf(config.truck_depart_bounce_seconds, 0.01)
		if _bounce_t >= length or not allowed:
			_bounce_t = -1.0
		else:
			offset += config.truck_depart_bounce * sin(PI * _bounce_t / length)
	_set_body_offset(offset)


## Lifts every child of the truck (meshes, jars, markers) by `offset`; the truck node's own position is never touched.
func _set_body_offset(offset: float) -> void:
	if offset == 0.0 and not _bob_applied:
		return
	for child in get_children():
		var node: Node3D = child as Node3D
		if node == null:
			continue
		if not _base_y.has(node):
			if _bob_applied:
				continue   # a node added while lifted has no rest height recorded
			_base_y[node] = node.position.y
		node.position.y = float(_base_y[node]) + offset
	_bob_applied = offset != 0.0


func _exhaust(juice: Juice) -> void:
	var stack: Node3D = find_child("ExhaustStack", true, false) as Node3D
	if juice != null and stack != null and stack.is_inside_tree():
		juice.burst("exhaust_puff", stack.global_position)


func _dust(juice: Juice) -> void:
	if juice == null:
		return
	for k in maxi(config.truck_dust_count, 0):
		if _wheels.is_empty():
			return
		var wheel: Node3D = _wheels[k % _wheels.size()]
		if wheel.is_inside_tree():
			juice.burst("truck_dust", wheel.global_position)
