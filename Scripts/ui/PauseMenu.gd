class_name PauseMenu
extends Modal
## In-game menu.

signal save_requested
signal quit_to_menu
## Emitted just before the game quits, so the game in progress can be saved.
signal quit_to_desktop
signal open_settings
signal open_help


## In a campaign mission, "help" reopens the mission briefing instead of the sandbox manual.
func _init(seed_value: int, mission_title := "") -> void:
	super(Vector2(380, 0))
	title("PAUSED", "Map seed %d" % seed_value if mission_title == "" else mission_title)
	for item in [["Resume", "resume"], ["Save Game", "save"], ["How to Play" if mission_title == "" else "Mission Briefing", "help"], ["Settings", "settings"], ["Main Menu", "menu"], ["Quit to Desktop", "quit"]]:
		var b := UITheme.button(item[0], 300, 44)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(_on_item.bind(item[1]))
		content.add_child(b)
	var note := UITheme.label("Your game autosaves at the start of every turn.", 12, UITheme.TEXT_DIM)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(note)


func _on_item(action: String) -> void:
	Audio.play("click")
	match action:
		"resume":
			close()
		"save":
			save_requested.emit()
		"help":
			open_help.emit()
		"settings":
			open_settings.emit()
		"menu":
			quit_to_menu.emit()
		"quit":
			quit_to_desktop.emit()
			get_tree().quit()
