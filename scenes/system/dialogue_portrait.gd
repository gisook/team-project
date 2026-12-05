extends RefCounted
## Build a pixel-art bust from the actual speaker's front-facing SpriteFrames.
## No character-specific PNG paths or current facing direction are required.

static func from_actor(actor: Node) -> Texture2D:
	if not is_instance_valid(actor):
		return null
	var sprite: AnimatedSprite2D = actor as AnimatedSprite2D
	if sprite == null:
		sprite = actor.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null:
		return null

	var frames: SpriteFrames = sprite.sprite_frames
	var front: StringName = &"idle_down"
	if not frames.has_animation(front) or frames.get_frame_count(front) == 0:
		front = &"walk_down"
		if not frames.has_animation(front) or frames.get_frame_count(front) == 0:
			return null

	var frame: Texture2D = frames.get_frame_texture(front, 0)
	if frame == null:
		return null

	var pixels: Image
	if frame is AtlasTexture:
		var atlas_frame: AtlasTexture = frame as AtlasTexture
		if atlas_frame.atlas == null:
			return null
		var atlas_image: Image = atlas_frame.atlas.get_image()
		if atlas_image == null or atlas_image.is_empty():
			return null
		pixels = atlas_image.get_region(Rect2i(atlas_frame.region))
	else:
		pixels = frame.get_image()
	if pixels == null or pixels.is_empty():
		return null
	if pixels.is_compressed() and pixels.decompress() != OK:
		return null

	# Discard transparent margins, then keep the head and torso (not the feet).
	var bounds: Rect2i = pixels.get_used_rect()
	if bounds.size.x <= 0 or bounds.size.y <= 0:
		return null
	var bust_height: int = mini(bounds.size.y, maxi(1, ceili(float(bounds.size.y) * 0.72)))
	var bust: Image = pixels.get_region(Rect2i(bounds.position, Vector2i(bounds.size.x, bust_height)))
	return ImageTexture.create_from_image(bust)

static func from_player(tree: SceneTree) -> Texture2D:
	return from_actor(tree.get_first_node_in_group("dialogue_player"))
