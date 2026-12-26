extends Node
# Короткие механические эффекты и изменяемый шум потока воздуха.
const RATE=22050
var voices:={}
var muted:=false
var stopped:=false
var rng:=RandomNumberGenerator.new()
func _ready():
	rng.seed=1204
	for key in ["fire","lock","off","gate","wind","boost","splash"]:
		var loop=key in ["wind","boost"]
		var p:=AudioStreamPlayer.new()
		p.stream=make(key,1.2 if loop else 0.45,loop)
		p.max_polyphony=4
		add_child(p)
		voices[key]=p
		p.volume_db=-70 if loop else (-18 if key in ["lock","off","fire"] else -12)
		if loop:p.play()

func stop_all():
	stopped=true
	for p in voices.values():p.stop()

func _exit_tree():
	stop_all()
	voices.clear()

func make(key:String,seconds:float,loop:bool):
	var count:=int(RATE*seconds)
	var pcm:=PackedByteArray()
	pcm.resize(2*count)
	var low:=0.0
	var mid:=0.0
	for i in count:
		var t:=float(i)/RATE
		var noise:=rng.randf_range(-1,1)
		low=0.927*low+0.073*noise
		mid=0.63*mid+0.37*noise
		var x:=0.0
		match key:
			"fire":x=(1.35*mid+1.5*low)*exp(-96*t)+0.38*(noise-mid)*exp(-31*t)
			"lock":
				# Удар, короткая вибрация корпуса и щелчок фиксатора.
				var u:=maxf(0,t-0.019)
				x=(1.8*mid+2.5*low)*exp(-91*t)+0.77*(noise-mid)*exp(-170*t)
				x+=(0.31*sin(1810*t)+0.22*sin(4617*t)+0.19*sin(9371*t)+0.14*sin(15209*t))*exp(-126*t)
				if t>0.019:x+=(0.86*mid+0.36*noise+0.8*low)*exp(-122*u)
			"off":x=(0.72*mid+0.23*noise)*exp(-100*t)
			"gate":x=(mid+2.1*low)*exp(-16*t)
			"wind":x=low*1.5
			"boost":x=0.65*mid+1.6*low+0.05*sin(TAU*100*t)
			"splash":x=(1.4*low+mid)*exp(-6*t)
		var fade:float=min(1.0,min(t*800,(seconds-t)*100))
		pcm.encode_s16(i*2,int(clamp(x*fade,-0.95,0.95)*32767))
	var wav:=AudioStreamWAV.new()
	wav.mix_rate=RATE
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.data=pcm
	if loop:
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wav.loop_end=count
	return wav

func effect(key):
	if not muted:
		if key=="lock":voices[key].pitch_scale=rng.randf_range(0.92,1.06)
		voices[key].play()

func sound(speed,boost,dt):
	voices.wind.volume_db=lerpf(voices.wind.volume_db,linear_to_db(0.0001 if muted else 0.36*clampf(speed/57.0,0.0,1.0)+0.0001),minf(1,dt*10))
	voices.boost.volume_db=lerpf(voices.boost.volume_db,-10.0 if boost and not muted else -80.0,minf(1,dt*28))
	voices.wind.pitch_scale=0.65+speed*0.013

