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
const ABYSS_AIR := preload("res://assets/audio/sfx/gravity_abyss_air.ogg")
const STONE_RESONANCE := preload("res://assets/audio/sfx/gravity_stone_resonance.ogg")
# Heel contacts measured on the existing 1.1667-second walk cycle.
const CONTACTS := [0.015, 0.633333]
const FOOTSTEP_BASE_DB := -30.5
const DARK_FOOTSTEP_GAIN := 0.8
var foot: AudioStreamPlayer
var magic: AudioStreamPlayer
var gate_sound: AudioStreamPlayer
var abyss_air: AudioStreamPlayer
var gravity_resonance: AudioStreamPlayer
var abyss_mix:=0.0
var last_wake_serial:=0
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
	abyss_air=AudioStreamPlayer.new()
	abyss_air.name="AbyssAir"
	abyss_air.stream=ABYSS_AIR
	(abyss_air.stream as AudioStreamOggVorbis).loop=true
	abyss_air.volume_db=-80.0
	add_child(abyss_air)
	gravity_resonance=AudioStreamPlayer.new()
	gravity_resonance.name="AncientStoneResonance"
	gravity_resonance.stream=STONE_RESONANCE
	gravity_resonance.volume_db=-25.5
	add_child(gravity_resonance)

func update_gravity_ambience(delta: float,night: float,serial: int,awake: bool) -> void:
	abyss_mix=move_toward(abyss_mix,night,delta*0.85)
	if abyss_mix>0.0001:
		if not abyss_air.playing:
			abyss_air.volume_db=-80.0
			abyss_air.play()
		abyss_air.volume_db=linear_to_db(maxf(0.0001,db_to_linear(-32.0)*abyss_mix*(1.12 if awake else 1.0)))
	elif abyss_air.playing:
		abyss_air.stop()
	if serial>last_wake_serial and night>0.2:
		gravity_resonance.volume_db=-25.5+linear_to_db(maxf(night,0.0001))
		gravity_resonance.play()
	last_wake_serial=serial
	if gravity_resonance.playing:
		gravity_resonance.volume_db=-25.5+linear_to_db(maxf(night,0.0001))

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
	abyss_air.stop()
	gravity_resonance.stop()
	abyss_mix=0.0
	last_wake_serial=0
