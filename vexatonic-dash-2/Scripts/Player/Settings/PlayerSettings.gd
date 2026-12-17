extends PlayerSection
class_name PlayerSettings

@export var gameplay := GameplaySettings.new()
@export var audio := AudioSettings.new()
@export var display := DisplaySettings.new()


func prepare() -> Error:
	var err := super.prepare()
	if err != OK:
		return err
	if gameplay == null or audio == null or display == null:
		return ERR_FILE_CORRUPT
	if gameplay.selected_difficulty < 0 or gameplay.selected_difficulty >= GameConstants.DIFFICULTY_NAMES.size():
		return ERR_FILE_CORRUPT
	if gameplay.gamemode not in GameEnums.GAMEMODE.values() or gameplay.track_skip not in GameEnums.TRACK_SKIP.values():
		return ERR_FILE_CORRUPT
	if audio.note_sound not in GameEnums.NOTE_SOUND.values() or audio.judgement_sound_effect not in GameEnums.JUDGEMENT_SFX.values():
		return ERR_FILE_CORRUPT
	if display.score_display not in GameEnums.SCORE_DISPLAY.values() or display.suregi_connector_display not in GameEnums.SUREGI_CONNECTOR_DISPLAY.values():
		return ERR_FILE_CORRUPT
	for mode in [display.vexatonic_display, display.sparklic_display, display.wild_display]:
		if mode not in GameEnums.JUDGEMENT_DISPLAY.values():
			return ERR_FILE_CORRUPT
	return OK
