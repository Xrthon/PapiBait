class_name OptionsMenu
extends Control

signal closed

const MASTER_BUS : StringName = &"Master"
const MUSIC_BUS : StringName = &"Music"
const SFX_BUS : StringName = &"SFX"
const SETTINGS_TITLE : String = "Paramètres"
const CONTROLS_TITLE : String = "Contrôles"
const CONTROL_ACTIONS : Array = [
	{ "action": &"left", "description": "Aller à gauche" },
	{ "action": &"right", "description": "Aller à droite" },
	{ "action": &"up", "description": "Sauter" },
	{ "action": &"attack", "description": "Attaquer" },
	{ "action": &"ui_cancel", "description": "Pause" },
	{ "action": &"mute", "description": "Couper le son" },
	{ "action": &"toggle_fullscreen", "description": "Plein écran" },
	{ "action": &"toggle_debug_overlay", "description": "Données techniques" },
	{ "action": &"finish_level", "description": "Finir le niveau (test)", "debug_only": true },
	{ "action": &"quit", "description": "Quitter (arcade : Start + Select)" },
]
const KEY_NAMES : Dictionary = {
	KEY_SPACE: "Espace",
	KEY_ESCAPE: "Échap",
	KEY_ENTER: "Entrée",
	KEY_LEFT: "Flèche gauche",
	KEY_RIGHT: "Flèche droite",
	KEY_UP: "Flèche haut",
	KEY_DOWN: "Flèche bas",
}
const JOYSTICK_DIRECTION_NAMES : Dictionary = {
	Vector2i(JOY_AXIS_LEFT_X, -1): "Joystick gauche",
	Vector2i(JOY_AXIS_LEFT_X, 1): "Joystick droite",
	Vector2i(JOY_AXIS_LEFT_Y, -1): "Joystick haut",
	Vector2i(JOY_AXIS_LEFT_Y, 1): "Joystick bas",
}
const ARCADE_BUTTON_NAMES : Dictionary = {
	JOY_BUTTON_A: "Bouton X",
	JOY_BUTTON_B: "Bouton B",
	JOY_BUTTON_X: "Bouton Y",
	JOY_BUTTON_Y: "Bouton A",
	JOY_BUTTON_BACK: "Select",
	JOY_BUTTON_START: "Start",
}
const MOUSE_BUTTON_NAMES : Dictionary = {
	MOUSE_BUTTON_LEFT: "Clic gauche",
	MOUSE_BUTTON_RIGHT: "Clic droit",
	MOUSE_BUTTON_MIDDLE: "Clic molette",
}

@onready var master_volume_slider : HSlider = %MasterVolumeSlider
@onready var music_volume_slider : HSlider = %MusicVolumeSlider
@onready var sfx_volume_slider : HSlider = %SfxVolumeSlider
@onready var master_volume_value : Label = %MasterVolumeValue
@onready var music_volume_value : Label = %MusicVolumeValue
@onready var sfx_volume_value : Label = %SfxVolumeValue
@onready var fullscreen_check : CheckBox = %FullscreenCheck
@onready var back_button : TextureButton = %BackButton
@onready var title_label : Label = %Title
@onready var settings_section : VBoxContainer = %SettingsSection
@onready var controls_section : VBoxContainer = %ControlsSection
@onready var controls_button : TextureButton = %ControlsButton
@onready var controls_grid : GridContainer = %ControlsGrid

func _ready() -> void:
	master_volume_slider.value_changed.connect(_on_volume_changed.bind(master_volume_value, MASTER_BUS))
	music_volume_slider.value_changed.connect(_on_volume_changed.bind(music_volume_value, MUSIC_BUS))
	sfx_volume_slider.value_changed.connect(_on_volume_changed.bind(sfx_volume_value, SFX_BUS))
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	back_button.pressed.connect(_on_back_pressed)
	controls_button.pressed.connect(_show_controls)
	_build_controls_grid()

func open() -> void:
	_sync_volume_slider(master_volume_slider, master_volume_value, MASTER_BUS)
	_sync_volume_slider(music_volume_slider, music_volume_value, MUSIC_BUS)
	_sync_volume_slider(sfx_volume_slider, sfx_volume_value, SFX_BUS)
	fullscreen_check.set_pressed_no_signal(HUD.is_fullscreen())
	fullscreen_check.disabled = not HUD.can_change_fullscreen()
	fullscreen_check.tooltip_text = "" if HUD.can_change_fullscreen() else "Indisponible quand le jeu tourne dans l'éditeur"
	_show_settings()
	show()
	master_volume_slider.grab_focus()

func _sync_volume_slider(slider : HSlider, value_label : Label, bus_name : StringName) -> void:
	var bus_index : int = AudioServer.get_bus_index(bus_name)
	var volume : float = 0.0 if AudioServer.is_bus_mute(bus_index) else db_to_linear(AudioServer.get_bus_volume_db(bus_index))
	slider.set_value_no_signal(volume)
	_update_volume_label(value_label, volume)

func _update_volume_label(value_label : Label, volume : float) -> void:
	value_label.text = "%d %%" % roundi(volume * 100.0)

func _on_volume_changed(volume : float, value_label : Label, bus_name : StringName) -> void:
	var bus_index : int = AudioServer.get_bus_index(bus_name)
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(volume))
	AudioServer.set_bus_mute(bus_index, volume <= 0.0)
	_update_volume_label(value_label, volume)

func _on_fullscreen_toggled(enabled : bool) -> void:
	HUD.set_fullscreen(enabled)

func _show_settings() -> void:
	title_label.text = SETTINGS_TITLE
	controls_section.hide()
	settings_section.show()

func _show_controls() -> void:
	title_label.text = CONTROLS_TITLE
	settings_section.hide()
	controls_section.show()
	back_button.grab_focus()

func _build_controls_grid() -> void:
	for control_action in CONTROL_ACTIONS:
		var action_name : StringName = control_action["action"]
		if control_action.get("debug_only", false) and not OS.is_debug_build():
			continue
		if not InputMap.has_action(action_name):
			continue
		var key_texts : PackedStringArray = _get_action_key_texts(action_name)
		if key_texts.is_empty():
			continue
		_add_cell(control_action["description"], &"")
		_add_cell(" / ".join(key_texts), &"ControlKeyLabel")

func _get_action_key_texts(action_name : StringName) -> PackedStringArray:
	var key_texts : PackedStringArray = []
	for input_event in InputMap.action_get_events(action_name):
		var key_text : String = _get_event_text(input_event)
		if not key_text.is_empty() and not key_texts.has(key_text):
			key_texts.append(key_text)
	return key_texts

func _get_event_text(input_event : InputEvent) -> String:
	if input_event is InputEventKey:
		var key_event : InputEventKey = input_event
		var keycode : Key = key_event.keycode
		if key_event.physical_keycode != KEY_NONE:
			keycode = DisplayServer.keyboard_get_keycode_from_physical(key_event.physical_keycode)
		return KEY_NAMES.get(keycode, OS.get_keycode_string(keycode))
	if input_event is InputEventMouseButton:
		var mouse_event : InputEventMouseButton = input_event
		return MOUSE_BUTTON_NAMES.get(mouse_event.button_index, "")
	if input_event is InputEventJoypadMotion:
		var motion_event : InputEventJoypadMotion = input_event
		return JOYSTICK_DIRECTION_NAMES.get(Vector2i(motion_event.axis, signi(roundi(motion_event.axis_value))), "")
	if input_event is InputEventJoypadButton:
		var button_event : InputEventJoypadButton = input_event
		return ARCADE_BUTTON_NAMES.get(button_event.button_index, "")
	return ""

func _add_cell(text : String, type_variation : StringName) -> void:
	var cell : Label = Label.new()
	cell.text = text
	cell.theme_type_variation = type_variation
	controls_grid.add_child(cell)

func _on_back_pressed() -> void:
	if controls_section.visible:
		_show_settings()
		controls_button.grab_focus()
		return
	hide()
	closed.emit()
