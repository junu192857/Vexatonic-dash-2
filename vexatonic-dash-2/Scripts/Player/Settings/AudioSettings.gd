extends Resource
class_name AudioSettings

@export var sound_offset: float = 0
@export var master_volume: float = 100.0
@export var note_sound: GameEnums.NOTE_SOUND = GameEnums.NOTE_SOUND.Tap
@export var guide_sound_offset: float = 0.0
@export var judgement_sound_effect: GameEnums.JUDGEMENT_SFX = GameEnums.JUDGEMENT_SFX.Off


func apply_volume() -> void:
	master_volume = clampf(master_volume, 0.0, 100.0)
	AudioServer.set_bus_mute(0, master_volume == 0.0)
	if master_volume > 0.0:
		AudioServer.set_bus_volume_db(0, linear_to_db(master_volume / 100.0))


func set_volume(value: float) -> void:
	master_volume = value
	apply_volume()
