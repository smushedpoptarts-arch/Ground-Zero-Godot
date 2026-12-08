extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var f = load("res://scripts/sheet_anim.gd").atlas_frames(
		"res://assets/player/cyber/cyber_atlas.png",
		"res://assets/player/cyber/cyber_atlas.json", 10.0)
	print("null=", f == null, " anims=", f.get_animation_names().size(),
		" idle_s frames=", f.get_frame_count(&"idle_s"),
		" walk_rifle_e=", f.get_frame_count(&"walk_rifle_e"),
		" texsize=", f.get_frame_texture(&"idle_s",0).get_size())
	quit()
