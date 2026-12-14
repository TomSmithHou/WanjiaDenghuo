extends SceneTree
## Deterministic counterfactuals; no save is read or written.
const Town=preload("res://scripts/town.gd")
const Score=Town.Score
var notes=[]

func _initialize():
	var g=Town.new()
	for k in 3:g.visit(k)
	var low=g.state()
	assert(g.music_grade.variety>0 and g.music_grade.variety<Score.analyze([Score.AIRS[4]],[1]).variety)
	assert(not g.build(0,0,true) and not g.build(2,1,true))
	assert(not g.buy_tempo() and not g.hire())
	assert(not g.arrange([[0,1,2]],Score.defaults(3),g.cues,g.enabled,g.pitches))
	assert(not g.arrange([[0,1,1]],g.tempos,g.cues,g.enabled,g.pitches))
	assert(not g.arrange([[2,1,3]],g.tempos,g.cues,g.enabled,g.pitches))
	assert(not g.arrange([[0,1,2]],g.tempos,g.cues,Score.defaults(false),g.pitches))
	assert(not g.arrange([[0,1,2]],g.tempos,Score.defaults(73),g.enabled,g.pitches))
	assert(g.state()==low)
	# Preserve the 1.0 economy and partially completed lap on migration.
	var old=low.duplicate(true)
	for field in ["tempos","other_routes","tempo_rank","score_extra","music_clock","best_score","lots"]:old.erase(field)
	old.merge({"dragon_step":2,"dragon_left":.825})
	old.version=1
	assert(g.load_state(old))
	g.sounded.connect(func(d,site):notes.append([d,site]))
	g.tick(.64)
	assert(notes.is_empty())
	g.tick(.02)
	assert(notes==[[0,2]] and g.auto_count==1)
	print("PASS old save, incomplete lap, locked sites / tempo, insufficient cash")

	# Fixed lab balance to isolate the effects of building and arranging.
	g.cash=40000000.
	g.total=g.cash
	g.tick(.01)
	g.levels=[14,14,14]
	g.visits=Town.NEED.duplicate()
	assert(g.arrange([Score.air(5,0,g.lots)],g.tempos,g.cues,g.enabled,g.pitches))
	var balance=g.cash
	for j in 10:
		balance-=g.build_fee(j)
		assert(g.build(j,j%2,true) and g.cash==balance)
		assert(not g.build(j,j%2,true) and g.cash==balance)
	assert(g.route.size()==38 and g.site_total()==38)
	assert(not g.build(1,0,true))
	assert(g.build(1,2,false) and g.route.has(17) and not g.route.has(16) and g.cash==balance)
	for i in 2:
		balance-=Score.FEES[i+1]+Score.TEMPO_FEES[i]
		assert(g.hire() and g.buy_tempo() and g.cash==balance)
	assert(not g.buy_tempo() and g.cash==balance)
	assert(g.arrange(g.routes(),g.tempos,g.cues,g.enabled,Score.complete(g.lots,5,g.pitches)))
	var all={}
	for w in 5:
		var one={}
		for key in g.route:
			if Score.ward(key)==w and key<40:
				all[g.pitches[key]]=true
				one[(g.pitches[key]-50)%12]=true
		for interval in Score.SCALE:assert(one.has(interval))
	assert(all.size()==21)
	var paths=Score.round_song(5,3,g.lots,g.pitches,g.tempos,g.cues)
	for d in 3:
		assert(Score.playable(paths[d],5,g.lots) and paths[d].size()==38)
	var speeds=[0,2,3]+Score.defaults().slice(3)
	assert(g.arrange(paths,speeds,g.cues,g.enabled,g.pitches))
	notes.clear()
	var baseline=g.state()
	for i in 989:g.tick(.1)
	var ref=Town.new()
	assert(ref.load_state(baseline))
	var other=[]
	ref.sounded.connect(func(d,site):other.append([d,site]))
	for i in 5934:ref.tick(1./60.)
	assert(other==notes)
	for d in 3:
		var row=[]
		for note in notes:
			if note[0]==d:row.append(note[1])
		assert(row.slice(0,38)==paths[d])
		print("98.9s speed=",Score.SPEED[g.tempos[d]]," strikes=",row.size()," first loop=",row.slice(0,38))
	var after=Town.new()
	assert(after.load_state(g.state()) and after.state()==g.state())
	assert(after.music_grade==g.music_grade)
	var broken=g.state()
	broken.lots[1]=-1
	assert(not after.load_state(broken))
	print("PASS 38 stops, 21 pitches, rebuild, round-trip, 10 Hz and 60 Hz struck identical keys")
	var shifted=paths[0].slice(1)+paths[0].slice(0,1)
	var twice=paths[0].slice(2)+paths[0].slice(0,2)
	var outputs=[]
	for test in [[paths[0],shifted,twice],paths]:
		var compare=Town.new()
		assert(compare.load_state(baseline))
		assert(compare.arrange(test,Score.defaults(),compare.cues,compare.enabled,compare.pitches))
		assert(compare.active_count==3)
		var per_sec=compare.auto_per_sec()
		var starting=compare.auto_total
		for i in 988:compare.tick(.1)
		var gain=compare.auto_total-starting
		assert(is_equal_approx(gain,per_sec*98.8))
		print("same 98.8s, same 3x38 keys, same speed: score=",compare.music_grade.total," harmony=",compare.music_grade.harmony,
			" factor=",compare.music_factor()," earned=",roundi(gain)," predicted/s=",per_sec)
		outputs.append(gain)
	assert(outputs[1]>outputs[0])
	ten_dragon_test(baseline)
	salutes()
	g.total=Town.GOALS[5]
	g.start_final()
	for w in Town.FINALE_ORDER:assert(g.wish(w))
	assert(g.next_year() and g.lots==baseline.lots and g.tempos==speeds and g.tempo_rank==2 and g.routes()==paths)
	for path in g.playing:
		for site in path:assert(Score.ward(site)==0)
	g.tick(3.5)
	assert(g.total>0. and g.touched==0)
	print("PASS year rollover + closed ward fallback. Relative gain ",outputs[1]/outputs[0])
	quit()

func ten_dragon_test(baseline):
	var g=Town.new()
	assert(g.load_state(baseline))
	g.cash=4.0e9
	for d in range(3,10):
		var before=g.cash
		assert(g.hire() and g.cash==before-Score.FEES[d])
	assert(not g.hire() and g.routes().size()==10)
	var paths=[]
	for d in 10:paths.append(g.route.duplicate())
	var flags=Score.defaults(true)
	var cues=Score.defaults(0)
	var speeds=Score.defaults()
	var money=[]
	for run in 3:
		# 10 coincident parts, 1 part with 9 resting, then 10 rotated
		# delayed copies that catch exactly the same station on every beat.
		if run==1:
			flags.fill(false)
			flags[0]=true
		if run==2:
			flags.fill(true)
			for i in 10:
				paths[i]=g.route.slice(i)+g.route.slice(0,i)
				cues[i]=i*6
		assert(g.arrange(paths,speeds,cues,flags,g.pitches))
		assert(g.active_count==1 and g.lead_player()==0)
		var earned=g.auto_total
		var hit=[]
		var keeper=func(d,site):hit.append([d,site])
		g.sounded.connect(keeper)
		for i in 494:g.tick(.1)
		g.sounded.disconnect(keeper)
		assert(hit.size()==38 and hit[0][0]==0)
		money.append(roundi(g.auto_total-earned))
	assert(money[0]==money[1] and money[1]==money[2])
	print("PASS 49.4s unison / one + nine resting / rotated copies, actual tour credit=",money)
	var short=[]
	for d in 10:short.append([0,1,2])
	var spread=Score.stagger(short,speeds,cues,flags)
	assert(Score.cast(short,speeds,spread,flags).count==10)
	var fallback=[[0,1,2],Score.heard([0,1,2,3,4,5],1)]
	assert(Score.cast(fallback,speeds,Score.defaults(0),flags).count==1)
	print("PASS short-loop anti-overlap, 10 starts in sixths=",spread)
	cues[1]+=1
	assert(g.arrange(paths,speeds,cues,flags,g.pitches) and g.active_count==2)
	assert(Score.arrivals(g.voices,speeds,6,cues).size()==1)
	assert(Score.arrivals(g.voices,speeds,7,cues)==[[1,0,paths[1][0]]])
	flags[0]=false
	assert(g.arrange(paths,speeds,cues,flags,g.pitches) and g.shadow[3]==2)
	var pitched=g.pitches.duplicate()
	pitched[40]=85
	pitched[1]=51
	var ensemble=Score.round_song(5,10,g.lots,pitched,speeds,Score.CUES)
	flags.fill(true)
	assert(g.arrange(ensemble,speeds,Score.CUES,flags,pitched) and g.active_count==10)
	var events=[]
	g.rocket.connect(func(w,d):events.append([w,d]))
	g.joy=g.joy_goal()
	assert(g.burst())
	for i in 121:g.tick(.1)
	assert(events.size()==40)
	print("PASS 10 distinct dragons, 3 long bridge notes, changed pitch and 30+10 fireworks; score=",g.music_grade.total)
	flags[2]=false
	assert(g.arrange(ensemble,speeds,cues,flags,pitched))
	var h=Town.new()
	assert(h.load_state(g.state()) and h.state()==g.state())
	h.total=Town.GOALS[5]
	h.start_final()
	for w in Town.FINALE_ORDER:assert(h.wish(w))
	assert(h.next_year() and h.enabled==flags and h.cues==cues and h.pitches==pitched and h.routes()==ensemble)
	assert(h.playing[0]!=h.route)
	h.total=Town.GOALS[4]
	h.tick(.1)
	assert(h.playing==ensemble)
	print("PASS tenth part, rests, cue and tuning persistence; restored all five wards")

func salutes():
	var counts=[]
	for w in range(1,6):
		var h=Town.new()
		h.total=Town.GOALS[w-1]
		h.tick(.1)
		for i in 3:h.visit(i)
		h.joy=h.joy_goal()
		var fires=[]
		var drums=[]
		h.rocket.connect(func(ward,k):fires.append(ward))
		h.backing.connect(func(beat,m):drums.append([beat,m]))
		assert(h.burst())
		for i in 121:h.tick(.1)
		assert(not drums.is_empty())
		for i in w:assert(fires.count(i)==(6 if w==5 else 4))
		counts.append(fires.size())
	print("PASS one to five wards, firework launches=",counts)
