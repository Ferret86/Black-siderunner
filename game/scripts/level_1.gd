extends LevelBase
## Area 1, level 1: the way to the ruin. Grey boxes only.
## Teaches, in this order: running and steps, jumping a gap (first a harmless
## one), ledges, the hanging rope (swing across, then climb), the grappling hook.

func _init() -> void:
	title = "1-1  Der Weg zur Ruine"
	spawn = Vector2(-300, -67)
	kill_y = 520.0
	help = "Laufen A/D   Springen Leertaste   Kante: dagegen springen, dann W   Seil: W/S klettern, A/D Schwung\n" \
			+ "Wurfhaken E (W/S kürzen/verlängern, Leertaste loslassen)   R = zum Kontrollpunkt   F1 = Testbahn"
	blocks = [
		Rect2(-700, -1700, 100, 2100),      # left end of the world
		Rect2(-600, 0, 2100, 400),          # clearing
		Rect2(500, -64, 200, 64),           # two steps up to a terrace
		Rect2(700, -128, 800, 128),
		Rect2(1500, 150, 240, 250),         # first gap: a shallow ditch she can climb out of
		Rect2(1740, 0, 760, 400),
		Rect2(2730, 0, 570, 400),           # second gap is open below
		Rect2(3300, -280, 400, 680),        # two ledges, one after the other
		Rect2(3700, -540, 600, 940),
		Rect2(4490, -1140, 140, 30),        # beam with the rope over the pit
		Rect2(4900, -540, 600, 940),
		Rect2(5330, -1560, 190, 30),        # beam with the long rope up the cliff
		Rect2(5500, -1100, 600, 1500),      # the cliff
		Rect2(7200, -960, 800, 1360),       # far side of the chasm
		Rect2(8000, -2400, 100, 2800),      # right end of the world
	]
	ropes = [[Vector2(4560, -1110), 440.0], [Vector2(5400, -1530), 900.0]]
	anchors = [Vector2(6360, -1460), Vector2(6780, -1460)]
	checkpoints = [Vector2(2900, 0), Vector2(4150, -540), Vector2(5020, -540), Vector2(5750, -1100)]
	goal = Vector2(7700, -960)
	signs = [
		[Vector2(-150, 0), "A / D  laufen"],
		[Vector2(1250, -128), "Leertaste  springen"],
		[Vector2(3050, 0), "Gegen die Kante springen,\ndann W zum Hochziehen"],
		[Vector2(4150, -540), "Ins Seil springen.  A / D  Schwung holen,\nLeertaste  abspringen"],
		[Vector2(5200, -540), "W / S  am Seil klettern"],
		[Vector2(5900, -1100), "E  Wurfhaken.  Im Schwung Leertaste,\ndann gleich wieder E"],
	]
