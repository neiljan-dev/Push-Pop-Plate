extends AudioStreamPlayer

const SOUNDS := {
	"tap": "res://assets/audio/tap.wav",
	"ticket": "res://assets/audio/ticket.wav",
	"success": "res://assets/audio/success.wav",
	"error": "res://assets/audio/error.wav",
	"fry": "res://assets/audio/fry.wav"
}

var clips: Dictionary = {}

func _ready() -> void:
	for key in SOUNDS:
		clips[key] = load(SOUNDS[key])

func cue(which: String) -> void:
	if Session.sound_on:
		stream = clips[which]
		play()
