extends Node2D
## Playtest tool: the three island endings (JourneyEnding) in the real game.
## Keys 1 to 3 play the forest's, the town's or the school's from its last
## fight: the island's last opponent, one heart left, loses its army, the heart
## breaks and the ending follows. Space replays the current one. Progress is
## saved apart from the game's (user://journey_endings_*.cfg).
##   godot --path . res://tools/journey_endings.tscn
## `-- --capture=<folder>` saves frames of every ending (e<n>_<seconds>.png), then quits.

const ARMY := ["guardian", "archer", "cleric", "rhino", "eagle", "frost_mage"]
const TIMES := {"forest": [0.5, 1.2, 2.3, 2.9, 3.15, 3.6, 6.0], "town": [0.7, 1.8, 3.0, 4.3, 5.9, 6.55, 6.86, 7.4, 10.5],
	"school": [0.7, 1.8, 3.0, 4.3, 6.1, 6.75, 7.06, 7.6, 11.0]}

var game # main.tscn, untyped like the tests (its members are dynamic)
var island := 0
var _capture_dir := ""
var _shots: Array = []
var _boot := 0.0


func _ready() -> void:
	PackDeck.save_path = "user://journey_endings_decks.cfg"
	ArtStyle.save_path = "user://journey_endings_art_style.cfg"
	game = load("res://main.tscn").instantiate()
	game.difficulty_progress_path = "user://journey_endings_progress.cfg"
	add_child(game)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			_capture_dir = arg.trim_prefix("--capture=")
	_stage.call_deferred()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode >= KEY_1 and event.keycode <= KEY_3:
		island = event.keycode - KEY_1
	elif event.keycode != KEY_SPACE:
		return
	_stage()
	get_viewport().set_input_as_handled()


## The island's last opponent, one heart left, its army about to fall.
func _stage() -> void:
	if game.transition.active():
		return
	game.new_duel(false, false)
	var boss: int = (island + 1) * OpponentDB.ZONE_SIZE - 1
	game.journey.completed.assign(range(boss))
	game.choose_stage(boss)
	if game.phase == game.Phase.PACK:
		game.choose_pack(0)
	for form in ARMY:
		if game.player.field_count() < Rules.FIELD_CAP:
			game.player.add_creature(form)
	game.enemy_preparing = false
	game.enemy_action.clear()
	game.enemy.hp = 0.5
	game.start_combat()
	for u in game.battle.units:
		if u.team == 1:
			u.hp = 0.0
			u.alive = false
	_shots = TIMES[Journey.ENVIRONMENTS[island]].duplicate()


func _process(dt: float) -> void:
	if _boot < 3.0:
		_boot += dt
		Sfx.stop("ui/title") # the game opens on its title, which this tool skips
	var ending: JourneyEnding = game.ending
	if _capture_dir == "" or not ending.active() or _shots.is_empty():
		return
	if ending.t >= float(_shots[0]):
		var name := "e%d_%05.2f.png" % [island + 1, float(_shots[0])]
		get_viewport().get_texture().get_image().save_png(_capture_dir.path_join(name))
		_shots.pop_front()
		if _shots.is_empty():
			if island == 2:
				get_tree().quit()
			else:
				island += 1
				_stage()
