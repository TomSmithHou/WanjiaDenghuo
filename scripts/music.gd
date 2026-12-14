extends Node
const Score=preload("res://scripts/score.gd")

var layers = []
var notes = []
var voices = []
var keys = []
var instruments = []
var registers = {}
var reeds = []
var sustain = []
var launch = []
var salutes = []
var accompaniment = []
var key_index = 0
var key_volume = 2
var voice_index = 0
var volume = 2
var fx = true
var time = 0.0
var note_time = -1.0
var bloom_time = -1.0
var fanfare_time = -2.0
var ascent = preload("res://sound/rising.wav")
var fire = preload("res://sound/bloom.wav")

func _ready():
	# Avoid allocating looping voices when no audio output drains the mixer.
	if DisplayServer.get_name()=="headless" or AudioServer.get_driver_name()=="Dummy":return
	for tune in [preload("res://sound/moon.wav"),preload("res://sound/parade.wav")]:
		tune.loop_mode = AudioStreamWAV.LOOP_FORWARD
		tune.loop_end = int(round(tune.get_length()*tune.mix_rate))
		var v = AudioStreamPlayer.new()
		add_child(v)
		v.stream = tune
		v.volume_db = -50
		v.play()
		layers.append(v)
	for n in 10:
		notes.append(load("res://sound/chime%d.wav"%n))
	for n in Score.BRIDGE:
		keys.append(load("res://sound/key%02d.wav"%n))
	for w in 5:
		for root in [54,66,78]:
			registers[w*100+root]=load("res://sound/bank%d_%d.wav"%[w,root])
	for n in 3:
		var samples={}
		for root in Score.REED_ROOTS:
			samples[root]=load("res://sound/reed%d_%d.wav"%[n,root])
		reeds.append(samples)
		launch.append(load("res://sound/rise%d.wav"%n))
		salutes.append(load("res://sound/salute%d.wav"%n))
		# A voice per bridge keeps its tail independent of short notes.
		var reed=AudioStreamPlayer.new()
		add_child(reed)
		sustain.append(reed)
	for part in ["drum","wood","silk"]:
		accompaniment.append(load("res://sound/festival_"+part+".wav"))
	# Reserve a separate pool for chords. A UI click must never steal a
	# note or suppress simultaneous strikes via the UI sound cooldown.
	for n in 64:
		var v=AudioStreamPlayer.new()
		add_child(v)
		instruments.append(v)
	for n in 28:
		var v = AudioStreamPlayer.new()
		add_child(v)
		voices.append(v)
	var limiter=AudioEffectHardLimiter.new()
	limiter.ceiling_db=-1.5
	AudioServer.add_bus_effect(0,limiter)
	tree_exiting.connect(func():
		for i in AudioServer.get_bus_effect_count(0):
			if AudioServer.get_bus_effect(0,i)==limiter:
				AudioServer.remove_bus_effect(0,i)
				break)

func _exit_tree():
	for v in layers+voices+instruments+sustain:
		v.stop()
		v.stream=null

func mix(dt: float, energy: float, playing: bool, studio: bool):
	if layers.is_empty():return
	time += dt
	var main_db = [-70.,-23.,-13.,-6.][volume]
	var bloom_db = lerpf(-65.,-4.,energy)
	if studio:main_db=-78.
	elif playing and key_volume>0:
		main_db-=12.
		bloom_db-=20.
	layers[0].volume_db = move_toward(layers[0].volume_db,main_db,dt*95.)
	layers[1].volume_db = move_toward(layers[1].volume_db,maxf(-78.,main_db+bloom_db),dt*95.)

func silence_keys():
	for v in instruments+sustain:v.stop()

func _play(clip,db: float,speed: float):
	var v=instruments[key_index]
	key_index=(key_index+1)%instruments.size()
	v.stream=clip
	v.volume_db=db
	v.pitch_scale=speed
	v.play()

func strike(site: int,midi: int,players: int=1):
	if key_volume==0 or instruments.is_empty():return
	var level=[-80.,-19.,-10.,-6.][key_volume]-linear_to_db(sqrt(maxi(1,players)))
	if site>=Score.BRIDGE:
		var bridge=site-Score.BRIDGE
		var root=Score.reed_root(midi)
		var v=sustain[bridge]
		# Multiple dragons at the same bridge reinforce a single held note.
		if v.playing and v.get_playback_position()<2.7:return
		v.stream=reeds[bridge][root]
		v.pitch_scale=pow(2.,(midi-root)/12.)
		v.volume_db=level+minf(3.,players*.5)
		v.play()
		return
	var root=Score.MIDI[site]
	var clip=keys[site]
	if site>=Score.BELLS:
		for k in range(Score.BELLS,Score.BRIDGE):
			if abs(midi-Score.MIDI[k])<abs(midi-root):
				clip=keys[k]
				root=Score.MIDI[k]
	elif abs(midi-root)>6:
		root=54+clampi((midi-48)/12,0,2)*12
		clip=registers[Score.ward(site)*100+root]
	_play(clip,level,pow(2.,(midi-root)/12.))

func festival(half: int,midi: int,wards: int):
	if key_volume==0 or accompaniment.is_empty():return
	var level=[-80.,-19.,-10.,-6.][key_volume]
	# Follow the current note's pitch class in the bass; leave space
	# on the offbeats for the wood block and the upper-octave answer.
	if half%2==0:
		_play(accompaniment[0],level-(3 if half%4==0 else 8),.92 if half%4==0 else 1.14)
		_play(accompaniment[2],level-3,pow(2.,(40+(midi-40)%12-46)/12.))
	else:
		_play(accompaniment[1],level-6,1. if half%4==1 else 1.17)
		if wards>=3 and half%4==3:
			_play(registers[266],level-6,pow(2.,((midi-60)%12+12)%12/12.-.5))

func fire_sound(x: float,rising: bool,fan: bool):
	if launch.is_empty():return
	var side=0 if x<620 else (2 if x>980 else 1)
	var clip=launch[side] if rising else salutes[side]
	sound(clip,(-22. if rising else -16.)-(4. if fan else 0.),randf_range(.92,1.08))

func sound(clip,db: float,speed: float):
	if not fx or voices.is_empty(): return
	var v = voices[voice_index]
	voice_index = (voice_index+1)%voices.size()
	v.stream=clip
	v.volume_db=db
	v.pitch_scale=speed
	v.play()

func note(tone: int,soft=false):
	if notes.is_empty():return
	if time-note_time < (.21 if soft else .098): return
	note_time = time
	sound(notes[tone%10],-20 if soft else -12,1.0)

func fanfare():
	if time-fanfare_time<1.6:return
	fanfare_time=time
	sound(ascent,-12,1.0)

func boom():
	if time-bloom_time>.58:
		sound(fire,-15,randf_range(.78,1.12))
		bloom_time = time
