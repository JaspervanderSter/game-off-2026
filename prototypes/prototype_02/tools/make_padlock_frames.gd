extends SceneTree
## Draws the padlock frames (Padlock.build_image) into ui/padlock_frames.png, which
## the game loads with mipmaps instead of drawing it at startup. Run it after
## changing the padlock in scripts/ui/padlock.gd; the tests fail until it is run:
##
##   godot --headless --path . --script res://tools/make_padlock_frames.gd


func _init() -> void:
	var image := Padlock.build_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Padlock.FRAMES_FILE.get_base_dir()))
	var error := image.save_png(Padlock.FRAMES_FILE)
	if error != OK:
		push_error("Cannot write %s: %s" % [Padlock.FRAMES_FILE, error_string(error)])
		quit(1)
		return
	print("Wrote ", Padlock.FRAMES_FILE)
	quit()
