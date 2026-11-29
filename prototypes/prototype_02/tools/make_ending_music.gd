extends SceneTree
## Bakes the three island endings' music (tools/ending_music.gd) into the sound
## events duel/ending_forest, duel/ending_town and duel/ending_school
## (default/sfx/duel/ending_<island>.ogg). Seeded, so a new run rewrites
## identical files. Needs oggenc (see tools/make_cloud_whoosh.gd).
##   godot --path . --headless --script res://tools/make_ending_music.gd
##   godot --path . --headless --import

const Music := preload("res://tools/ending_music.gd")


func _init() -> void:
	Music.warm_up()
	for kind in ["forest", "town", "school"]:
		var wav: AudioStreamWAV = Music.render(kind)
		var wav_path := OS.get_user_data_dir().path_join("ending_%s.wav" % kind)
		wav.save_to_wav(wav_path)
		var target := ProjectSettings.globalize_path("res://default/sfx/duel/ending_%s.ogg" % kind)
		var output := []
		var code := OS.execute(_oggenc(), ["-Q", "-q", "5", "-o", target, wav_path], output, true)
		DirAccess.remove_absolute(wav_path)
		if code != 0:
			push_error("oggenc failed for %s: %s" % [kind, "".join(output)])
	print("Ending music written to ", ProjectSettings.globalize_path("res://default/sfx/duel/"))
	quit()


func _oggenc() -> String:
	var candidates: Array[String] = []
	if OS.get_environment("OGGENC") != "":
		candidates.append(OS.get_environment("OGGENC"))
	if OS.get_environment("USERPROFILE") != "":
		candidates.append(OS.get_environment("USERPROFILE").path_join("Tools/oggenc/oggenc2.exe"))
	candidates.append(ProjectSettings.globalize_path("res://../../tools/tuning_fork/vendor/oggenc/oggenc.exe"))
	for candidate in candidates:
		if FileAccess.file_exists(candidate):
			return candidate
	return "oggenc2"
