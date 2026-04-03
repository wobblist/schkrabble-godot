class_name gameBoard
extends HBoxContainer

@export var boardshape:Vector2i = Vector2i(9,9)
@export var startCenter:bool = false
@export var startSquare:Vector2i = Vector2i(-1,-1)
@export var startSquareBonusResource:bonus_square
var centerSquare:Vector2i

var live_tiles:Array[Vector2i]

enum Direction {UP, DOWN, LEFT, RIGHT}
enum Axis {FREE, ONE_TILE , X , Y}
var playAxis: Axis = Axis.FREE

var gridcells:Array[Array]
var columnContainers:Array[VBoxContainer]
@onready var playerHand:hand = $"../hands/hand"
@onready var submitButton:Button = $"../HBoxContainer/Submit button"
@onready var MainWordLabel = $"../MainWordLabel"
@onready var boardTypeMenu:OptionButton = $"../../../startPanel/VBoxContainer/HBoxContainer4/boardSelector"
var logger:logLabel
var mainWordChain:Array[gridCell] = []
var mainWord:String = ""
var mainWordScore: int = 0

var crossWords:Array[String] = []
var crossWordChains:Array[Array]
var crossWordScores:Array[int]
var oneTileV:bool = false

var turnScore:int = 0

var check_words_live:bool = false
var check_words_submit:bool = false
var require_valid_words:bool = false

var allow_invalid_words:bool

@export var boardTypes: Array[board_settings] 
var boardSettings:board_settings

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	for i in boardTypes.size():
		boardTypeMenu.add_item(boardTypes[i].name)
	process_mode = Node.PROCESS_MODE_DISABLED
	await gameConductor.game_start
	process_mode = PROCESS_MODE_INHERIT
	boardSettings = boardTypes[boardTypeMenu.selected]
	boardshape = boardSettings.boardShape
	
	for child in get_children():
		child.queue_free()
	#set up board
	
	
	@warning_ignore("integer_division")
	var midx = roundi(boardshape.x/2)
	@warning_ignore("integer_division")
	var midy = roundi(boardshape.y/2)
	centerSquare = Vector2i(midx,midy)
	
	for x in boardshape.x:
		var newcontainer = VBoxContainer.new()
		add_child(newcontainer)
		columnContainers.append(newcontainer)
		gridcells.append([])
		for y in boardshape.y:
			var loc = Vector2i(x,y)
			var newchild = gridCell.new(loc)
			gridcells[x].append(newchild)
			add_child(newchild)
			newchild.reparent(columnContainers[x])
			newchild.playerHand = playerHand
			newchild.board = self
			#newchild.pressed.connect(self.gridsquareclicked.bind(Vector2i(x,y)))
			#if loc == startSquare:
			#	newchild.fixed_available = true
	
	var cell: gridCell
	for x in boardshape.x:
		for y in boardshape.y:
			cell = gridcells[x][y] 
			if x == 0: cell.edgeLeft = true
			if x == boardshape.x - 1: cell.edgeRight = true
			if y == 0: cell.edgeTop = true
			if y == boardshape.y -1: cell.edgeBottom = true
			
			if not cell.edgeTop:
				cell.neighborsY.append(gridcells[x][y-1])
			if not cell.edgeBottom:
				cell.neighborsY.append(gridcells[x][y+1])
			if not cell.edgeLeft:
				cell.neighborsX.append(gridcells[x-1][y])
			if not cell.edgeRight:
				cell.neighborsX.append(gridcells[x+1][y])
	
	for bonus in boardSettings.bonusSquares:
		cell = gridcells[bonus.location.x][bonus.location.y]
		if bonus.symmetry:
			var offset:Vector2i = bonus.location - centerSquare
			print("%s at %s " % [bonus.name, offset])
			cell = get_grid_cell(centerSquare+offset)
			if cell: cell.update_bonus(bonus)
			offset = spin_vec2i(offset)
			cell = get_grid_cell(centerSquare+offset)
			if cell: cell.update_bonus(bonus)
			offset = spin_vec2i(offset)
			cell = get_grid_cell(centerSquare+offset)
			if cell: cell.update_bonus(bonus)
			offset = spin_vec2i(offset)
			cell = get_grid_cell(centerSquare+offset)
			if cell: cell.update_bonus(bonus)
			
		elif cell: cell.update_bonus(bonus)
		if bonus.fixed_available: startSquare = bonus.location
	
	
	
	if startSquare == Vector2i(-1,-1):
		startSquare = Vector2i(midx,midy)
		cell = gridcells[startSquare.x][startSquare.y]
		if cell: cell.update_bonus(startSquareBonusResource)
		print("picked start square automatically")
		
	
	check_axis()
	update_tiles_availability()

func set_play_axis(ax:Axis):
	playAxis = ax
	for x in boardshape.x:
		for y in boardshape.y:
			var tile: gridCell = gridcells[x][y]
			tile.onAxis = false
			match playAxis:
				Axis.FREE:
					tile.onAxis = true
				Axis.ONE_TILE:
					if x == live_tiles[0].x or y == live_tiles[0].y:
						tile.onAxis = true
				Axis.Y:
					if x == live_tiles[0].x:
						tile.onAxis = true
				Axis.X:
					if y == live_tiles[0].y:
						tile.onAxis = true

func check_axis():
	if live_tiles.size() == 0:
		set_play_axis(Axis.FREE)
	
	if live_tiles.size() == 1:
		set_play_axis(Axis.ONE_TILE)
	
	if live_tiles.size() >= 2:
		if live_tiles[0].x == live_tiles[1].x:
			set_play_axis(Axis.Y)
		if live_tiles[0].y == live_tiles[1].y:
			set_play_axis(Axis.X)
	
	

func update_board_states():
	check_axis()
	update_tiles_availability()
	if update_valid_turn():
		#print("Main Word: "+mainWord)
		mainWordScore = score_chain(mainWordChain)
		update_cross_words()
	else:
		mainWordChain = []
		mainWord = ""
		crossWordChains = []
		crossWords = []
		crossWordScores = []
		mainWordScore = 0
	
	play_words_indicator_text()
	turnScore = mainWordScore
	for score in crossWordScores:
		turnScore += score
	#print("turnscore "+str(turnScore))
	gameConductor.update_turn_score(turnScore)

func on_tile_placed(loc:Vector2i):
	if live_tiles.has(loc): return
	live_tiles.append(loc)
	
	update_board_states()

func on_tile_released(loc:Vector2i):
	if not live_tiles.has(loc): return
	live_tiles.erase(loc)
	
	update_board_states()

func  update_valid_turn() -> bool:
	#print("checking...")
	var valid = true
	if live_tiles.size() == 0: 
		valid = true
		submitButton.text = "Pass Turn"
		#print("no tiles live")
	else:
		submitButton.text = "Submit Turn"
		if not check_valid_tiles():
			valid = false
		if require_valid_words == true:
			if not WordList.lookup(mainWord): valid = false
			for word in crossWords:
				if not WordList.lookup(word):
					valid = false
	
	submitButton.disabled = !valid
	return valid



func update_tiles_availability():
	for x in boardshape.x:
		for y in boardshape.y:
			gridcells[x][y].check_available()

func get_grid_cell(loc:Vector2i)->gridCell:
	return gridcells[loc.x][loc.y]

func flip_vec2i(i:Vector2i):
	return Vector2i(i.y,i.x)

func spin_vec2i(i:Vector2i):
	###rotate vec2i clockwise 90 degrees
	return Vector2i(-i.y, i.x)
	
func sort_x_ascending(a:Vector2i,b:Vector2i):
	#sorts vec2s by x
	if a.x < b.x: return true
	#print(str(a.x)+" : "+str(b.x))
	return false

func sort_y_ascending(a:Vector2i,b:Vector2i):
	#sorts vec2s by x
	if a.y < b.y: return true
	#print(str(a.y)+" : "+str(b.y))
	return false

func sort_locs_xy(locs:Array[Vector2i], a:Axis ) -> Array[Vector2i]:
	#take an array of locs and return them sorted by either x or y position ascending
	match a:
		Axis.FREE:
			pass
		Axis.ONE_TILE:
			pass
		Axis.X:
			locs.sort_custom(sort_x_ascending)
		Axis.Y:
			locs.sort_custom(sort_y_ascending)
	return locs

func clear_plays():
	var c:Array[gridCell] = []
	for cell in live_tiles:
		c.append(gridcells[cell.x][cell.y])
	for cell in c:
		cell.release_tile()

func chain_to_locs( chain:Array[gridCell] ) -> Array[Vector2i]:
	var locs: Array[Vector2i] = []
	
	for tile in chain:
		locs.append(tile.location)
	
	return locs

func locs_to_chain( locs:Array[Vector2i]) -> Array[gridCell]:
	var chain: Array[gridCell] = []
	for loc in locs:
		chain.append(get_grid_cell(loc))
	return chain

func get_chain(start:Vector2i, direction:Direction) -> Array[gridCell]:
	#return the array of gridCells continuous filled gridcells in direction which includes start
	var chain: Array[gridCell] = []
	var currentLoc = start
	var currentSquare: gridCell
	var done:bool = false
	
	var stepOffset: Vector2i
	var edgeBool: String
	match direction:
		Direction.UP :
			stepOffset = Vector2i(0, -1)
			edgeBool = "edgeTop"
		Direction.DOWN :
			stepOffset = Vector2i(0, 1)
			edgeBool = "edgeBottom"
		Direction.LEFT :
			stepOffset = Vector2i(-1, 0)
			edgeBool = "edgeLeft"
		Direction.RIGHT :
			stepOffset = Vector2i(1, 0)
			edgeBool = "edgeRight"
	
	while not done:
		currentSquare = get_grid_cell(currentLoc)
		if not currentSquare.filled:done = true
		else:
			if get_grid_cell(currentLoc - stepOffset).filled:
				#take a step back
				currentLoc -= stepOffset
			else: done = true
	
	done = false
	while not done:
		currentSquare = get_grid_cell(currentLoc)
		if not currentSquare.filled: done = true
		else:
			chain.append(currentSquare)
			if currentSquare.get(edgeBool):
				done = true
			else:
				currentLoc += stepOffset
	
	return chain

func score_chain(chain:Array[gridCell])-> int:
	##return total score for a single chain (i.e. a single word)
	var score:int = 0
	var wordBonuses: Array[int] = []
	for tile in chain:
		score += tile.get_score()
		wordBonuses.append( tile.get_word_multiplier() )
	
	for b in wordBonuses:
		score = score * b
	
	return score

func chain_to_word(chain:Array[gridCell])->String:
	var word:String = ""
	for tile in chain:
		word = word + tile.text
	return word

func update_cross_words():
	var words:Array[String] = []
	var chains: Array[Array] = []
	for tile in live_tiles:
		match playAxis:
			Axis.FREE:
				pass
			Axis.ONE_TILE:
				var OTDir:Direction
				if oneTileV: OTDir = Direction.RIGHT
				else: OTDir = Direction.DOWN
				var chain = get_chain(tile,OTDir)
				if chain.size() > 1:
					chains.append(chain)
					words.append(chain_to_word(chain))
			Axis.X:
				var chain = get_chain(tile,Direction.DOWN)
				if chain.size() > 1:
					chains.append(chain)
					words.append(chain_to_word(chain))
			Axis.Y:
				var chain = get_chain(tile,Direction.RIGHT)
				if chain.size() > 1:
					chains.append(chain)
					words.append(chain_to_word(chain))
	crossWords = words
	crossWordChains = chains
	
	crossWordScores = []
	for chain in crossWordChains:
		crossWordScores.append(score_chain(chain))
	#print("Cross Words: "+ str(crossWords))
	#print("Scores: "+ str(crossWordScores))

func play_words_indicator_text():
	MainWordLabel.text = ""
	if mainWord != "":
		if check_words_live and not WordList.lookup(mainWord): 
			MainWordLabel.push_color(Color.CRIMSON)
		MainWordLabel.append_text(mainWord)
		MainWordLabel.pop()
		MainWordLabel.append_text( ": " + str(mainWordScore))
		for i in crossWords.size():
			MainWordLabel.append_text("  ")
			if check_words_live and not WordList.lookup(crossWords[i]):
				MainWordLabel.push_color(Color.CRIMSON)
			MainWordLabel.append_text(crossWords[i])
			MainWordLabel.pop()
			MainWordLabel.append_text( ": " + str(crossWordScores[i]))
		#	message = message + "   " + crossWords[i] +
	return

func check_valid_tiles() -> bool:
	###check if tile positions make a valid play and update MainWord and MainWordChain
	if not get_grid_cell(startSquare).filled:
		return false
	
	var valid = true

	#print(str(playAxis))
	#are tiles on the same axis?
	match playAxis:
		Axis.FREE: 
			valid = false
			#print("no tiles")
		Axis.ONE_TILE:
			valid= true
			#print("one tile")
		Axis.Y:
			for tile in live_tiles:
				if tile.x != live_tiles[0].x: 
					#print("failed axis x")
					valid = false
		Axis.X:
			for tile in live_tiles:
				if tile.y != live_tiles[0].y: 
					#print("failed axis y")
					valid = false
	if not valid: 
		#print("failed axis check")
		return valid
	
	var sorted:Array[gridCell] = []
	var sortedLocs:Array[Vector2i] = []
	
	#are tiles contiguous (including locked tiles)
	match playAxis:
		Axis.FREE:pass
		Axis.ONE_TILE:
			if not get_grid_cell(live_tiles[0]).adjacent_filled_tile() and not get_grid_cell(live_tiles[0]).fixed_available:
				valid = false
			else:
				#valid one tile play
				var Hword:Array[gridCell] = get_chain(live_tiles[0],Direction.RIGHT)
				var Vword:Array[gridCell] = get_chain(live_tiles[0],Direction.DOWN)
				if Vword.size() > Hword.size():
					sorted = Vword
					oneTileV = true
				else:
					sorted = Hword
					oneTileV = false
		Axis.Y: 
			sorted = get_chain(live_tiles[0],Direction.DOWN)
			sortedLocs = []
			for tile in sorted:
				sortedLocs.append(tile.location)
			#print(str(sortedLocs)+" New Method")
			for tile in live_tiles:
				if not sortedLocs.has(tile):
					#print(str(tile) + " not in chain, check failed")
					valid = false
		Axis.X: 
			sorted = get_chain(live_tiles[0],Direction.RIGHT)
			sortedLocs = []
			for tile in sorted:
				sortedLocs.append(tile.location)
			#print(str(sortedLocs)+" New Method")
			for tile in live_tiles:
				if not sortedLocs.has(tile):
					#print(str(tile) + " not in chain, check failed")
					valid = false
	
	if sorted != []:
		mainWordChain = sorted
		mainWord = chain_to_word(mainWordChain)
	
	return valid

func chain_bonus_string(chain:Array[gridCell]) ->String:
	var outString: String = ""
	var bStrings: Array[String] = []
	var pString: String = ""
	for tile in chain:
		if tile.locked: continue
		if not tile.bonus: continue
		if tile.bonus.log_note: pString = tile.bonus.log_note
		else: pString = tile.bonus.digraph
		bStrings.append("%s:  %s" % [tile.text, pString])
	
	outString = ", ".join(bStrings)
	
	return outString

func submit_turn():
	
	#score turn
	var words:Array[String] = []
	var scores:Array[int] = []
	var bonuses:Array[String] = []
	if mainWord: 
		words.append(mainWord)
		scores.append(mainWordScore)
		bonuses.append(chain_bonus_string(mainWordChain))
	if crossWords: 
		words.append_array(crossWords)
		scores.append_array(crossWordScores)
		for chain in crossWordChains:
			bonuses.append(chain_bonus_string(chain))
	logger.log_turn(gameConductor.players[gameConductor.currentPlayer], words, scores,bonuses, check_words_submit)
	
	#Clean up turn
	for loc in live_tiles:
		get_grid_cell(loc).lock_in()
	live_tiles = []
	gameConductor.end_turn(turnScore)
	update_board_states()


func reset_game():
	get_tree().reload_current_scene()
