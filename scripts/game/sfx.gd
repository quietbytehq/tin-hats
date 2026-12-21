class_name Sfx
extends Node
## Plays the sound effects in assets/sfx. Missing files are skipped, so the
## game still runs without them.

const NAMES: Array[String] = [
	"rifle", "mg", "sniper", "turret", "reload", "reload_done", "dry", "hit", "kill",
	"gong", "hurt", "cover_hit", "cover_break", "switch", "supply", "warn", "impact", "down",
	"deploy", "victory", "defeat", "countdown",
]

var _players: Dictionary = {}


func _ready() -> void:
	for sound_name in NAMES:
		var path := "res://assets/sfx/%s.ogg" % sound_name
		if not ResourceLoader.exists(path):
			path = "res://assets/sfx/%s.wav" % sound_name
		if not ResourceLoader.exists(path):
			continue
		var stream: AudioStream = load(path)
		if stream == null:
			continue
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.max_polyphony = 8
		add_child(player)
		_players[sound_name] = player


func play(sound_name: String, volume_db: float = 0.0, pitch_jitter: float = 0.05) -> void:
	var player: AudioStreamPlayer = _players.get(sound_name)
	if player == null:
		return
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.play()
