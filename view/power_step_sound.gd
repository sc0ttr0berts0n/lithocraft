## The sound of each step of Quiet Ship's shed and restore: a soft relay
## clunk and a short whine, falling as a system spins down and rising as it
## comes back, each priority a little lower than the one before, so the Lithocraft
## is heard going quiet in order and waking in reverse. Played by the Habitat
## on each &"power_stepped" event (play_step()).
## A placeholder sound until the Habitat has a real one.
class_name PowerStepSound
extends AudioStreamPlayer

const MIX_RATE := 22050.0
const STEP_S := 0.35
## The whine's pitch at the top and bottom of its slide, in hertz, for the
## lowest priority (the first shed); each priority kept longer is a step
## lower (PRIORITY_STEP).
const WHINE_HIGH_HZ := 660.0
const WHINE_LOW_HZ := 330.0
const PRIORITY_STEP := 0.89
const QUIET_DB := -14.0

var _down: AudioStreamWAV
var _up: AudioStreamWAV


func _ready() -> void:
	_down = _make(true)
	_up = _make(false)
	volume_db = QUIET_DB


## Plays one step of the shed (`event.shedding`) or the restore, pitched by
## the priority switched (`event.priority`).
func play_step(event: Dictionary) -> void:
	stream = _down if event.shedding else _up
	pitch_scale = pitch_for(event.priority)
	if AudioServer.get_driver_name() != "Dummy":
		play()


## The pitch scale of a step for this priority: the lowest priority (shed
## first) the highest, each kept longer a step lower.
static func pitch_for(priority: int) -> float:
	return pow(PRIORITY_STEP, PowerBudget.LOWEST_PRIORITY - priority)


## A step's sound: a clunk, then a whine sliding down (`falling`) or up.
func _make(falling: bool) -> AudioStreamWAV:
	var frames := int(STEP_S * MIX_RATE)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 177
	for n in frames:
		var along := float(n) / frames
		var slide := along if falling else 1.0 - along
		var hz := lerpf(WHINE_HIGH_HZ, WHINE_LOW_HZ, slide)
		phase = fmod(phase + hz / MIX_RATE, 1.0)
		var whine := sin(TAU * phase) * 0.35 * sin(PI * along)
		var clunk := rng.randf_range(-1.0, 1.0) * exp(-float(n) / (0.01 * MIX_RATE)) * 0.6
		data.encode_s16(n * 2, int(clampf(whine + clunk, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = int(MIX_RATE)
	wav.data = data
	return wav
