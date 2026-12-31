extends Control

var start_button: Button
var dark_button: Button
var status_label: Label

func _ready() -> void:
	var background:=ColorRect.new()
	background.color=Color("#111b29")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var center:=CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column:=VBoxContainer.new()
	column.custom_minimum_size=Vector2(300,0)
	column.add_theme_constant_override("separation",16)
	center.add_child(column)
	var title:=Label.new()
	title.text="DREAMFOLDER"
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",32)
	title.add_theme_color_override("font_color",Color("#e7c88d"))
	column.add_child(title)
	status_label=Label.new()
	status_label.text="Web test • Bulk geometry upload"
	if OS.has_feature("web"):
		var previous=JavaScriptBridge.eval("try { sessionStorage.getItem('dreamfolder_diag_stage') || ''; } catch(e) { ''; }")
		if previous is String and not previous.is_empty(): status_label.text+="\nLast: "+previous
	status_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size",20)
	column.add_child(status_label)
	start_button=Button.new()
	start_button.text="FULL WORLD"
	start_button.custom_minimum_size=Vector2(300,64)
	start_button.add_theme_font_size_override("font_size",22)
	column.add_child(start_button)
	start_button.pressed.connect(start_chapter.bind(false))
	dark_button=Button.new()
	dark_button.text="DARK WORLD ONLY (TEST)"
	dark_button.custom_minimum_size=Vector2(300,64)
	dark_button.add_theme_font_size_override("font_size",18)
	column.add_child(dark_button)
	dark_button.pressed.connect(start_chapter.bind(true))

func start_chapter(dark_only: bool) -> void:
	start_button.disabled=true
	dark_button.disabled=true
	get_tree().set_meta("diagnostic_dark_only",dark_only)
	status_label.text="Loading Chapter II resources..."
	await get_tree().process_frame
	await get_tree().process_frame
	var result:=get_tree().change_scene_to_file("res://scenes/web_chapter2_diagnostic.tscn")
	if result!=OK:
		status_label.text="Scene loading error: %d" % result
		start_button.disabled=false
		dark_button.disabled=false
