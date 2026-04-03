class_name handTile
extends Button

@onready var pointsLabelTheme:Theme = preload("res://gridthemes/pointsLabelTheme.tres")
var pointslabel:Label


func updateLetter(letter:String):
	text = letter
	update_points_label(letter)

func update_points_label(letter:String):
	if letter == "":
		pointslabel.text = ""
	else:
		pointslabel.text = str(tileBag.score_dict[letter])
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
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
