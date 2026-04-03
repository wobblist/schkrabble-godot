class_name gridCell
extends Button

@onready var tileTheme:Theme = preload("res://gridthemes/tileTheme.tres")
@onready var emptyTheme:Theme = preload("res://gridthemes/emptyTheme.tres")
@onready var pointsLabelTheme:Theme = preload("res://gridthemes/pointsLabelTheme.tres")

var edgeTop:bool = false
var edgeBottom:bool = false
var edgeRight:bool = false
var edgeLeft:bool = false

var playerHand:hand
var board:gameBoard
var pointslabel: Label

var location:Vector2i
var squareSize:float = 60

var filled:bool = false
var locked:bool = false
var handIndex: int = -1
var emptyText:String = ""
var letterScore: int = 0

var neighborsX:Array[gridCell]
var neighborsY:Array[gridCell]

var fixed_available:bool = false

var onAxis: bool

var multiplier: int = 1

var bonus:bonus_square


var available:bool:
	set(value): 
		available = value
		set_available(value)

func _init(ploc:Vector2i, pText = "") -> void:
	location = ploc
	text = pText
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	custom_minimum_size = Vector2(squareSize,squareSize)
	pressed.connect(self.clicked)
	theme = emptyTheme
	if multiplier > 1: emptyText = str(multiplier)
	
	pointslabel = Label.new()
	add_child(pointslabel)
	pointslabel.text = ""
	pointslabel.theme = pointsLabelTheme
	pointslabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pointslabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pointslabel.anchor_bottom = 0.966
	pointslabel.anchor_left = 0.6
	pointslabel.anchor_right = 0.9
	pointslabel.anchor_top = 0.6
	

func update_bonus(pBonus:bonus_square):
	#print("aaa")
	bonus = pBonus
	self_modulate = bonus.color
	emptyText = bonus.digraph
	if not filled: text = bonus.digraph
	fixed_available = bonus.fixed_available


func clicked():
	if playerHand.selectedIndex == -1:
		if filled and not locked: release_tile()
	else:
		if not locked: place_tile()

func set_available(value):
	if filled and not locked:
		disabled = false
		return
	if value:
		disabled = false
	else:
		disabled = true

func release_tile():
	if not filled:return
	playerHand.return_tile(handIndex)
	theme = emptyTheme
	text = emptyText
	filled = false
	letterScore = 0
	pointslabel.text = ""
	
	board.on_tile_released(location)
	
	

func place_tile():
	if locked:return
	if filled:release_tile()
	theme = tileTheme
	text = playerHand.selectedLetter
	filled = true
	handIndex = playerHand.selectedIndex
	playerHand.place_tile()
	letterScore = tileBag.score_dict.get(text)
	pointslabel.text = str(letterScore)
	
	board.on_tile_placed(location)

func adjacent_filled_tile() -> bool:
	var a: bool = false
	for neighbor in neighborsX:
		if neighbor.filled: a = true
	for neighbor in neighborsY:
		if neighbor.filled: a = true
	return a

func check_available():
	
	if filled: return
	
	var a:bool = adjacent_filled_tile()
	
	if fixed_available: a = true
	if not onAxis: a = false
	
	available = onAxis


func get_word_multiplier() -> int:
	if locked: return 1
	if not bonus: return 1
	elif bonus.type == bonus_square.bonus_type.WORD:
			return bonus.multiplier
	else: return 1

func get_score() -> int:
	##return score for this tile including letter bonuses once those are implemented
	var points = letterScore
	if bonus:
		if bonus.type == bonus_square.bonus_type.LETTER and not locked:
			points = letterScore * bonus.multiplier
			#print("aaahh")
	return points

func lock_in():
	if not filled: return
	self_modulate = Color.WHITE
	disabled = true
	locked = true
	playerHand.lose_tile(handIndex)
