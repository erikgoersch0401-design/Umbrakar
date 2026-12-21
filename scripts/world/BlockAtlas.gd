class_name BlockAtlas
extends RefCounted

## Prozedural erzeugter 64x64 Textur-Atlas (4x4 Kacheln je 16x16 px) im Code.
## Liefert exakt zwei gecachte StandardMaterial3D (solid + water).

const TILE_SIZE := 16
const GRID_SIZE := 4
const ATLAS_SIZE := TILE_SIZE * GRID_SIZE

static var _cached_solid_mat: StandardMaterial3D = null
static var _cached_water_mat: StandardMaterial3D = null
static var _cached_texture: ImageTexture = null


static func get_solid_material() -> StandardMaterial3D:
	if _cached_solid_mat == null:
		_build_resources()
	return _cached_solid_mat


static func get_water_material() -> StandardMaterial3D:
	if _cached_water_mat == null:
		_build_resources()
	return _cached_water_mat


static func get_texture() -> ImageTexture:
	if _cached_texture == null:
		_build_resources()
	return _cached_texture


static func _build_resources() -> void:
	var img := Image.create(ATLAS_SIZE, ATLAS_SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 1))

	_paint_grass_top(img, 0)
	_paint_grass_side(img, 1)
	_paint_dirt(img, 2)
	_paint_stone(img, 3)
	_paint_wood_side(img, 4)
	_paint_wood_top(img, 5)
	_paint_leaves(img, 6)
	_paint_sand(img, 7)
	_paint_water(img, 8)
	_paint_snow(img, 9)
	_paint_bedrock(img, 10)
	_paint_gravel(img, 11)

	img.generate_mipmaps()
	_cached_texture = ImageTexture.create_from_image(img)

	var solid := StandardMaterial3D.new()
	solid.albedo_texture = _cached_texture
	solid.vertex_color_use_as_albedo = true
	solid.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	solid.roughness = 0.92
	solid.metallic = 0.0
	solid.cull_mode = BaseMaterial3D.CULL_BACK
	_cached_solid_mat = solid

	var water := StandardMaterial3D.new()
	water.albedo_texture = _cached_texture
	water.vertex_color_use_as_albedo = true
	water.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color = Color(0.86, 0.96, 1.0, 0.72)
	water.roughness = 0.16
	water.metallic = 0.04
	water.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cached_water_mat = water


static func _tile_origin(tile_idx: int) -> Vector2i:
	return Vector2i((tile_idx % GRID_SIZE) * TILE_SIZE, (tile_idx / GRID_SIZE) * TILE_SIZE)


static func _pixel_noise(x: int, y: int, seed_val: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + seed_val * 1442695041) & 0x7FFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
	return float(n & 0xFF) / 255.0


static func _paint_grass_top(img: Image, tile_idx: int) -> void:
	var o := _tile_origin(tile_idx)
	for y in TILE_SIZE:
		for x in TILE_SIZE:
			var n := _pixel_noise(x, y, 11)
			var c := Color("#39682C").lerp(Color("#4F8038"), n)
			if n < 0.18:
				c = c.darkened(0.14)
			img.set_pixel(o.x + x, o.y + y, c)


static func _paint_dirt(img: Image, tile_idx: int) -> void:
	var o := _tile_origin(tile_idx)
	for y in TILE_SIZE:
		for x in TILE_SIZE:
			var n := _pixel_noise(x, y, 23)
			var c := Color("#4C321D").lerp(Color("#6A472B"), n)
			if _pixel_noise(x, y, 29) > 0.88:
				c = Color("#3D2716")
			img.set_pixel(o.x + x, o.y + y, c)


static func _paint_grass_side(img: Image, tile_idx: int) -> void:
	var o := _tile_origin(tile_idx)
	for y in TILE_SIZE:
		for x in TILE_SIZE:
			var lip := 3 + int(_pixel_noise(x, 0, 31) * 3.0)
			var n := _pixel_noise(x, y, 37)
			if y < lip:
				var cg := Color("#3A6A2D").lerp(Color("#508339"), n)
				img.set_pixel(o.x + x, o.y + y, cg)
			else:
				var cd := Color("#4C321D").lerp(Color("#6A472B"), n)
				if y == lip:
					cd = cd.darkened(0.22)
				img.set_pixel(o.x + x, o.y + y, cd)


static func _paint_stone(img: Image, tile_idx: int) -> void:
	var o := _tile_origin(tile_idx)
	for y in TILE_SIZE:
		for x in TILE_SIZE:
			var n := _pixel_noise(x, y, 41)
			var streak := _pixel_noise(x / 3, y, 43)
			var c := Color("#59636E").lerp(Color("#87929D"), n * 0.55 + streak * 0.45)
			if n < 0.12:
				c = c.darkened(0.18)
			img.set_pixel(o.x + x, o.y + y, c)


static func _paint_wood_side(img: Image, tile_idx: int) -> void:
	var o := _tile_origin(tile_idx)
	for y in TILE_SIZE:
		for x in TILE_SIZE:
			var bark := _pixel_noise(x, y / 3, 53)
			var fine := _pixel_noise(x, y, 59)
			var c := Color("#4A2D19").lerp(Color("#734A2B"), bark * 0.72 + fine * 0.28)
			if x % 4 == 0:
				c = c.darkened(0.14)
			img.set_pixel(o.x + x, o.y + y, c)


static func _paint_wood_top(img: Image, tile_idx: int) -> void:
	var o := _tile_origin(tile_idx)
	for y in TILE_SIZE:
		for x in TILE_SIZE:
			var dx := absf(float(x) - 7.5)
			var dy := absf(float(y) - 7.5)
			var dist := maxf(dx, dy)
			if dist > 6.4:
				img.set_pixel(o.x + x, o.y + y, Color("#4D301B"))
			else:
				var ring := 0.5 + 0.5 * sin(dist * 2.4)
				var n := _pixel_noise(x, y, 61)
				var c := Color("#8A623C").lerp(Color("#B2875A"), ring * 0.65 + n * 0.35)
				img.set_pixel(o.x + x, o.y + y, c)


static func _paint_leaves(img: Image, tile_idx: int) -> void:
	var o := _tile_origin(tile_idx)
	for y in TILE_SIZE:
		for x in TILE_SIZE:
			var n := _pixel_noise(x, y, 71)
			var c := Color("#173F1F").lerp(Color("#2D6B32"), n)
			if n < 0.20:
				c = c.darkened(0.24)
			elif n > 0.85:
				c = c.lightened(0.12)
			img.set_pixel(o.x + x, o.y + y, c)


static func _paint_sand(img: Image, tile_idx: int) -> void:
	var o := _tile_origin(tile_idx)
	for y in TILE_SIZE:
		for x in TILE_SIZE:
			var n := _pixel_noise(x, y, 83)
			var c := Color("#B8A06C").lerp(Color("#DAC794"), n)
			img.set_pixel(o.x + x, o.y + y, c)


static func _paint_water(img: Image, tile_idx: int) -> void:
	var o := _tile_origin(tile_idx)
	for y in TILE_SIZE:
		for x in TILE_SIZE:
			var wave := 0.5 + 0.5 * sin((float(x) + float(y) * 0.6) * 0.78)
			var n := _pixel_noise(x, y, 97)
			var c := Color("#1E6F9F").lerp(Color("#3FA4CC"), wave * 0.6 + n * 0.4)
			c.a = 0.85
			img.set_pixel(o.x + x, o.y + y, c)


static func _paint_snow(img: Image, tile_idx: int) -> void:
	var o := _tile_origin(tile_idx)
	for y in TILE_SIZE:
		for x in TILE_SIZE:
			var n := _pixel_noise(x, y, 103)
			var c := Color("#DCE9F5").lerp(Color("#F6FBFF"), n)
			img.set_pixel(o.x + x, o.y + y, c)


static func _paint_bedrock(img: Image, tile_idx: int) -> void:
	var o := _tile_origin(tile_idx)
	for y in TILE_SIZE:
		for x in TILE_SIZE:
			var n := _pixel_noise(x, y, 113)
			var c := Color("#121A24").lerp(Color("#334152"), n)
			img.set_pixel(o.x + x, o.y + y, c)


static func _paint_gravel(img: Image, tile_idx: int) -> void:
	var o := _tile_origin(tile_idx)
	for y in TILE_SIZE:
		for x in TILE_SIZE:
			var n := _pixel_noise(x, y, 127)
			var pebble := _pixel_noise(x / 2, y / 2, 131)
			var c := Color("#5F6368").lerp(Color("#8E9194"), n * 0.5 + pebble * 0.5)
			if pebble > 0.78:
				c = c.lightened(0.10)
			elif pebble < 0.22:
				c = c.darkened(0.16)
			img.set_pixel(o.x + x, o.y + y, c)
