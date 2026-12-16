extends SceneTree
## Run: godot --headless --path . --script res://tests/furniture_test.gd
## Uses the actual market scene, visuals and collision bodies; no recordings.

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _wait_for_physics() -> void:
	await physics_frame
	await physics_frame
	await process_frame


func _place_actor(actor: CharacterBody2D, world_foot: Vector2) -> void:
	var foot: Node2D = actor.get_node("FurnitureFoot")
	actor.global_position += world_foot - foot.global_position


func _run() -> void:
	var scene = load("res://scenes/field/test1.tscn")
	if scene == null:
		_check(false, "market scene loads")
		quit(1)
		return
	var market = scene.instantiate()
	root.add_child(market)
	var objects: Node = market.get_node("FurnitureObjects")
	var player: CharacterBody2D = market.get_node("Maincharacter")
	var npc: CharacterBody2D = market.get_node("Npc1")
	# Disable player movement input and position both actors deterministically.
	player.set_physics_process(false)
	npc.set_physics_process(false)
	_check(player.is_in_group("furniture_actor"), "player tagged")
	_check(npc.is_in_group("furniture_actor") and npc.is_in_group("NPC"), "NPC tagged; interaction group retained")
	_check(objects.get_child_count() == 10, "one counter and nine shelves")
	var total_cells: int = market.get_node("FurnitureLayer").get_used_cells().size()
	_check(total_cells == 2, "wall sign stays on background")
	for furniture in objects.get_children():
		_check(furniture is StaticBody2D, "%s is a static body" % furniture.name)
		_check(furniture.get_node("Visual").collision_enabled == false, "%s visual cells are not solid" % furniture.name)
		total_cells += furniture.get_node("Visual").get_used_cells().size()
	_check(total_cells == 63, "all original furniture cells preserved exactly once")

	var shelf = objects.get_node("ProductShelf03")
	var other_shelf = objects.get_node("ProductShelf06")
	var counter = objects.get_node("CheckoutCounter")
	_place_actor(player, Vector2(115, 175))
	_place_actor(npc, Vector2(40, 175))
	await _wait_for_physics()
	_check(shelf.is_walkable_visual_point(shelf.to_global(Vector2(16, 18))), "shelf upper image is walkable")
	_check(not shelf.is_walkable_visual_point(shelf.to_global(Vector2(16, 36))), "shelf base is solid")
	_check(not shelf.is_walkable_visual_point(shelf.to_global(Vector2(16, 3))), "transparent top margin excluded")
	_check(not shelf.is_walkable_visual_point(shelf.to_global(Vector2(16, 44))), "transparent bottom margin excluded")
	_check(counter.is_walkable_visual_point(counter.to_global(Vector2(34, 28))), "counter register image is walkable")
	_check(not counter.is_walkable_visual_point(counter.to_global(Vector2(30, 44))), "counter horizontal base solid")
	_check(not counter.is_walkable_visual_point(counter.to_global(Vector2(56, 20))), "counter vertical part solid")
	_check(not counter.is_walkable_visual_point(counter.to_global(Vector2(8, 8))), "unpainted counter tile excluded")

	# Approach from the front: actual movement collision, not just a point query.
	_place_actor(player, shelf.to_global(Vector2(16, 45)))
	await _wait_for_physics()
	var hit: KinematicCollision2D = player.move_and_collide(Vector2(0, -12), true)
	_check(hit != null and hit.get_collider() == shelf, "player cannot pass through shelf base")
	_check(not shelf.is_occluded, "standing in front does not fade shelf")
	_place_actor(npc, other_shelf.to_global(Vector2(16, 62)))
	await _wait_for_physics()
	hit = npc.move_and_collide(Vector2(0, -30), true)
	_check(hit != null and hit.get_collider() == other_shelf, "NPC cannot pass through shelf base")
	_place_actor(npc, Vector2(40, 175))

	# Enter the visible non-solid image with each actor and verify independent fade.
	_place_actor(player, shelf.to_global(Vector2(16, 18)))
	await _wait_for_physics()
	_check(shelf.is_occluded, "player behind shelf triggers fade")
	_check(is_equal_approx(shelf.visual.modulate.a, 0.5) and shelf.visual.z_index > player.z_index, "faded shelf drawn in front of player")

	_place_actor(npc, other_shelf.to_global(Vector2(16, 22)))
	await _wait_for_physics()
	_check(shelf.is_occluded and other_shelf.is_occluded, "NPC and player can fade separate furniture simultaneously")
	_check(other_shelf.visual.z_index > npc.z_index, "faded shelf drawn above NPC")
	_place_actor(npc, shelf.to_global(Vector2(16, 22)))
	_place_actor(player, Vector2(115, 175))
	await _wait_for_physics()
	_check(shelf.is_occluded and not other_shelf.is_occluded, "stays faded while one actor remains; other shelf restored")
	_place_actor(npc, Vector2(40, 175))
	await _wait_for_physics()
	_check(not shelf.is_occluded and is_equal_approx(shelf.visual.modulate.a, 1.0) and shelf.visual.z_index == 0, "last actor leaves: alpha and drawing order restored")

	# Counter collision is real and its non-solid portion uses the same logic.
	_place_actor(player, counter.to_global(Vector2(30, 52)))
	await _wait_for_physics()
	hit = player.move_and_collide(Vector2(0, -16), true)
	_check(hit != null and hit.get_collider() == counter, "player cannot pass through counter base")
	_place_actor(player, counter.to_global(Vector2(34, 28)))
	await _wait_for_physics()
	_check(counter.is_occluded, "counter image fades on player overlap")
	_place_actor(player, Vector2(115, 175))
	await _wait_for_physics()
	_check(not counter.is_occluded, "counter restored")

	market.queue_free()
	await process_frame
	print("Furniture test failures: ", failures)
	quit(0 if failures == 0 else 1)
