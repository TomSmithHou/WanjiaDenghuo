extends "res://checks/orchestra.gd"
## Test cues and sound using the real viewport. The fixture represents a
## wealthy 1.1 town with three identical three-note parts and ten buildings.
class TenSession extends "res://scripts/game.gd":
	func save_name() -> String:
		return "user://qa_lantern_ten.dat"
	func legacy_name() -> String:
		return "user://qa_lantern_v11copy.dat"

func setup():
	for file in [game.save_name(),game.save_name()+".bak",game.legacy_name(),game.legacy_name()+".bak"]:
		if FileAccess.file_exists(file):DirAccess.remove_absolute(file)

func fixture():
	var h=game.g
	for i in 3:h.visit(i)
	h.cash=4.0e9
	h.total=h.cash
	h.tick(.01)
	h.visits=h.NEED.duplicate()
	h.levels=[19,19,19]
	for slot in 10:check(h.build(slot,slot%2,false),"prepare plot")
	h.joy=h.joy_goal()
	var city=h.state()
	city.version=2
	city.other_routes=[[0,1,2],[0,1,2]]
	city.tempos=[1,1,1]
	for field in ["enabled","cues","pitches"]:city.erase(field)
	var file=FileAccess.open(game.legacy_name(),FileAccess.WRITE)
	file.store_var({"city":city,"started":true})
	file.close()

func boot():
	var args=OS.get_cmdline_user_args()
	if args.size()>1:
		game=TenSession.new()
		setup()
		check(DirAccess.copy_absolute(args[1],game.legacy_name())==OK,"copy 1.1")
		var hash=FileAccess.get_sha256(game.legacy_name())
		var f=FileAccess.open(game.legacy_name(),FileAccess.READ)
		var prior=f.get_var().city
		f.close()
		root.add_child(game)
		await create_timer(.48).timeout
		g=game.g
		check(prior.version==2 and game.migrating and g.cash==prior.cash and g.lots==prior.lots,"1.1 actual save in title")
		check(g.tempos.slice(0,3)==prior.tempos and g.routes()==[prior.route]+prior.other_routes,"old score")
		check(g.pitches==Score.MIDI and g.music_clock==prior.music_clock,"old pitch and beat")
		press(KEY_ENTER)
		await create_timer(.6).timeout
		check(FileAccess.get_sha256(game.legacy_name())==hash and FileAccess.file_exists(game.save_name()),"v2 unchanged")
		print("PASS 1.1 real copy: previous routes, tempos, pitch, phase, purse, plots and separate save")
		game.queue_free()
		await process_frame
		await process_frame
	game=TenSession.new()
	setup()
	fixture()
	root.add_child(game)
	g=game.g
	var s=game.studio
	AudioServer.set_bus_mute(0,true)
	await create_timer(.59).timeout
	press(KEY_ENTER)
	await create_timer(.7).timeout
	check(g.active_count==1 and g.voices[0]==[0,1,2] and g.shadow[2]==0,"three coincident parts")
	press(KEY_R)
	var before=g.state()
	await choose("dragon:2")
	await snap("01-overlap")
	await choose("cue:1")
	check(s.cues[2]==1 and s.count==2,"one sixth beat breaks overlap")
	await choose("cue:6")
	await choose("rest")
	check(s.cues[2]==7 and s.count==1 and not s.enabled[2],"rest keeps cue")
	await choose("dragon:1")
	await choose("rest")
	await choose("dragon:0")
	await choose("rest")
	check(s.enabled[0] and s.count==1,"last active protected")
	await choose("undo")
	check(s.enabled[1] and not s.enabled[2] and s.count==1,"undo rest")
	press(KEY_ESCAPE)
	check(g.state()==before,"escape preserved timing and score")
	press(KEY_R)
	await choose("dragon:2")
	await choose("cue:1")
	await choose("dragon:0")
	await choose("rest")
	press(KEY_ENTER)
	check(not g.enabled[0] and g.cues[2]==1 and g.active_count==2 and g.lead_player()==1,"save cues and rest")
	var saved=g.state()
	game.queue_free()
	await process_frame
	await process_frame
	game=TenSession.new()
	root.add_child(game)
	g=game.g
	s=game.studio
	check(g.state()==saved and g.active_count==2,"reload cue and rest")
	capture_mix()
	press(KEY_ENTER)
	await create_timer(.74).timeout
	press(KEY_R)
	await choose("rest")
	await choose("stagger")
	check(s.count==3 and s.cues.slice(0,3)==[0,3,6],"three spaced entries")
	await choose("seven")
	button(center_of("pad:40"),true,MOUSE_BUTTON_RIGHT)
	button(center_of("pad:40"),false,MOUSE_BUTTON_RIGHT)
	check(s.tuning==40,"right click bridge")
	await choose("sample:85")
	await snap("02-tune")
	press(KEY_ESCAPE)
	check(s.tuning<0 and s.pitches[40]==50,"cancel audition")
	await choose("tuner")
	await choose("pad:30")
	await choose("sample:68")
	await choose("accept")
	check(s.pitches[30]==68,"semitone")
	await choose("undo")
	check(s.pitches[30]==67,"undo tuning")
	await choose("tuner")
	await choose("pad:12")
	await choose("sample:51")
	press(KEY_ENTER)
	press(KEY_ENTER)
	check(g.pitches[12]==51 and g.active_count==3,"save tuned note")
	print("PASS duplicate badge, cue +1/6, +1, rest, last guard, undo, cancel, save, return, stagger, tuner")
	await create_timer(.48).timeout
	if capture!=null:capture.clear_buffer()
	for n in 3:
		await choose("bridge:"+str(40+n))
		await create_timer(.92).timeout
	if capture!=null:
		for v in game.music.sustain:check(v.playing,"held note overlap")
	await snap("03-reeds")
	await create_timer(3.8).timeout
	if pictures!="" and capture!=null:
		save_mix()
		DirAccess.rename_absolute(pictures.path_join("preview.wav"),pictures.path_join("bridges.wav"))
		capture_mix()
	press(KEY_J)
	await choose("tune:3")
	await choose("close")
	press(KEY_R)
	var balance=g.cash
	for n in range(3,10):
		await choose("hire")
		balance-=Score.FEES[n]
		check(g.cash==balance and s.paths.size()==n+1,"pay once "+str(n))
	await choose("license")
	await choose("license")
	await choose("seven")
	await choose("stagger")
	await choose("join")
	await choose("dragon:9")
	check(s.count==10 and s.cues[9]==27,"ten entries")
	for row in s.paths:check(row.size()==38 and row.has(40) and row.has(41) and row.has(42),"complete town")
	await snap("04-ten")
	var frozen=g.state()
	press(KEY_SPACE)
	await create_timer(1.44).timeout
	await snap("05-wait")
	check(s.listening and s.cursor<s.cues[9] and g.state()==frozen,"last still waiting, no income")
	await create_timer(2.2).timeout
	check(s.cursor>=s.cues[9] and g.state()==frozen,"last entered")
	press(KEY_SPACE)
	var prediction=s.projected
	var hits=[]
	var salutes=[]
	var counter=[]
	g.sounded.connect(func(d,i):hits.append([d,i,g.music_clock]))
	g.rocket.connect(func(w,fan):salutes.append([w,fan]))
	g.backing.connect(func(half,midi):counter.append([half,midi]))
	press(KEY_ENTER)
	check(g.active_count==10 and g.auto_per_sec()==prediction,"live estimated rate")
	await create_timer(3.35).timeout
	await snap("06-live")
	var seen={}
	for hit in hits:
		if seen.has(hit[0]):continue
		seen[hit[0]]=true
		check(hit[1]==g.voices[hit[0]][0] and hit[2]>=g.cues[hit[0]] and hit[2]<g.cues[hit[0]]+1.15,"actual launch clock")
	check(seen.size()==10,"ten real entries")
	print("PASS actual ten entries, cues=",g.cues," active=",g.active_count," score=",g.music_grade.total," per sec=",prediction)
	press(KEY_TAB)
	await snap("07-parade")
	if capture!=null:capture.clear_buffer()
	press(KEY_SPACE)
	check(g.feast>0 and game.photo,"fireworks from photo")
	while g.feast>9.55:await process_frame
	await snap("08-salute")
	while g.feast>.28:await process_frame
	await snap("09-fan")
	await create_timer(.86).timeout
	check(salutes.size()==40 and counter.size()>32,"five ward show and last ten")
	print("PASS 5 wards + ten-colour finale: rockets=",salutes.size()," backing half beats=",counter.size()," actual arrivals=",hits.size())
	save_mix()
	press(KEY_TAB)
	press(KEY_ESCAPE)
	await choose("title")
	var final_state=g.state()
	game.queue_free()
	await process_frame
	await process_frame
	game=TenSession.new()
	root.add_child(game)
	check(game.g.state()==final_state and game.g.active_count==10,"final ten read back")
	if passed:print("PASS ten dragons, delayed starts, overlap, rests, tuning, sustained bridges, fireworks, reload")
	game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
