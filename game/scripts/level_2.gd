extends LevelBase
## Area 1, level 2: the forecourt. Grey boxes only. One puzzle in two halves
## that needs both pulling and pushing a crate:
## 1. a crate stands in a niche too low for her - she pulls it out, shoves it
##    to the high wall and climbs up over it;
## 2. up there stands a second crate. The plate that opens the gate lies down
##    on the far side: the crate goes over the edge, lands at the foot of the
##    wall and has to be pulled onto the plate.

func _init() -> void:
	title = "1-2  Der Vorhof"
	spawn = Vector2(-250, -67)
	kill_y = 600.0
	help = "Kiste schieben: dagegen laufen   Kiste ziehen: F halten und weglaufen   Auf die Kiste springen: Leertaste\n" \
			+ "Kante: dagegen springen, dann W   R = zum Kontrollpunkt (Kisten kehren zurück)   F1 = nächste Bahn"
	blocks = [
		Rect2(-700, -1700, 100, 2100),      # left end of the world
		Rect2(-600, 0, 600, 400),           # forecourt
		Rect2(-600, -260, 100, 150),        # roof of the niche: the crate fits under it, she does not
		Rect2(0, -380, 800, 780),           # the wall: too high to reach without the crate
		Rect2(800, 0, 1200, 400),           # yard behind the wall
		Rect2(1260, -1700, 80, 1400),       # wall above the gate
		Rect2(2000, -1700, 100, 2100),      # right end of the world
	]
	checkpoints = [Vector2(200, -380)]
	crates = [Vector2(-552, 0), Vector2(450, -380)]
	doors = [Rect2(1278, -300, 44, 300)]
	plates = [[Vector2(1020, 0), 0]]
	goal = Vector2(1650, 0)
	signs = [
		[Vector2(-330, 0), "Die Kiste steckt in der Nische:\nF halten und rückwärts laufen"],
		[Vector2(430, -380), "Die Kiste muss mit hinunter:\nüber die Kante schieben"],
		[Vector2(1020, 0), "Auf die Platte ziehen"],
	]
