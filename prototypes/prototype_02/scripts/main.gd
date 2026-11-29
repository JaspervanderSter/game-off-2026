extends Node2D
## Prototype 02 game controller: the duel loop
## journey map -> pack choice -> (preparation -> combat -> resolution)
## -> game over -> journey map.

enum Phase { DIFFICULTY, PACK, PREP, COMBAT, RESOLVE, OVER }

const RESOLVE_TIME := 2.4
const ENEMY_ACTION_TIME := 0.55
const ENEMY_MOVE_TIME := 0.42
const SHOP_DRAG_DISTANCE := 8.0
# Fight layout: the shop column slides off the right edge and the bench sinks
# off the bottom, leaving its place under the board to the charge crystals;
# all come back for the next shop.
const UI_SLIDE_TIME := 0.45
const SCROLL_UNROLL_TIME := 0.5
## Share of bench_out the bench takes to leave; the crystals then rise.
const BENCH_SINK_SHARE := 0.6

var phase := Phase.DIFFICULTY
var player: WizardState
var enemy: WizardState
var states: Array[WizardState] = []
var round_num := 0
## Winner of each finished round, in order: 0 player, 1 enemy, -1 draw.
var round_winners: Array[int] = []
var difficulty := Difficulty.APPRENTICE
var unlocked_difficulty := Difficulty.APPRENTICE
var newly_unlocked_difficulty := -1
var difficulty_progress_path := "user://difficulty_progress.cfg"
var journey := Journey.new()
## OpponentDB index of the current journey opponent; -1 outside the journey.
var opponent := -1
## Rules of the current duel: those its journey opponent has introduced so far.
var ruleset := Ruleset.new()
var learning_cast_tried := false
## The thief's merge demonstration stops after the player's first merge.
var merge_lesson_done := false
## Seconds left on the full-board warning: the capacity pips flash red after a
## drop refused because the board already holds Rules.FIELD_CAP creatures.
var field_full_flash := 0.0
const FIELD_FULL_FLASH := 0.9
## Seconds a reroll has made sense for (WizardState.reroll_makes_sense, with the
## stall in place); the reroll button glints meanwhile (Hud.reroll_glint).
var reroll_sense_time := 0.0
## Spotlight on the rule this duel's opponent introduces, the first time it shows.
var spotlight := RuleSpotlight.new()
## True while the merchant's first stall waits for the trading kit, the
## once-per-journey arrival of the reroll button and the padlocks
## (Hud.begin_trade_kit).
var trade_kit_pending := false
## True while a replayed duel waits, paused, for the player to confirm leaving it.
var abandon_asked := false
## The fight button's lesson: the hunter's first preparation spotlights the
## button, which otherwise behaves as in every duel, until the player presses
## it; the light then goes out at once. Saved in journey.introduced and
## journey.lessons_done; a save that already beat the hunter skips it.
const FIGHT_LESSON := "fight"
var map_screen: Node2D
const PACK_CHOICES := 3
# Starting compositions come from hidden decks: three cards for the player per
# duel, one for the opponent from its own deck.
var player_deck := PackDeck.new("player")
var enemy_deck := PackDeck.new("enemy")
var offered_packs: Array[int] = [] # OpponentDB.packs_for(opponent) indices on the three cards
var battle: Battle = null
var rng := RandomNumberGenerator.new()
var drag: OwnedCreature = null
var shop_drag_index := -1
var shop_drag_origin := Vector2.ZERO
var shop_drag_position := Vector2.ZERO
var shop_drag_active := false
var enemy_preparing := false
var enemy_action := {}
var enemy_moves := {}
var _enemy_wait := 0.0
var hover_info := {}
## Inspection consumes taps instead of buying, dragging or casting.
var inspecting := false
var inspection_info := {}
var inspection_upgrade := -1
var inspection_phase := -1
var inspect_out := 1.0 # HUD button slides above the viewport
var touch_input := false
var last_result := {}
var last_damage := 0.0
var last_damage_team := -1
var _resolve_t := 0.0
var _shake_t := 0.0
var _shake_len := 0.0
var _shake_mag := 0.0
var shop_out := 1.0 # 0 = shop column on screen, 1 = slid off the right edge
var scroll_open := 0.0 # 0 = wand upgrade scroll rolled up, 1 = fully unrolled
var bench_out := 0.0 # 0 = bench under the board, 1 = sunk off the bottom (fight)

var board_view: BoardView
var fx: FxLayer
var hud: Hud
var music: PhaseMusic
var switch_flash: SwitchFlash
## The cloud transition between the map and a duel, on its own canvas layer.
var transition: ScreenTransition
var fps_counter: Control
## Hidden map camera tuning (MapCameraTuning): Ctrl+Shift+C or a three-finger tap.
var camera_panel: Control
var alternate_audio: Node
## The HTML loading screen owns the one Web launch click and white transition.
var web_title_pending := false
var _web_title_callback: JavaScriptObject
## An island's ending, over the duel screen (JourneyEnding).
var ending: JourneyEnding
## True while the duel is centred in the window (frame_duel).
var duel_framed := false
const DUEL_SIZE := Vector2(1280, 720)


func _enter_tree() -> void:
	preload("res://scripts/core/title_save_migration.gd").restore()


func inspection_available() -> bool:
	return phase in [Phase.PACK, Phase.PREP] and not map_screen.visible


func close_inspection() -> void:
	inspecting = false
	inspection_info = {}
	inspection_upgrade = -1


func _inspect_at(pos: Vector2) -> void:
	inspection_upgrade = hud.upgrade_at(pos)
	inspection_info = {} if inspection_upgrade >= 0 else _hover_at(pos)
	inspecting = false # One inspection per activation; the selected card stays pinned.
	if inspection_upgrade < 0 and inspection_info.is_empty():
		close_inspection()


func _ready() -> void:
	rng.randomize()
	get_window().size_changed.connect(_fit_cursors)
	_fit_cursors()
	# Every screen fills the window: the map spreads over it, the duel is
	# centred on it (frame_duel), never letterboxed.
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	get_viewport().size_changed.connect(_fit_duel_frame)
	Shapes.warm_up() # builds the shape atlas now rather than on the first frame
	music = PhaseMusic.new()
	add_child(music)
	board_view = BoardView.new()
	board_view.game = self
	board_view.position = Rules.BOARD_POS
	board_view.scale = Vector2.ONE * Rules.BOARD_ZOOM
	add_child(board_view)
	Terrain.warm_up(board_view.terrain_seed) # composed while loading, not as a duel opens
	fx = FxLayer.new()
	fx.position = Rules.BOARD_POS
	fx.scale = Vector2.ONE * Rules.BOARD_ZOOM
	fx.z_index = 10
	add_child(fx)
	hud = Hud.new()
	hud.game = self
	hud.z_index = 20
	add_child(hud)
	spotlight.warm_up(self) # the hud stays hidden until a duel
	ending = JourneyEnding.new()
	ending.game = self
	ending.z_index = 25
	add_child(ending)
	var top := CanvasLayer.new()
	top.layer = 10
	add_child(top)
	switch_flash = SwitchFlash.new()
	top.add_child(switch_flash)
	fps_counter = preload("res://scripts/ui/fps_counter.gd").new()
	top.add_child(fps_counter)
	camera_panel = preload("res://scripts/ui/map_camera_panel.gd").new()
	top.add_child(camera_panel)
	var transition_layer := CanvasLayer.new()
	transition_layer.layer = 9
	add_child(transition_layer)
	transition = ScreenTransition.new()
	transition_layer.add_child(transition)
	_load_difficulty_progress()
	player_deck.load_state()
	enemy_deck.load_state()
	map_screen = preload("res://world_map.tscn").instantiate()
	map_screen.game = self
	map_screen.z_index = 30
	add_child(map_screen)
	if OS.has_feature("windows") or OS.has_feature("web"):
		alternate_audio = load("res://scripts/audio/alternate_audio.gd").new()
		alternate_audio.music = music
		alternate_audio.map = map_screen
		add_child(alternate_audio)
		music.replacement = alternate_audio
		alternate_audio.restore_mode()
	new_duel()
	# The game opens on the title, in the sky above the journey's islands.
	show_menu(true)
	if OS.has_feature("web"):
		var loader := JavaScriptBridge.get_interface("shapeshifterLoading")
		if loader != null:
			web_title_pending = true
			_web_title_callback = JavaScriptBridge.create_callback(_start_web_title)
			_register_web_title.call_deferred(loader)


## Keeps the cursors at the game's scale as the window or full screen changes.
func _fit_cursors() -> void:
	Cursors.fit(Vector2(get_window().size), DisplayServer.screen_get_scale())


## Register after the first frame, so the HTML Play button only appears once
## the title's waiting sky has actually rendered behind the loading screen.
func _register_web_title(loader: JavaScriptObject) -> void:
	await get_tree().process_frame
	loader.registerGame(_web_title_callback)


func _start_web_title(_args: Array) -> void:
	if not web_title_pending:
		return
	web_title_pending = false
	map_screen.title.play()


## The menu is the title in the map's sky: from the islands the camera pans
## up to it; on Web it waits for the HTML loading screen's Play transition.
func show_menu(launch := false) -> void:
	close_inspection()
	music.transition_to("")
	frame_duel(false)
	map_screen.show()
	board_view.hide()
	hud.hide()
	map_screen.show_title(launch, launch, launch and OS.has_feature("web"))


## The duel is laid out for the 1280 x 720 design size. On a wider (or taller)
## window it is centred and the table background reaches the window's edges,
## instead of black letterbox bars (phones, 29 November 2026). The window
## keeps one aspect mode, so the cloud transition covers the same width on
## both sides of its swap. The map uses the untranslated canvas.
func frame_duel(on: bool) -> void:
	duel_framed = on
	_fit_duel_frame()


func _fit_duel_frame() -> void:
	var offset := Vector2.ZERO
	if duel_framed:
		offset = ((get_viewport().get_visible_rect().size - DUEL_SIZE) * 0.5).round()
	get_viewport().canvas_transform = Transform2D(0.0, offset)


## The journey's islands: a camera pan down from the title, or a cut after a duel.
func show_map() -> void:
	close_inspection()
	music.transition_to("")
	frame_duel(false)
	var from_title: bool = map_screen.visible and map_screen.on_title()
	map_screen.show()
	map_screen.show_islands(not from_title)
	board_view.hide()
	hud.hide()
	map_screen.focus_first()
	Sfx.play("ui/click")


## What show_map can do while the map is still hidden, a frame before it
## appears: the map's first frame repaints every map drawing, so the duel's
## teardown, the window aspect and the map layout happen in the frame before.
func _prepare_map() -> void:
	music.transition_to("")
	frame_duel(false)
	board_view.hide()
	hud.hide()
	map_screen.prepare_islands()


func choose_stage(index: int) -> void:
	if phase != Phase.DIFFICULTY or not journey.available(index):
		return
	journey.selected = index
	if map_screen != null:
		map_screen.bare_stage = -1 # the bare boss was for that one visit
	# The roads, rather than the former difficulty locks, grant access.
	opponent = index
	difficulty = OpponentDB.ai_level(index)
	ruleset = OpponentDB.ruleset(index)
	_start_duel()


## `show` false leaves the map hidden, ready for show_map (see leave_duel);
## `to_map` false leaves the duel screen up for a retry (see retry_duel).
func new_duel(show := true, to_map := true) -> void:
	close_inspection()
	if battle != null:
		battle.queue_free()
		battle = null
	player = WizardState.new(0)
	enemy = WizardState.new(1)
	enemy.ai_level = difficulty
	states = [player, enemy]
	round_num = 0
	round_winners.clear()
	drag = null
	shop_drag_index = -1
	shop_drag_active = false
	enemy_preparing = false
	enemy_action.clear()
	enemy_moves.clear()
	last_result = {}
	last_damage = 0
	last_damage_team = -1
	abandon_asked = false
	hud.clear_loss_rewards()
	hud.clear_harvest()
	hud.clear_victory()
	ending.stop()
	phase = Phase.DIFFICULTY
	journey.selected = -1
	# Discovery is presented by the map, without the obsolete hidden hat reveal.
	hud.begin_difficulty_unlock(-1)
	newly_unlocked_difficulty = -1
	if map_screen != null and to_map:
		if show:
			show_map()
		else:
			_prepare_map()


## True while a reroll makes sense with the stall in place and nothing dragged:
## the reroll button then glints, without pushing a reroll at any other time.
func reroll_sensible() -> bool:
	return phase == Phase.PREP and ruleset.has(Ruleset.TRADE) and shop_out <= 0.0 and drag == null \
		and not abandon_asked and player.reroll_makes_sense()


## True while the hunter's preparation waits for the player's very first fight.
func fight_lesson_waiting() -> bool:
	return opponent == 0 and phase == Phase.PREP and 0 not in journey.completed \
		and FIGHT_LESSON not in journey.lessons_done


## Only a replay of a beaten journey opponent can be abandoned; a first attempt
## is played to its end.
func can_abandon() -> bool:
	return journey.selected >= 0 and journey.selected in journey.completed \
		and phase in [Phase.PACK, Phase.PREP, Phase.COMBAT, Phase.RESOLVE]


## Pauses the replayed duel under the abandon confirmation.
func ask_abandon() -> void:
	if not can_abandon() or abandon_asked:
		return
	abandon_asked = true
	drag = null
	shop_drag_index = -1
	shop_drag_active = false
	Sfx.play("ui/click")


func cancel_abandon() -> void:
	abandon_asked = false
	Sfx.play("ui/click")


## Leaves the replayed duel for the map; the journey is unchanged.
func abandon_duel() -> void:
	if not abandon_asked:
		return
	leave_duel()


## The map's way into a duel: the transition covers the screen from the
## clicked opponent, then the duel starts.
func enter_stage(index: int) -> void:
	if transition.active() or phase != Phase.DIFFICULTY or not journey.available(index):
		return
	var button: Control = map_screen.buttons[index]
	var at: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
	transition.play(at, Rules.board_rect().get_center(), choose_stage.bind(index), map_screen.sky.colors().cloud)


## Back to the map after a duel (or leaving a replay): the transition covers
## the screen from the board and uncovers it on the opponent's spot. The swap
## takes two covered frames (the duel reset, then the map), since one frame
## doing both stalled the Web build's audio on slower laptops.
func leave_duel() -> void:
	if transition.active():
		return
	var stage := journey.selected
	var at := Vector2(640, 360)
	if stage >= 0:
		var button: Control = map_screen.buttons[stage]
		at = button.get_global_transform_with_canvas() * (button.size * 0.5)
	transition.play(Rules.board_rect().get_center(), at, new_duel.bind(false), map_screen.sky.colors().cloud, show_map)


## After a defeat: the same opponent again, from the start of the duel (the
## team choice included); the journey is unchanged. The clouds cover from the
## retry button and part on the board, without showing the map in between.
func retry_duel() -> void:
	if transition.active() or not hud.retry_ready():
		return
	var stage := journey.selected
	transition.play(hud.retry_pos(), Rules.BOARD_POS + Rules.BOARD_SIZE * 0.5, new_duel.bind(false, false),
		map_screen.sky.colors().cloud, choose_stage.bind(stage))


## Direct difficulty entry retained for rule tests and developer tooling.
## The playable front end chooses stages through choose_stage().
func choose_difficulty(level: int) -> void:
	if phase != Phase.DIFFICULTY or hud.unlock_animation_active():
		return
	if not is_difficulty_unlocked(level):
		Sfx.play("ui/fail")
		return
	difficulty = level
	journey.selected = -1
	opponent = -1
	ruleset = Ruleset.new()
	_start_duel()


func _start_duel() -> void:
	learning_cast_tried = false
	merge_lesson_done = false
	field_full_flash = 0.0
	var rule := journey.rule_to_introduce(opponent)
	trade_kit_pending = rule == Ruleset.TRADE
	if rule == Ruleset.TRADE:
		# Trading has no spotlight: it pushed a reroll as soon as the stall
		# opened, when a reroll is pointless. The trading kit brings the reroll
		# button and the padlocks instead (29 November 2026), and the button
		# glints, in every duel, while a reroll makes sense (21 November 2026).
		rule = ""
	if opponent == 0 and 0 not in journey.completed and FIGHT_LESSON not in journey.introduced:
		rule = FIGHT_LESSON
	spotlight.reset(rule)
	Hud.layout_screen(ruleset)
	board_view.position = Rules.BOARD_POS
	board_view.scale = Vector2.ONE * Rules.BOARD_ZOOM
	fx.position = Rules.BOARD_POS
	fx.scale = Vector2.ONE * Rules.BOARD_ZOOM
	player.max_hp = Journey.hearts_for_stage(journey.selected)
	enemy.max_hp = Journey.enemy_hearts_for_stage(journey.selected)
	for state in states:
		state.hp = float(state.max_hp)
	board_view.set_environment(Journey.environment_for_stage(journey.selected))
	music.transition_to("prep")
	frame_duel(true)
	map_screen.hide()
	board_view.show()
	hud.show()
	enemy.ai_level = difficulty
	enemy.ai_overrides = OpponentDB.ai_overrides(opponent)
	for state in states:
		state.rules = ruleset
		state.learning_duel = OpponentDB.is_learning_encounter(opponent)
	enemy.magic = opponent < 0 or OpponentDB.get_opponent(opponent).magic
	# A lesson that needs a precise team deals it rather than offering a choice.
	var lesson_pack := OpponentDB.player_pack(opponent)
	if not lesson_pack.is_empty():
		offered_packs.clear()
		_open_duel(lesson_pack)
		return
	if OpponentDB.is_learning_encounter(opponent):
		offered_packs = OpponentDB.learning_packs()
	elif ruleset.is_complete():
		offered_packs = player_deck.deal(PACK_CHOICES, rng)
		player_deck.save_state()
	else:
		offered_packs = _allowed_packs(PACK_CHOICES)
	phase = Phase.PACK
	Sfx.play("ui/click")


## Journey duels that still withhold creatures offer only compositions made of
## creatures already introduced, without touching the player's deck.
func _allowed_packs(count: int) -> Array[int]:
	var allowed: Array[int] = []
	var packs := OpponentDB.packs_for(opponent)
	for i in packs.size():
		if ruleset.allows_pack(packs[i]):
			allowed.append(i)
	var cards: Array[int] = []
	while cards.size() < count and not allowed.is_empty():
		cards.append(allowed.pop_at(rng.randi_range(0, allowed.size() - 1)))
	return cards


func is_difficulty_unlocked(level: int) -> bool:
	return level >= Difficulty.APPRENTICE and level <= unlocked_difficulty


func _load_difficulty_progress() -> void:
	var config := ConfigFile.new()
	if config.load(difficulty_progress_path) == OK:
		var saved = config.get_value("progress", "unlocked_difficulty", Difficulty.APPRENTICE)
		if saved is int:
			unlocked_difficulty = clampi(saved, Difficulty.APPRENTICE, Difficulty.COUNT - 1)
	journey.restore(config, unlocked_difficulty)


func _unlock_next_difficulty() -> void:
	journey.record_win()
	var next := difficulty + 1
	if next <= unlocked_difficulty or next >= Difficulty.COUNT:
		_save_difficulty_progress(unlocked_difficulty)
		return
	unlocked_difficulty = next
	newly_unlocked_difficulty = next
	_save_difficulty_progress(next)


func _save_difficulty_progress(level: int) -> bool:
	var config := ConfigFile.new()
	config.set_value("progress", "unlocked_difficulty", level)
	journey.save(config)
	var error := config.save(difficulty_progress_path)
	if error != OK:
		push_warning("Could not save difficulty progress: %s" % error_string(error))
	return error == OK


func _reset_difficulty_progress() -> void:
	var previous := journey.completed.duplicate()
	var shown := journey.introduced.duplicate()
	var practised := journey.lessons_done.duplicate()
	journey.completed.clear()
	journey.introduced.clear()
	journey.lessons_done.clear()
	if not _save_difficulty_progress(Difficulty.APPRENTICE):
		journey.completed.assign(previous)
		journey.introduced.assign(shown)
		journey.lessons_done.assign(practised)
		Sfx.play("ui/fail")
		return
	difficulty = Difficulty.APPRENTICE
	unlocked_difficulty = Difficulty.APPRENTICE
	new_duel()
	Sfx.play("ui/click")


## `slot` is the card position (0 to 2) among the offered compositions.
func pack_at(slot: int) -> Dictionary:
	return OpponentDB.packs_for(opponent)[offered_packs[slot]]


func choose_pack(slot: int) -> void:
	if phase != Phase.PACK or slot < 0 or slot >= offered_packs.size():
		return
	_open_duel(pack_at(slot))


## Both wizards take their openings and the first round begins.
func _open_duel(player_pack: Dictionary) -> void:
	player.take_starting_pack(player_pack)
	# A journey opponent opens with its own composition; the archmage and duels
	# outside the journey deal from the opponent's deck.
	var enemy_pack := OpponentDB.pack_index(opponent) if opponent >= 0 else -1
	if OpponentDB.is_learning_encounter(opponent):
		for form: String in OpponentDB.learning_army(opponent):
			enemy.add_creature(form)
	elif enemy_pack < 0:
		enemy_pack = enemy_deck.deal(1, rng)[0]
		enemy_deck.save_state()
	if not OpponentDB.is_learning_encounter(opponent):
		enemy.take_starting_pack(OpponentDB.packs_for(opponent)[enemy_pack])
	Sfx.play("ui/buy")
	start_round()


func start_round() -> void:
	round_num += 1
	for s in states:
		s.ai_rerolls = 0
		s.gold += Rules.income(round_num)
		s.refresh_offers(rng)
	enemy_preparing = true
	_enemy_wait = 0.3
	enemy_action.clear()
	enemy_moves.clear()
	phase = Phase.PREP
	music.transition_to("prep")


func start_combat() -> void:
	if phase != Phase.PREP or enemy_preparing or drag != null or player.field_count() == 0:
		Sfx.play("ui/fail")
		return
	if fight_lesson_waiting():
		journey.lessons_done.append(FIGHT_LESSON)
		_save_difficulty_progress(unlocked_difficulty)
	if spotlight.rule == FIGHT_LESSON:
		spotlight.dismiss() # the button did its job: the light goes out at once
	hud.clear_loss_rewards()
	close_inspection()
	battle = Battle.new()
	battle.position = Rules.BOARD_POS
	battle.scale = Vector2.ONE * Rules.BOARD_ZOOM
	add_child(battle)
	move_child(battle, board_view.get_index() + 1)
	battle.setup(states)
	battle.unit_died.connect(_on_unit_died)
	battle.unit_transformed.connect(_on_unit_transformed)
	battle.fx_requested.connect(fx.add)
	battle.frenzy_changed.connect(music.set_frenzy_level)
	battle.ended.connect(_on_battle_ended)
	# Harvest: every peasant fielded when the fight begins pays its gold now.
	var lesson := {} # harvester whose coins the harvest rule's light follows
	for s in states:
		var sources: Array[Dictionary] = []
		for y in s.harvest():
			sources.append({"uid": y.creature.uid, "pos": Rules.board_to_screen(Rules.cell_center(y.creature.cell)), "gold": y.gold})
		hud.begin_harvest(s.team, sources)
		if not sources.is_empty() and (lesson.is_empty() or s == player):
			lesson = {"team": s.team, "uid": sources[0].uid, "pos": sources[0].pos}
	if spotlight.pending() and spotlight.rule == Ruleset.HARVEST and not lesson.is_empty():
		# The light shows the coin, not the peasant: it follows the coins into the purse.
		var hold := hud.begin_harvest_lesson(lesson.team, lesson.uid) - RuleSpotlight.FADE_IN
		_spotlight(lesson.pos, Hud.HARVEST_LIGHT_FARMER, null, maxf(hold, 0.5), hud.harvest_spotlight)
	drag = null
	phase = Phase.COMBAT
	music.set_frenzy_level(0)
	music.transition_to("battle")
	Sfx.play("ui/battle_start")


func _physics_process(dt: float) -> void:
	if abandon_asked:
		return # the duel waits, paused, for the abandon confirmation
	match phase:
		Phase.PREP:
			_advance_enemy_preparation(dt)
		Phase.COMBAT:
			if not awaiting_learning_cast():
				battle.step(dt * spotlight.time_scale())
		Phase.RESOLVE:
			_resolve_t -= dt
			if _resolve_t <= 0.0:
				_finish_round()


func _on_battle_ended(result: Dictionary) -> void:
	hud.clear_loss_rewards()
	last_result = result
	last_damage = 0
	last_damage_team = -1
	var winner: int = result.winner
	round_winners.append(winner)
	if winner >= 0:
		var loser := states[1 - winner]
		var hp_before := loser.hp
		var gold_before := loser.gold
		var compensation_before := loser.loss_gold_progress
		last_damage = loser.take_round_damage(result.survivors)
		last_damage_team = loser.team
		hud.begin_loss_rewards(loser.team, hp_before, last_damage, loser.gold - gold_before, compensation_before)
	# Intermediate rounds use only heart/coin feedback. Result recordings are
	# reserved for the final game-over transition, after the last hearts break.
	music.transition_to("")
	_resolve_t = maxf(RESOLVE_TIME, hud.loss_reward_duration())
	phase = Phase.RESOLVE


func _finish_round() -> void:
	battle.queue_free()
	battle = null
	if player.hp <= 0 or enemy.hp <= 0:
		player.hp = maxf(0, player.hp)
		enemy.hp = maxf(0, enemy.hp)
		phase = Phase.OVER
		music.transition_to("")
		# The first victory over an island's last opponent plays its ending.
		var island_finished := player.hp > 0 and journey.finishes_island(opponent)
		if player.hp > 0:
			_unlock_next_difficulty()
		if island_finished:
			# The boss has handed its headwear over: it stands bare on the map,
			# for the next visit only.
			if map_screen != null:
				map_screen.bare_stage = opponent
			ending.play(Journey.ENVIRONMENTS[OpponentDB.zone(opponent)])
			return
		if player.hp > 0:
			hud.begin_victory()
		Sfx.play("duel/defeat" if player.hp == 0 else "duel/victory")
	else:
		start_round()


func _on_unit_died(u: Unit) -> void:
	fx.add("rocket", u.position, {"form": u.form_id, "team": u.team})
	Sfx.play("combat/death")


## Blessing (own creature) and hex (enemy creature) have distinct effects and
## sounds; both flash the creature and shake the board briefly.
func _on_unit_transformed(u: Unit, caster: int, _from: String) -> void:
	if caster == 0 and u.team == (1 if ruleset.has(Ruleset.HEX) else 0):
		learning_cast_tried = true
		var lesson := _cast_lesson()
		if lesson != "" and lesson not in journey.lessons_done:
			journey.lessons_done.append(lesson)
			_save_difficulty_progress(unlocked_difficulty)
	# Animal bonus: the first creature its own wizard turns into a bonus form.
	if spotlight.pending() and spotlight.rule == Ruleset.ANIMAL_BONUS and caster == u.team \
			and u.data.has("ally_shift"):
		_spotlight(Rules.board_to_screen(u.position), Vector2(52, 52), u)
	var blessing := u.team == caster
	fx.add("shift_bless" if blessing else "shift_hex", u.position)
	Sfx.play("shapeshift/bless" if blessing else "shapeshift/hex")
	u.flash_t = 0.12
	_shake(4.0 if blessing else 6.0, 0.22)


func _shake(magnitude: float, duration: float) -> void:
	_shake_mag = maxf(_shake_mag if _shake_t > 0.0 else 0.0, magnitude)
	_shake_t = maxf(_shake_t, duration)
	_shake_len = _shake_t


## Offsets the board, its creatures and effects (not the HUD) while shaking.
func _apply_shake(dt: float) -> void:
	if _shake_t <= 0.0:
		return
	_shake_t = maxf(0.0, _shake_t - dt)
	var offset := Vector2.ZERO
	if _shake_t > 0.0:
		offset = Vector2.from_angle(randf() * TAU) * _shake_mag * (_shake_t / _shake_len)
	board_view.position = Rules.BOARD_POS + offset
	fx.position = Rules.BOARD_POS + offset
	if battle != null and is_instance_valid(battle):
		battle.position = Rules.BOARD_POS + offset


# --- Input ---------------------------------------------------------------------------

func _advance_enemy_preparation(dt: float) -> void:
	for move in enemy_moves.values():
		move.t = minf(move.t + dt, ENEMY_MOVE_TIME)
	if not enemy_action.is_empty():
		enemy_action.t += dt
	if not enemy_preparing:
		return
	_enemy_wait -= dt
	if _enemy_wait > 0.0:
		return
	var before := {}
	for c in enemy.fielded():
		before[c.uid] = enemy_display_position(c)
	var action := EnemyAI.shop_step(enemy, rng)
	if action.is_empty():
		enemy_preparing = false
		return
	action.t = 0.0
	enemy_action = action
	_enemy_wait = ENEMY_ACTION_TIME
	enemy_moves.clear()
	var entrance := Rules.screen_to_board(Hud.medallion_centers[1])
	for c in enemy.fielded():
		var dest := Rules.cell_center(c.cell)
		var origin: Vector2 = before.get(c.uid, entrance)
		if origin.distance_to(dest) > 0.1:
			enemy_moves[c.uid] = {"from": origin, "to": dest, "t": 0.0}
	if action.kind == "buy":
		Sfx.play("ui/buy")
	elif action.kind == "merge":
		for c in enemy.fielded():
			if c.uid == action.uid:
				fx.add("merge" if action.promoted else "combine", Rules.cell_center(c.cell))
		Sfx.play("ui/merge" if action.promoted else "ui/combine")
	elif action.kind == "sell":
		Sfx.play("coins/gain")
	else:
		Sfx.play("ui/buy" if action.kind == "upgrade" else "ui/click")


func enemy_display_position(c: OwnedCreature) -> Vector2:
	if not enemy_moves.has(c.uid):
		return Rules.cell_center(c.cell)
	var move: Dictionary = enemy_moves[c.uid]
	var k := clampf(float(move.t) / ENEMY_MOVE_TIME, 0.0, 1.0)
	return Vector2(move.from).lerp(move.to, k * k * (3.0 - 2.0 * k))


func enemy_is_moving(c: OwnedCreature) -> bool:
	return enemy_moves.has(c.uid) and float(enemy_moves[c.uid].t) < ENEMY_MOVE_TIME


func drag_visual_active() -> bool:
	return drag != null and (shop_drag_index < 0 or shop_drag_active)


func can_drop_merge(c: OwnedCreature) -> bool:
	if not drag_visual_active():
		return false
	return player.can_merge_offer(shop_drag_index, c) if shop_drag_index >= 0 else player.can_merge(drag, c)


## Merge pips appear only once merging is introduced (Ruleset.MERGE).
func show_merge_progress(c: OwnedCreature) -> bool:
	return ruleset.has(Ruleset.MERGE) and (hover_info.get("owned") == c or can_drop_merge(c))

func board_cell(screen_pos: Vector2) -> Vector2i:
	var local := Rules.screen_to_board(screen_pos) / Rules.CELL
	return Vector2i(floori(local.x), floori(local.y))


## Moves the shop and bench toward their place for the current phase: the shop
## is out except while shopping; the bench is out from the fight to the next shop.
## The wand scroll unrolls once the shop has slid in and rolls up as it leaves.
func _advance_ui(dt: float) -> void:
	inspect_out = move_toward(inspect_out, 0.0 if inspection_available() and not abandon_asked else 1.0, dt / 0.38)
	var step := dt / UI_SLIDE_TIME
	shop_out = move_toward(shop_out, 0.0 if phase == Phase.PREP else 1.0, step)
	var unrolled := phase == Phase.PREP and shop_out <= 0.0
	scroll_open = move_toward(scroll_open, 1.0 if unrolled else 0.0, dt / SCROLL_UNROLL_TIME)
	var fighting := phase == Phase.COMBAT or phase == Phase.RESOLVE or phase == Phase.OVER
	bench_out = move_toward(bench_out, 1.0 if fighting else 0.0, step)


## How far the bench has sunk: 0 in place, 1 just below the screen's bottom edge.
func bench_sink() -> float:
	return smoothstep(0.0, BENCH_SINK_SHARE, bench_out)


## How far the charge crystals have risen into the bench's place once it left.
func crystals_rise() -> float:
	return smoothstep(1.0 - BENCH_SINK_SHARE, 1.0, bench_out)


## On-screen bench slot, following the sink animation.
func bench_slot_rect(slot: int) -> Rect2:
	var drop := bench_sink() * (720.0 + 4.0 - Rules.RESERVE_POS.y)
	return Rect2(Rules.RESERVE_POS + Vector2(slot * Rules.CELL, drop), Vector2.ONE * Rules.CELL)


func _reserve_slot_at(pos: Vector2) -> int:
	if not bench_visible() or bench_sink() >= 1.0:
		return -1
	for s in Rules.RESERVE_CAP:
		if bench_slot_rect(s).has_point(pos):
			return s
	return -1


func bench_visible() -> bool:
	return ruleset.has(Ruleset.SHOP) or not player.benched().is_empty()


func _owned_at(pos: Vector2) -> OwnedCreature:
	var slot := _reserve_slot_at(pos)
	if slot >= 0:
		return player.at_slot(slot)
	var cell := board_cell(pos)
	if player.owns_cell(cell):
		return player.at_cell(cell)
	return null


func _input(event: InputEvent) -> void:
	if web_title_pending:
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if alternate_audio != null and not OS.has_feature("web"):
		if event.keycode == KEY_M and event.ctrl_pressed and event.shift_pressed:
			alternate_audio.toggle_dialog()
			get_viewport().set_input_as_handled()
			return
		if alternate_audio.dialog_visible():
			if event.keycode == KEY_ESCAPE:
				alternate_audio.close_dialog()
			get_viewport().set_input_as_handled()
			return
	# Ctrl+Shift+R belongs to the browser; Alt+Shift+R also works on the Web.
	# Handle this before focused menu/map buttons consume keyboard input.
	if event.keycode == KEY_R and event.shift_pressed and (event.ctrl_pressed or event.alt_pressed) \
			and (map_screen.visible or phase == Phase.DIFFICULTY):
		_reset_difficulty_progress()
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_F8 and event.shift_pressed:
		fps_counter.visible = not fps_counter.visible
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_C and event.ctrl_pressed and event.shift_pressed:
		camera_panel.toggle()
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_P and event.ctrl_pressed and event.shift_pressed:
		toggle_art_style()
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_T and event.ctrl_pressed and event.shift_pressed:
		cycle_environment()
		get_viewport().set_input_as_handled()
		return
	if event.keycode != KEY_ENTER or not event.alt_pressed or Engine.is_embedded_in_editor():
		return
	var window := get_window()
	if window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		window.mode = Window.MODE_WINDOWED
	else:
		window.mode = Window.MODE_FULLSCREEN
	get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	ArtStyle.reload() # release the cached sprites before the engine shuts down


## Hidden Ctrl+Shift+P switch between the pixel art (default) and the vector
## art; the choice is remembered (see ArtStyle).
func toggle_art_style() -> void:
	var style := ArtStyle.toggle()
	propagate_call("queue_redraw")
	switch_flash.show_art_style(style)


## Hidden Ctrl+Shift+T switch to the next battlefield environment (forest,
## town, school), to compare them; not remembered.
func cycle_environment() -> void:
	var ids: Array = Terrain.ENVIRONMENTS.keys()
	board_view.set_environment(ids[(ids.find(board_view.environment) + 1) % ids.size()])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		touch_input = true
	if transition.active():
		get_viewport().set_input_as_handled()
		return
	if map_screen.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			var on_title: bool = map_screen.on_title()
			if event.keycode == KEY_ESCAPE and not on_title:
				show_menu()
			elif on_title and map_screen.title.waiting:
				map_screen.title.play() # the first key starts the waiting title
			elif on_title and map_screen.title.animating():
				map_screen.title.finish() # any key finishes the title's animation
			elif on_title and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
				show_map()
		get_viewport().set_input_as_handled()
		return
	# The duel reads positions on its centred canvas (frame_duel).
	event = make_input_local(event)
	if abandon_asked:
		# The paused duel only answers the confirmation: check or Enter leaves,
		# cross or Esc resumes.
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE:
				cancel_abandon()
			elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
				abandon_duel()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if event.position.distance_to(Hud.CONFIRM_YES) < Hud.CONFIRM_RADIUS:
				abandon_duel()
			elif event.position.distance_to(Hud.CONFIRM_NO) < Hud.CONFIRM_RADIUS:
				cancel_abandon()
		get_viewport().set_input_as_handled()
		return
	if (inspecting or not inspection_info.is_empty() or inspection_upgrade >= 0) and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close_inspection()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE and can_abandon():
		ask_abandon()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and shop_drag_index >= 0:
		shop_drag_position = event.position
		if event.position.distance_to(shop_drag_origin) >= SHOP_DRAG_DISTANCE:
			shop_drag_active = true
	elif event is InputEventMouseButton:
		var pos: Vector2 = event.position
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_left_press(pos)
		elif event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			_left_release(pos)
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			_right_press(pos)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE and phase == Phase.PREP:
			start_combat()
		elif phase == Phase.DIFFICULTY and event.keycode >= KEY_1 and event.keycode < KEY_1 + Difficulty.COUNT:
			choose_difficulty(event.keycode - KEY_1)


## What a left press at `pos` acts on during the duel, as [kind, index], or
## ["", -1]. The click and the mouse cursor both read it, so every zone that
## reacts to a click shows a cursor that says so. Casts on the combat board are
## the exception, read by _cast_at and _cast_cursor.
func _press_target(pos: Vector2) -> Array:
	if inspection_available() and pos.distance_to(hud.inspect_button_pos()) < Hud.INSPECT_RADIUS:
		return ["inspect", -1]
	if can_abandon() and pos.distance_to(Hud.ABANDON_POS) < Hud.ABANDON_RADIUS:
		return ["abandon", -1]
	match phase:
		Phase.DIFFICULTY:
			for i in Difficulty.COUNT:
				if Hud.difficulty_rect(i).has_point(pos):
					return ["difficulty", i]
		Phase.PACK:
			for i in offered_packs.size():
				if Hud.pack_rect(i).has_point(pos):
					return ["pack", i]
		Phase.PREP:
			for i in Rules.WAND_UPGRADES.size():
				if ruleset.allows_upgrade(Rules.WAND_UPGRADES[i]) and Hud.upgrade_rect(i, ruleset).has_point(pos):
					return ["upgrade", i]
			if ruleset.has(Ruleset.TRADE) and Hud.reroll_rect().has_point(pos):
				return ["reroll", -1]
			if pos.distance_to(Rules.FIGHT_CENTER) < Rules.FIGHT_RADIUS:
				return ["fight", -1]
			for i in Rules.SHOP_SIZE:
				if ruleset.has(Ruleset.TRADE) and player.offers[i] != "" and Hud.offer_lock_rect(i).has_point(pos):
					return ["lock", i]
				if Hud.offer_rect(i).has_point(pos):
					return ["offer", i]
			if _owned_at(pos) != null:
				return ["creature", -1]
		Phase.OVER:
			if hud.retry_ready() and pos.distance_to(hud.retry_pos()) < Hud.END_BUTTON_RADIUS:
				return ["retry", -1]
			if hud.map_button_ready() and pos.distance_to(hud.map_button_pos()) < hud.map_button_radius():
				return ["restart", -1]
	return ["", -1]


func _left_press(pos: Vector2) -> void:
	var target := _press_target(pos)
	if target[0] == "inspect":
		if inspecting:
			close_inspection()
		else:
			close_inspection()
			inspecting = true
			inspection_phase = phase
		Sfx.play("ui/click")
		return
	if inspecting:
		_inspect_at(pos)
		return
	close_inspection()
	var index: int = target[1]
	match target[0]:
		"lock":
			_toggle_offer_lock(index)
		"abandon":
			ask_abandon()
		"difficulty":
			choose_difficulty(index)
		"pack":
			choose_pack(index)
		"upgrade":
			var id := Rules.WAND_UPGRADES[index]
			if player.buy_upgrade(id):
				Sfx.play("ui/purchase_confirmed")
			elif not player.upgrade_maxed(id) and player.gold < player.upgrade_cost(id):
				Sfx.play("ui/insufficient_gold")
			else:
				Sfx.play("ui/fail")
		"reroll":
			var before := player.offers.duplicate()
			if player.reroll(rng):
				hud.begin_reroll_flip(before)
				Sfx.play("ui/purchase_confirmed")
			elif player.gold < Rules.REROLL_COST:
				Sfx.play("ui/insufficient_gold")
			else:
				Sfx.play("ui/fail")
		"fight":
			start_combat()
		"offer":
			if player.offers[index] == "":
				Sfx.play("ui/fail")
			elif player.gold < CreatureDB.get_form(player.offers[index]).price:
				Sfx.play("ui/insufficient_gold")
			else:
				shop_drag_index = index
				shop_drag_origin = pos
				shop_drag_position = pos
				shop_drag_active = false
				drag = OwnedCreature.new(player.offers[index])
		"creature":
			drag = _owned_at(pos)
			Sfx.play("ui/click")
		"restart":
			Sfx.play("ui/click")
			leave_duel()
		"retry":
			Sfx.play("ui/click")
			retry_duel()
		_:
			if phase == Phase.COMBAT:
				_cast_at(pos)


## The cursor for the mouse at `pos` (Cursors): the map's on the map, else the
## duel's, read from the same targets as the click (_press_target).
func cursor_at(pos: Vector2) -> int:
	if web_title_pending or transition.active():
		return Cursors.NORMAL
	if map_screen.visible:
		return map_screen.cursor_at(pos)
	if abandon_asked:
		var on_answer := pos.distance_to(Hud.CONFIRM_YES) < Hud.CONFIRM_RADIUS \
			or pos.distance_to(Hud.CONFIRM_NO) < Hud.CONFIRM_RADIUS
		return Cursors.CLICK if on_answer else Cursors.NORMAL
	if inspecting:
		return Cursors.CLICK
	if drag != null or shop_drag_index >= 0:
		return Cursors.HOLD
	var target := _press_target(pos)
	match target[0]:
		"":
			return _cast_cursor(pos) if phase == Phase.COMBAT else Cursors.NORMAL
		"creature":
			return Cursors.GRAB
		"offer":
			var form: String = player.offers[target[1]]
			if form == "":
				return Cursors.NORMAL
			# An offer the player cannot afford only answers with a sound.
			return Cursors.GRAB if player.gold >= CreatureDB.get_form(form).price else Cursors.CLICK
	return Cursors.CLICK


func _left_release(pos: Vector2) -> void:
	if shop_drag_index >= 0:
		_release_shop_offer(pos)
		return
	if drag == null:
		return
	var c := drag
	drag = null
	if phase != Phase.PREP:
		return
	if Hud.shop_rect().has_point(pos) and player.can_sell(c):
		player.sell(c)
		Sfx.play("ui/buy")
		return
	var recipient := _owned_at(pos)
	var combining := player.can_merge(c, recipient)
	var previous_stars := recipient.stars if combining else -1
	var slot := _reserve_slot_at(pos)
	var ok := false
	if slot >= 0:
		ok = player.move_to_slot(c, slot)
	elif player.owns_cell(board_cell(pos)):
		var full := board_full_for(c) and player.at_cell(board_cell(pos)) == null
		ok = player.move_to_cell(c, board_cell(pos))
		if not ok and full:
			field_full_flash = FIELD_FULL_FLASH
	if not ok:
		Sfx.play("ui/fail")
	elif combining:
		_merge_feedback(recipient, previous_stars)
	elif recipient == c:
		Sfx.play("ui/click")
	else:
		Sfx.play("ui/place")


func _release_shop_offer(pos: Vector2) -> void:
	var index := shop_drag_index
	var moved := shop_drag_active or pos.distance_to(shop_drag_origin) >= SHOP_DRAG_DISTANCE
	shop_drag_index = -1
	shop_drag_active = false
	drag = null
	if phase != Phase.PREP:
		return
	var recipient := _owned_at(pos)
	var combining := player.can_merge_offer(index, recipient)
	var previous_stars := recipient.stars if combining else -1
	var bought: OwnedCreature = null
	if not moved and Hud.offer_rect(index).has_point(pos):
		bought = player.buy(index)
	elif player.owns_cell(board_cell(pos)):
		var full := player.field_count() >= Rules.FIELD_CAP and player.at_cell(board_cell(pos)) == null
		bought = player.buy_to_cell(index, board_cell(pos))
		if bought == null and full:
			field_full_flash = FIELD_FULL_FLASH
	else:
		var slot := _reserve_slot_at(pos)
		if slot >= 0:
			bought = player.buy_to_slot(index, slot)
	if bought == null:
		Sfx.play("ui/fail")
	else:
		Sfx.play("ui/purchase_confirmed")
		if combining:
			_merge_feedback(bought, previous_stars)
		elif moved:
			Sfx.play("ui/place")


## The merge lesson ends with the player's first star: a first combine still
## leaves the lesson showing the copy that completes it.
func _merge_feedback(recipient: OwnedCreature, previous_stars: int) -> void:
	var ranked_up := recipient.stars > previous_stars
	if ranked_up:
		merge_lesson_done = true
		if opponent >= 0 and OpponentDB.get_opponent(opponent).rule == Ruleset.MERGE \
				and Ruleset.MERGE not in journey.lessons_done:
			journey.lessons_done.append(Ruleset.MERGE)
			_save_difficulty_progress(unlocked_difficulty)
	var centre := Rules.board_to_screen(Rules.cell_center(recipient.cell)) if recipient.is_fielded() else bench_slot_rect(recipient.slot).get_center()
	fx.add("merge" if ranked_up else "combine", Rules.screen_to_board(centre))
	Sfx.play("ui/merge" if ranked_up else "ui/combine")


## Right click on an offer locks it. Locking belongs to trading: before the
## merchant introduces it, the click gives no feedback at all (playtest, 21
## November 2026).
func _right_press(pos: Vector2) -> void:
	if inspecting:
		close_inspection()
		return
	close_inspection()
	if phase == Phase.PREP and ruleset.has(Ruleset.TRADE):
		for i in Rules.SHOP_SIZE:
			if Hud.offer_rect(i).has_point(pos):
				_toggle_offer_lock(i)
				return


func _toggle_offer_lock(index: int) -> void:
	if player.toggle_lock(index):
		hud.animate_lock(index)
		Sfx.play("ui/lock" if player.locked[index] else "ui/unlock") # timed to the animation
	else:
		Sfx.play("ui/fail")


## Left click / tap on a living creature during combat casts the shapeshift.
## Clicks on empty board cells fizzle; clicks outside the board are ignored, and
## so are clicks on enemies before the swamp witch introduces the hex: a rule
## the player has not met yet gives no feedback at all (playtest, 21 November 2026).
func _cast_at(pos: Vector2) -> void:
	if not Rules.board_rect().has_point(pos) or not player.can_cast():
		return # before the journey hands the player a wand, clicks do nothing
	var u := battle.unit_at(Rules.screen_to_board(pos))
	if u != null and u.team != 0 and not ruleset.has(Ruleset.HEX):
		return
	if u == null or not battle.cast(0, u):
		fx.add("fizzle", Rules.screen_to_board(pos))
		Sfx.play("ui/fail")


## The combat cursor at `pos`: casting over a creature the spell reaches now,
## greyed over one it will reach once charged or no longer immune, as the
## creature's own reticle shows (Unit). The rest of the board keeps the wand at
## rest, enemies included until the swamp witch introduces the hex.
func _cast_cursor(pos: Vector2) -> int:
	if battle == null or not Rules.board_rect().has_point(pos) or not player.can_cast():
		return Cursors.NORMAL
	var u := battle.unit_at(Rules.screen_to_board(pos))
	if u == null or not u.alive or not battle.casting_enabled or battle.finished or not battle.can_target(0, u):
		return Cursors.NORMAL
	return Cursors.CAST if battle.spells[0].can_cast() and u.immune_t <= 0.0 else Cursors.UNAVAILABLE


# --- Hover ---------------------------------------------------------------------------

func _process(dt: float) -> void:
	_apply_shake(dt)
	_advance_ui(dt)
	_watch_rule_spotlight()
	_watch_trade_kit()
	if not abandon_asked:
		spotlight.advance(dt)
	field_full_flash = maxf(0.0, field_full_flash - dt)
	reroll_sense_time = reroll_sense_time + dt if reroll_sensible() else 0.0
	# Canvas coordinates, like the clicks' positions (see _unhandled_input).
	Cursors.show(cursor_at(get_global_mouse_position()))
	if (inspecting or not inspection_info.is_empty() or inspection_upgrade >= 0) and (phase != inspection_phase or not inspection_available() or abandon_asked):
		close_inspection()
	if inspecting or not inspection_info.is_empty() or inspection_upgrade >= 0:
		hover_info = inspection_info
	elif touch_input or abandon_asked:
		hover_info = {}
	else:
		hover_info = _hover_at(get_global_mouse_position())
	if battle:
		for unit in battle.units:
			unit.hovered = hover_info.get("unit") == unit


func _hover_at(mouse: Vector2) -> Dictionary:
	var info := {}
	match phase:
		Phase.COMBAT, Phase.RESOLVE:
			var u: Unit = battle.unit_at(Rules.screen_to_board(mouse)) if battle else null
			if u != null:
				info = {"form": u.form_id, "team": u.team, "unit": u, "pos": mouse}
		Phase.PREP:
			var c := _owned_at(mouse)
			if c != null:
				info = {"form": c.form_id, "team": 0, "owned": c, "pos": mouse}
			else:
				var e: OwnedCreature = null
				for candidate in enemy.fielded():
					if enemy_display_position(candidate).distance_to(Rules.screen_to_board(mouse)) < Rules.BODY_RADIUS * Rules.CELL:
						e = candidate
						break
				if e != null:
					info = {"form": e.form_id, "team": 1, "owned": e, "pos": mouse}
				else:
					for i in Rules.SHOP_SIZE:
						if Hud.offer_rect(i).has_point(mouse) and player.offers[i] != "":
							info = {"form": player.offers[i], "team": 0, "pos": mouse}
		Phase.PACK:
			for i in offered_packs.size():
				var forms: Array = pack_at(i).forms
				for j in forms.size():
					if Hud.pack_token_pos(i, j, forms.size()).distance_to(mouse) < Hud.pack_token_radius(forms.size()):
						info = {"form": forms[j], "team": 0, "pos": mouse}
	return info


## Forest lesson cue: the creature the player is invited to shapeshift (an ally
## before hexes, never the tank while another ally is ready; afterwards the
## enemy a hex is expected to weaken most, EnemyAI.hex_loss), or null once
## tried or when none is ready.
## Shown only in the duel that teaches that cast (the druid's wand, the swamp
## witch's hex) and only until the player has tried it once, ever (saved).
func learning_cast_target() -> Unit:
	if not player.learning_duel or phase != Phase.COMBAT or battle == null or learning_cast_tried:
		return null
	var lesson := _cast_lesson()
	if lesson == "" or lesson in journey.lessons_done:
		return null
	if not player.can_cast() or not battle.spells[0].can_cast():
		return null
	var hex := ruleset.has(Ruleset.HEX)
	var best: Unit = null
	for u in battle.living(1 if hex else 0):
		if u.immune_t > 0.0 or not battle.can_target(0, u):
			continue
		if hex:
			if best == null or _better_lesson_foe(u, best):
				best = u
		elif best == null or _better_lesson_ally(u, best):
			best = u
	return best


## Druid's lesson: never invite a shapeshift of the tank while another ally can
## take it, since the tank would lose its armour and keep the enemies' aggro.
## The ally with the least armour goes first; on a tie, the one farthest from
## the enemies, the least likely to be their target. The tank remains the
## fallback when it is the only creature left to cast on.
func _better_lesson_ally(u: Unit, best: Unit) -> bool:
	if not is_equal_approx(u.armour(), best.armour()):
		return u.armour() < best.armour()
	return _distance_to_foes(u) > _distance_to_foes(best) + 0.5


## Witch's lesson: invite the hex the player gains most from, never one that
## hands the opponent a stronger creature (a wolf can become a shield guardian,
## an archer mostly a rabbit). The first enemy wins a tie.
func _better_lesson_foe(u: Unit, best: Unit) -> bool:
	return EnemyAI.hex_loss(ruleset, u.form_id, u.stars) > EnemyAI.hex_loss(ruleset, best.form_id, best.stars) + 0.01


func _distance_to_foes(u: Unit) -> float:
	var foe := battle.nearest_enemy(u)
	return u.position.distance_to(foe.position) if foe != null else 0.0


## The druid's and the swamp witch's duels stop the fight while their cast
## waits, so the lesson cannot be skipped by doing nothing.
func awaiting_learning_cast() -> bool:
	return learning_cast_target() != null


## The cast this duel teaches: Ruleset.WAND or Ruleset.HEX, else "".
func _cast_lesson() -> String:
	if opponent < 0:
		return ""
	var rule: String = OpponentDB.get_opponent(opponent).rule
	return rule if rule in [Ruleset.WAND, Ruleset.HEX] else ""


## Starts the spotlight on the rule waiting in this duel and remembers it.
func _spotlight(at: Vector2, radii: Vector2, follow: Unit = null, hold := RuleSpotlight.HOLD, track := Callable()) -> void:
	spotlight.begin(at, radii, follow, hold, track)
	if spotlight.rule not in journey.introduced:
		journey.introduced.append(spotlight.rule)
		_save_difficulty_progress(unlocked_difficulty)


## The trading kit plays once the merchant's first stall is in place, and
## never again: trading is then recorded as introduced.
func _watch_trade_kit() -> void:
	if trade_kit_pending and phase == Phase.PREP and shop_out <= 0.0 and not enemy_preparing:
		trade_kit_pending = false
		hud.begin_trade_kit()
		if Ruleset.TRADE not in journey.introduced:
			journey.introduced.append(Ruleset.TRADE)
			_save_difficulty_progress(unlocked_difficulty)


## Starts the spotlight when its rule first shows up: interface elements as
## soon as they are on screen, the others when they happen. The harvest and
## the animal bonus start theirs from start_combat and _on_unit_transformed.
func _watch_rule_spotlight() -> void:
	if not spotlight.pending():
		return
	var rule := spotlight.rule
	var shop_shown := phase == Phase.PREP and shop_out <= 0.0 and not enemy_preparing
	if rule == FIGHT_LESSON and shop_shown:
		# Shows the fight button until it is pressed (start_combat puts it out).
		_spotlight(Rules.FIGHT_CENTER, Vector2(66, 66), null, INF)
	elif rule == Ruleset.SHOP and shop_shown:
		_spotlight(Hud.stall_rect().get_center(), Hud.STALL_RECT.size * 0.54)
	elif rule.begins_with("upgrade_") and shop_shown and scroll_open >= 1.0:
		var row := Rules.WAND_UPGRADES.find(rule.trim_prefix("upgrade_"))
		_spotlight(Hud.upgrade_rect(row, ruleset).get_center(), Vector2(Hud.UPGRADE_SIZE.x * 0.58, 32))
	elif rule == Ruleset.MERGE and shop_shown:
		var demo := merge_demo()
		if not demo.is_empty():
			var frame := Rect2(demo.to, Vector2.ZERO)
			for source: Vector2 in demo.sources:
				frame = frame.expand(source)
			_spotlight(frame.get_center(), frame.size * 0.5 + Vector2(56, 56))
	elif phase != Phase.COMBAT or battle == null:
		return
	elif rule == Ruleset.WAND and player.can_cast():
		_spotlight(Hud.charge_pos(1), Vector2(120, 46))
	elif rule == Ruleset.HEX:
		# The spotlight follows the creature the hex cue invites, if any.
		var foes := battle.living(1)
		var lit: Unit = learning_cast_target()
		if lit == null and not foes.is_empty():
			lit = foes[0]
		if lit != null:
			_spotlight(Rules.board_to_screen(lit.position), Vector2(48, 48), lit)
	elif rule == Ruleset.CASTERS:
		for u in battle.units:
			if u.alive and u.channel_t > 0.0:
				_spotlight(Rules.board_to_screen(u.position), Vector2(56, 56), u)
				break
	elif rule == Ruleset.FRENZY and battle.frenzy_level > 0:
		_spotlight(Rules.board_to_screen(Vector2(Rules.BOARD_SIZE.x * 0.5, -40)),
			Vector2(Rules.board_rect().size.x * 0.5 + 24, 34))


## The player's creatures that would merge into a star together, target first
## then the copies to bring to it, nearest first; [] when no form has enough
## copies. The target is on the board when possible, between its copies (the
## middle shield guardian of the thief's three).
func _star_group() -> Array:
	var best: Array = []
	var best_reach := INF
	for target: OwnedCreature in player.creatures:
		var at := _owned_screen_position(target)
		var partners := player.creatures.filter(func(c: OwnedCreature) -> bool: return player.can_merge(c, target))
		partners.sort_custom(func(a: OwnedCreature, b: OwnedCreature) -> bool:
			return _owned_screen_position(a).distance_to(at) < _owned_screen_position(b).distance_to(at))
		var group: Array = [target]
		var copies := target.merge_copies
		var reach := 0.0 if target.is_fielded() else 10000.0
		for c: OwnedCreature in partners:
			if copies >= 3:
				break
			group.append(c)
			copies += c.merge_copies
			reach += _owned_screen_position(c).distance_to(at)
		if copies >= 3 and reach < best_reach:
			best = group
			best_reach = reach
	return best


## Two of the player's creatures that could merge (same form and stars), or [];
## a benched creature comes first, so it is the one shown moving.
func _first_pair() -> Array:
	for a: OwnedCreature in player.creatures:
		for b: OwnedCreature in player.creatures:
			if a != b and player.can_merge(a, b) and (not a.is_fielded() or b.is_fielded()):
				return [a, b]
	return []


func _owned_screen_position(c: OwnedCreature) -> Vector2:
	if c.slot >= 0:
		return bench_slot_rect(c.slot).get_center()
	return Rules.board_to_screen(Rules.cell_center(c.cell))


## The thief's merge lesson: which merge to demonstrate, until the player's
## first star in that duel, ever (saved in journey.lessons_done).
## {"sources" (screen positions, flown in one after the other), "to" (screen
## position), "target": OwnedCreature}: copies the player owns merging into a
## star (the thief deals three shield guardians for it), else a pair, else an
## affordable identical offer onto its copy; {} when there is nothing to show.
func merge_demo() -> Dictionary:
	if merge_lesson_done or phase != Phase.PREP or opponent < 0 or drag != null or shop_out > 0.0:
		return {}
	if Ruleset.MERGE in journey.lessons_done:
		return {}
	if OpponentDB.get_opponent(opponent).rule != Ruleset.MERGE or not ruleset.has(Ruleset.MERGE):
		return {}
	var group := _star_group()
	if group.is_empty():
		group = _first_pair()
		group.reverse() # target first
	if not group.is_empty():
		var sources: Array[Vector2] = []
		for c: OwnedCreature in group.slice(1):
			sources.append(_owned_screen_position(c))
		return {"sources": sources, "to": _owned_screen_position(group[0]), "target": group[0]}
	for i in Rules.SHOP_SIZE:
		for c: OwnedCreature in player.creatures:
			if player.can_merge_offer(i, c):
				var offer: Array[Vector2] = [Hud.offer_token_pos(i)]
				return {"sources": offer, "to": _owned_screen_position(c), "target": c}
	return {}


## True when dropping a creature that is not on the board onto an empty cell
## would be refused: the board already holds Rules.FIELD_CAP creatures.
func board_full_for(c: OwnedCreature) -> bool:
	return c != null and not c.is_fielded() and player.field_count() >= Rules.FIELD_CAP


## The table background never changes: drawn once (and again only when
## something calls queue_redraw, such as the art style switch).
## It reaches well past the design size, to the edges of any window the duel
## is centred in (frame_duel); the planks keep their slight slope.
func _draw() -> void:
	var table := Hud.TABLE_RECT
	draw_rect(table, Color(0.16, 0.12, 0.1))
	for i in range(int(table.position.y / 64.0) - 1, int(table.end.y / 64.0) + 2):
		Shapes.line(self, Vector2(table.position.x, i * 64 + 20 - table.position.x / 80.0),
			Vector2(table.end.x, i * 64 + 20 - table.end.x / 80.0), Color(0.19, 0.14, 0.11), 18.0)
