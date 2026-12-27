extends AudioStreamPlayer

const MUSIC_START := 1.8 # Preserve the original near-silent lead-in skip.
const INTRO_FADE := 0.25
const OUTRO_FADE := 2.0
const MUSIC_GAIN := 0.4
const DARK_GAIN := 0.40
const DARK_MUSIC := preload("res://assets/audio/ShadowsAndDust.ogg")
const LIGHT_GAIN := 0.40
const LIGHT_MUSIC := preload("res://assets/audio/Wayfarer.ogg")
var dark_player: AudioStreamPlayer
var light_player: AudioStreamPlayer
var chapter_mix:=0.0
var chapter_was_active:=false
var awaiting_gravity_start:=false
var dark_mix:=0.0
var credit_label: Label
var credit_remaining:=0.0
var credited_track:=-1
var web_audio_pending:=false
var web_soundtrack:=false
var web_start_prompt: CanvasLayer
var web_gesture_callback: JavaScriptObject
var web_document: JavaScriptObject

func _ready() -> void:
	var music := stream as AudioStreamMP3
	if music == null:
		set_process(false)
		return
	music.loop = true
	music.loop_offset = MUSIC_START
	# On the developer's direct Chapter II launch, the child is ready
	# before the parent creates gravity. Never start the Chapter I cue.
	awaiting_gravity_start=bool(get_parent().get("start_in_gravity"))
	volume_db=-80.0
	# A browser may suspend its AudioContext until a real gesture. Starting
	# a silent track in _ready() can leave the initial cue inaudible.
	web_audio_pending=OS.has_feature("web") or bool(get_parent().get("force_web_profile"))
	# WebAudio sample playback decodes entire long tracks into buffers.
	# Stream incrementally to keep the browser heap bounded across chapters.
	web_soundtrack=web_audio_pending
	if web_soundtrack: playback_type=AudioServer.PLAYBACK_TYPE_STREAM
	if awaiting_gravity_start:
		chapter_mix=1.0
	elif not web_audio_pending:
		play(MUSIC_START)
	dark_player=AudioStreamPlayer.new()
	dark_player.name="DarkWorldSoundtrack"
	dark_player.stream=DARK_MUSIC
	if web_audio_pending: dark_player.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
	var dark_stream:=dark_player.stream as AudioStreamOggVorbis
	dark_stream.loop=true
	dark_player.volume_db=-80.0
	add_child(dark_player)
	light_player=AudioStreamPlayer.new()
	light_player.name="LightWorldSoundtrack"
	light_player.stream=LIGHT_MUSIC
	if web_audio_pending: light_player.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
	var light_stream:=light_player.stream as AudioStreamOggVorbis
	light_stream.loop=true
	light_player.volume_db=-80.0
	add_child(light_player)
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
	if OS.has_feature("web"): install_web_start()

func install_web_start() -> void:
	# An explicit first interaction unlocks Safari without requiring a puzzle.
	web_start_prompt=CanvasLayer.new()
	web_start_prompt.layer=20
	add_child(web_start_prompt)
	var panel:=ColorRect.new()
	web_start_prompt.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.color=Color(0.025,0.035,0.055,0.68)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var button:=Button.new()
	panel.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	button.offset_left=-120
	button.offset_right=120
	button.offset_top=-30
	button.offset_bottom=30
	button.text="TAP TO BEGIN"
	button.pressed.connect(start_web_audio)
	# A trusted DOM gesture can reach the audio backend even if the hosting
	# overlay consumes the corresponding Godot touch event.
	web_document=JavaScriptBridge.get_interface("document")
	if web_document!=null:
		web_gesture_callback=JavaScriptBridge.create_callback(on_browser_gesture)
		web_document.addEventListener("touchend",web_gesture_callback,true)
		web_document.addEventListener("click",web_gesture_callback,true)
		web_document.addEventListener("keydown",web_gesture_callback,true)

func on_browser_gesture(_args: Array) -> void:
	start_web_audio()

func remove_web_gesture() -> void:
	if web_document!=null and web_gesture_callback!=null:
		for event_name in ["touchend","click","keydown"]:
			web_document.removeEventListener(event_name,web_gesture_callback,true)
	web_gesture_callback=null
	web_document=null

func _exit_tree() -> void:
	remove_web_gesture()

func start_web_audio() -> void:
	if not web_audio_pending: return
	web_audio_pending=false
	if is_instance_valid(web_start_prompt): web_start_prompt.hide()
	remove_web_gesture.call_deferred()
	if not awaiting_gravity_start and not is_instance_valid(get_parent().get("gravity")):
		volume_db=linear_to_db(MUSIC_GAIN)
		# Start at the real beginning; seeking into a suspended stream can
		# leave some browser audio drivers waiting for a later gesture.
		play(0.0 if web_soundtrack else MUSIC_START)

func _input(event: InputEvent) -> void:
	if not web_audio_pending: return
	var touch_released: bool=event is InputEventScreenTouch and not event.pressed and not event.canceled
	var mouse_released: bool=event is InputEventMouseButton and not event.pressed and event.button_index==MOUSE_BUTTON_LEFT and event.device!=InputEvent.DEVICE_ID_EMULATION
	var key_pressed: bool=event is InputEventKey and event.pressed and not event.echo
	if touch_released or mouse_released or key_pressed: start_web_audio()

func target_dark_mix() -> float:
	var chapter=get_parent().get("gravity")
	if not is_instance_valid(chapter):
		return 0.0
	if chapter.cinematic():
		# Match the existing world inversion without changing its animation.
		var light_mix:=smoothstep(2.0,5.9,chapter.age)
		return light_mix if chapter.flipped else 1.0-light_mix
	return 0.0 if chapter.flipped else 1.0

func update_world_player(player: AudioStreamPlayer,weight: float,gain: float) -> void:
	if weight>0.0001:
		if not player.playing: player.play()
		player.stream_paused=false
	elif player.playing:
		player.stream_paused=true
	var pos:=player.get_playback_position()
	var fade:=1.0 if web_soundtrack else clampf(minf(pos/0.8,(player.stream.get_length()-pos)/3.0),0.0,1.0)
	player.volume_db=linear_to_db(maxf(gain*fade*weight,0.0001))

func _process(delta: float) -> void:
	if web_audio_pending: return
	if not is_instance_valid(dark_player) or not is_instance_valid(light_player): return
	var chapter=get_parent().get("gravity")
	var in_chapter:=is_instance_valid(chapter)
	if awaiting_gravity_start:
		if not in_chapter: return
		awaiting_gravity_start=false
	var target:=target_dark_mix()
	if in_chapter and not chapter_was_active:
		# Once Chapter II is on screen, Chapter I must already be silent.
		# Dark and light still crossfade during the actual world inversion.
		dark_mix=target
		chapter_mix=1.0
		volume_db=-80.0
		if playing:
			if playback_type==AudioServer.PLAYBACK_TYPE_STREAM: stop()
			else: stream_paused=true
	chapter_was_active=in_chapter
	chapter_mix=move_toward(chapter_mix,1.0 if in_chapter else 0.0,delta*0.65)
	if in_chapter:
		dark_mix=move_toward(dark_mix,target,delta*0.65)
	# Two independent equal-power fades: I <-> II and dark <-> light.
	var chapter_weight:=sin(chapter_mix*PI*0.5)
	var dark_weight:=chapter_weight*sin(dark_mix*PI*0.5)
	var light_weight:=chapter_weight*cos(dark_mix*PI*0.5)
	var original_weight:=cos(chapter_mix*PI*0.5)
	if original_weight<0.0001:
		if playing: stream_paused=true
	else:
		if not playing:
			volume_db=-80.0
			play(0.0 if web_soundtrack else MUSIC_START)
		if stream_paused: stream_paused=false
	var position_seconds := get_playback_position()
	var remaining_seconds := stream.get_length() - position_seconds
	var fade := 1.0 if web_soundtrack else clampf(minf((position_seconds - MUSIC_START) / INTRO_FADE, remaining_seconds / OUTRO_FADE), 0.0, 1.0)
	volume_db=linear_to_db(maxf(MUSIC_GAIN*fade*original_weight,0.0001))
	update_world_player(dark_player,dark_weight,DARK_GAIN)
	update_world_player(light_player,light_weight,LIGHT_GAIN)
	# Show attribution when a track becomes dominant. Both world tracks
	# retain their playback position when the player returns to that world.
	var dominant:=0 if not in_chapter else (1 if dark_mix>=0.5 else 2)
	if dominant!=credited_track:
		credited_track=dominant
		if dominant>0:
			credit_label.text=("Shadows and Dust" if dominant==1 else "Wayfarer")+" — Scott Buckley\nCC BY 4.0 · scottbuckley.com.au"
			credit_remaining=6.0
		else:
			credit_remaining=0.0
	credit_remaining=maxf(0.0,credit_remaining-delta)
	credit_label.visible=credit_remaining>0.0
	credit_label.modulate.a=clampf(minf(6.0-credit_remaining,credit_remaining)*1.5,0.0,1.0)
