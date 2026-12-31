extends Control

const BOOK_SCENE = preload("res://scenes/dream_intro_release.tscn")
const CLIP = preload("res://assets/intro/sfrutstudio_intro.ogv")
# Theora is 4.000 s, Vorbis 4.011 s. Do not wait for a platform's
# audio drain/finished signal after the last frame.
const CLIP_DEADLINE := 4.20
var video: VideoStreamPlayer
var leaving := false
var prepared_book: Node3D
var overlay: Control
var clip_started_usec := 0
var start_prompt: Label

func _ready() -> void:
	# Build/texture-upload the book before starting the clip, and render it
	# underneath a fully opaque upper canvas so the first reveal is warm.
	prepared_book=BOOK_SCENE.instantiate()
	prepared_book.defer_game_preload=true
	add_child(prepared_book)
	prepared_book.set_process(false)
	prepared_book.set_process_input(false)
	var layer := CanvasLayer.new()
	layer.layer=30
	add_child(layer)
	overlay=Control.new()
	layer.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	overlay.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fit := AspectRatioContainer.new()
	fit.ratio=16.0/9.0
	fit.stretch_mode=AspectRatioContainer.STRETCH_FIT
	overlay.add_child(fit)
	fit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	video=VideoStreamPlayer.new()
	video.stream=CLIP
	video.expand=true
	video.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	video.size_flags_vertical=Control.SIZE_EXPAND_FILL
	fit.add_child(video)
	video.finished.connect(_go_book)
	if OS.has_feature("web"):
		video.hide()
		start_prompt=Label.new()
		start_prompt.text="TAP TO BEGIN"
		start_prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		start_prompt.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		start_prompt.add_theme_color_override("font_color",Color("#e8ca89"))
		start_prompt.add_theme_font_size_override("font_size",32)
		overlay.add_child(start_prompt)
		start_prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		start_prompt.mouse_filter=Control.MOUSE_FILTER_IGNORE
	else:
		_start_clip()

func _input(event: InputEvent) -> void:
	if not is_instance_valid(start_prompt) or clip_started_usec>0: return
	if (event is InputEventScreenTouch and not event.pressed and not event.canceled) or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed) or (event is InputEventKey and event.pressed and not event.echo):
		get_viewport().set_input_as_handled()
		_start_clip()

func _start_clip() -> void:
	if clip_started_usec>0: return
	if is_instance_valid(start_prompt):
		start_prompt.queue_free()
		start_prompt=null
	video.show()
	video.play()
	clip_started_usec=Time.get_ticks_usec()

func _process(_delta: float) -> void:
	if clip_started_usec>0 and not leaving:
		if Time.get_ticks_usec()-clip_started_usec >= int(CLIP_DEADLINE*1000000):
			_go_book()

func _go_book() -> void:
	if leaving: return
	leaving=true
	# Avoid stopping the video synchronously while the last frame is onscreen.
	var tween:=create_tween()
	tween.tween_property(overlay,"modulate:a",0.0,.22)
	tween.tween_callback(_reveal_book)

func _reveal_book() -> void:
	var tree:=get_tree()
	prepared_book.reparent(tree.root,false)
	tree.current_scene=prepared_book
	prepared_book.set_process(true)
	prepared_book.set_process_input(true)
	# The book starts gameplay preloading after its own reveal.
	queue_free()
