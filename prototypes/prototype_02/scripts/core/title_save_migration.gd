extends RefCounted
## The public title lost its final S. Desktop Godot userdata follows that title;
## copy existing player saves once, before any settings or progress are read.
## Android and Web keep their package/site storage and do not use these folders.

const SAVE_FILES := ["difficulty_progress.cfg", "pack_decks.cfg", "art_style.cfg", "audio_mode.cfg", "map_camera.cfg"]
const MARKER := "title_migration.cfg"


static func restore(current_dir: String = "") -> void:
	if current_dir.is_empty():
		current_dir = OS.get_user_data_dir()
	if current_dir.get_file() != "Shapeshifter Duel":
		return
	var legacy_dir := current_dir.get_base_dir().path_join("Shapeshifters Duel")
	var marker := current_dir.path_join(MARKER)
	if FileAccess.file_exists(marker) or not DirAccess.dir_exists_absolute(legacy_dir):
		return
	var error := DirAccess.make_dir_recursive_absolute(current_dir)
	if error != OK:
		push_warning("Could not create the renamed game's save folder: %s" % error_string(error))
		return
	var complete := true
	for filename: String in SAVE_FILES:
		var source := legacy_dir.path_join(filename)
		var destination := current_dir.path_join(filename)
		if FileAccess.file_exists(source) and not FileAccess.file_exists(destination):
			error = DirAccess.copy_absolute(source, destination)
			if error != OK:
				complete = false
				push_warning("Could not restore %s: %s" % [filename, error_string(error)])
	if complete:
		var record := ConfigFile.new()
		record.set_value("title", "legacy_saves_checked", true)
		error = record.save(marker)
		if error != OK:
			push_warning("Could not record the title migration: %s" % error_string(error))
