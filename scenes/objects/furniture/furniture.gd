extends StaticBody2D
## Paint the inherited Visual TileMapLayer, then add CollisionShape2D or
## CollisionPolygon2D children to define the solid footprint independently.

@export_range(0.1, 1.0, 0.05) var occluded_alpha: float = 0.5
@export var actor_group: StringName = &"furniture_actor"
@export var foreground_z_index: int = 1

@onready var visual: TileMapLayer = $Visual
var is_occluded: bool = false

var _normal_alpha: float = 1.0
var _normal_z: int = 0
var _visual_bounds: Array[Rect2] = []


func _ready() -> void:
	_normal_alpha = visual.modulate.a
	_normal_z = visual.z_index
	refresh_visual_bounds()


# Rebuild if the image cells are changed at runtime. The editor can paint
# any tile from the shared atlas; the bounds are inferred automatically.
func refresh_visual_bounds() -> void:
	_visual_bounds.clear()
	if visual.tile_set == null:
		return
	var image_cache: Dictionary = {}
	for cell in visual.get_used_cells():
		var tile_source = visual.tile_set.get_source(visual.get_cell_source_id(cell))
		var tile_center: Vector2 = visual.map_to_local(cell)
		var cell_size: Vector2 = Vector2(visual.tile_set.tile_size)
		var bounds := Rect2(tile_center - cell_size * 0.5, cell_size)
		if tile_source is TileSetAtlasSource and tile_source.texture != null:
			# The market uses standard, untransformed atlas cells. Exclude
			# transparent margins so the visible shelf top/bottom is accurate.
			var atlas: TileSetAtlasSource = tile_source
			var coords: Vector2i = visual.get_cell_atlas_coords(cell)
			var alt: int = visual.get_cell_alternative_tile(cell)
			var tile_data: TileData = visual.get_cell_tile_data(cell)
			if alt == 0 and tile_data != null:
				if not image_cache.has(atlas.texture):
					image_cache[atlas.texture] = atlas.texture.get_image()
				var atlas_image: Image = image_cache[atlas.texture]
				if atlas_image != null and not atlas_image.is_empty():
					var region: Rect2i = atlas.get_tile_texture_region(coords)
					var opaque: Rect2i = atlas_image.get_region(region).get_used_rect()
					if not opaque.has_area():
						continue
					var top_left: Vector2 = tile_center - Vector2(region.size) * 0.5 - Vector2(tile_data.texture_origin)
					bounds = Rect2(top_left + Vector2(opaque.position), Vector2(opaque.size))
		_visual_bounds.append(bounds)


func _physics_process(_delta: float) -> void:
	var should_fade: bool = false
	# If either the NPC or player is behind this furniture, keep it in front
	# of both character sprites and translucent until every actor leaves.
	for actor in get_tree().get_nodes_in_group(actor_group):
		if not actor is CharacterBody2D or not actor.is_inside_tree():
			continue
		var foot: Node2D = actor.get_node_or_null("FurnitureFoot") as Node2D
		var foot_position: Vector2 = foot.global_position if foot != null else actor.global_position
		if is_walkable_visual_point(foot_position):
			should_fade = true
			break
	_set_occluded(should_fade)


# Only visible image cells outside the actual StaticBody2D collision shapes
# count as occlusion space. This supports rectangles, polygons, etc. without
# needing a second manually synchronized Area2D.
func is_walkable_visual_point(world_point: Vector2) -> bool:
	var local_point: Vector2 = visual.to_local(world_point)
	var inside_visual: bool = false
	for rect in _visual_bounds:
		if rect.has_point(local_point):
			inside_visual = true
			break
	if not inside_visual:
		return false
	if collision_layer == 0:
		return true
	var query := PhysicsPointQueryParameters2D.new()
	query.position = world_point
	query.collision_mask = collision_layer
	query.collide_with_bodies = true
	query.collide_with_areas = false
	for hit in get_world_2d().direct_space_state.intersect_point(query, 32):
		if hit.get("collider") == self:
			return false
	return true


func _set_occluded(value: bool) -> void:
	if is_occluded == value:
		return
	is_occluded = value
	visual.modulate.a = _normal_alpha * occluded_alpha if value else _normal_alpha
	visual.z_index = maxi(_normal_z + 1, foreground_z_index) if value else _normal_z
