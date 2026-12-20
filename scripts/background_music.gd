extends AudioStreamPlayer

const START_DELAY := 2.0
const FADE_TIME := 2.0
const MUSIC_GAIN := 0.4

func _ready() -> void:
	var music := stream as AudioStreamMP3
	if music == null:
		set_process(false)
		return
	music.loop = true
	volume_db = -80.0
	await get_tree().create_timer(START_DELAY).timeout
	play()

func _process(_delta: float) -> void:
	if not playing:
		return
	var position_seconds := get_playback_position()
	var remaining_seconds := stream.get_length() - position_seconds
	var fade := clampf(minf(position_seconds, remaining_seconds) / FADE_TIME, 0.0, 1.0)
	volume_db = linear_to_db(maxf(MUSIC_GAIN * fade, 0.0001))
