extends "res://checks/play.gd"
## Actual window input on an isolated save. Optional argument 2 is a
## read-only copy of a 1.0 save (five wards and 11M spendable lamp lights).
const Score=preload("res://scripts/score.gd")
class MusicSession extends "res://scripts/game.gd":
	func save_name() -> String:
		return "user://qa_lantern_orchestra.dat"
	func legacy_name() -> String:
		return "user://qa_lantern_10copy.dat"

var sounded=[]
var capture
var original_hash=""

func _initialize():
	var args=OS.get_cmdline_user_args()
	if not args.is_empty():
		pictures=args[0]
		DirAccess.make_dir_recursive_absolute(pictures)
	boot.call_deferred()

func center_of(id: String) -> Vector2:
	for item in game.ui.buttons:
		if item[1]==id:return item[0].get_center()
	check(false,"missing "+id)
	return Vector2.ZERO

func source():
	var args=OS.get_cmdline_user_args()
	for path in [game.save_name(),game.save_name()+".bak",game.legacy_name()]:
		if FileAccess.file_exists(path):DirAccess.remove_absolute(path)
	if args.size()>1:
		check(DirAccess.copy_absolute(args[1],game.legacy_name())==OK,"read-only test copy")
		original_hash=FileAccess.get_sha256(game.legacy_name())
		return
	# Synthetic stand-in for public reproduction without a private save.
	var sim=game.g
	for i in 3:sim.visit(i)
	sim.cash=40000000.
	sim.total=40000000.
	sim.tick(.01)
	sim.levels=[17,17,17]
	var f=FileAccess.open(game.save_name(),FileAccess.WRITE)
	f.store_var({"city":sim.state(),"started":true})
	f.close()

func capture_mix():
	if game.music.keys.is_empty():return
	capture=AudioEffectCapture.new()
	capture.buffer_length=14.
	AudioServer.add_bus_effect(0,capture)
	AudioServer.set_bus_mute(0,true)

func save_mix():
	if capture==null:return
	var buffer=capture.get_buffer(capture.get_frames_available())
	var peak=0.
	var bytes=PackedByteArray()
	bytes.resize(buffer.size()*4)
	for n in buffer.size():
		for c in 2:
			var sample=buffer[n][c]
			peak=maxf(peak,absf(sample))
			bytes.encode_s16(n*4+c*2,clampi(roundi(sample*32767),-32767,32767))
	print("preview mix ",AudioServer.get_driver_name()," samples=",buffer.size()," peak=",peak)
	check(peak>.025 and peak<1.,"actual mixed voices")
	if pictures!="":
		var file=AudioStreamWAV.new()
		file.format=AudioStreamWAV.FORMAT_16_BITS
		file.stereo=true
		file.mix_rate=int(AudioServer.get_mix_rate())
		file.data=bytes
		file.save_to_wav(pictures.path_join("preview.wav"))
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	capture=null

func boot():
	game=MusicSession.new()
	source()
	root.add_child(game)
	g=game.g
	capture_mix()
	await create_timer(.75).timeout
	check(game.has_save and g.districts==5 and g.cash>=11000000.,"5-ward test save")
	if original_hash!="":check(game.migrating,"legacy file selected")
	await snap("a-title")
	press(KEY_ENTER)
	await create_timer(.63).timeout
	report("import")
	if original_hash!="":
		check(FileAccess.get_sha256(game.legacy_name())==original_hash,"old file unchanged")
		check(FileAccess.file_exists(game.save_name()) and not game.migrating,"new file")
	await snap("b-old")
	press(KEY_R)
	await create_timer(.52).timeout
	await snap("c-score")
	check(game.page=="studio","open music")
	var stored=g.state()
	await choose("speed:3")
	await choose("clear")
	await choose("apply")
	check(game.page=="studio" and g.state()==stored,"short draft rejected")
	await choose("join")
	check(game.studio.paths[0].size()==18 and game.studio.speeds[0]==1,"join and speed lock")
	press(KEY_ESCAPE)
	check(g.state()==stored,"discard draft")
	press(KEY_B)
	await choose("lot:0")
	await choose("design:1")
	await snap("d-preview")
	press(KEY_ESCAPE)
	check(g.state()==stored and game.city.preview_slot<0,"cancel build")
	for slot in 10:
		if slot==0:
			press(KEY_R)
			await choose("vacant:0")
		else:
			press(KEY_B)
			await choose("lot:"+str(slot))
		var before=g.cash
		var kind=slot%3
		await choose("design:"+str(kind))
		if slot==9:await snap("e-plots")
		await choose("place")
		check(game.page=="" and g.lots[slot]==kind and is_equal_approx(before-g.cash,Score.BUILD_COST[slot/2]),"paid hall "+str(slot))
		check(g.route.has(Score.hall(slot,kind)),"automatic lead link")
		await process_frame
		await process_frame
		check(game.city.halls[slot].visible,"model visible")
	press(KEY_B)
	await choose("lot:0")
	await choose("design:2")
	var before_rebuild=g.cash
	press(KEY_ENTER)
	check(g.cash==before_rebuild and g.route.has(17) and not g.route.has(15),"rebuild linked hall")
	await create_timer(.4).timeout
	await choose("site:17")
	check(game.focus==0 and g.prev==2,"manual new building")
	await snap("f-town")
	press(KEY_TAB)
	await snap("g-city")
	press(KEY_V)
	await create_timer(.14).timeout
	check(not game.city.halls[0].visible,"old city view")
	press(KEY_TAB)
	press(KEY_J)
	await choose("tune:1")
	await choose("tune:3")
	await choose("close")
	press(KEY_R)
	var s=game.studio
	var balance=g.cash
	for d in 2:
		await choose("hire")
		await choose("license")
		balance-=Score.FEES[d+1]+Score.TEMPO_FEES[d]
		check(g.cash==balance and s.paths.size()==d+2 and g.tempo_rank==d+1,"dragon and speed paid once")
	await choose("clear")
	await process_frame
	await process_frame
	var hand=[0,4,11,17,29]
	button(center_of("pad:0"),true)
	for i in hand.slice(1):drag(center_of("pad:"+str(i)))
	button(center_of("pad:29"),false)
	check(s.paths[2]==hand,"pad drag")
	await process_frame
	await process_frame
	button(center_of("bar:0"),true)
	drag(center_of("bar:2"))
	button(center_of("bar:2"),false)
	check(s.paths[2]==[4,11,0,17,29],"drag reorder")
	await choose("bar:2")
	check(not s.paths[2].has(0),"remove")
	await choose("undo")
	check(s.paths[2].has(0),"undo")
	await choose("seven")
	await choose("join")
	for d in 3:
		await choose("dragon:"+str(d))
		await choose("speed:"+str([3,1,0][d]))
		check(s.paths[d].size()==38,"all 38 stations")
	await snap("h-studio")
	stored=g.state()
	await create_timer(.66).timeout
	if capture!=null:capture.clear_buffer()
	press(KEY_SPACE)
	await create_timer(1.15).timeout
	check(s.listening and g.state()==stored,"preview no credit")
	await snap("i-listen")
	await create_timer(7.6).timeout
	save_mix()
	press(KEY_SPACE)
	check(not s.listening and g.state()==stored,"preview ended")
	var prediction=s.projected
	press(KEY_ENTER)
	check(game.page=="" and g.tempos.slice(0,3)==[3,1,0] and g.routes()==s.paths,"applied")
	check(g.auto_per_sec()==prediction and g.music_grade==s.grade,"live income and score match editor")
	print("saved lengths=38/38/38 tempos=",g.tempos," score=",g.music_grade.total," factor=",g.music_factor()," per sec=",prediction)
	g.sounded.connect(func(d,site):sounded.append([d,site]))
	await create_timer(2.63).timeout
	await snap("j-concert")
	press(KEY_TAB)
	await create_timer(.81).timeout
	await snap("k-dragons")
	press(KEY_M)
	check(game.photo and not game.show_concert,"clean city toggle")
	await snap("l-sky")
	press(KEY_M)
	press(KEY_TAB)
	await create_timer(10.55).timeout
	var first=[]
	for n in sounded:
		if n[0]==0:first.append(n[1])
	check(first.slice(0,38)==g.route and g.score_extra>0,"lead actually struck 38 notes")
	print("real arrivals=",sounded.size()," first circuit=",first.slice(0,38)," score extra=",roundi(g.score_extra))
	await choose("pause")
	await choose("title")
	var done=g.state()
	game.queue_free()
	await process_frame
	await process_frame
	game=MusicSession.new()
	root.add_child(game)
	check(game.has_save and not game.migrating and game.g.state()==done,"saved and loaded all")
	if original_hash!="":check(FileAccess.get_sha256(game.legacy_name())==original_hash,"legacy stays untouched")
	if passed:print("PASS build, edit, preview, concert, reload")
	game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
