extends SceneTree

## Fits every vector gun to the player: finds the grip and muzzle in each
## drawing, then reports the scale that makes the barrel reach the same
## distance the old hand-drawn rifle did, so every gun reads at one size.

const GUNS = {
	"rifle": "rifle", "shotgun": "shotgun", "smg": "smg",
	"sniper": "sniper", "pistol": "pistol", "revolver": "revolver",
	"rocket": "rocket",
}

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	# The old hand-drawn rifle: 56px long, drawn at scale 1.0, muzzle 36px out.
	var target_reach := 40.0
	for n in GUNS:
		var img: Image = load("res://assets/weapons/%s_right.png" % n).get_image()
		var w := img.get_width()
		var h := img.get_height()
		# muzzle = rightmost opaque column, grip = lowest opaque column on the
		# left half (where the hand closes on the pistol grip / stock).
		var tip_x := 0
		var tip_y := 0
		for x in range(w - 1, -1, -1):
			var found := false
			for y in range(h):
				if img.get_pixel(x, y).a > 0.5:
					tip_x = x; tip_y = y; found = true; break
			if found: break
		var grip_x := 0
		var grip_y := 0
		var lowest := -1
		for x in range(int(w * 0.55)):
			for y in range(h - 1, -1, -1):
				if img.get_pixel(x, y).a > 0.5:
					if y > lowest:
						lowest = y; grip_x = x; grip_y = y
					break
		var reach := float(tip_x - grip_x)
		var sc := target_reach / reach if reach > 0.0 else 0.3
		print("%-9s %3dx%-3d grip=(%d,%d) muzzle=(%d,%d) reach=%d  scale=%.3f" % [
			n, w, h, grip_x, grip_y, tip_x, tip_y, int(reach), sc])
	quit()
