extends Node2D
## Game scene controller: owns the GameState, builds the view, routes input and plays back
## the event streams produced by the simulation as (skippable) battle animations.

enum Mode { IDLE, BUILD, UNIT, RECON, STRIKE, BUSY, OVER, RELOCATE }

var state: GameState
var mode := Mode.IDLE
var build_kind := ""
var selected := Hex.INVALID
var hover := Hex.INVALID
var selected_unit := -1
var strike_sid := -1
var relocate_sid := -1
var _reloc_sites := {}
var show_coverage := false

var world: Node2D
var map_view: MapView
var ambient: AmbientLayer
var weather_fx: WeatherLayer
var overlay_low: DrawLayer
var entities: Node2D
var names_layer: DrawLayer    # structures' names, above every building
var fog: FogView
var ghosts: Node2D
var air: Node2D
var overlay_top: DrawLayer
var effects: Effects
var _ocean_mat: ShaderMaterial
var cam: CameraRig
var ui: CanvasLayer
var hud: HUD
var _modal: Modal

var s_nodes := {}
var u_nodes := {}
var e_nodes := {}
var c_nodes := {}
var l_nodes := {}
var _reach := {}
var _targets: Array = []
var _animating := false
var _skip := false
var _token := 0
var _last_ruins := -1
var _result_recorded := false
var _directive_deferred := false
var _summary_wait := false
## END TURN ignores presses until this time (msec), so a double-tap on SKIP or SPACE cannot end
## the next turn by accident.
var _end_lock_ms := 0
## While the enemy phase plays, the camera glides to attacks the player cannot see, then returns.
var _follow_phase := false
var _follow_home := Vector2.INF
var _follow_next_ms := 0
var tutorial: TutorialCoach
## Fingers on the map (see Touch), and the point where one is held to look at what is under it.
var _gestures := TouchGestures.new()
var _holding := false
var _hold_at := Vector2.INF
## The hex an order is aimed at by touch: the first tap aims, a second one there gives the order.
var aim := Hex.INVALID


func _ready() -> void:
	var p: Dictionary = Session.pending
	if p.get("mode", "new") == "load":
		state = Session.load_game()
		if state == null:
			# Never start a different game over a save that couldn't be read: the menu explains it.
			set_process(false)
			set_process_unhandled_input(false)
			get_tree().change_scene_to_file.call_deferred("res://Scenes/Main.tscn")
			return
	_build_scene()
	if state == null:
		var sd: int = p.get("seed", 0)
		if sd == 0:
			sd = randi() % 1000000 + 1
		state = GameState.create(sd, p.get("difficulty", "veteran"), p.get("mission", {}))
	map_view.setup(state.tiles, state.cells, state.env, String(state.mission.get("date", "")))
	ambient.setup(state.env, state.tiles)
	map_view.show_grid = Settings.show_grid
	fog.setup(state.tiles, state.cells)
	var rect := MapView.map_rect(state.cells)
	cam.bounds = rect.grow(-120)
	var ocean := ColorRect.new()
	var margin := 900.0
	ocean.position = rect.position - Vector2(margin, margin)
	ocean.size = rect.size + Vector2(margin, margin) * 2.0
	var mat := ShaderMaterial.new()
	mat.shader = load("res://Shaders/ocean.gdshader")
	mat.set_shader_parameter("size", ocean.size)
	MapView.sea(mat)
	ocean.material = mat
	ocean.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(ocean)
	world.move_child(ocean, 0)
	_ocean_mat = mat
	hud.build(state)
	_connect_hud()
	_connect_touch()
	Settings.changed.connect(_on_settings_changed)
	_on_settings_changed()
	sync_view()
	var cap := state.capital()
	cam.center_on(Hex.to_pixel(cap["pos"]) if not cap.is_empty() else rect.get_center(), true)
	var focus: Array = state.mission.get("focus", [])
	if focus.size() == 2:
		cam.center_on(Hex.to_pixel(state.mission_cell(focus)), true)
	hud.show_selection(Hex.INVALID)
	hud.banner("TURN %d" % state.turn, Palette.POSTER_WHITE, 1.2)
	_save_now()
	Audio.music("planning")
	if not state.mission.is_empty():
		hud.banner(("%s · %s" % [state.mission.get("date", ""), state.mission.get("title", "")]).to_upper(), Palette.NEON_PINK, 2.2)
		if p.get("mode", "new") == "new" and state.turn == 1:
			if _wants_prologue():
				_open_prologue()
			else:
				_open_briefing()
		else:
			_present_story()
		return
	hud.banner(EnvGen.theater_title(state.env).to_upper(), Palette.NEON_PINK, 2.2)
	if p.get("mode", "new") == "new" and state.turn == 1 and (p.get("tutorial", false) or not Settings.tutorial_done):
		_start_tutorial()
	else:
		_present_story()


func _build_scene() -> void:
	world = Node2D.new()
	add_child(world)
	map_view = MapView.new()
	world.add_child(map_view)
	ambient = AmbientLayer.new()
	world.add_child(ambient)
	overlay_low = DrawLayer.new()
	overlay_low.draw_fn = _draw_low
	world.add_child(overlay_low)
	entities = Node2D.new()
	entities.y_sort_enabled = true
	world.add_child(entities)
	# Structures' names go on their own layer above every building: the buildings are drawn
	# top to bottom, so otherwise the one below a city would cover the city's name.
	names_layer = DrawLayer.new()
	names_layer.draw_fn = func(l): StructureNode.draw_names(l, s_nodes.values())
	world.add_child(names_layer)
	fog = FogView.new()
	world.add_child(fog)
	ghosts = Node2D.new()
	world.add_child(ghosts)
	air = Node2D.new()
	air.y_sort_enabled = true
	world.add_child(air)
	overlay_top = DrawLayer.new()
	overlay_top.draw_fn = _draw_top
	overlay_top.animate = true
	world.add_child(overlay_top)
	effects = Effects.new()
	world.add_child(effects)
	weather_fx = WeatherLayer.new()
	world.add_child(weather_fx)
	cam = CameraRig.new()
	add_child(cam)
	cam.make_current()
	ui = CanvasLayer.new()
	ui.layer = 10
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	# The window's theme (Settings sets it on the root) does not reach Controls under a
	# CanvasLayer, which left the HUD and every dialog here in Godot's default font and plain
	# buttons. Hand the shared theme to each one as it arrives.
	ui.child_entered_tree.connect(func(n: Node):
		if n is Control and (n as Control).theme == null:
			(n as Control).theme = UITheme.theme)
	add_child(ui)
	hud = HUD.new()
	ui.add_child(hud)


func _connect_hud() -> void:
	hud.build_selected.connect(_on_build_selected)
	hud.recon_selected.connect(_on_recon_selected)
	hud.end_turn_pressed.connect(_on_end_turn_button)
	hud.skip_pressed.connect(skip)
	hud.action_pressed.connect(_on_action)
	hud.research_pressed.connect(open_research)
	hud.coverage_toggled.connect(toggle_coverage)
	hud.menu_pressed.connect(open_pause)
	hud.ops_pressed.connect(open_ops)
	hud.intel_pressed.connect(open_intel)
	hud.procure_pressed.connect(func():
		if state.procure():
			Audio.play("build", -4.0)
			hud.toast("+%d interceptors ordered" % Defs.PROCURE_AMOUNT)
			sync_view()
		else:
			Audio.play("error")
			hud.toast(state.procure_check()))
	hud.directive_pressed.connect(func():
		_directive_deferred = false
		open_directive())
	hud.zoom_pressed.connect(func(factor): cam.step_zoom(factor))
	hud.capital_pressed.connect(show_capital)
	hud.next_unit_pressed.connect(func():
		if not _animating:
			_cycle_unit())
	hud.comms_dismissed.connect(_present_story)
	hud.hint_closed.connect(_present_story)


func _connect_touch() -> void:
	Touch.map = _gestures
	_gestures.tapped.connect(_on_tap)
	_gestures.dragged.connect(cam.drag)
	_gestures.pinched.connect(cam.pinch)
	_gestures.flicked.connect(cam.flick)
	_gestures.held.connect(_on_hold)
	_gestures.hold_ended.connect(_on_hold_ended)
	Touch.changed.connect(_refresh_order)
	hud.order_bar.confirmed.connect(confirm_order)
	hud.order_bar.cancelled.connect(func():
		var unit := mode == Mode.UNIT
		cancel()
		if unit:
			cancel()   # the first lets go of its orders, this one of the unit
	)


func _exit_tree() -> void:
	if Touch.map == _gestures:
		Touch.map = null


func _on_settings_changed() -> void:
	effects.speed = Settings.anim_speed
	if map_view.show_grid != Settings.show_grid:
		map_view.show_grid = Settings.show_grid
		map_view.queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_autosave()


func _autosave() -> void:
	if state != null and state.phase == "player" and state.result == "":
		Session.save_game(state)


## The autosave at the start of each turn and after a decision. If the disk refuses it, the player
## is told; the previous save is kept (SafeFile).
func _save_now() -> void:
	if not Session.save_game(state) and state.result == "":
		hud.toast("Couldn't save the game. Check that the disk has space; your previous save is kept.")


# --------------------------------------------------------------------------------------------
# Positions
# --------------------------------------------------------------------------------------------

func _top(h: Vector2i) -> Vector2:
	return MapView.top_center(state.tiles, h)


## Keeps structures' names readable: no name overlaps another, and no shop sign covers one.
func _layout_labels() -> void:
	StructureNode.layout_names(s_nodes.values())
	names_layer.queue_redraw()


func _struct_pos(h: Vector2i) -> Vector2:
	return _top(h)


func _unit_pos(kind: String, h: Vector2i) -> Vector2:
	return _top(h) - Vector2(0, 12) if kind == "interceptor" else Hex.to_pixel(h)


func _air_pos(id: int, kind: String, h: Vector2i) -> Vector2:
	var lift := 20.0 if Defs.ENEMIES[kind]["alt"] == "high" else 12.0
	return _top(h) - Vector2(0, lift) + AircraftNode.jitter(id)


# --------------------------------------------------------------------------------------------
# View synchronisation
# --------------------------------------------------------------------------------------------

func sync_view() -> void:
	var targeted := {}
	for e in state.enemies.values():
		if state.enemy_detected(e) and e["target"].get("type", "") == "structure":
			targeted[e["target"]["id"]] = true
	for id in s_nodes.keys():
		if not state.structures.has(id):
			s_nodes[id].queue_free()
			s_nodes.erase(id)
	for s in state.structures.values():
		var n: StructureNode = s_nodes.get(s["id"])
		if n == null:
			n = StructureNode.new()
			n.setup(s)
			n.show_name = false
			entities.add_child(n)
			s_nodes[s["id"]] = n
		n.position = _struct_pos(s["pos"])
		n.set_hp(s["hp"], s["max_hp"])
		n.numbers = state.counter_numbers(s)
		n.targeted = targeted.has(s["id"]) and Settings.show_intents
		n.order_ready = _structure_ready(s)
		n.marker = StructureNode.marker_for(s["hp"], s["max_hp"], s.get("redeploying", false), s["kind"] == "sam" and state.interceptors <= 0)
		n.selected = s["pos"] == selected
		n.queue_redraw()
	_layout_labels()
	for id in u_nodes.keys():
		if not state.units.has(id):
			u_nodes[id].queue_free()
			u_nodes.erase(id)
	for u in state.units.values():
		var n: UnitNode = u_nodes.get(u["id"])
		if n == null:
			n = UnitNode.new()
			n.setup(u)
			entities.add_child(n)
			u_nodes[u["id"]] = n
		n.position = _unit_pos(u["kind"], u["pos"])
		n.update_from(u)
	for id in e_nodes.keys():
		if not state.enemies.has(id):
			e_nodes[id].queue_free()
			e_nodes.erase(id)
	for e in state.enemies.values():
		var n: AircraftNode = e_nodes.get(e["id"])
		if n == null:
			n = AircraftNode.new()
			n.setup(e)
			air.add_child(n)
			e_nodes[e["id"]] = n
		n.position = _air_pos(e["id"], e["kind"], e["pos"])
		n.hp = e["hp"]
		n.force_shown(state.enemy_detected(e))
		var th := state.ai.target_hex(state, e)
		if th != Hex.INVALID and th != e["pos"]:
			n.heading = (Hex.to_pixel(th) - Hex.to_pixel(e["pos"])).angle()
	for id in c_nodes.keys():
		if not state.carriers.has(id):
			c_nodes[id].queue_free()
			c_nodes.erase(id)
	for c in state.carriers.values():
		var n: CarrierNode = c_nodes.get(c["id"])
		var vis := state.carrier_visible(c)
		var known := state.carrier_known(c)
		if n == null:
			n = CarrierNode.new()
			n.setup(c)
			ghosts.add_child(n)
			c_nodes[c["id"]] = n
		n.hp = c["hp"]
		n.max_hp = c["max_hp"]
		n.ghost = not vis
		n.seen_ago = state.turn - c["seen_turn"]
		n.visible = vis or known
		n.position = Hex.to_pixel(c["pos"] if vis else c["seen_pos"]) if n.visible else n.position
	for id in l_nodes.keys():
		if not state.landings.has(id):
			l_nodes[id].queue_free()
			l_nodes.erase(id)
	for lg in state.landings.values():
		var ln: LandingNode = l_nodes.get(lg["id"])
		var lvis := state.naval_visible(lg)
		var lknown := state.landing_known(lg)
		if ln == null:
			ln = LandingNode.new()
			ln.setup(lg)
			ghosts.add_child(ln)
			l_nodes[lg["id"]] = ln
		ln.hp = lg["hp"]
		ln.max_hp = lg["max_hp"]
		ln.eta = state.landing_eta(lg)
		ln.ghost = not lvis
		ln.visible = lknown
		if lknown:
			ln.position = Hex.to_pixel(lg["pos"] if lvis else lg["seen_pos"])
			if not lg["path"].is_empty():
				ln.heading = (Hex.to_pixel(lg["path"][0]) - Hex.to_pixel(lg["pos"])).angle()
	if _last_ruins != state.ruins.size():
		_last_ruins = state.ruins.size()
		map_view.set_ruins(state.ruins)
	var occ := {}
	for s in state.structures.values():
		occ[s["pos"]] = true
	map_view.set_occupied(occ)
	ambient.set_state(state.story.escalation, state.weather)
	ambient.set_estimate(String(state.forecast.get("sector", "")) if state.phase == "player" else "")
	weather_fx.weather = state.weather
	fog.update_fog(state.explored, state.visible_hexes)
	overlay_low.queue_redraw()
	hud.refresh()
	_refresh_order()


## True when the structure has an order waiting: train interceptors, commission a corvette,
## or launch a strike at a spotted carrier. Shown as a pulsing marker above it.
func _structure_ready(s: Dictionary) -> bool:
	if state.phase != "player" or _is_over() or _animating:
		return false
	match s["kind"]:
		"airbase":
			return state.produce_check(s["id"], "interceptor") == "" or state.strike_check(s["id"]) == ""
		"harbor":
			return state.produce_check(s["id"], "frigate") == ""
		"missile":
			return state.strike_check(s["id"]) == ""
	return false


# --------------------------------------------------------------------------------------------
# Input
# --------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if _modal != null and is_instance_valid(_modal):
		return
	if Touch.reads_touch():
		# A finger that lands on the map, not on the console. Touch passes on the rest of its way.
		if event is InputEventScreenTouch and event.pressed:
			var moving := cam.gliding()
			cam.stop()
			_gestures.press(event.index, event.position, Time.get_ticks_msec(), moving)
			return
		if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
			return
	if cam.handle_input(event):
		_update_hover()
		return
	if event is InputEventMouseMotion:
		_update_hover()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_update_hover()
			_on_left_click(hover)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and not mb.pressed and cam.last_drag_distance < 6.0:
			cancel()
	elif event is InputEventKey and event.pressed and not event.echo:
		_on_key(event as InputEventKey)


func _on_key(k: InputEventKey) -> void:
	# Hotkeys are plain keys. Alt/Ctrl/Meta combinations and F11 are left alone: Alt+Enter and F11
	# toggle fullscreen (Settings), and must never end the turn.
	if k.alt_pressed or k.ctrl_pressed or k.meta_pressed or k.keycode == KEY_F11:
		return
	match k.keycode:
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			# Something on screen is waiting to be dismissed? Then this press dismisses it, so a
			# player closing the raid alert or a hint doesn't throw away a turn they haven't played.
			if _animating:
				skip()
			elif _is_over():
				_show_game_over()
			elif hud.comms_visible():
				hud.dismiss_comms()
			elif hud.wave_alert_visible():
				hud.hide_wave_alert()
			elif hud.hint_visible():
				Audio.play("click")
				hud.dismiss_hint()
			else:
				end_turn()
		KEY_ESCAPE:
			if not _animating and (mode in [Mode.BUILD, Mode.UNIT, Mode.RECON, Mode.STRIKE] or selected != Hex.INVALID):
				cancel()
			else:
				open_pause()
		KEY_R:
			if state.mission.is_empty():
				open_research()
		KEY_V:
			toggle_coverage()
		KEY_G:
			Settings.set_and_save("show_grid", not Settings.show_grid)
		KEY_H:
			show_capital()
		KEY_TAB:
			if not _animating:
				_cycle_unit()
		KEY_I:
			if state.mission.is_empty():
				open_intel()
		KEY_O:
			if state.mission.is_empty():
				open_ops()
		KEY_F1:
			if _modal == null or not is_instance_valid(_modal):
				_open_modal(HowToPlayPanel.new() if state.mission.is_empty() else BriefingPanel.new(state, true))
		KEY_F6:
			reload_art()
		_:
			var n := -1
			if k.keycode >= KEY_1 and k.keycode <= KEY_9:
				n = k.keycode - KEY_1
			elif k.keycode == KEY_0:
				n = 9
			elif k.keycode == KEY_MINUS:
				n = 10
			var bl: Array = state.build_list()
			if n >= 0 and n < bl.size():
				_on_build_selected(bl[n])
	get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	_gestures.tick(Time.get_ticks_msec())
	cam.edge_pan = Settings.edge_pan and not Touch.finger
	if Touch.finger:
		# A finger points at what it is held on (_on_hold), or else at what an order is aimed at.
		if not _holding and hover != aim:
			hover = aim
			_on_hover_changed()
		return
	if hud.mouse_over_ui():
		if hover != Hex.INVALID:
			hover = Hex.INVALID
			_on_hover_changed()
		hud.set_tooltip("")
	else:
		_update_hover()


func _update_hover() -> void:
	if hud.mouse_over_ui() or (_modal != null and is_instance_valid(_modal)):
		return
	var h := _hex_at(get_global_mouse_position())
	if h != hover:
		hover = h
		_on_hover_changed()


## The hex a finger means. It is less exact than a mouse, more so the further out the map is zoomed, so
## an aircraft is easier to hit, but never from beyond the edge of a hex. An order that goes to a hex
## (all but a unit's) leaves aircraft out: they fly over ground that is free to build on.
func _hex_at_finger(pos: Vector2) -> Vector2i:
	var reach := clampf(26.0 / cam.zoom.x, 18.0, 30.0)
	if mode in [Mode.BUILD, Mode.RECON, Mode.STRIKE, Mode.RELOCATE]:
		reach = 0.0
	return _hex_at(cam.world_at(pos), reach)


## The hex at a point of the map, or that of an aircraft within `reach` of it.
func _hex_at(m: Vector2, reach := 18.0) -> Vector2i:
	# Aircraft are drawn above their hex: pointing at a visible aircraft means its hex.
	var best_d := reach
	var best := Hex.INVALID
	for id in e_nodes:
		var n: AircraftNode = e_nodes[id]
		if not is_instance_valid(n) or not n.visible or not state.enemies.has(id):
			continue
		var d := n.position.distance_to(m)
		if d < best_d:
			best_d = d
			best = state.enemies[id]["pos"]
	if best != Hex.INVALID:
		return best
	var h := Hex.from_pixel(m)
	# Raised terrain: prefer the hex whose raised top face contains the cursor.
	var below := h + Hex.DIRS[5]
	var below2 := h + Hex.DIRS[4]
	for cand in [below, below2]:
		if state.tiles.has(cand) and MapView.elev(state.tiles[cand]) > 0.0:
			if Hex.from_pixel(m + Vector2(0, MapView.elev(state.tiles[cand]))) == cand:
				return cand
	if state.tiles.has(h) and MapView.elev(state.tiles[h]) > 0.0:
		var h2 := Hex.from_pixel(m + Vector2(0, MapView.elev(state.tiles[h])))
		if h2 == h or not state.tiles.has(h2):
			return h
	return h if state.tiles.has(h) else Hex.INVALID


func _on_hover_changed() -> void:
	for n in e_nodes.values():
		n.hovered = false
	if hover != Hex.INVALID:
		for e in state.visible_enemies_at(hover):
			if e_nodes.has(e["id"]):
				e_nodes[e["id"]].hovered = true
	overlay_low.queue_redraw()
	_refresh_tooltip()


## The tooltip: what is under the mouse, or under a finger held there.
func _refresh_tooltip() -> void:
	var shown := hover != Hex.INVALID and not _animating and (_holding or not Touch.finger)
	hud.set_tooltip(_hover_text(hover) if shown else "", _hold_at if _holding else Vector2.INF)


## A tap on the map selects, as a click does. An order takes two: the first aims it, so the board
## and the order bar show what it would do, and the second, on the same hex, gives it.
func _on_tap(pos: Vector2) -> void:
	var h := _hex_at_finger(pos)
	if _order_at(h).is_empty():
		_aim_at(Hex.INVALID)
		_on_left_click(h)
	elif h == aim:
		confirm_order()
	else:
		Audio.play("click", -8.0)
		_aim_at(h)


func _aim_at(h: Vector2i) -> void:
	aim = h
	hover = h
	_on_hover_changed()
	_refresh_order()


## Gives the order that is aimed, if it can still be given; if not, the bar says why.
func confirm_order() -> void:
	var h := aim
	if h == Hex.INVALID or _animating:
		return
	if not _order_at(h).get("ok", false):
		Audio.play("error")
		_refresh_order()
		return
	_aim_at(Hex.INVALID)
	_on_left_click(h)


## What an order given at `h` would do in this mode (see Orders); {} where a tap only selects.
func _order_at(h: Vector2i) -> Dictionary:
	if h == Hex.INVALID or _animating:
		return {}
	match mode:
		Mode.BUILD:
			return Orders.build(state, build_kind, h)
		Mode.RECON:
			return Orders.recon(state, h)
		Mode.STRIKE:
			return Orders.strike(state, strike_sid, h) if state.structures.has(strike_sid) else {}
		Mode.RELOCATE:
			return Orders.relocate(state, relocate_sid, h) if state.structures.has(relocate_sid) else {}
		Mode.UNIT:
			if state.units.has(selected_unit):
				return Orders.unit(state, state.units[selected_unit], h, _reach, _targets)
	return {}


## What the bar says before anything is aimed at; {} when there is no order to choose.
func _order_asked() -> Dictionary:
	match mode:
		Mode.BUILD:
			return Orders.ask_build(state, build_kind)
		Mode.RECON:
			return Orders.ask_recon(state)
		Mode.STRIKE:
			return Orders.ask_strike(state, strike_sid) if state.structures.has(strike_sid) else {}
		Mode.RELOCATE:
			return Orders.ask_relocate(state, relocate_sid) if state.structures.has(relocate_sid) else {}
		Mode.UNIT:
			if state.units.has(selected_unit) and not (_reach.is_empty() and _targets.is_empty()):
				return Orders.ask_unit(state.units[selected_unit], _reach, _targets)
	return {}


## The order bar, from the mode, the aim and the state as they are now.
func _refresh_order() -> void:
	if mode == Mode.UNIT and state.units.has(selected_unit):
		_read_unit_orders(state.units[selected_unit])   # its airbase may be gone since it was selected
	var asked := _order_asked()
	if not Touch.on or asked.is_empty() or _animating:
		hud.order_bar.clear()
		return
	var order := _order_at(aim)
	hud.order_bar.offer(asked if order.is_empty() else order, not order.is_empty(), mode == Mode.BUILD)


## What to do next, where there is no order bar to say it.
func _prompt(text: String) -> void:
	if not Touch.on:
		hud.toast(text)


func _on_hold(pos: Vector2) -> void:
	_holding = true
	_hold_at = pos
	var h := _hex_at_finger(pos)
	if h != hover:
		hover = h
		_on_hover_changed()
	else:
		_refresh_tooltip()


func _on_hold_ended(pos: Vector2, lifted: bool) -> void:
	_holding = false
	var h := _hex_at_finger(pos)
	if lifted and not _order_at(h).is_empty():
		_aim_at(h)
		return
	hover = aim
	_on_hover_changed()


func _hover_landing(h: Vector2i) -> String:
	for lg in state.landings.values():
		if lg["pos"] == h and state.landing_known(lg):
			return "[b]%s[/b] · %d/%d HP · sailing for %s, ETA %d turn%s" % [lg["name"], lg["hp"], lg["max_hp"], lg["target_name"], state.landing_eta(lg), "" if state.landing_eta(lg) == 1 else "s"]
	return ""


func _hover_text(h: Vector2i) -> String:
	var lt := _hover_landing(h)
	if not state.explored.has(h):
		return (lt if lt != "" else "[b]Uncharted[/b]") + _hover_naval_order(h)
	var lines: Array = []
	if lt != "":
		lines.append(lt)
	var tdef: Dictionary = Defs.TERRAIN[state.terrain(h)]
	var head := "[b]%s[/b]" % tdef["name"]
	var s := state.structure_at(h)
	if not s.is_empty():
		var nm: String = s["name"] if s["name"] != "" else Defs.structure_name(s["kind"])
		head = "[b]%s[/b]  %s" % [nm, Palette.bb(Palette.TEXT_DIM, "%d/%d HP · %s" % [s["hp"], s["max_hp"], tdef["name"]])]
	lines.append(head)
	var u := state.unit_at(h)
	if not u.is_empty():
		lines.append("%s  %d/%d HP" % [Palette.bb(Palette.COBALT, Defs.unit_name(u["kind"])), u["hp"], u["max_hp"]])
	for e in state.visible_enemies_at(h):
		var tgt := ""
		var th := state.ai.target_hex(state, e)
		if e["state"] == "rtb":
			tgt = " · withdrawing"
		elif th != Hex.INVALID:
			var ts := state.structure_at(th)
			if not ts.is_empty() and e["target"].get("type", "") == "structure":
				tgt = " → %s" % (ts["name"] if ts["name"] != "" else Defs.structure_name(ts["kind"]))
		lines.append("%s  %d/%d HP%s" % [Palette.bb(Palette.SIGNAL_RED, Defs.enemy_name(e["kind"])), e["hp"], e["max_hp"], tgt])
	var c := state.carrier_at(h)
	if not c.is_empty() and state.carrier_visible(c):
		lines.append("%s  %d/%d HP" % [Palette.bb(Palette.SIGNAL_RED, c.get("name", "Enemy Carrier")), c["hp"], c["max_hp"]])
	match mode:
		Mode.BUILD:
			var err := state.build_check(build_kind, h)
			if err == "":
				lines.append(Palette.bb(Palette.GOOD, "Build %s (%d)" % [Defs.structure_name(build_kind), state.build_cost(build_kind)]))
			else:
				lines.append(Palette.bb(Palette.SIGNAL_RED, err))
		Mode.RECON:
			var err2 := state.recon_check(h)
			lines.append(Palette.bb(Palette.GOOD, "Fly recon here (%d)" % Defs.RECON_COST) if err2 == "" else Palette.bb(Palette.SIGNAL_RED, err2))
		Mode.UNIT:
			for eid in _targets:
				if state.enemies.has(eid) and state.enemies[eid]["pos"] == h:
					lines.append(Palette.bb(Palette.MEDAL_GOLD, Wording.of("{Click|Tap} to attack")))
					break
			if _reach.has(h):
				lines.append(Palette.bb(Palette.COBALT, "Move here"))
	return "\n".join(lines) + _hover_naval_order(h)


## The order line for a carrier or landing group under the cursor while a strike or a drone boat
## attack is being aimed.
func _hover_naval_order(h: Vector2i) -> String:
	var tid := Orders.naval_at(state, h)
	if tid < 0 or not state.naval_visible(state.naval_by_id(tid)):
		return ""
	if mode == Mode.STRIKE and strike_sid >= 0:
		if state.strike_targets(strike_sid).has(tid):
			return "\n" + Palette.bb(Palette.MEDAL_GOLD, Wording.of("{Click|Tap} to strike"))
		return "\n" + Palette.bb(Palette.SIGNAL_RED, "Out of strike range")
	if mode == Mode.UNIT and state.units.get(selected_unit, {}).get("kind", "") == "droneboat":
		if _targets.has(tid):
			return "\n" + Palette.bb(Palette.MEDAL_GOLD, Wording.of("{Click|Tap} to attack"))
		return "\n" + Palette.bb(Palette.SIGNAL_RED, "Out of reach")
	return ""


func _on_left_click(h: Vector2i) -> void:
	if _animating or mode == Mode.BUSY:
		return
	if _is_over():
		_select(h)
		return
	match mode:
		Mode.BUILD:
			if h == Hex.INVALID:
				return
			var err := state.build_check(build_kind, h)
			if err != "":
				Audio.play("error")
				hud.toast(err)
				return
			var s := state.build(build_kind, h)
			if not s.is_empty():
				Audio.play("build")
				effects.placed(_struct_pos(h))
				sync_view()
				s_nodes[s["id"]].appear()
				_maybe_hint()
				if not (Input.is_key_pressed(KEY_SHIFT) or hud.order_bar.keep) or state.supplies < state.build_cost(build_kind):
					_set_mode(Mode.IDLE)
					_select(h)
				else:
					hud.show_selection(h)
					_on_hover_changed()
		Mode.RECON:
			var err := state.recon_check(h)
			if err != "":
				Audio.play("error")
				hud.toast(err)
				return
			_set_mode(Mode.IDLE)
			var events := state.recon_flight(h)
			await _run_player_events(events)
		Mode.STRIKE:
			var tid := Orders.naval_at(state, h)
			if tid < 0 or not state.strike_targets(strike_sid).has(tid):
				Audio.play("error")
				hud.toast("Select a spotted carrier or landing group within range")
				return
			_do_strike(strike_sid, tid)
		Mode.RELOCATE:
			if not _reloc_sites.has(h):
				Audio.play("error")
				hud.toast(state.relocate_check(relocate_sid, h) if h != Hex.INVALID else "Pick a highlighted site")
				return
			var sid := relocate_sid
			if state.relocate(sid, h):
				Audio.play("jet", -8.0)
				var n: StructureNode = s_nodes.get(sid)
				if n != null:
					var was := n.position
					effects.placed(was)
					n.setup(state.structures[sid])
					var tw := n.create_tween()
					# From the old spot: sync_view below puts the node at its new one straight away.
					tw.tween_property(n, "position", _struct_pos(h), 0.45).from(was).set_trans(Tween.TRANS_SINE)
				effects.placed(_struct_pos(h))
				_set_mode(Mode.IDLE)
				_select(h)
				sync_view()
		Mode.UNIT:
			var u: Dictionary = state.units.get(selected_unit, {})
			if u.is_empty():
				_select(h)
				return
			if u["kind"] == "droneboat":
				var tid := Orders.naval_at(state, h)
				if tid >= 0 and _targets.has(tid):
					await _run_player_events(state.boat_attack(u["id"], tid))
					_set_mode(Mode.IDLE)
					sync_view()
					return
			for eid in _targets:
				if state.enemies.has(eid) and state.enemies[eid]["pos"] == h:
					await _do_attack(u["id"], eid)
					return
			if _reach.has(h):
				_do_move(u["id"], h)
				return
			_select(h)
		_:
			_select(h)


func cancel() -> void:
	if _animating:
		return
	if _is_over():
		selected = Hex.INVALID
		hud.show_selection(Hex.INVALID)
		overlay_low.queue_redraw()
		return
	if mode != Mode.IDLE:
		_set_mode(Mode.IDLE)
	else:
		selected = Hex.INVALID
		hud.show_selection(Hex.INVALID)
	overlay_low.queue_redraw()


func _is_over() -> bool:
	return state != null and state.result != ""


func _set_mode(m: Mode) -> void:
	if _is_over() and m != Mode.BUSY:
		m = Mode.OVER
	mode = m
	if m != Mode.BUILD:
		build_kind = ""
		hud.set_active_build("")
	if m != Mode.UNIT:
		selected_unit = -1
		_reach = {}
		_targets = []
	if m != Mode.STRIKE:
		strike_sid = -1
	if m != Mode.RELOCATE:
		relocate_sid = -1
		_reloc_sites = {}
	aim = Hex.INVALID
	overlay_low.queue_redraw()
	_refresh_tooltip()
	_refresh_order()


func _select(h: Vector2i) -> void:
	selected = h
	for n in s_nodes.values():
		if is_instance_valid(n) and state.structures.has(n.id):
			n.selected = state.structures[n.id]["pos"] == h
	_set_mode(Mode.IDLE)
	if h != Hex.INVALID and mode != Mode.OVER:
		var u := state.unit_at(h)
		if not u.is_empty():
			_select_unit(u)
	hud.show_selection(h)
	if h != Hex.INVALID:
		Audio.play("click", -6.0)


func _select_unit(u: Dictionary) -> void:
	if _is_over():
		return
	mode = Mode.UNIT
	selected_unit = u["id"]
	selected = u["pos"]
	_read_unit_orders(u)
	aim = Hex.INVALID
	overlay_low.queue_redraw()
	_on_hover_changed()
	_refresh_order()


## Where a unit can go this turn, and what it can attack.
func _read_unit_orders(u: Dictionary) -> void:
	_reach = state.unit_reachable(u)
	_targets = state.boat_targets(u) if u["kind"] == "droneboat" else state.unit_targets(u)


func _cycle_unit() -> void:
	var list: Array = state.units.values()
	list.sort_custom(func(a, b): return a["id"] < b["id"])
	var ready: Array = []
	for u in list:
		if not state.unit_reachable(u).is_empty() or not state.unit_targets(u).is_empty() or not state.boat_targets(u).is_empty():
			ready.append(u)
	if ready.is_empty():
		hud.toast("No units awaiting orders")
		return
	var idx := 0
	for i in ready.size():
		if ready[i]["id"] == selected_unit:
			idx = (i + 1) % ready.size()
	var u: Dictionary = ready[idx]
	_select(u["pos"])
	cam.center_on(Hex.to_pixel(u["pos"]))


func _on_build_selected(kind: String) -> void:
	if _animating or _is_over():
		return
	var locked := state.build_locked_reason(kind)
	if locked != "":
		Audio.play("error")
		hud.toast(locked)
		hud.set_active_build("")
		return
	if mode == Mode.BUILD and build_kind == kind:
		_set_mode(Mode.IDLE)
		return
	build_kind = kind
	_set_mode(Mode.BUILD)
	hud.set_active_build(kind)
	if state.supplies < state.build_cost(kind):
		hud.toast("Not enough supplies for %s" % Defs.structure_name(kind))
	overlay_low.queue_redraw()


func _on_recon_selected() -> void:
	if _animating or _is_over():
		return
	if state.recon_used_turn == state.turn:
		hud.toast("Recon flight already flown this turn")
		return
	_set_mode(Mode.RECON)
	_prompt("Choose an area to reconnoitre (within %d hexes of your Capital or an Airbase)" % Defs.RECON_RANGE)


func _on_action(action: String, id: int) -> void:
	if action == "rebuild" and not _animating and not _is_over():
		var rs := state.rebuild(selected)
		if rs.is_empty():
			Audio.play("error")
			hud.toast(state.rebuild_check(selected))
		else:
			Audio.play("build")
			effects.placed(_struct_pos(selected))
			map_view.set_ruins(state.ruins)
			sync_view()
			hud.show_selection(selected)
		return
	if _animating or _is_over() or not state.structures.has(id):
		return
	match action:
		"repair":
			if state.repair(id):
				Audio.play("build")
				effects.sparkle(_struct_pos(state.structures[id]["pos"]), Defs.GOOD)
		"demolish":
			var pos: Vector2i = state.structures[id]["pos"]
			if state.demolish(id):
				Audio.play("explosion", -8.0)
				effects.explosion(_struct_pos(pos), 0.6)
				if id in [strike_sid, relocate_sid]:
					_set_mode(Mode.IDLE)   # the order was this site's
		"relocate":
			var sites := state.relocate_sites(id)
			if state.relocate_check(id) != "" or sites.is_empty():
				Audio.play("error")
				hud.toast(state.relocate_check(id))
				return
			_set_mode(Mode.RELOCATE)
			relocate_sid = id
			_reloc_sites = {}
			for h in sites:
				_reloc_sites[h] = true
			_prompt("Pick a new site within %d hexes. The enemy will lose track of it." % Defs.RELOCATE_RANGE)
			overlay_low.queue_redraw()
			_refresh_order()
			return
		"train", "frigate", "boats":
			var ukind: String = {"train": "interceptor", "frigate": "frigate", "boats": "droneboat"}[action]
			var u := state.produce(id, ukind)
			if not u.is_empty():
				Audio.play("jet" if action == "train" else "build")
				sync_view()
				effects.placed(_unit_pos(u["kind"], u["pos"]))
				_maybe_hint()
		"strike":
			var targets := state.strike_targets(id)
			if targets.size() == 1:
				_do_strike(id, targets[0])
				return
			elif targets.size() > 1:
				_set_mode(Mode.STRIKE)
				strike_sid = id
				_prompt("Select a carrier or landing group to strike")
				_refresh_order()
	sync_view()
	hud.show_selection(selected)


func _do_move(uid: int, h: Vector2i) -> void:
	var u: Dictionary = state.units[uid]
	var n: UnitNode = u_nodes.get(uid)
	var old := n.position if n != null else Vector2.ZERO
	if not state.move_unit(uid, h):
		return
	Audio.play("jet" if u["kind"] == "interceptor" else "click", -6.0)
	selected = h
	_select_unit(u)
	sync_view()
	if n != null:
		n.position = old
		n.move_to(_unit_pos(u["kind"], h), 0.35)
	hud.show_selection(h)


func _do_attack(uid: int, eid: int) -> void:
	var events := state.unit_attack(uid, eid)
	await _run_player_events(events)
	if _is_over():
		return
	if state.units.has(uid):
		_select_unit(state.units[uid])
		hud.show_selection(state.units[uid]["pos"])


func _do_strike(sid: int, cid: int) -> void:
	_set_mode(Mode.IDLE)
	var events := state.strike(sid, cid)
	await _run_player_events(events)


func _run_player_events(events: Array) -> void:
	if events.is_empty():
		return
	if _is_over():
		_record_result()
	mode = Mode.BUSY
	_refresh_order()
	await play_events(events)
	_lock_end_turn()
	if state.result != "":
		_show_game_over()
		return
	mode = Mode.IDLE
	sync_view()
	hud.show_selection(selected)
	_on_hover_changed()


func show_capital() -> void:
	var cap := state.capital()
	if not cap.is_empty():
		cam.center_on(Hex.to_pixel(cap["pos"]))
	if tutorial != null:
		tutorial.notify("capital")


func toggle_coverage() -> void:
	show_coverage = not show_coverage
	hud.set_coverage(show_coverage)
	overlay_low.queue_redraw()


# --------------------------------------------------------------------------------------------
# Turn flow
# --------------------------------------------------------------------------------------------

func end_turn() -> void:
	if _animating or state.phase != "player" or mode == Mode.OVER or Time.get_ticks_msec() < _end_lock_ms:
		return
	if state.story.pending != "":
		_directive_deferred = false
		open_directive()
		return
	if tutorial != null:
		tutorial.notify("end_turn")
	effects.clear_marks()
	_set_mode(Mode.BUSY)
	hud.hide_hint()
	hud.set_tooltip("")
	hud.set_busy(true)
	var events := state.end_turn()
	if _is_over():
		_record_result()
	if not Settings.skip_animations and _has_action(events):
		Audio.music("battle", 0.8)
	_follow_phase = Settings.follow_action
	_follow_home = Vector2.INF
	await play_events(events)
	_follow_phase = false
	if _follow_home != Vector2.INF:
		cam.center_on(_follow_home)
	hud.set_busy(false)
	_lock_end_turn()
	if state.result != "":
		_show_game_over()
		return
	Audio.music("planning", 2.5)
	mode = Mode.IDLE
	selected = Hex.INVALID
	hud.show_selection(Hex.INVALID)
	Audio.play("turn")
	var summary := _raid_summary(events)
	hud.banner("TURN %d" % state.turn, Palette.POSTER_WHITE, 1.0 if summary == "" else 2.6, summary)
	_save_now()
	sync_view()
	_directive_deferred = false
	_present_story()
	# Hold the double-press lock until the new turn is on screen, then run its 700 ms from there.
	# On a slow machine the frame that sets the turn up can take longer than that, and key presses
	# made during it are handled before this code resumes, so a quick double tap would skip a turn.
	_end_lock_ms = 1 << 62
	await get_tree().process_frame
	if not is_inside_tree():
		return
	if state.result == "":
		_lock_end_turn()
	else:
		_end_lock_ms = 0


## Whether an enemy phase has anything worth battle music: shots, attacks or visible aircraft.
func _has_action(events: Array) -> bool:
	for ev in events:
		if ev["type"] in ["shot", "attack", "ballistic", "salvo_warning", "strike", "wave"]:
			return true
		if ev["type"] == "move" and ev.get("ent", "") == "enemy" and ev.get("vis", false):
			return true
	return false


## One line on what the enemy phase achieved and cost, shown under the turn banner.
func _raid_summary(events: Array) -> String:
	var downed := 0
	var hits := 0
	var hp := 0
	var units_lost := 0
	var lost: Array = []
	for ev in events:
		match ev["type"]:
			"destroyed":
				if ev.get("quiet", false):
					continue
				match ev.get("tgt", ""):
					"enemy":
						downed += 1
					"unit":
						units_lost += 1
					"structure":
						var nm: String = ev.get("name", "")
						lost.append(nm if nm != "" else Defs.structure_name(ev["kind"]))
			"damage":
				if ev.get("tgt", "") == "structure":
					hits += 1
					hp += int(ev["dmg"])
	var parts: Array = []
	if downed > 0:
		parts.append("%d aircraft downed" % downed)
	if hits > 0:
		parts.append("%d hit%s taken (%d damage)" % [hits, "" if hits == 1 else "s", hp])
	if units_lost > 0:
		parts.append("%d unit%s lost" % [units_lost, "" if units_lost == 1 else "s"])
	if not lost.is_empty():
		parts.append("destroyed: " + ", ".join(lost))
	return "  ·  ".join(parts)


## During the enemy phase, glide to an attack the player cannot currently see.
func _follow(p: Vector2) -> void:
	if not _follow_phase or _skip or cam.sees(p):
		return
	var now := Time.get_ticks_msec()
	if now < _follow_next_ms:
		return
	_follow_next_ms = now + 1500
	if _follow_home == Vector2.INF:
		_follow_home = cam.position
	cam.center_on(p)


## Screen shake, scaled by the setting and only for what is on screen.
func _shake(amount: float, p: Vector2) -> void:
	if Settings.screen_shake <= 0.0 or not cam.sees(p, 60.0):
		return
	cam.shake(amount * 0.6 * Settings.screen_shake)


## Big losses get a banner, not just an explosion: each one changes the war.
func _loss_banner(f: Dictionary) -> void:
	var nm: String = f.get("name", "")
	match f.get("kind", ""):
		"capital":
			return
		"city":
			hud.banner("CITY LOST" + ("  ·  " + nm.to_upper() if nm != "" else ""), Defs.ENEMY_COLOR, 1.8, "Its supplies and people are gone")
		"power":
			hud.banner("POWER PLANT DESTROYED", Defs.ENEMY_COLOR, 1.8, "Rolling blackouts for 3 turns, and the gas reserve drains faster")
		"cable":
			hud.banner("CABLE STATION DESTROYED", Defs.ENEMY_COLOR, 1.8, "Communications degraded")
		_:
			hud.banner("%s DESTROYED" % (nm if nm != "" else Defs.structure_name(f["kind"])).to_upper(), Defs.ENEMY_COLOR, 1.2)


func _on_end_turn_button() -> void:
	if _animating:
		skip()
	elif _is_over():
		_show_game_over()
	else:
		end_turn()


func _lock_end_turn(ms: int = 700) -> void:
	_end_lock_ms = Time.get_ticks_msec() + ms
	hud.lock_end_button(ms / 1000.0)


func skip() -> void:
	if _animating:
		_skip = true


func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec and not _skip:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()


func play_events(events: Array) -> void:
	_animating = true
	_skip = Settings.skip_animations
	_token += 1
	var token := _token
	var sp: float = Settings.anim_speed
	effects.speed = sp
	var pending_logs := 0
	for ev in events:
		if ev["type"] == "log":
			pending_logs += 1
	hud.log_hold(pending_logs)
	# The wave alert must reach the player even when the animation is skipped.
	var wave_report := {}
	var wave_shown := false
	for ev in events:
		if ev["type"] == "wave":
			wave_report = ev["report"]
	var i := 0
	while i < events.size() and not _skip:
		var ev: Dictionary = events[i]
		sp = Settings.anim_speed
		effects.speed = sp
		match ev["type"]:
			"phase":
				hud.banner(ev["text"], Defs.ENEMY_COLOR, 0.8)
				await _wait(0.5 / sp)
			"beat_start":
				var j := i + 1
				var dur := 0.34 / sp
				var any_vis := false
				while j < events.size() and events[j]["type"] != "beat_end":
					_anim_move(events[j], dur)
					if events[j].get("vis", false):
						any_vis = true
					j += 1
				i = j
				await _wait(dur if any_vis else 0.03)
			"volley_start":
				var j := i + 1
				var group: Array = []
				while j < events.size() and events[j]["type"] != "volley_end":
					group.append(events[j])
					j += 1
				i = j
				await _play_volley(group, sp, token)
			"move":
				_anim_move(ev, 0.6 / sp)
			"spawn":
				_anim_spawn(ev)
				await _wait(0.04 / sp)
			"exit":
				var n: AircraftNode = e_nodes.get(ev["id"])
				if n != null:
					e_nodes.erase(ev["id"])
					n.depart()
			"wave":
				wave_shown = true
				Audio.play("alarm")
				hud.wave_alert(ev["report"])
				await _wait(1.8 / sp)
			"wave_cleared":
				if ev.get("withdrew", false):
					hud.banner("WAVE %d WITHDRAWS  ·  +%d" % [ev["wave"], int(ev.get("pts", 0))], Defs.WARN, 1.3, "Repel a wave (down half of it, lose no city) for full points and allied help")
				else:
					Audio.play("cleared")
					hud.banner("WAVE %d REPELLED  ·  +%d" % [ev["wave"], int(ev.get("pts", 0))], Defs.GOOD, 1.3)
				await _wait(0.9 / sp)
			"sam_dry":
				Audio.play("alarm", -8.0)
				hud.banner("%s OUT OF INTERCEPTORS" % Defs.term("sams").to_upper(), Defs.WARN, 1.4, "Order more from OPERATIONS")
				await _wait(0.6 / sp)
			"objective":
				var done: bool = ev["status"] == "done"
				Audio.play("cleared" if done else "alarm", -4.0)
				hud.banner("OBJECTIVE COMPLETE" if done else "OBJECTIVE FAILED", Defs.GOOD if done else Defs.ENEMY_COLOR, 1.6, String(ev["text"]))
				await _wait(0.9 / sp)
			"salvo_warning":
				Audio.play("alarm")
				hud.banner("BALLISTIC MISSILES INBOUND", Defs.ENEMY_COLOR, 1.2)
				await _wait(0.9 / sp)
			"intercept":
				hud.show_intercept(ev["speaker"], ev["text"])
			"log":
				hud.log_advance()
			"recon":
				var a := Hex.to_pixel(ev["from"])
				var b := Hex.to_pixel(ev["to"])
				Audio.play("jet")
				effects.projectile("jet", a, b, 0.8 / sp, Color.WHITE)
				await _wait(0.8 / sp)
				effects.ring(b, 10.0, Hex.SIZE * 4.5, 0.8, Color(Palette.COBALT, 0.8))
				fog.update_fog(state.explored, state.visible_hexes)
				sync_view()
			"shot", "attack", "strike", "damage", "destroyed":
				var group2: Array = [ev]
				var j2 := i + 1
				while j2 < events.size() and events[j2]["type"] in ["damage", "destroyed", "log"]:
					group2.append(events[j2])
					j2 += 1
				i = j2 - 1
				await _play_volley(group2, sp, token)
		i += 1
	_token += 1
	var skipped := _skip
	_skip = false
	if skipped:
		effects.clear_all()
		for n in e_nodes.values():
			if is_instance_valid(n):
				n.queue_free()
		e_nodes.clear()
	_animating = false
	hud.log_release()
	sync_view()
	if skipped and not wave_shown and not wave_report.is_empty():
		hud.wave_alert(wave_report, 3.0)


func _anim_move(ev: Dictionary, dur: float) -> void:
	match ev.get("ent", ""):
		"enemy":
			var e: Dictionary = state.enemies.get(ev["id"], {})
			var n: AircraftNode = e_nodes.get(ev["id"])
			if n == null:
				return
			var kind: String = n.kind
			n.fly_to(_air_pos(ev["id"], kind, ev["to"]), dur)
			n.set_shown(ev["vis"], dur * 0.6)
		"carrier":
			var c: CarrierNode = c_nodes.get(ev["id"])
			if c != null and ev["vis"]:
				c.visible = true
				c.ghost = false
				c.move_to(Hex.to_pixel(ev["to"]), dur)
		"landing":
			var ln: LandingNode = l_nodes.get(ev["id"])
			if ln != null and ev["vis"]:
				ln.visible = true
				ln.ghost = false
				ln.move_to(Hex.to_pixel(ev["to"]), dur * 1.5)


func _anim_spawn(ev: Dictionary) -> void:
	if e_nodes.has(ev["id"]):
		return
	var n := AircraftNode.new()
	n.setup({"id": ev["id"], "kind": ev["kind"], "hp": Defs.ENEMIES[ev["kind"]]["hp"], "max_hp": Defs.ENEMIES[ev["kind"]]["hp"]})
	n.position = _air_pos(ev["id"], ev["kind"], ev["pos"])
	air.add_child(n)
	e_nodes[ev["id"]] = n
	n.force_shown(false)
	if ev["vis"]:
		n.set_shown(true, 0.4)


## Plays a group of shots/attacks (each followed by its consequences) with slight staggering.
func _play_volley(group: Array, sp: float, token: int) -> void:
	var stagger := 0.1 / sp
	var k := 0
	var idx := 0
	var end_time := 0.0
	while idx < group.size():
		var ev: Dictionary = group[idx]
		var follow: Array = []
		var j := idx + 1
		while j < group.size() and group[j]["type"] in ["damage", "destroyed", "log", "exit"]:
			follow.append(group[j])
			j += 1
		if ev["type"] in ["damage", "destroyed", "log", "exit"]:
			follow.push_front(ev)
			_apply_follow(follow, sp)
		else:
			var delay := k * stagger
			var travel := _launch(ev, follow, delay, sp, token)
			end_time = maxf(end_time, delay + travel)
			k += 1
		idx = j
	await _wait(end_time + 0.12 / sp)


func _src_pos(ev: Dictionary) -> Vector2:
	match ev.get("src", ""):
		"structure":
			return _struct_pos(ev["from"]) + Vector2(0, -6)
		"unit":
			var n: UnitNode = u_nodes.get(ev["src_id"])
			return n.position if n != null else _top(ev["from"])
		"enemy":
			var n2: AircraftNode = e_nodes.get(ev["src_id"])
			return n2.position if n2 != null else _top(ev["from"])
	return _top(ev.get("from", Vector2i.ZERO))


func _dst_pos(ev: Dictionary) -> Vector2:
	match ev.get("dst", ""):
		"enemy":
			var n: AircraftNode = e_nodes.get(ev["dst_id"])
			return n.position if n != null else _top(ev["to"]) - Vector2(0, 16)
		"unit":
			var n2: UnitNode = u_nodes.get(ev["dst_id"])
			return n2.position if n2 != null else _top(ev["to"])
	return _top(ev["to"])


func _launch(ev: Dictionary, follow: Array, delay: float, sp: float, token: int) -> float:
	var travel := 0.25 / sp
	var hit: bool = ev.get("hit", true)
	match ev["type"]:
		"shot":
			match ev["weapon"]:
				"sam":
					travel = 0.5 / sp
				"laser":
					travel = 0.1 / sp
				"cannon":
					travel = 0.3 / sp
				"gun":
					travel = 0.2 / sp
				_:
					travel = 0.22 / sp
		"attack":
			match ev["weapon"]:
				"bombs":
					travel = 0.55 / sp
				"rockets":
					travel = 0.35 / sp
				"impact":
					travel = 0.3 / sp
				_:
					travel = 0.25 / sp
		"strike":
			travel = (0.9 if ev["weapon"] == "air" else 0.85) / sp
		"ballistic":
			travel = 0.75 / sp
		"salvo":
			travel = 0.2 / sp
		"spawn":
			travel = 0.05 / sp
	var go := func():
		if token != _token:
			return
		var a := Vector2.ZERO
		var b := Vector2.ZERO
		var on_hit := func():
			if token != _token:
				return
			_impact(ev, follow, sp)
		match ev["type"]:
			"spawn":
				_anim_spawn(ev)
				on_hit.call()
				return
			"salvo":
				var bn: AircraftNode = e_nodes.get(ev["id"])
				var bp := bn.position if bn != null else _top(ev["from"])
				if ev.get("vis", false):
					Audio.play("rockets", -6.0)
					effects.ring(bp, 4.0, 22.0, 0.35, Color(Palette.SIGNAL_RED, 0.8))
				on_hit.call()
				return
			"ballistic":
				b = _top(ev["to"])
				a = b + Vector2(360, -620)
				_follow(b)
				Audio.play("whistle", -2.0)
				if ev["intercepted"] and ev["by"] != Hex.INVALID:
					var meet := a.lerp(b, 0.72)
					effects.projectile("ballistic", a, meet, travel, Color.WHITE, on_hit)
					effects.projectile("missile", _struct_pos(ev["by"]) + Vector2(0, -6), meet, travel * 0.8, Color.WHITE, Callable(), 60.0, true)
				else:
					if ev["by"] != Hex.INVALID:
						effects.projectile("missile", _struct_pos(ev["by"]) + Vector2(0, -6), a.lerp(b, 0.68) + Vector2(30, -10), travel * 0.8, Color.WHITE, Callable(), 60.0, true)
					effects.projectile("ballistic", a, b, travel, Color.WHITE, on_hit)
				return
			"shot":
				a = _src_pos(ev)
				b = _dst_pos(ev)
				if not hit:
					b += Vector2(randf_range(-14, 14), randf_range(-14, 8))
				match ev["weapon"]:
					"flak":
						Audio.play("flak", -4.0)
						for q in 3:
							effects.projectile("flak", a + Vector2(q * 2 - 2, 0), b + Vector2(randf_range(-5, 5), randf_range(-5, 5)), travel * (0.85 + q * 0.08), Color.WHITE, on_hit if q == 0 else Callable(), 0.0, true)
					"sam":
						Audio.play("sam", -3.0)
						effects.projectile("missile", a, b, travel, Color.WHITE, on_hit, 40.0, true)
						effects.reticle(b)
					"laser":
						Audio.play("laser", -3.0)
						effects.beam(a, b, Color.WHITE, 0.3, true)
						effects.projectile("tracer", a, b, travel, Color(0, 0, 0, 0), on_hit)
					"jam":
						Audio.play("laser", -12.0)
						effects.beam(a, b, Palette.NEON_PINK, 0.35)
						effects.sparkle(b, Palette.NEON_PINK)
						effects.projectile("tracer", a, b, travel, Color(0, 0, 0, 0), on_hit)
					"cannon":
						Audio.play("cannon", -5.0)
						var un: UnitNode = u_nodes.get(ev["src_id"]) if ev["src"] == "unit" else null
						if un != null and state.units.has(un.id):
							var uu: Dictionary = state.units[un.id]
							un.lunge(b, travel * 1.3, _unit_pos(uu["kind"], uu["pos"]))
						for q in 4:
							effects.projectile("tracer", a, b + Vector2(randf_range(-4, 4), randf_range(-4, 4)), travel * (0.8 + q * 0.07), Color.WHITE, on_hit if q == 0 else Callable(), 0.0, true)
					"gun":
						Audio.play("gun", -6.0)
						for q in 3:
							effects.projectile("tracer", a, b + Vector2(randf_range(-4, 4), randf_range(-4, 4)), travel * (0.85 + q * 0.07), Palette.SIGNAL_RED, on_hit if q == 0 else Callable())
			"attack":
				var en: AircraftNode = e_nodes.get(ev["id"])
				a = en.position if en != null else _top(ev["from"])
				b = _top(ev["to"])
				_follow(b)
				if not hit:
					b += Vector2(randf_range(-20, 20), randf_range(-14, 14))
				match ev["weapon"]:
					"bombs":
						Audio.play("whistle", -4.0)
						effects.projectile("bomb", a, b, travel, Palette.SIGNAL_RED, on_hit)
					"rockets":
						Audio.play("rockets", -4.0)
						effects.projectile("rocket", a, b, travel, Palette.SIGNAL_RED, on_hit)
						effects.projectile("rocket", a + Vector2(3, 2), b + Vector2(5, -3), travel * 1.1, Palette.SIGNAL_RED)
					"impact":
						if en != null:
							e_nodes.erase(ev["id"])
							var tw := en.create_tween()
							tw.tween_property(en, "position", b, travel).set_ease(Tween.EASE_IN)
							tw.tween_callback(en.queue_free)
						effects.projectile("tracer", a, b, travel, Color(0, 0, 0, 0), on_hit)
					_:
						Audio.play("gun", -6.0)
						for q in 3:
							effects.projectile("tracer", a, b + Vector2(randf_range(-6, 6), randf_range(-6, 6)), travel * (0.85 + q * 0.07), Palette.SIGNAL_RED, on_hit if q == 0 else Callable())
			"strike":
				a = _top(ev["from"])
				var cn: Node2D = c_nodes.get(ev["cid"], l_nodes.get(ev["cid"]))
				b = cn.position if cn != null else Hex.to_pixel(ev["to"])
				if not hit:
					b += Vector2(randf_range(-24, 24), randf_range(-16, 16))
				if ev["weapon"] == "air":
					Audio.play("jet")
					effects.projectile("jet", a, b, travel, Color.WHITE, on_hit, 0.0, true)
				elif ev["weapon"] == "boat":
					var bu: UnitNode = u_nodes.get(ev.get("uid", -1))
					if bu != null:
						a = bu.position
						u_nodes.erase(ev["uid"])
						bu.queue_free()
					else:
						a = Hex.to_pixel(ev["from"])
					Audio.play("rockets", -6.0)
					effects.projectile("boat", a, b, travel, Color.WHITE, on_hit, 0.0, true)
				else:
					Audio.play("sam")
					effects.projectile("missile", a, b, travel, Color.WHITE, on_hit, 90.0, true)
	if delay <= 0.001:
		go.call()
	else:
		get_tree().create_timer(delay, false).timeout.connect(go)
	return travel


func _impact(ev: Dictionary, follow: Array, sp: float) -> void:
	var hit: bool = ev.get("hit", true)
	var p: Vector2
	match ev["type"]:
		"shot":
			p = _dst_pos(ev)
			if ev["weapon"] == "flak":
				for q in 3:
					effects.airburst(p + Vector2(randf_range(-10, 10), randf_range(-10, 10)))
			if not hit:
				effects.float_text(p, "MISS", Color(0.75, 0.8, 0.85), 13)
		"attack":
			p = _top(ev["to"])
			if not hit:
				var water := state.is_water(ev["to"])
				if water:
					effects.splash(p + Vector2(randf_range(-16, 16), randf_range(-10, 10)))
				else:
					var miss_p := p + Vector2(randf_range(-20, 20), randf_range(-14, 14))
					effects.explosion(miss_p, 0.6)
				Audio.play("explosion", -10.0)
				effects.float_text(p, "MISS", Color(0.75, 0.8, 0.85), 13)
			elif ev["weapon"] != "guns":
				effects.explosion(p, 0.9 if ev["weapon"] != "rockets" else 0.6)
				Audio.play("explosion", -4.0)
				_shake(5.0 if ev["weapon"] == "bombs" or ev["weapon"] == "impact" else 2.5, p)
		"strike":
			var cn: Node2D = c_nodes.get(ev["cid"], l_nodes.get(ev["cid"]))
			p = cn.position if cn != null else Hex.to_pixel(ev["to"])
			if hit:
				effects.explosion(p, 1.1)
				Audio.play("explosion")
			else:
				effects.splash(p + Vector2(18, 10))
				effects.float_text(p, "INTERCEPTED", Color(0.75, 0.8, 0.85), 13)
		"ballistic":
			p = _top(ev["to"])
			if ev["intercepted"]:
				var meet := (p + Vector2(360, -620)).lerp(p, 0.72)
				effects.explosion(meet, 0.9)
				effects.float_text(meet, "INTERCEPTED", Defs.GOOD, 15)
				Audio.play("explosion", -6.0)
			else:
				effects.explosion(p, 1.4)
				Audio.play("big_explosion", -3.0)
				_shake(8.0, p)
				if ev.get("ghost", false):
					effects.float_text(p + Vector2(0, -18), "EMPTY SITE", Defs.GOOD, 15)
	_apply_follow(follow, sp)


func _apply_follow(follow: Array, _sp: float) -> void:
	for f in follow:
		match f["type"]:
			"damage":
				match f["tgt"]:
					"enemy":
						var n: AircraftNode = e_nodes.get(f["id"])
						if n != null:
							n.hp = f["hp"]
							n.flash()
							effects.float_text(n.position, "-%d" % f["dmg"], Defs.GOLD, 15)
					"structure":
						var s: StructureNode = s_nodes.get(f["id"])
						if s != null:
							s.set_hp(f["hp"], s.max_hp)
							s.flash()
							var txt := "-%d" % f["dmg"]
							if f.get("shielded", false):
								txt += " (sheltered)"
							effects.float_text(s.position, txt, Defs.BAD, 16)
					"unit":
						var u: UnitNode = u_nodes.get(f["id"])
						if u != null:
							u.hp = f["hp"]
							u.flash()
							effects.float_text(u.position, "-%d" % f["dmg"], Defs.BAD, 15)
					"carrier":
						var c: CarrierNode = c_nodes.get(f["id"])
						if c != null:
							c.hp = f["hp"]
							c.flash()
							effects.float_text(c.position, "-%d" % f["dmg"], Defs.GOLD, 18)
					"landing":
						var ln: LandingNode = l_nodes.get(f["id"])
						if ln != null:
							ln.hp = f["hp"]
							ln.flash()
							effects.float_text(ln.position, "-%d" % f["dmg"], Defs.GOLD, 18)
			"destroyed":
				match f["tgt"]:
					"enemy":
						var n: AircraftNode = e_nodes.get(f["id"])
						if n != null:
							e_nodes.erase(f["id"])
							if f.get("quiet", false):
								n.queue_free()
							else:
								effects.explosion(n.position, 0.7)
								effects.mark_splash(n.position)
								Audio.play("explosion", -6.0)
								n.die()
								if f.get("pts", 0) > 0:
									effects.float_text(n.position + Vector2(0, -16), "+%d" % f["pts"], Defs.GOOD, 14)
					"structure":
						var s: StructureNode = s_nodes.get(f["id"])
						var p := _struct_pos(f["pos"])
						effects.demolition(p)
						Audio.play("big_explosion")
						_shake(10.0, p)
						_loss_banner(f)
						if s != null:
							s_nodes.erase(f["id"])
							names_layer.queue_redraw()
							var tw := s.create_tween()
							tw.tween_property(s, "modulate:a", 0.0, 0.5)
							tw.tween_callback(s.queue_free)
						map_view.set_ruins(state.ruins)
						_last_ruins = state.ruins.size()
					"unit":
						var u: UnitNode = u_nodes.get(f["id"])
						if u != null:
							u_nodes.erase(f["id"])
							effects.explosion(u.position, 0.8)
							Audio.play("explosion", -4.0)
							u.die()
						if not f.get("quiet", false):
							hud.banner("%s LOST" % Defs.unit_name(f["kind"]).to_upper(), Defs.ENEMY_COLOR, 1.3)
					"carrier":
						var c: CarrierNode = c_nodes.get(f["id"])
						if c != null:
							c_nodes.erase(f["id"])
							effects.explosion(c.position, 2.0)
							effects.explosion(c.position + Vector2(14, 4), 1.4)
							Audio.play("big_explosion")
							_shake(12.0, c.position)
							c.sink()
						hud.banner("CARRIER SUNK", Defs.GOLD, 1.6)
					"landing":
						var ln2: LandingNode = l_nodes.get(f["id"])
						if ln2 != null:
							l_nodes.erase(f["id"])
							if f.get("quiet", false):
								effects.ring(ln2.position, 8.0, 40.0, 0.7, Color(Palette.SIGNAL_RED, 0.85))
								Audio.play("alarm", -4.0)
								hud.banner("ENEMY LANDING ASHORE", Defs.ENEMY_COLOR, 1.8)
								_shake(6.0, ln2.position)
								ln2.sink()
							else:
								effects.explosion(ln2.position, 1.6)
								effects.explosion(ln2.position + Vector2(-12, 6), 1.0)
								Audio.play("big_explosion")
								_shake(10.0, ln2.position)
								ln2.sink()
								hud.banner("LANDING GROUP DESTROYED", Defs.GOLD, 1.6)
			"exit":
				var n2: AircraftNode = e_nodes.get(f["id"])
				if n2 != null:
					e_nodes.erase(f["id"])
					n2.depart()
			"log":
				hud.log_advance()


# --------------------------------------------------------------------------------------------
# Overlays
# --------------------------------------------------------------------------------------------

func _weapon_range_set(pos: Vector2i, r: int) -> Dictionary:
	var out := {}
	for h in Hex.in_range(pos, r):
		if state.tiles.has(h):
			out[h] = true
	return out


func _draw_low(l: DrawLayer) -> void:
	if state == null:
		return
	var tiles := state.tiles
	if show_coverage or mode == Mode.BUILD:
		var cov := {}
		for s in state.structures.values():
			if Defs.STRUCTURES[s["kind"]].has("weapon"):
				for h in Hex.in_range(s["pos"], state.s_range(s)):
					if tiles.has(h):
						cov[h] = cov.get(h, 0) + 1
		for u in state.units.values():
			if u["kind"] == "frigate":
				for h in Hex.in_range(u["pos"], state.u_range(u)):
					if tiles.has(h):
						cov[h] = cov.get(h, 0) + 1
		for h in cov:
			l.hex_fill(h, _top(h), Color(UITheme.ACCENT, minf(0.06 + 0.05 * cov[h], 0.3)))
		l.scope_outline(cov, tiles, Color(UITheme.ACCENT, 0.8), 1.5)
		if show_coverage:
			l.scope_outline(state.radar_cov, tiles, Color(Palette.COBALT, 0.6), 1.5, false)
	if mode == Mode.BUILD and hover != Hex.INVALID:
		var err := state.build_check(build_kind, hover)
		var col := UITheme.ACCENT if err == "" else Defs.ENEMY_COLOR
		l.hex_fill(hover, _top(hover), Color(col, 0.35))
		var r := Orders.reach(state, build_kind, hover)
		if r > 0:
			l.scope_outline(_weapon_range_set(hover, r), tiles, Color(Palette.COBALT, 0.95), 2.0)
		if build_kind == "radar":
			l.scope_outline(_weapon_range_set(hover, Orders.sight(state, "radar", hover)), tiles, Color(Palette.COBALT, 0.95), 2.0, false)
	if mode == Mode.UNIT:
		for h in _reach:
			l.hex_fill(h, _top(h), Color(UITheme.ACCENT, 0.16))
		l.scope_outline(_reach, tiles, Color(UITheme.ACCENT, 0.9), 2.0)
	if mode == Mode.RECON:
		for p in state.recon_sources():
			l.scope_outline(_weapon_range_set(p, Defs.RECON_RANGE), tiles, Color(Palette.COBALT, 0.55), 1.5)
		if hover != Hex.INVALID:
			var area := _weapon_range_set(hover, Defs.RECON_RADIUS)
			var ok := state.recon_check(hover) == ""
			for h in area:
				l.hex_fill(h, _top(h), Color(UITheme.ACCENT if ok else Defs.ENEMY_COLOR, 0.14))
			l.scope_outline(area, tiles, Color(UITheme.ACCENT if ok else Defs.ENEMY_COLOR, 0.95), 2.0)
	if mode == Mode.RELOCATE:
		for h in _reloc_sites:
			l.hex_fill(h, _top(h), Color(UITheme.ACCENT, 0.18))
		l.scope_outline(_reloc_sites, tiles, Color(UITheme.ACCENT, 0.9), 2.0)
		if hover != Hex.INVALID and _reloc_sites.has(hover):
			l.hex_fill(hover, _top(hover), Color(UITheme.ACCENT, 0.35))
	# Objective markers.
	for o in state.story.active_objectives(state):
		if o["kind"] == "evacuate" and state.structures.has(o["target"]):
			l.hex_outline(_top(state.structures[o["target"]]["pos"]), Color(Defs.GOLD, 0.85), 3.0, 1.0)
	if mode == Mode.UNIT and selected_unit >= 0 and state.units.get(selected_unit, {}).get("kind", "") == "droneboat":
		var boat: UnitNode = u_nodes.get(selected_unit)
		for tid in _targets:
			var t := state.naval_by_id(tid)
			if not t.is_empty():
				var tp := Hex.to_pixel(t["pos"])
				if boat != null:
					_pairing(l, boat.position, tp, 12.0, 30.0)
				l.draw_arc(tp, 28.0, 0, TAU, 32, Color(1, 1, 1, 0.9), 2.0, true)
	if mode == Mode.STRIKE and strike_sid >= 0 and state.structures.has(strike_sid):
		var s: Dictionary = state.structures[strike_sid]
		l.scope_outline(_weapon_range_set(s["pos"], state.strike_range(s)), tiles, Color(Palette.COBALT, 0.7), 1.5)
	if selected != Hex.INVALID and state.tiles.has(selected):
		var s2 := state.structure_at(selected)
		if not s2.is_empty() and Defs.STRUCTURES[s2["kind"]].has("weapon") and mode != Mode.BUILD:
			l.scope_outline(_weapon_range_set(s2["pos"], state.s_range(s2)), tiles, Color(Palette.COBALT, 0.9), 2.0)
		elif not s2.is_empty() and s2["kind"] == "radar":
			l.scope_outline(_weapon_range_set(s2["pos"], state.s_vision(s2)), tiles, Color(Palette.COBALT, 0.9), 2.0, false)
		l.hex_outline(_top(selected), Color(1, 1, 1, 0.95), 2.5)
	if hover != Hex.INVALID and mode != Mode.BUILD:
		l.hex_outline(_top(hover), Color(1, 1, 1, 0.45), 1.5)
	if aim != Hex.INVALID:
		l.hex_outline(_top(aim), Color(1, 1, 1, 0.95), 2.5)


func _draw_top(l: DrawLayer) -> void:
	if state == null:
		return
	var t := Time.get_ticks_msec() / 1000.0
	if tutorial != null:
		for h in tutorial.highlight_hexes:
			var c := _top(h)
			var pulse := 0.5 + 0.5 * sin(t * 5.0)
			l.hex_outline(c, Color(Palette.NEON_PINK, 0.55 + 0.4 * pulse), 3.0, 3.0 - pulse * 2.0)
			var tip := c + Vector2(0, -44 - pulse * 6.0)
			l.draw_colored_polygon(PackedVector2Array([tip + Vector2(-8, -10), tip + Vector2(8, -10), tip]), Color(Palette.NEON_PINK, 0.9))
	# Landing groups: their route to the beach, and the town they are sailing for.
	for lg in state.landings.values():
		if not state.landing_known(lg):
			continue
		var pts := PackedVector2Array([Hex.to_pixel(lg["pos"] if state.naval_visible(lg) else lg["seen_pos"])])
		for h in lg["path"]:
			pts.append(Hex.to_pixel(h))
		for i in range(pts.size() - 1):
			if i % 2 == 0:
				l.draw_line(pts[i], pts[i + 1], Color(Defs.ENEMY_COLOR, 0.55), 2.0, true)
		var city: Dictionary = state.structures.get(lg["target"], {})
		if not city.is_empty():
			l.hex_outline(_top(city["pos"]), Color(Defs.ENEMY_COLOR, 0.7), 2.5, 4.0)
	if Settings.show_intents and not _animating:
		for e in state.enemies.values():
			if e["state"] == "rtb" or not state.enemy_detected(e):
				continue
			var n: AircraftNode = e_nodes.get(e["id"])
			if n == null:
				continue
			var th := state.ai.target_hex(state, e)
			if th == Hex.INVALID or th == e["pos"]:
				continue
			var tp := _top(th)
			var strong := n.hovered
			var col := Color(Defs.ENEMY_COLOR, 0.8 if strong else 0.45)
			l.draw_dashed_line(n.position, tp, col, 2.0 if strong else 1.4, 7.0)
			var dir := (tp - n.position).normalized()
			var tip := tp - dir * 4.0
			l.draw_colored_polygon(PackedVector2Array([tip, tip - dir * 9.0 + dir.orthogonal() * 4.5, tip - dir * 9.0 - dir.orthogonal() * 4.5]), col)
	if mode == Mode.UNIT:
		var un: UnitNode = u_nodes.get(selected_unit)
		for eid in _targets:
			var n2: AircraftNode = e_nodes.get(eid)
			if n2 == null:
				continue
			var r := 19.0 + sin(t * 6.0) * 2.0
			if un != null:
				_pairing(l, un.position, n2.position, 12.0, r + 2.0)
			l.draw_arc(n2.position, r, 0, TAU, 28, Color(1, 1, 1, 0.95), 2.0, true)
			for k in 4:
				var a := k * PI * 0.5
				l.draw_line(n2.position + Vector2.RIGHT.rotated(a) * (r + 2), n2.position + Vector2.RIGHT.rotated(a) * (r + 8), Color(1, 1, 1, 0.95), 2.0)
	if mode == Mode.STRIKE and strike_sid >= 0 and state.structures.has(strike_sid):
		var from := _struct_pos(state.structures[strike_sid]["pos"])
		for cid in state.strike_targets(strike_sid):
			var cn: Node2D = c_nodes.get(cid, l_nodes.get(cid))
			if cn != null:
				var r2 := 30.0 + sin(t * 6.0) * 3.0
				_pairing(l, from, cn.position, 18.0, r2 + 2.0)
				l.draw_arc(cn.position, r2, 0, TAU, 32, Color(1, 1, 1, 0.95), 2.0, true)


## A pairing (who can engage whom): a dashed white line between the two, trimmed clear of both.
func _pairing(l: DrawLayer, a: Vector2, b: Vector2, trim_a: float, trim_b: float) -> void:
	var d := b - a
	if d.length() <= trim_a + trim_b:
		return
	var dir := d.normalized()
	l.draw_dashed_line(a + dir * trim_a, b - dir * trim_b, Color(1, 1, 1, 0.75), 1.4, 6.0)


# --------------------------------------------------------------------------------------------
# Menus and modals
# --------------------------------------------------------------------------------------------

func _open_modal(m: Modal) -> void:
	if _modal != null and is_instance_valid(_modal):
		_modal.close()
	_modal = m
	_gestures.cancel()   # a finger on the map lets go of it
	hud.set_tooltip("")
	cam.keyboard_enabled = false
	ui.add_child(m)
	m.open_anim()
	m.closed.connect(func():
		if _modal == m:
			_modal = null
			cam.keyboard_enabled = true
		if not _animating:
			sync_view()
			_present_story.call_deferred())


## Opens a dialog on top of the current one (e.g. Settings from the pause menu).
func _open_sub(m: Modal) -> void:
	ui.add_child(m)
	m.open_anim()


func open_research() -> void:
	if _is_over():
		return
	if _modal is ResearchPanel:
		_modal.close()
		return
	if _animating:
		hud.toast("Research opens when the enemy phase ends")
		return
	var p := ResearchPanel.new(state)
	p.research.connect(func(id):
		if _animating:
			return
		if state.research(id):
			Audio.play("research")
			p.refresh()
			hud.refresh()
			hud.show_selection(selected)
		else:
			Audio.play("error"))
	_open_modal(p)


# --------------------------------------------------------------------------------------------
# Story presentation
# --------------------------------------------------------------------------------------------

## Shows queued comms cards, then the pending directive, then tutorial hints.
func _present_story() -> void:
	if _animating or _is_over() or (_modal != null and is_instance_valid(_modal)) or hud.comms_visible():
		return
	if tutorial != null:
		return
	if not state.story.beats.is_empty():
		hud.show_comms(state.story.beats.pop_front())
		return
	if state.story.pending != "" and not _directive_deferred:
		open_directive()
		return
	if not state.mission.is_empty():
		if not state.story.hints.is_empty() and not hud.hint_visible():
			hud.show_hint(state.story.hints.pop_front())
		return
	_maybe_hint()


## The prologue opens Mission 1 the first time it is played (and again after a campaign reset).
func _wants_prologue() -> bool:
	return String(state.mission.get("id", "")) == Missions.ORDER[0] and not Session.story_seen("prologue")


## Before Dawn: the war's first hour at home, then the briefing. Skipping it counts as seen.
func _open_prologue() -> void:
	var sp := StoryPanel.new(Missions.PROLOGUE, "To the briefing")
	Audio.music("", 1.0)
	sp.closed.connect(func():
		Session.mark_story_seen("prologue")
		Audio.music("planning")
		_open_briefing())
	_open_modal(sp)


## The mission briefing, shown before the first turn of a campaign mission.
func _open_briefing() -> void:
	var b := BriefingPanel.new(state)
	b.closed.connect(func(): _present_story.call_deferred())
	_open_modal(b)


func open_directive() -> void:
	if state.story.pending == "" or _is_over() or _animating or _modal is DirectivePanel:
		return
	var p := DirectivePanel.new(state)
	var decided := [false]
	p.chosen.connect(func(idx):
		if state.choose_directive(idx):
			decided[0] = true
			_save_now()
			sync_view()
			hud.show_selection(selected))
	p.closed.connect(func():
		if not decided[0]:
			_directive_deferred = true
		_present_story.call_deferred())
	_open_modal(p)


## Reloads plug-in art from disk (F6), so an artist can see a new file without restarting.
## Pictures already showing in an open panel (a briefing's mission art) change when it reopens.
func reload_art() -> void:
	Art.rescan()
	for n in s_nodes.values():
		if is_instance_valid(n):
			n.refresh_art()
	# The aircraft, ships, icons and portraits pick the art up as they redraw.
	propagate_call("queue_redraw")
	hud.toast("Art reloaded: %d files from %d folders" % [Art.file_count(), Art.folders().size()])


func open_ops() -> void:
	if _is_over():
		return
	if _animating:
		hud.toast("Operations open when the enemy phase ends")
		return
	if _modal is CyberOpsPanel:
		_modal.close()
		return
	var p := CyberOpsPanel.new(state)
	p.run.connect(func(op):
		if state.run_op(op):
			Audio.play("laser", -6.0)
			hud.toast(Lore.OPS[op]["name"] + " executed")
			sync_view()
		else:
			Audio.play("error"))
	_open_modal(p)


func open_intel() -> void:
	if _modal is CodexPanel:
		_modal.close()
		return
	state.story.codex_unseen = 0
	_open_modal(CodexPanel.new(state.story.unlocked_entries(), Lore.CODEX.size()))
	hud.refresh()


func open_pause() -> void:
	if _modal != null and is_instance_valid(_modal):
		return
	var p := PauseMenu.new(state.seed_value, "" if state.mission.is_empty() else "Mission %d · %s" % [int(state.mission.get("num", 0)), state.mission.get("title", "")])
	get_tree().paused = true
	p.closed.connect(func(): get_tree().paused = false)
	p.save_requested.connect(func():
		if _is_over():
			hud.toast("Nothing to save: the war is over" if state.mission.is_empty() else "Nothing to save: the mission is over")
		elif state.phase != "player":
			hud.toast("Cannot save right now")
		elif Session.save_game(state):
			hud.toast("Game saved")
		else:
			hud.toast("Couldn't save the game. Check that the disk has space; your previous save is kept.")
		p.close())
	p.quit_to_menu.connect(func():
		_autosave()
		get_tree().paused = false
		Session.to_menu())
	p.quit_to_desktop.connect(_autosave)
	p.open_settings.connect(func(): _open_sub(SettingsPanel.new()))
	p.open_help.connect(func(): _open_sub(HowToPlayPanel.new() if state.mission.is_empty() else BriefingPanel.new(state, true)))
	_open_modal(p)


## Persists the outcome as soon as the simulation decides it, before any animation plays.
func _record_result() -> void:
	if _result_recorded:
		return
	_result_recorded = true
	Session.delete_save()
	if not state.mission.is_empty():
		var won := state.result == "victory"
		if not Session.record_mission(String(state.mission.get("id", "")), won, MissionRules.stars(state) if won else 0, state.score, MissionRules.bonus_met(state)):
			hud.toast("Couldn't save your campaign progress. Check that the disk has space.")
		return
	state.set_meta("rank", Session.add_score(state))


func _show_game_over() -> void:
	if _summary_wait or not _is_over():
		return
	if not state.has_meta("shown"):
		state.set_meta("shown", true)
		_record_result()
		_set_mode(Mode.OVER)
		hud.refresh()
		hud.show_selection(selected)
		Audio.music("", 1.2)
		Audio.play("victory" if state.result == "victory" else "defeat")
		hud.banner("VICTORY" if state.result == "victory" else "DEFEAT", Defs.GOLD if state.result == "victory" else Defs.ENEMY_COLOR, 2.0)
		_summary_wait = true
		await get_tree().create_timer(1.2, false).timeout
		_summary_wait = false
	if _modal is GameOverPanel or _modal is DebriefPanel:
		return
	if not state.mission.is_empty():
		var id := String(state.mission.get("id", ""))
		var d := DebriefPanel.new(state)
		d.next_mission.connect(func(): Session.start_mission(Missions.next_after(id)))
		d.retry.connect(func(): Session.start_mission(id))
		d.to_campaign.connect(func():
			Session.open_campaign = true
			Session.to_menu())
		d.keep_viewing.connect(func(): hud.toast(Wording.of("{Press SPACE or|Tap} the button at bottom right to reopen the debrief")))
		_open_modal(d)
		return
	var p := GameOverPanel.new(state, state.get_meta("rank", -1))
	p.new_game.connect(func(): Session.start_new(0, state.difficulty))
	p.main_menu.connect(func(): Session.to_menu())
	p.keep_viewing.connect(func(): hud.toast(Wording.of("{Press SPACE or|Tap} the button at bottom right to reopen the summary")))
	_open_modal(p)


# --------------------------------------------------------------------------------------------
# Field training (the one-minute tutorial) and tutorial hints
# --------------------------------------------------------------------------------------------

func _start_tutorial() -> void:
	tutorial = TutorialCoach.new(self)
	hud.add_child(tutorial)
	hud.training = true
	tutorial.finished.connect(_on_tutorial_finished)
	tutorial.start()


func _on_tutorial_finished(skipped: bool) -> void:
	Settings.set_and_save("tutorial_done", true)
	if tutorial != null:
		tutorial.queue_free()
	tutorial = null
	hud.training = false
	overlay_top.queue_redraw()
	if skipped:
		hud.toast("Training skipped. Replay it any time: Field Training on the main menu.")
	else:
		hud.toast("Training complete. The strait is yours to hold, Commander.")
		Audio.play("cleared", -4.0)
	_present_story.call_deferred()


func _maybe_hint() -> void:
	if not Settings.tutorial_hints or _is_over() or tutorial != null or not state.mission.is_empty():
		return
	var has_airbase := not state.structure_of_kind("airbase").is_empty()
	var has_units := not state.units.is_empty()
	var spotted := false
	for e in state.enemies.values():
		if state.enemy_detected(e):
			spotted = true
	# In order: the first hint whose moment has come and that this game hasn't shown yet (kept in
	# the save, so loading doesn't repeat them). A shown hint never blocks the ones after it.
	var hints := [
		["start", state.turn == 1, "[b]Welcome, Commander.[/b] Pick a structure in " + Palette.bb(Palette.COBALT, "CONSTRUCT") + "{ (or press 1-0) and click a hex to build|, tap a hex to look, and tap it again to build}. [b]Flak[/b] guards against low flyers, [b]Research Labs[/b] speed up research. {Hover|Hold a finger on} anything for details, then press [b]{SPACE|END TURN}[/b] to end your turn."],
		["research", state.rp >= 20, "You have research points. {Press [b]R[/b]|Tap [b]Research[/b]} to open the tree. [b]Guided Missiles[/b] unlocks Longbow SAM Sites, the answer to the Monsoon bombers that flak can barely touch."],
		["intent", spotted and state.wave >= 1, Palette.bb(Palette.SIGNAL_RED, "Enemy aircraft spotted!") + " Dashed red lines show their [b]intended targets[/b]. Your defenses fire automatically during the enemy phase. {Press [b]V[/b]|Tap [b]Coverage[/b]} to see your coverage."],
		["airbase", has_airbase and not has_units, "Select your [b]Airbase[/b] to train Interceptors. Fly them next to enemy aircraft and attack, or leave them idle to [b]patrol[/b]."],
		["units", has_units and state.wave >= 1, "Select a squadron{ (or press [b]Tab[/b])|} to see where it can fly. Ringed enemies can be attacked right away."],
		["adapt", state.wave >= 2 and state.turn >= 6, "The enemy [b]adapts[/b]: it remembers where it took losses and counters your favorite weapons. Read the " + Palette.bb(Palette.TEAL, "HQ Intelligence") + " report (bottom right) and diversify your defenses."],
		["carriers", state.turn >= 9, "Enemy [b]carriers[/b] hide in the eastern sea. Find one with a [b]Recon Flight[/b], then strike it from an Airbase or Missile Battery. Sinking them all wins the war."],
	]
	for h in hints:
		var key := "hint_" + String(h[0])
		if h[1] and not state.story.flags.has(key):
			state.story.flags[key] = true
			hud.show_hint(h[2])
			return
