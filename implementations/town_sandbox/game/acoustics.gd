extends Node
## Short filtered-noise effects. No external samples or music.
var sounds={}
var breeze=AudioStreamPlayer.new()
var wash=AudioStreamPlayer.new()
var action=AudioStreamPlayer.new()
var r=RandomNumberGenerator.new()
const RATE=16000

func _ready():
	r.seed=271
	for a in [breeze,wash,action]:
		a.volume_db=-60.
		add_child(a)
	for effect in ["wind","tide","saw","pick","tray","fold","coin","error","page","oven"]:
		sounds[effect]=synthesize(effect)
	for p in [breeze,wash]:
		p.stream=sounds.wind if p==breeze else sounds.tide
		p.play()

func synthesize(kind):
	var wave=AudioStreamWAV.new()
	var bytes=PackedByteArray()
	var loop=kind in ["wind","tide"]
	var n=int(RATE*(4.6 if loop else .65))
	bytes.resize(n*2)
	var low=0.
	var mid=0.
	for i in n:
		var noise=r.randf_range(-1,1)
		low=lerpf(low,noise,.052)
		mid=lerpf(mid,noise,.36)
		var t=float(i)/RATE
		var v=low
		match kind:
			"wind": v=low*(.55+.23*sin(t*TAU*.43))
			"tide": v=(low+.19*mid)*(.67+.24*cos(t*TAU*.63)+.079*sin(t*11))
			"fold": v=mid*exp(-t*7.)+.39*sin(t*423.-57*t*t)*exp(-t*16.)
			"saw": v=(mid-low)*(.26+.2*sin(t*36.))*(1.-t)
			"pick": v=(.33*sin(t*1470.)+.47*mid)*exp(-t*24.)
			"error": v=.27*sin(t*857.-t*t*430)*exp(-t*10.)
			"oven": v=low*.78+sin(t*764.)*.19*exp(-t*13.)
			"tray": v=(sin(t*1270.)*.29+mid)*exp(-t*18.)
			"page": v=(noise-mid)*.11*exp(-t*11.)
			"coin": v=(.17*sin(t*11000.)+.21*sin(t*7630.)+.11*mid)*exp(-t*9.)
		var envelope=minf(1.,minf(i,n-1-i)/float(390 if loop else 45))
		bytes.encode_s16(i*2,roundi(clampf(v,-1.,1.)*26800.*envelope))
	wave.mix_rate=RATE
	wave.data=bytes
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	if loop:
		wave.loop_end=n
		wave.loop_mode=AudioStreamWAV.LOOP_FORWARD
	return wave

func room(pos,inside,dt):
	var shore=0. if pos.x< -39 else 1.-clampf(minf(absf(pos.x)-4.,32.-pos.z)/14.,0.,1.)
	wash.volume_db=move_toward(wash.volume_db,-51. if inside else -43.+shore*24,dt*22.)
	breeze.volume_db=move_toward(breeze.volume_db,-38. if inside else -25.,dt*22.)

func hit(kind):
	action.stream=sounds[kind]
	action.pitch_scale=r.randf_range(.94,1.05)
	action.volume_db=-13. if kind!="page" else -18.
	action.play()
