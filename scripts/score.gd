extends RefCounted
## A location is a physical key. The sound bank, roll and judges use these
## same keys. One beat = six pulses, so even triplets stay on the grid.
const MIDI = [62,66,69, 59,64,71, 57,74,76, 52,54,78, 50,81,83,
	57,71,64, 54,74,69, 59,71,66, 57,74,62, 59,76,69,
	67,73,55,61,67,73,55,61,79,85, 50,57,66]
# Existing 1.1 keys retain their IDs. Each new building also hangs a
# separately playable eave bell (30..39), addressed by its plot.
const SCALE = [0,2,4,5,7,9,11]
const LABELS = ["宫","升宫","商","升商","角","清角","变徵","徵","升徵","羽","升羽","变宫"]
const NUMBERS = ["1","#1","2","#2","3","4","#4","5","#5","6","#6","7"]
const SEVEN = [
	[62,66,69,64,71,67,73], [59,64,69,62,66,55,61],
	[57,74,76,66,71,67,73], [52,54,69,62,59,55,61],
	[50,81,83,76,78,79,85]]
const TIMBRE = ["琵琶","竹笛","古筝","木琴","编钟"]
const HALLS = ["听雨亭","摘星楼","花鼓台"]
const BUILD_COST = [360.,2600.,24000.,320000.,4700000.]
const NAMES = ["金鳞","碧波","绯云","霜华","青岚","赤霄","紫电","春柳","琥珀","天和"]
const COLORS = [Color("ffce76"),Color("70efd8"),Color("ffa0c9"),Color("c9e7ff"),Color("74c5ff"),
	Color("ff8365"),Color("c1a4ff"),Color("b7ea81"),Color("ffa947"),Color("fffad8")]
const FEES = [0.,2200.,68000.,360000.,1800000.,7800000.,32000000.,120000000.,480000000.,1880000000.]
const TEMPO_FEES = [880.0,32000.0]
const SPEED = [0.5,1.0,1.5,2.0]
const GAP = [12,6,4,3]
const RANK = [1,0,1,2]
const BEAT = 6
const MAX_KEYS = 38
const BELLS = 30
const BRIDGE = 40
const BRIDGES = ["归舟桥","流霞桥","望月桥"]
const REEDS = ["笙","箫","胡琴"]
const BANK = [1,2,4]
const REED_ROOTS = [52,58,64,70,76,82]
const MAX_CUE = 12*BEAT
const CUES = [0,0,0,3,3,3,0,0,3,3]

static func reed_root(midi: int) -> int:
	return REED_ROOTS[(midi-50)/6]

static func hold_seconds(midi: int) -> float:
	return 4.8*pow(2.,(reed_root(midi)-midi)/12.)

static func tone(midi: int,compact=false) -> String:
	var offset=midi-50
	if compact:return NUMBERS[offset%12]
	return ["低","","高"][offset/12]+LABELS[offset%12]

static func title(site: int) -> String:
	if site>=BRIDGE:return BRIDGES[site-BRIDGE]
	if site>=BELLS:return "西铃" if site%2==0 else "东铃"
	return ["灯坊","渡口","戏台"][site%3] if site<15 else HALLS[site%3]

static func instrument(site: int) -> String:
	if site>=BRIDGE:return REEDS[site-BRIDGE]
	return TIMBRE[ward(site)]+("铃" if site>=BELLS else "")

static func complete(lots: Array,wards: int,pitches: Array) -> Array:
	var out=pitches.duplicate()
	for w in wards:
		for role in 3:out[w*3+role]=SEVEN[w][role]
		for side in 2:
			var slot=w*2+side
			out[BELLS+slot]=SEVEN[w][5+side]
			if lots[slot]>=0:out[hall(slot,lots[slot])]=SEVEN[w][3+side]
	return out

static func valid_tuning(pitches: Array) -> bool:
	if pitches.size()!=MIDI.size():return false
	for m in pitches:
		if not m is int or m<50 or m>85:return false
	return true

static func defaults(value=1) -> Array:
	var result=[]
	result.resize(NAMES.size())
	result.fill(value)
	return result

static func cue_text(pulses: int) -> String:
	if pulses==0:return "即刻"
	var whole=str(pulses/BEAT) if pulses>=BEAT else ""
	var part=["","1/6","1/3","1/2","2/3","5/6"][pulses%BEAT]
	return whole+(" 又 " if whole!="" and part!="" else "")+part+" 拍"

static func position(clock: float,speed: int,cue: int) -> float:
	return (clock-cue)/GAP[speed]

# An inherited score can temporarily repeat the same three stops while its
# wards are closed. Compare the smallest repeating section of the actual path.
static func period_row(row: Array) -> Array:
	for length in range(1,row.size()/2+1):
		if row.size()%length!=0 or row[length]!=row[0]:continue
		var repeats=true
		for i in range(length,row.size()):
			if row[i]!=row[i%length]:
				repeats=false
				break
		if repeats:return row.slice(0,length)
	return row

# Use the route as seen at pulse zero, not its written first note. A delayed,
# rotated copy can be the same physical dragon. Keep the earliest arrival.
static func cast(paths: Array,speeds: Array,cues: Array,enabled: Array) -> Dictionary:
	var voices=paths.duplicate()
	var shadow=defaults(-1)
	var leaders={}
	var signatures=[]
	for d in paths.size():
		var row=paths[d]
		signatures.append([])
		if not enabled[d] or row.is_empty():
			voices[d]=[]
			continue
		row=period_row(row)
		var gap: int=GAP[speeds[d]]
		var shift=posmod(-int(cues[d]/gap),row.size())
		var sig=[gap,cues[d]%gap]+row.slice(shift)+row.slice(0,shift)
		signatures[d]=sig
		if not leaders.has(sig) or cues[d]<cues[leaders[sig]]:leaders[sig]=d
	for d in paths.size():
		if voices[d].is_empty():continue
		var first=leaders[signatures[d]]
		if first!=d:
			shadow[d]=first
			voices[d]=[]
	return {"voices":voices,"shadow":shadow,"count":leaders.size()}

# Aim for half-beat spacing. Search in sixths when this would fold a later
# part back onto an earlier one (short loops and fast tempos in particular).
static func stagger(paths: Array,speeds: Array,cues: Array,enabled: Array) -> Array:
	var starts=cues.duplicate()
	var next=0
	for d in paths.size():
		if not enabled[d]:continue
		starts[d]=next
		for offset in range(next,MAX_CUE+1):
			starts[d]=offset
			var team=cast(paths.slice(0,d+1),speeds,starts,enabled)
			if team.shadow[d]<0:break
			starts[d]=next
		next=mini(MAX_CUE,starts[d]+3)
	return starts

# A returning tune for each stage of town growth. Other players enter at a
# different position in the round. These are just editable starting points.
const AIRS = [
	[0,1,2],
	[0,1,2,5,4,3],
	[0,4,1,2,7,8,5,3,6],
	[0,1,2,7,11,8,5,4,3,6,9,10],
	[0,1,2,7,11,13,14,8,5,4,3,6,10,12,9]
]
const STARTS = [[0,1,2],[0,2,4],[0,3,6],[0,4,8],[0,5,10]]

static func ward(site: int) -> int:
	if site>=BRIDGE:return BANK[site-BRIDGE]
	return (site-BELLS)/2 if site>=BELLS else site%15/3

static func hall(slot: int,kind: int) -> int:
	return 15+slot/2*3+kind

static func available(site: int,wards: int,lots: Array) -> bool:
	if site<0 or site>=MIDI.size() or ward(site)>=wards:return false
	if site<15 or site>=BRIDGE:return true
	if site>=BELLS:return lots[site-BELLS]>=0
	var pos=ward(site)*2
	return lots[pos]==site%3 or lots[pos+1]==site%3

static func weave(motif: Array,site: int,pitches: Array) -> void:
	var best=-1e6
	var at=0
	for i in motif.size():
		var a: int=pitches[motif[i-1]]
		var b: int=pitches[motif[i]]
		var v: int=pitches[site]
		var gain=phrase(absi(a-v))+phrase(absi(b-v))-phrase(absi(a-b))
		if gain>best:
			best=gain
			at=i
	motif.insert(at,site)

static func air(wards: int, player: int,lots: Array,pitches: Array=MIDI) -> Array:
	var motif = AIRS[wards-1].duplicate()
	for slot in wards*2:
		if lots[slot]>=0:
			weave(motif,hall(slot,lots[slot]),pitches)
			weave(motif,BELLS+slot,pitches)
	for i in BRIDGES.size():
		if BANK[i]<wards:weave(motif,BRIDGE+i,pitches)
	var start=roundi(motif.size()*[0.,.333,.667,.1,.4,.8,.2,.6,.5,.9][player])%motif.size()
	if player<3 and motif.size()==wards*3:start=STARTS[wards-1][player]
	return motif.slice(start)+motif.slice(0,start)

# Fit circular entries without changing a single pitch or omitting a stop.
static func round_song(wards: int, count: int,lots: Array,pitches: Array,speeds: Array,cues: Array) -> Array:
	var motif=air(wards,0,lots,pitches)
	var n=motif.size()
	var fit=[]
	for delta in n:
		var sum=0.
		for i in n:sum+=consonance(pitches[motif[i]],pitches[motif[(i+delta)%n]])
		fit.append(sum/n)
	var starts=[]
	var paths=[]
	for d in count:
		var value=-100.
		var best=0
		var gap: int=GAP[speeds[d]]
		for offset in n:
			var quality=0.
			for j in d:
				var together=speeds[d]==speeds[j] and (cues[d]-cues[j])%gap==0
				var shift=int((cues[d]-cues[j])/gap) if together else 0
				var distance=posmod(offset-starts[j]-shift,n)
				quality+=fit[distance]*(1. if together else .17)
				if distance==0:quality-=2. if together else .3
			if quality>value:
				best=offset
				value=quality
		starts.append(best)
		paths.append(motif.slice(best)+motif.slice(0,best))
	return paths

static func playable(path: Array, wards: int,lots: Array) -> bool:
	if path.size()<3 or path.size()>MAX_KEYS:return false
	var used=0
	for site in path:
		if not site is int or not available(site,wards,lots) or used & (1<<site):return false
		used |= 1<<site
	return true

static func heard(path: Array, wards: int) -> Array:
	var playing=[]
	for site in path:
		playing.append(site if ward(site)<wards else site%3)
	return playing

# Called both by the game and the preview. The index is the struck key,
# not the next destination. No elapsed frame can skip a chord.
static func arrivals(paths: Array, speeds: Array, pulse: int,cues: Array) -> Array:
	var chord=[]
	for d in paths.size():
		var gap: int=GAP[speeds[d]]
		var local=pulse-cues[d]
		if local>=0 and local%gap==0 and not paths[d].is_empty():
			var i=(local/gap)%paths[d].size()
			chord.append([d,i,paths[d][i]])
	return chord

static func multiplier(points: int) -> float:
	return 1.0+2.5*pow(points/100.0,4)

static func consonance(a: int,b: int) -> float:
	var dist=absi(a-b)
	if dist==0:return 0.0
	match dist%12:
		0,3,4,5,7,8,9:return 1.0
		2,10:return .28 if dist<12 else .57
		_:return .08

static func phrase(delta: int) -> float:
	if delta==0:return .12
	if delta<=5:return 1.
	if delta==7:return .9
	if delta<=9:return .61
	if delta<=12:return .36
	return .05

# Listen to 76 beats beyond the last cue (even the slowest part finishes).
# Normalise *per transition* and *per chord*; buying more voices or playing
# more notes alone cannot farm a high grade. Recompute only on a score edit.
static func analyze(paths: Array,speeds: Array,pitches: Array=MIDI,cues: Array=CUES,period: float=1.3) -> Dictionary:
	var marks=[]
	var melodic=0.
	var count=0
	var keys={}
	var timbres={}
	var worst=0
	var hint=""
	var players=0
	var last=0
	for d in paths.size():
		var row=paths[d]
		marks.append([])
		if row.is_empty():continue
		players+=1
		last=maxi(last,cues[d])
		for i in row.size():
			var site: int=row[i]
			keys[site]=true
			timbres[ward(site)]=true
			var jump=absi(pitches[site]-pitches[row[i-1]])
			melodic+=phrase(jump)
			count+=1
			marks[d].append(1 if jump>9 else 0)
			if jump>maxi(9,worst):
				worst=jump
				hint="%s第 %d 音跳得远，试着在它前面接一个中音。"%[NAMES[d],i+1]
	var sustain=0.
	var pairs=0.
	var previous=-10
	var cramped=0
	var attacks=0
	var collisions=0
	var tight=0
	var sweet=""
	var rough=""
	var held={}
	for pulse in (MAX_KEYS*2*BEAT+last if players else 0):
		var chord=arrivals(paths,speeds,pulse,cues)
		if chord.is_empty():continue
		# Reeds continue underneath subsequent attacks. Judge their fading
		# tails more softly, and never count an echo as an extra arrival.
		for a in chord:held.erase(a[2])
		for site in held.keys():
			if held[site][0]<=pulse:held.erase(site)
		for a in chord:
			for site in held:
				if a[0]==held[site][1]:continue
				sustain+=.3*consonance(pitches[a[2]],pitches[site])
				pairs+=.3
		for a in chord:
			if a[2]>=BRIDGE:held[a[2]]=[pulse+hold_seconds(pitches[a[2]])*BEAT/period,a[0]]
		attacks+=1
		if pulse-previous<3 and players<=3:cramped+=1
		elif pulse-previous<2 and players>3:cramped+=1
		previous=pulse
		for i in chord.size():
			for j in i:
				var a=chord[j]
				var b=chord[i]
				var quality=consonance(pitches[a[2]],pitches[b[2]])
				sustain+=quality
				pairs+=1
				if quality<.7:
					marks[a[0]][a[1]]=2
					marks[b[0]][b[1]]=2
					if quality==0:collisions+=1
					else:tight+=1
					if rough=="" or (quality==0 and collisions==1):
						rough="%s第 %d 音与%s第 %d 音%s，试试换顺序或调速。"%[
							NAMES[a[0]],a[1]+1,NAMES[b[0]],b[1]+1,"撞音" if quality==0 else "不协和"]
				elif sweet=="":
					sweet="%s第 %d 音与%s第 %d 音合拍。"%[NAMES[a[0]],a[1]+1,NAMES[b[0]],b[1]+1]
	var melody=roundi(40.*melodic/maxi(1,count))
	var harmony=roundi(30.*sustain/pairs) if pairs>0 else 18
	var rhythm=roundi(15.*(1.-float(cramped)/maxi(1,attacks)))
	var variety=timbres.size()+roundi(10.*sqrt(float(keys.size())/MAX_KEYS))
	if count==0:
		harmony=0
		rhythm=0
	var total=melody+harmony+rhythm+variety
	if rough!="":hint=rough
	elif cramped>0:hint="快板与其他声部挨得太近，试试原速配半速。"
	elif hint=="":
		hint=sweet+"音程顺畅，试试连进更多地点。" if keys.size()<MAX_KEYS else sweet+"五坊齐奏，旋律顺畅。"
	if players==1 and worst<10:
		hint="独奏的和声为 18 分。再请一条龙，让不同的音同时响起。"
	return {"total":total,"melody":melody,"harmony":harmony,"rhythm":rhythm,
		"variety":variety,"marks":marks,"hint":hint,"pairs":pairs,"clashes":collisions+tight}
