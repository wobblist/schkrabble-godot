class_name bonus_square extends Resource

enum bonus_type {NONE, LETTER, WORD}
@export var name: String
@export var digraph: String
@export var color: Color
@export var log_note:String
@export var type:bonus_type = bonus_type.LETTER
@export var multiplier: int = 1
@export var fixed_available:bool = false
@export var location:Vector2i
@export var symmetry:bool = false
