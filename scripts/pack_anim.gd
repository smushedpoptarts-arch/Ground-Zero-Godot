extends RefCounted

## Loads a craftpix-style character pack straight from its folders: one folder
## per animation, one PNG per frame, no atlas and nothing packed, so there is no
## cached image to go stale and nothing to re-export.
##
## A pack lives at  assets/<pack>/PNG/PNG Sequences/<Animation>/<frames>.png
## The frames are 900x900 with the creature drawn small in the middle, so each
## frame is trimmed to the animation's own ink box and scaled to a target
## height. Every frame in an animation shares one crop window, which keeps the
## creature's feet on the same line instead of bobbing.

const ROOT := "res://assets/enemies"

## Animation name -> the folder in the pack. Walking is the walk cycle,
## Running the fast one, Idle the stand, Dying the death.
const ANIM_FOLDERS := {
	"idle": "Idle",
	"walk": "Walking",
	"run": "Running",
	"attack": "Slashing",
	"run_attack": "Run Slashing",
	"throw": "Throwing",
	"hurt": "Hurt",
	"death": "Dying",
}

const LOOPING := ["idle", "walk", "run"]

## Frames are trimmed to this height and nothing else. Each enemy scene already
## carries its own root scale (1.5x to 3.5x), so a frame left at its drawn size
## comes out at the right height on screen. Scaling here too would multiply.
const TARGET_H := 128.0


## Built packs, kept for the life of the run. Building one decodes every frame
## twice and LANCZOS-resizes each of them, which is far too heavy to repeat on
## every enemy spawn. The art never changes mid-run, so one build per pack is
## enough and every enemy after the first is instant.
static var _cache: Dictionary = {}


static func frames_for_pack(pack: String, fps: float = 8.0) -> SpriteFrames:
	var key := "%s@%.2f" % [pack, fps]
	if _cache.has(key):
		return _cache[key]
	var built := _build_pack(pack, fps)
	_cache[key] = built
	return built


static func _build_pack(pack: String, fps: float) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	var base := "%s/%s/PNG/PNG Sequences" % [ROOT, pack]

	for key in ANIM_FOLDERS:
		var folder := "%s/%s" % [base, ANIM_FOLDERS[key]]
		var files := _clean(_pngs(folder))
		if files.is_empty():
			continue
		var cropped := _crop_window(files, folder)
		if cropped.size.x <= 0 or cropped.size.y <= 0:
			continue
		var anim := StringName(key)
		frames.add_animation(anim)
		frames.set_animation_loop(anim, key in LOOPING)
		frames.set_animation_speed(anim, fps)
		for f in files:
			var tex := _frame_texture(folder + "/" + f, cropped, TARGET_H)
			if tex != null:
				frames.add_frame(anim, tex)

	if frames.get_animation_names().is_empty():
		return null
	return frames


## True when the pack exists on disk.
static func has_pack(pack: String) -> bool:
	return DirAccess.dir_exists_absolute("%s/%s/PNG/PNG Sequences" % [ROOT, pack])


static func _pngs(folder: String) -> Array:
	var dir := DirAccess.open(folder)
	if dir == null:
		return []
	var out: Array = []
	for f in dir.get_files():
		if f.to_lower().ends_with(".png"):
			out.append(f)
	out.sort()
	return out


## The file list can come back with the import sidecars in it; this is the
## single place that strips them.
static func _clean(files: Array) -> Array:
	var out: Array = []
	for f in files:
		var n := String(f)
		if n.to_lower().ends_with(".png"):
			out.append(n)
	return out


## The union ink box over every frame in one animation, so nothing clips and
## every frame shares a window.
static func _folder_of(files: Array) -> String:
	return String(files[0]).get_base_dir() if String(files[0]).contains("/") else ""


## Decode one frame from the project's own files.
##
## FileAccess reads the original PNG, which survives an export beside the
## .import sidecar, so this works in a shipped build as well as in the editor.
static func _decode_frame(path: String) -> Image:
	var tex := load(path) as Texture2D
	if tex != null:
		var from_tex := tex.get_image()
		if from_tex != null and not from_tex.is_empty():
			return from_tex
	var img := Image.new()
	var raw := FileAccess.get_file_as_bytes(path)
	if raw.is_empty():
		return null
	if img.load_png_from_buffer(raw) != OK:
		return null
	return img


static func _crop_window(files: Array, folder: String) -> Rect2i:
	var l := 1 << 20
	var t := 1 << 20
	var r := 0
	var b := 0
	for f in files:
		var img := _decode_frame(folder + "/" + String(f))
		if img == null:
			continue
		var used := img.get_used_rect()
		if used.size.x <= 0 or used.size.y <= 0:
			continue
		l = mini(l, used.position.x)
		t = mini(t, used.position.y)
		r = maxi(r, used.position.x + used.size.x)
		b = maxi(b, used.position.y + used.size.y)
	if r <= l or b <= t:
		return Rect2i()
	return Rect2i(l, t, r - l, b - t)


static func _frame_texture(path: String, window: Rect2i, target_h: float) -> ImageTexture:
	var img := _decode_frame(path)
	if img == null:
		return null
	img = img.get_region(window)
	if img.is_empty():
		return null
	var k := target_h / float(window.size.y)
	var w := maxi(1, int(round(window.size.x * k)))
	var h := maxi(1, int(round(window.size.y * k)))
	img.resize(w, h, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(img)
