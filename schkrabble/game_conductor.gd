extends Node

class player:
	var nameString:String = ""
	var total_score:int = 0
	var tiles_in_hand:Array[String] = ["","","","","","",""]
	var scoreboardEntry:ScoreBoardEntry

var players:Array[player]

var currentPlayer: int = 0

var turncount:int = 1

@onready var ScoreBoardEntryScene:PackedScene = preload("res://scoreboard_entry.tscn")

@onready var startPanel:PanelContainer = $/root/main/startPanel
@onready var board:gameBoard = $/root/main/HBoxContainer/VBoxContainer/gameBoard
@onready var playerhand:hand = $/root/main/HBoxContainer/VBoxContainer/hands/hand
@onready var startbutton:Button = $/root/main/startPanel/VBoxContainer/StartButton
@onready var playerCountControl: SpinBox = $/root/main/startPanel/VBoxContainer/HBoxContainer/playersnumber
@onready var playerNameDialogue: PanelContainer = $/root/main/PlayerNameDialogue

@onready var playerNameIndicator:Label = $/root/main/HBoxContainer/VBoxContainer/Info/PlayerIndicator/PlayerLabel
@onready var turnCountIndicator: Label = $/root/main/HBoxContainer/VBoxContainer/Info/Turncounter/TurnLabel
@onready var turnScoreIndicator:Label = $/root/main/HBoxContainer/VBoxContainer/Info/WordScoreIndicator/NumberLabel
@onready var totalScoreIncicator: Label = $/root/main/HBoxContainer/VBoxContainer/Info/TotalIndicator/NumberLabel
@onready var logger: logLabel = $/root/main/HBoxContainer/VBoxContainer2/ScrollContainer/Panel/LogLabel

@onready var scoreBoard: Container = $/root/main/HBoxContainer/VBoxContainer2/scoreboard

signal game_start
@warning_ignore("unused_signal")
signal new_turn(player:player)

# Called when the node enters the scene tree for the first time.

func _ready() -> void:
	startbutton.pressed.connect(start_game)
	startPanel.visible = true
	playerNameDialogue.visible = false
	board.logger = logger
	
func get_player_name(number:int) -> String:
	var dialogueLabel:Label = playerNameDialogue.get_node(^"VBoxContainer/DialogueTitle")
	var editline:LineEdit = playerNameDialogue.get_node(^"VBoxContainer/PlayerNameLineEdit")
	var confirmButton:Button = playerNameDialogue.get_node(^"VBoxContainer/PlayerNameSubmitButton")
	
	dialogueLabel.text = "Enter a name for Player "+str(number)
	editline.text = ""
	playerNameDialogue.visible = true
	editline.grab_focus()
	await confirmButton.pressed
	playerNameDialogue.visible = false
	return editline.text

func start_game():
	startPanel.visible = false
	startPanel.process_mode = Node.PROCESS_MODE_DISABLED
	for child in scoreBoard.get_children():
		child.queue_free()
	for n in playerCountControl.value:
		var newPlayer = player.new()
		players.append(newPlayer)
		@warning_ignore("unused_variable")
		var namestring:String
		@warning_ignore("narrowing_conversion")
		namestring = await get_player_name(n+1)
		newPlayer.nameString = namestring
		newPlayer.scoreboardEntry = ScoreBoardEntryScene.instantiate()
		scoreBoard.add_child(newPlayer.scoreboardEntry)
		newPlayer.scoreboardEntry.update_player_name(newPlayer.nameString)
		newPlayer.scoreboardEntry.update_score(0)
	
	board.check_words_live = get_node("/root/main/startPanel/VBoxContainer/HBoxContainer3/Checkbox2").button_pressed
	board.check_words_submit = get_node("/root/main/startPanel/VBoxContainer/HBoxContainer3/Checkbox1").button_pressed
	board.require_valid_words = not get_node("/root/main/startPanel/VBoxContainer/DontRequireDictionayCheckbox").button_pressed
	#print(players.size())
	var message:String = ("Started a game with %s players:" % str(players.size()) )
	for p in players.size():
		message = message + " %s" % players[p].nameString
		if p < players.size()-1:
			message = message + ","
		else: message = message + "."
	logger.add_log(message)
	
	game_start.emit()
	begin_turn(0)

func end_turn(score:int):
	players[currentPlayer].total_score += score
	#print(players[currentPlayer].nameString + " has " + str(players[currentPlayer].total_score) + " points." )
	players[currentPlayer].scoreboardEntry.update_score(players[currentPlayer].total_score)
	begin_turn()

func begin_turn(playerIndex:int = -1):
	if playerIndex < 0:
		playerIndex = currentPlayer + 1
	
	if playerIndex >= players.size():
		playerIndex = 0
		turncount += 1
		logger.add_log("Start of turn " + str(turncount))
	
	var newplayer = players[playerIndex]
	playerNameIndicator.text = newplayer.nameString
	totalScoreIncicator.text = str(newplayer.total_score)
	
	currentPlayer = playerIndex
	turnCountIndicator.text = str(turncount)
	#logger.add_log("begin turn for " + newplayer.nameString + " at index " + str(currentPlayer) + " of " +str(players.size()))
	
	new_turn.emit(newplayer)

func update_turn_score(score:int):
	turnScoreIndicator.text = str(score)
