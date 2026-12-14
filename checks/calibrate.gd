extends SceneTree
const Town = preload("res://scripts/town.gd")

func compare_pacts(g) -> void:
	# From a single earned fifth-ward save, replay the same 60s without touching
	# anything. This isolates the impact of the four selected pacts.
	var s = g.state()
	for picks in [[0,0,0,0],[1,1,0,1],[1,1,1,1]]:
		var h = Town.new()
		assert(h.load_state(s))
		for k in 4:h.tune(k,picks[k])
		var start=h.total
		for n in 600:h.tick(.1)
		print("same 60s idle pacts=",picks," gained=",roundi(h.total-start)," start_levels=",s.levels," route=",s.route," homes=",s.visits)
	assert(g.state()==s)

func trial(kind: int, seed_value: int, gap: float) -> void:
	var g = Town.new()
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_value
	var target_times = []
	var purchase = 0.0
	var step = 0.0
	var acts = 0
	var period = 0.1
	var step_time = 0.0
	var compared = false
	# The single-button run earns no fairs or dragon income.
	var limit=7.*86400. if kind==2 else 86400.
	while g.play_time < limit and not g.ready_for_final():
		g.tick(period)
		if kind==0 and seed_value==731 and not compared and g.saved_lights()==5 and g.feast<=0:
			compare_pacts(g)
			compared=true
		if g.districts>target_times.size()+1:
			target_times.append(int(g.play_time))
		if g.play_time>=step:
			var who = acts%3
			var area = 0
			if kind==1:
				who = rng.randi_range(0,2)
				area = rng.randi_range(0,g.districts-1)
			elif kind==2:
				who = 0
			elif kind==3:
				who = rng.randi_range(0,2) if g.play_time<45.0 else acts%3
				area = rng.randi_range(0,g.districts-1)
			elif kind==4:
				who = acts%3
			elif g.districts>=3:
				if not g.has_note(0,1):
					g.tune(0,1)
				if kind==5:
					g.tune(1,1)
					g.tune(3,1)
				area = g.districts-3+who
				if who==0 and not g.record and g.current_route()[0]!=area*3:
					g.record_next()
			if not (kind==5 and g.districts>=3 and not g.record):
				g.visit(area*3+who)
			acts+=1
			step = g.play_time+gap*rng.randf_range(0.7,1.3)
			if acts%24 == 0:
				step += 4.3
		if g.play_time>=purchase:
			purchase = g.play_time+1.5
			var k = g.levels.find(g.levels.min())
			if kind==1 or (kind==3 and g.play_time<90):
				k = rng.randi_range(0,2)
			g.improve(k)
			if kind!=1 or rng.randf()<0.24:
				g.burst()
		if g.total<g.GOALS[5]*0.9:
			step_time = g.play_time
	print("mode=",kind," gap=",gap," seed=",seed_value," wards=",target_times," reached=",int(g.play_time),"s 90%=",int(step_time)," total=",g.pretty(g.total)," levels=",g.levels," fairs=",g.fairs," auto=",g.auto_count," homes=",g.visits," gifts=",g.pretty(g.gift_total))
	assert(g.ready_for_final())
	if kind==0 and seed_value==731:
		assert(compared and g.gift_total>0.0)
	g.start_final()
	assert(not g.wish(2))
	for i in g.FINALE_ORDER:
		assert(g.wish(i))
	assert(g.won)
	var route = g.route.duplicate()
	assert(g.next_year() and g.year==2 and g.route==route and g.total==0.0)

func _initialize() -> void:
	var g = Town.new()
	var h = Town.new()
	g.cash = 30.0
	g.total = 30.0
	g.lit = 1
	assert(h.load_state(g.state()))
	assert(h.improve(0))
	assert(not h.improve(0))
	for sample in [g,h]:
		var t = 0.0
		while sample.total<630:
			sample.tick(0.25)
			sample.visit(0)
			t+=0.25
		print("fixed +600 target, 4 taps/s, lv ",sample.levels[0],": ",t," s")
	assert(h.play_time<g.play_time)
	assert(g.visit(1) and g.visit(2) and g.route==[0,1,2] and g.fairs==1)
	g.tick(6.0)
	assert(g.combo==0 and g.auto_total>0)
	g.levels[0] = g.LIMIT
	g.cash=1.0e15
	assert(not g.improve(0) and g.cash==1.0e15)
	for k in [0,1,3,4,5,2]:
		trial(k, 731, 0.95)
	trial(0,831,0.4)
	trial(1,831,0.95)
	quit()
