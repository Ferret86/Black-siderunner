extends LevelBase
## Area 1, level 1: the way to the ruin. Grey boxes only.
## Teaches, in this order: running and steps, jumping a gap (first a harmless
## one), a scorpion, spikes, ledges, the hanging rope (swing across, then climb), the grappling hook
## (first one ring over a harmless dip), a crate on a pressure plate that opens
## a gate, the chasm with two rings, and last two crumbling slabs before the goal.

func _init() -> void:
	title = "1-1  Der Weg zur Ruine"
	spawn = Vector2(-300, -67)
	kill_y = 520.0
	help = "Laufen A/D   Springen Leertaste   Kante: dagegen springen, dann W   Seil: W/S klettern, A/D Schwung\n" \
			+ "Wurfhaken E (W/S kürzen/verlängern, Leertaste loslassen)   Kiste: F halten und weglaufen zieht   R = zum Kontrollpunkt   F1 = nächste Bahn"
	next_level = "res://scenes/level_2.tscn"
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
		Rect2(6100, -830, 600, 1230),       # a dip under the first ring: falling in costs nothing
		Rect2(6700, -1100, 1400, 1500),     # terrace with the gate
		Rect2(7680, -2400, 80, 1000),       # wall above the gate
		Rect2(9200, -960, 220, 1360),       # far side of the chasm
		Rect2(9660, -960, 340, 1360),       # behind the crumbling slabs: the gate of the ruin
		Rect2(10000, -2400, 100, 2800),     # right end of the world
	]
	ropes = [[Vector2(4560, -1110), 440.0], [Vector2(5400, -1530), 900.0]]
	anchors = [Vector2(6400, -1460), Vector2(8360, -1460), Vector2(8780, -1460)]
	checkpoints = [Vector2(1790, 0), Vector2(2900, 0), Vector2(4150, -540), Vector2(5020, -540), Vector2(5750, -1100),
			Vector2(6850, -1100), Vector2(7900, -1100), Vector2(9290, -960)]
	spikes = [Rect2(2990, -26, 80, 26)]           # right after the first checkpoint: a miss costs little
	scorpions = [[Vector2(1960, 0), 340.0]]       # between the two gaps: the first thing that moves against her
	crumbles = [Rect2(9420, -960, 120, 28), Rect2(9540, -960, 120, 28)]     # last stretch: do not stop on them
	crates = [Vector2(7420, -1100)]
	crates_kept = [0]                            # it is needed up here: it does not go over an edge
	doors = [Rect2(7698, -1400, 44, 300)]
	plates = [[Vector2(7100, -1100), 0]]         # she crosses it first and sees the gate open and shut
	goal = Vector2(9840, -960)
	signs = [
		[Vector2(-150, 0), "A / D  laufen"],
		[Vector2(1250, -128), "Leertaste  springen"],
		[Vector2(2010, 0), "Skorpion:  drüberspringen.\nBäumt er sich auf, sticht er zu"],
		[Vector2(2640, 0), "Stacheln:  drüberspringen"],
		[Vector2(3210, 0), "Gegen die Kante springen,\ndann W zum Hochziehen"],
		[Vector2(4150, -540), "Ins Seil springen.  A / D  Schwung holen,\nLeertaste  abspringen"],
		[Vector2(5200, -540), "W / S  am Seil klettern"],
		[Vector2(5900, -1100), "E  Wurfhaken werfen, dann loslaufen.\nIm Schwung nach vorn  Leertaste"],
		[Vector2(7250, -1100), "Die Platte öffnet das Tor,\nsolange etwas darauf steht"],
		[Vector2(7950, -1100), "Zwei Ringe: im Schwung Leertaste,\ndann gleich wieder E"],
		[Vector2(9540, -960), "Brüchige Platten:  nicht stehen bleiben"],
	]
