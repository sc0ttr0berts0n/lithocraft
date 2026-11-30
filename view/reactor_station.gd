## The Reactor Station's view logic (StationView): its pair of panels (#184),
## its status lines, and its keys and clicks.
class_name ReactorStation
extends StationView

## How much one press tunes the selected channel's Counter-wave: its
## frequency as a share of itself, its amplitude outright.
const FREQUENCY_STEP := 0.02
const AMPLITUDE_STEP := 0.02

## The right panel, which shows the Reactor's power lines until its POWER tab
## (#194) does.
var _detail: ReactorDetail


func paired() -> bool:
	return true


## The Reactor Station's pair of panels (#184): on the left, in the body of
## its screen, the Shift dial's two lanes, the Boundary countdown with its
## shift lights and the tuning controls (PlasmaDisplay); on the right, the
## selected lane's Residual close up, the Band, the Head's wear and the rest
## of its controls (ReactorDetail).
func build(_room: Node3D) -> void:
	var display := PlasmaDisplay.new()
	display.sim = sim
	var detail := ReactorDetail.new()
	detail.sim = sim
	detail.display = display
	display.detail = detail
	station.screen().set_instrument(display)
	station.right_panel().set_instrument(detail)
	_detail = detail


## The Reactor Station's power lines, on its right panel under the Band and
## the Head's wear (ReactorDetail.show_power(): off the left panel, so the
## lanes have its room, #218, until the POWER tab, #194): how steady the
## plasma is, the power it supplies against what the Stations draw (shares of
## its full output, as each Station reads its own), one bar per Station on one
## line, its request outlined and what it gets filled, so a starved Station
## shows here too. The emergency store reads beside the supply (a caution
## while the Lithocraft runs on it: it is all there is), and the relight
## under them once the plasma is lost (the instrument says that it is).
func show(at: bool) -> void:
	# Its panels fold out while the crew is at it (#184).
	station.set_open(at)
	var full := sim.reactor_full_output()
	var steady := sim.plasma_stability() >= 1.0
	var short := PowerLine.percent(sim.power_requested(), full) - PowerLine.percent(sim.power_drawn(), full)
	var lines := []
	# Lost, the instrument says so and these lines give what is left to work.
	if not sim.plasma_lost():
		lines.append(["Plasma %s %d%%  Head %s" % ["STEADY" if steady else "UNSTEADY",
			roundi(sim.plasma_stability() * 100.0),
			_head_words(sim)],
			StationTheme.NOW if steady else StationTheme.CAUTION])
	var on_store := sim.on_emergency_store()
	lines.append(["Supply %d%%  drawn %d%%  short %d%%  %s %d%%" % [PowerLine.percent(sim.reactor_output(), full),
			PowerLine.percent(sim.power_drawn(), full), short, "ON STORE" if on_store else "store",
			roundi(sim.emergency_store() / sim.emergency_store_capacity() * 100.0)],
			StationTheme.CAUTION if short > 0 or on_store else StationTheme.NOW])
	var bars := PackedStringArray()
	var starved := PackedStringArray()
	for row in [["Nav", sim.navigation_request(), sim.navigation_draw()],
			["Thm", sim.thermal_request(), sim.thermal_draw()],
			["Drv", sim.drive_request(), sim.drive_draw()]]:
		# A Glide's Drive draws many times the full output: the bar shows it full.
		bars.append("%s %s" % [row[0], bar(minf(row[1] / full, 1.0), minf(row[2] / full, 1.0))])
		if PowerLine.starved(row[1], row[2], full):
			starved.append(row[0])
	lines.append(["  ".join(bars) + ("" if starved.is_empty() else "  STARVED " + " ".join(starved)),
			StationTheme.NOW if starved.is_empty() else StationTheme.CAUTION])
	if sim.plasma_lost():
		lines.append(_relight_line())
	if _detail:
		_detail.show_power(lines)


## How the Head runs, as the Reactor's first line says it: in a Glide no
## Wobble reaches the plasma, and after one the Head idles until a Shift.
static func _head_words(sim: DiveSimulation) -> String:
	if sim.gliding():
		return "GLIDE: no Wobble"
	if sim.glide_state() == DiveSimulation.GLIDE_IDLE:
		return "AT IDLE: tune STANDBY here, %s spins up" % KeyMap.label(&"shift")
	if sim.head_activity() >= 1.0:
		return "running"
	return "idling %d%%" % roundi(sim.head_activity() * 100.0)


## The relight the Reactor can try while stranded: its pulse against the
## store, its chance on this Head, and the key, or why it cannot.
func _relight_line() -> String:
	var odds := "Relight: pulse %d%% of store, chance %d%%" % [
			roundi(sim.relight_store_share() * 100.0),
			roundi(sim.relight_chance() * 100.0)]
	if not sim.stranded():
		return odds
	if sim.emergency_store() < sim.relight_cost():
		return odds + "  STORE TOO LOW"
	return odds + "  %s relight" % KeyMap.label(&"relight")


## Which channel of the Shift dial the tuning keys tune.
func _key_select_channel(_index: int) -> void:
	sim.select_channel(DiveSimulation.CHANNEL_ACTIVE
			if sim.selected_channel() == DiveSimulation.CHANNEL_STANDBY
			else DiveSimulation.CHANNEL_STANDBY)


## The selected channel's Counter-wave, its frequency one step down / up.
func _key_tune_frequency(index: int) -> void:
	sim.tune_frequency(sim.counter_wave_frequency(sim.selected_channel())
			* (1.0 + FREQUENCY_STEP * minus_plus(index)))


## The selected channel's Counter-wave, its amplitude one step down / up.
func _key_tune_amplitude(index: int) -> void:
	sim.tune_amplitude(sim.counter_wave_amplitude(sim.selected_channel())
			+ AMPLITUDE_STEP * minus_plus(index))


## The Shift, swapping STANDBY and ACTIVE.
func _key_shift(_index: int) -> void:
	sim.shift()


## Try to relight the Head from the emergency store; the simulation ignores
## it unless stranded.
func _key_relight(_index: int) -> void:
	sim.relight()


## The spot shot, its own pulse aimed by itself at where the projected path
## crosses the next Boundary; Navigation's Beam is untouched.
func _key_spot_shot(_index: int) -> void:
	sim.spot_shot()


func _key_autopilot_reactor(_index: int) -> void:
	_switch_autopilot()
