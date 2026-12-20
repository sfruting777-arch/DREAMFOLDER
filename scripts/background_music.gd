extends AudioStreamPlayer

const MUSIC_START := 1.8 # Skip the original near-silent lead-in.
const INTRO_FADE := 0.25
const OUTRO_FADE := 2.0
const MUSIC_GAIN := 0.4

func _ready() -> void:
	var music := stream as AudioStreamMP3
	if music == null:
		set_process(false)
		return
	music.loop = true
	music.loop_offset = MUSIC_START
	volume_db = linear_to_db(MUSIC_GAIN * 0.01)
	play(MUSIC_START)

func _process(_delta: float) -> void:
	if not playing:
		return
	var position_seconds := get_playback_position()
	var remaining_seconds := stream.get_length() - position_seconds
	var fade := clampf(minf((position_seconds - MUSIC_START) / INTRO_FADE, remaining_seconds / OUTRO_FADE), 0.0, 1.0)
	volume_db = linear_to_db(maxf(MUSIC_GAIN * fade, 0.0001))
