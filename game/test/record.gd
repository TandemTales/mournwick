extends "res://test/ledges.gd"

const Guide=preload("res://code/guide.gd")
var buffer=[]
var table={}
var guides=0

func trace(action):
	var bits=Guide.encode(action)
	if not buffer.is_empty() and buffer.back()%256==bits:
		buffer[-1]+=256
	else:
		buffer.append(256+bits)

func finish_path(level,kind):
	var subject={"letter":"Recover the letter","lamp":"Break the high lantern","heart":"Reach the heart","ember":"Gather the spark","finish":"Defeat the guardian" if level%4==3 else "Reach the gate"}[kind]
	var clips=table[Guide.key(level,mode)]
	for earlier in clips:
		if earlier.title==subject:
			subject+=" further on"
	clips.append({"title":subject,"tape":buffer})
	guides+=1
	buffer=[]

func _initialize():
	for k in [1,0,2]:
		mode=k
		for room in 32:
			table[Guide.key(room,mode)]=[]
			var game=World.new()
			game.start(room,mode)
			var driver=Driver.new()
			for tick in 12500:
				var action=driver.act(game)
				trace(action)
				game.step(1./90,action)
				game.messages.clear()
				if game.result!="":
					break
			if game.result!="clear":
				failures.append([room,mode,"route"])
			finish_path(room,"finish")
			var sources=FROM.get(room,[])
			for i in sources.size():
				if sources[i]!=-1:
					test(room,i,sources[i])
					buffer=[]
		print("Guides so far ",guides,"  failures ",failures)
	if not failures.is_empty():
		quit(1)
		return
	var f=FileAccess.open(Guide.PATH,FileAccess.WRITE)
	f.store_string(JSON.stringify(table))
	f.close()
	print("Recorded ",guides," walkthroughs")
	quit()

