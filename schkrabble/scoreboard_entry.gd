class_name ScoreBoardEntry extends VBoxContainer

@onready var nameLabel:Label = $NameLabel
@onready var scoreLabel:Label = $ScoreLabel

func update_player_name(pname:String):
	nameLabel.text = pname

func update_score(pscore:int):
	scoreLabel.text = str(pscore)
