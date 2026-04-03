extends Node
var WordsArray: PackedStringArray
@onready var dictionaryFile:FileAccess = FileAccess.open("res://dictionary.txt",FileAccess.READ)
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var dictionaryString: String = dictionaryFile.get_as_text()
	WordsArray = dictionaryString.split("\r\n")
	#print(dictionaryString)
	print("Ingested %s words from dictionary" % str(WordsArray.size()))
	#print(WordsArray)


func lookup(word:String) -> bool:
	if word in WordsArray: return true
	else: return false
