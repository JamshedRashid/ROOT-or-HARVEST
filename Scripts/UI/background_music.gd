extends AudioStreamPlayer

# This existing local soundtrack is intentionally excluded from source control.
# A checkout without it must still load the game and its settings normally.
const SONG := "res://Assests/Audio/Always with me -  Spirited Away OST Soundtrack.mp3"

func _ready() -> void:
	if not ResourceLoader.exists(SONG): return
	stream = load(SONG)
	if stream is AudioStreamMP3: stream.loop = true
	play()
