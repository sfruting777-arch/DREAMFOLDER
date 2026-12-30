extends Control

const BOOK_SCENE := "res://scenes/dream_intro_release.tscn"
const CLIP = preload("res://assets/intro/sfrutstudio_intro.ogv")
var video: VideoStreamPlayer
var leaving := false

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fit := AspectRatioContainer.new()
	fit.ratio=16.0/9.0
	fit.stretch_mode=AspectRatioContainer.STRETCH_FIT
	add_child(fit)
	fit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	video=VideoStreamPlayer.new()
	video.stream=CLIP
	video.expand=true
	video.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	video.size_flags_vertical=Control.SIZE_EXPAND_FILL
	fit.add_child(video)
	video.finished.connect(_go_book)
	video.play()
	# Fail open if a platform cannot decode the clip.
	get_tree().create_timer(8.0).timeout.connect(_go_book)

func _go_book() -> void:
	if leaving: return
	leaving=true
	video.stop()
	get_tree().change_scene_to_file(BOOK_SCENE)
