extends SceneTree

# Test every side pickup from the entrance with normal movement and live
# enemies. A -1 means the preceding ledge is the launch point for this jump.
const World=preload("res://code/journey.gd")
const Driver=preload("res://test/journey_bot.gd")
const FROM={
	0:[2,-1],1:[3,-1,5,7],2:[2,-1],4:[2,7],5:[2,-1,7],6:[2],
	8:[1,7],9:[2,-1,7],10:[2],12:[1,9],13:[2,-1],14:[2],
	16:[2,7],17:[2,-1],18:[2],20:[2,8],21:[2,-1],22:[2],
	24:[2],25:[2,-1],26:[2],28:[2,7],29:[2,-1]
}
var failures=[]
var reached=0
var count=0
var mode=1
var verbose=false

func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size():
		mode=int(args[0])
	if args.size()>=3:
		verbose=true
	for i in 32:
		if args.size()>1 and i!=int(args[1]):
			continue
		var layout=World.Book.score(i)
		var sources=FROM.get(i,[])
		if layout.side.size()!=sources.size():
			failures.append("Unmapped side path in "+str(i))
		for n in sources.size():
			if sources[n]!=-1:
				test(i,n,sources[n])
	print("Side paths ",reached,"/",count," failures ",failures)
	quit(0 if failures.is_empty() else 1)

func test(level,index,start):
	var game=World.new()
	game.start(level,mode)
	var bot=Driver.new()
	var destination=game.road_count+index
	var final_target=destination
	while final_target+1<game.pads.size() and FROM[level][final_target+1-game.road_count]==-1:
		final_target+=1
	count+=final_target-destination+1
	var target=game.pads[destination]
	var goal=find_item(game,destination)
	var running=false
	var stuck=0
	var jumped=false
	var dashed=false
	var source=game.pads[start]
	var why=""
	var took_off=Vector2.ZERO
	for tick in 8800:
		if game.result!="":
			why=game.result
			break
		if game.foot==start:
			running=true
		var action={}
		if not running:
			action=bot.act(game)
		else:
			stuck+=1
			if stuck>620:
				why="timeout"
				break
			if verbose and tick%5==0:
				print(tick," ",game.foot," ",game.p.round()," ",game.v.round()," ",game.hp," -> ",goal.p.round()," ",game.hook)
			var go=signf(goal.p.x-game.p.x)
			var inset=38.
			var launch=clampf(goal.p.x,source.x+inset,source.x+source.w-inset)
			if level in [21,24,28] and stuck<12 and game.charge>=3 and game.ringing<=0:
				action.pulse=true
			if game.foot==destination:
				action.attack=goal.kind=="lamp"
				dashed=false
			elif game.foot==start:
				jumped=false
				dashed=false
				if absf(game.p.x-launch)<44 and source.y-target.y<167 and not game.previous.get("jump",false) and game.flinch<=0 and game.dash<=0:
					took_off=game.p.round()
					action.jump=true
					jumped=true
				elif absf(game.p.x-launch)<35:
					go=0
			elif game.foot<0:
				action.jump=jumped
				if game.airborne>.245 and absf(goal.p.x-game.p.x)>235 and game.face==go and not dashed:
					action.dash=true
					dashed=true
			elif game.foot!=start:
				why="landed on %d"%game.foot
				break
			if absf(goal.p.x-game.p.x)<22:
				go=0
			action.x=go
		trace(action)
		game.step(1./90,action)
		game.messages.clear()
		if goal.used and (destination==final_target or game.foot==destination):
			reached+=1
			print("Side ",level,"/",destination," ",goal.kind," from ",start," launch ",took_off," at ",game.p.round())
			if destination==final_target:
				finish_path(level,goal.kind)
				return
			start=destination
			source=target
			destination+=1
			target=game.pads[destination]
			goal=find_item(game,destination)
			jumped=false
			dashed=false
	failures.append("%d/%d"%[level,destination])
	print("Miss ",level,"/",destination," ",why," start ",start," launch ",took_off," final ",game.p.round()," goal ",goal.p.round()," hp ",game.hp)

func find_item(game,id):
	for item in game.items:
		if item.pad==id:
			return item
	return null

func trace(_action):
	pass

func finish_path(_level,_kind):
	pass


