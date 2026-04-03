class_name logLabel extends Label

func _ready() -> void:
	text = "Welcome to Schkrabble!"
	#save_file_test()
	
	

func add_log(message:String):
	###add text to log
	var pAdd:String = "\n"+ message
	text = text + pAdd

func log_turn(player:gameConductor.player, words:Array[String], scores:Array[int], bonuses:Array[String], DictCheck:bool = false):
	var message: String = player.nameString.capitalize()
	if words.size() == 0:
		message = message + " passed the turn."
	if words.size() == 1:
		message = message + " played %s for %s points." % [words[0], scores[0]]
		if bonuses[0]: message = message + "\r%s" % bonuses[0]
		#if WordList.lookup(words[0]):message = message + "\rGood Word"
		#else:message = message + "\rNot a Word"
	else:
		var sumscore:int = 0
		for score in scores: sumscore += score
		message = message + " played:"
		for i in words.size():
			message = message + "\r%s for %s" % [words[i], scores[i]]
			if bonuses[i]: message = message + " < %s" % bonuses[i]
			if DictCheck and not WordList.lookup(words[i]): message = message + " < Invalid Word!" 
		message = message + "\rfor a total of %s points." % sumscore
	add_log(message)



func save_file_test():
	var datetime = Time.get_datetime_dict_from_system()
	var path:String = "user://game_logs/test.txt"
	var gPath = ProjectSettings.globalize_path(path)
	add_log("Saving log to %s . . ." % gPath)
	DirAccess.make_dir_recursive_absolute("user://game_logs/")
	var file = FileAccess.open(path, FileAccess.ModeFlags.WRITE)
	if file:
		file.store_string("text text text2222")
		file.close()
		add_log(". . . done.")
	else: add_log("save failed with error %s" % FileAccess.get_open_error())


func save_log_to_file():
	var datetime = Time.get_datetime_dict_from_system()
	var path:String = "user://game_logs/%s-%s-%s-%s%s%s.txt" % [datetime.year,datetime.month,datetime.day,datetime.hour,datetime.minute,datetime.second]
	var gPath = ProjectSettings.globalize_path(path)
	add_log("Saving log to %s . . ." % gPath)
	DirAccess.make_dir_recursive_absolute("user://game_logs/")
	var file = FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(text)
		file.close()
		add_log(". . . done.")
	else: add_log("save failed with error %s" % FileAccess.get_open_error())
