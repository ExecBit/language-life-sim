extends Node
## Crossfade recordings at the same firing frequency. Pitch changes within
## each band, while load and road speed control separate parts of the mix.
const BANK=[
	preload("../art/motor/idle.wav"),
	preload("../art/motor/pull.wav"),
	preload("../art/motor/cruise.wav"),
	preload("../art/motor/throttle.wav"),
	preload("../art/motor/rolling.wav"),
	preload("../art/motor/starter.wav")]
const CENTRES=[840.,1680.,2400.,3300.]
const UP=[7.8,13.4,19.5,25.8]
const DOWN=[5.7,10.8,16.3,22.]
const FINAL_DRIVE=[534.,319.,225.,173.,140.]
var stems=[]
var rpm=840.
var shift=0.
var gear=1
var power=0.
var envelope=0.
var distance=0.

func _ready():
	for i in BANK.size():
		var p=AudioStreamPlayer.new()
		var wav=BANK[i].duplicate()
		if i<5:
			wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
			wav.loop_end=roundi(wav.get_length()*wav.mix_rate)
		p.stream=wav
		add_child(p)
		stems.append(p)

func start(bus):
	gear=1
	rpm=1720. if bus else 840.
	envelope=0.
	distance=0.
	power=0.
	shift=0.
	for i in 5:
		stems[i].volume_db=-75.
		stems[i].play()
	if not bus:
		stems[5].volume_db=-11.
		stems[5].play()

func stop():
	for p in stems: p.stop()

func update(dt,speed,gas,cabin,bus=false):
	var v=absf(speed)
	var previous=gear
	while gear<5 and v>=UP[gear-1]: gear+=1
	while gear>1 and v<DOWN[gear-2]: gear-=1
	if previous!=gear: shift=.27
	shift=maxf(0.,shift-dt)
	# Reduce load as the speed governor takes over. A little road variation
	# prevents the same short sample from pulsing at a fixed interval.
	distance+=dt*v
	var cruise=smoothstep(28.,30.,v)
	var demand=(1.-cruise*(.42+.061*sin(distance*.12))) if gas else 0.
	power=lerpf(power,demand*(1.-smoothstep(.0,.18,shift)),1.-exp(-dt*13.))
	var target=maxf(840.+power*510.,v*FINAL_DRIVE[gear-1]+power*140.)
	if bus: target=1730.+(120. if gas else 0.)
	target+=v*(.65*sin(distance*.063)+.52*cos(distance*.137))
	rpm=lerpf(rpm,target,1.-exp(-dt*11.))
	envelope=move_toward(envelope,1.,dt*(4. if bus else 2.8))
	var gain=(.29+power*.22+smoothstep(840.,3600.,rpm)*.17)*envelope
	if bus: gain*=.57
	elif cabin: gain*=.74
	for i in 4:
		var enter=1. if i==0 else smoothstep(CENTRES[i-1],CENTRES[i],rpm)
		var leave=0. if i==3 else smoothstep(CENTRES[i],CENTRES[i+1],rpm)
		var p=stems[i]
		p.pitch_scale=clampf(rpm/CENTRES[i],.58,1.64)*(.76 if bus else 1.)
		p.volume_db=linear_to_db(maxf(.0001,gain*sqrt(enter*(1.-leave))))
	var road=stems[4]
	road.pitch_scale=.73+.014*v
	road.volume_db=linear_to_db(maxf(.0001,envelope*smoothstep(1.,32.,v)*(.068 if cabin else .145)))
