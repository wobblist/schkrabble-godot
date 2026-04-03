class_name hand
extends HBoxContainer

var tiles:Array[handTile]
var selectedIndex:int = -1:
	set(value):
		selectedIndex = value
		select_tile(value)

var selectedLetter:String = ""

signal letter_selected(letter:String)

var currentPlayer:gameConductor.player

@onready var pointsLableTheme:Theme = preload("res://gridthemes/pointsLabelTheme.tres")
var pointslabel:Label

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var i:int = 0
	for tile:Node in get_children():
		if tile is Button:
			tiles.append(tile)
	for tile:Button in tiles:
		tile.button_down.connect(self.tile_down.bind(i))
		i += 1
	
	
	gameConductor.new_turn.connect(on_turn_start)

func on_turn_start(player:gameConductor.player):
	if currentPlayer: #retain saved tiles
		currentPlayer.tiles_in_hand = []
		for tile in tiles:
			currentPlayer.tiles_in_hand.append(tile.text)
			tile.updateLetter("")
			tile.disabled = false
	
	currentPlayer = player
	#recover new player's saved tiles
	for i in tiles.size():
		tiles[i].updateLetter(player.tiles_in_hand[i])
		#print(tiles[i].text)
	draw_up()
	


func deselect():
	for tile in tiles:
		tile.button_pressed = false
	selectedIndex = -1
	letter_selected.emit("")

func select_tile(index):
	if selectedIndex == -1:
		selectedLetter = ""
		return
	selectedLetter = tiles[index].text
	letter_selected.emit(selectedLetter)

func shuffle_hand():
	var ni = []
	for i in tiles.size():
		ni.append(i)
	ni.shuffle()
	for tile in tiles:
		move_child(tile, ni.pop_back())

func draw_fresh():
	for tile in tiles:
		tile.updateLetter(tileBag.draw() )
		

func draw_up():
	for tile in tiles:
		if tile.text == "": 
			tile.disabled = false
			tile.updateLetter(tileBag.draw())
			

func tile_down(index:int):
	#print("clicked tile " + str(index) + " to " + str(toggled_on))
	var _tile = tiles[index]
	#print(("selected "+str(index)))
	for t in tiles:
		t.button_pressed = false
	selectedIndex = index

func place_tile():
	if selectedLetter == "": return
	tiles[selectedIndex].disabled = true
	deselect()

func return_tile(index):
	tiles[index].disabled = false

func lose_tile(index):
	tiles[index].updateLetter("")
	tiles[index].disabled = true
	


func _on_shuffle_button_pressed() -> void:
	shuffle_hand()
