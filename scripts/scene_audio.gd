extends Node
# Audio only: never changes animation, physics, or camera.
const STEPS: Array[AudioStream] = [
	preload("res://assets/audio/sfx/step_stone_1.wav"),
	preload("res://assets/audio/sfx/step_stone_2.wav"),
	preload("res://assets/audio/sfx/step_stone_3.wav"),
	preload("res://assets/audio/sfx/step_stone_4.wav"),
]
const SPELL := preload("res://assets/audio/sfx/bridge_spell.wav")
const GATE_ASSEMBLY := preload("res://assets/audio/sfx/gate_assembly.ogg")
# Heel contacts measured on the existing 1.1667-second walk cycle.
const CONTACTS := [0.015, 0.633333]
const FOOTSTEP_BASE_DB := -30.5
const DARK_FOOTSTEP_GAIN := 0.8
var foot: AudioStreamPlayer
var magic: AudioStreamPlayer
var gate_sound: AudioStreamPlayer
var last_position := -1.0
var step_index := 0

func _ready() -> void:
	foot = AudioStreamPlayer.new()
	foot.name = "StoneFootsteps"
	foot.volume_db = FOOTSTEP_BASE_DB
	add_child(foot)
	magic = AudioStreamPlayer.new()
	magic.name = "BridgeSpell"
	magic.stream = SPELL
	magic.volume_db = -18.0
	add_child(magic)
	gate_sound = AudioStreamPlayer.new()
	gate_sound.name = "MonumentalGateAssembly"
	gate_sound.stream = GATE_ASSEMBLY
	gate_sound.volume_db = -14.0
	add_child(gate_sound)

func set_dark_world(dark: bool) -> void:
	# Same stone recordings and pitch in all worlds. Only the dark
	# world's gain changes; the first chapter and sunny world stay at base.
	var target_db:=FOOTSTEP_BASE_DB + (linear_to_db(DARK_FOOTSTEP_GAIN) if dark else 0.0)
	if not is_equal_approx(foot.volume_db,target_db):
		foot.volume_db=target_db

func update_steps(walking: bool, animation_position: float) -> void:
	if not walking:
		last_position = -1.0
		return
	if last_position < 0.0:
		last_position = animation_position
		return
	for contact in CONTACTS:
		var crossed: bool
		if animation_position >= last_position:
			crossed = last_position < contact and animation_position >= contact
		else:
			crossed = last_position < contact or animation_position >= contact
		if crossed:
			foot.stream = STEPS[step_index % STEPS.size()]
			foot.pitch_scale = 0.96 + 0.02 * float(step_index % 5)
			foot.play()
			step_index += 1
	last_position = animation_position

func play_spell() -> void:
	last_position = -1.0
	foot.stop()
	magic.play()

func play_gate() -> void:
	last_position = -1.0
	foot.stop()
	gate_sound.play()

func reset_audio() -> void:
	last_position = -1.0
	step_index = 0
	foot.stop()
	magic.stop()
	gate_sound.stop()
