extends AudioStreamPlayer

const MUSIC_START := 1.8 # Preserve the original near-silent lead-in skip.
const INTRO_FADE := 0.25
const OUTRO_FADE := 2.0
const MUSIC_GAIN := 0.4
const DARK_GAIN := 0.40
const DARK_MUSIC := preload("res://assets/audio/ShadowsAndDust.ogg")
var dark_player: AudioStreamPlayer
var dark_mix:=0.0
var credit_label: Label
var credit_remaining:=0.0
var dark_was_active:=false

func _ready() -> void:
	var music := stream as AudioStreamMP3
	if music == null:
		set_process(false)
		return
	music.loop = true
	music.loop_offset = MUSIC_START
	volume_db = linear_to_db(MUSIC_GAIN * 0.01)
	play(MUSIC_START)
	dark_player=AudioStreamPlayer.new()
	dark_player.name="DarkWorldSoundtrack"
	dark_player.stream=DARK_MUSIC
	var dark_stream:=dark_player.stream as AudioStreamOggVorbis
	dark_stream.loop=true
	dark_player.volume_db=-80.0
	add_child(dark_player)
	# In-game attribution in addition to the full licence in CREDITS.md.
	var credit_layer:=CanvasLayer.new()
	credit_layer.layer=5
	add_child(credit_layer)
	credit_label=Label.new()
	credit_label.name="SoundtrackCredit"
	credit_layer.add_child(credit_label)
	credit_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	credit_label.offset_top=54.0
	credit_label.offset_bottom=88.0
	credit_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	credit_label.text="Shadows and Dust — Scott Buckley\nCC BY 4.0 · scottbuckley.com.au"
	credit_label.add_theme_font_size_override("font_size",12)
	credit_label.add_theme_color_override("font_color",Color("#e8ddc6"))
	credit_label.add_theme_color_override("font_shadow_color",Color(0,0,0,0.85))
	credit_label.add_theme_constant_override("shadow_offset_x",1)
	credit_label.add_theme_constant_override("shadow_offset_y",2)
	credit_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	credit_label.hide()

func target_dark_mix() -> float:
	var chapter=get_parent().get("gravity")
	if not is_instance_valid(chapter):
		return 0.0
	if chapter.cinematic():
		# Match the existing world inversion without changing its animation.
		var light_mix:=smoothstep(2.0,5.9,chapter.age)
		return light_mix if chapter.flipped else 1.0-light_mix
	return 0.0 if chapter.flipped else 1.0

func _process(delta: float) -> void:
	if not is_instance_valid(dark_player): return
	var target:=target_dark_mix()
	var dark_active:=target>0.01
	if dark_active and not dark_was_active:
		if not dark_player.playing: dark_player.play()
		dark_player.stream_paused=false
		credit_remaining=6.0
	dark_was_active=dark_active
	dark_mix=move_toward(dark_mix,target,delta*0.65)
	if dark_mix>0.001:
		if not dark_player.playing: dark_player.play()
		dark_player.stream_paused=false
	if dark_mix<0.001 and target<0.001 and dark_player.playing:
		dark_player.stream_paused=true
	if dark_mix>0.999 and target>0.999:
		stream_paused=true
	elif stream_paused:
		stream_paused=false
	var position_seconds := get_playback_position()
	var remaining_seconds := stream.get_length() - position_seconds
	var fade := clampf(minf((position_seconds - MUSIC_START) / INTRO_FADE, remaining_seconds / OUTRO_FADE), 0.0, 1.0)
	# Smooth equal-power crossfade, preserving the chapter I soundtrack.
	volume_db = linear_to_db(maxf(MUSIC_GAIN * fade * cos(dark_mix*PI*0.5), 0.0001))
	var dark_pos:=dark_player.get_playback_position()
	var dark_fade:=clampf(minf(dark_pos/0.8,(dark_player.stream.get_length()-dark_pos)/3.0),0.0,1.0)
	dark_player.volume_db=linear_to_db(maxf(DARK_GAIN*dark_fade*sin(dark_mix*PI*0.5),0.0001))
	credit_remaining=maxf(0.0,credit_remaining-delta)
	credit_label.visible=credit_remaining>0.0
	credit_label.modulate.a=clampf(minf(6.0-credit_remaining,credit_remaining)*1.5,0.0,1.0)
