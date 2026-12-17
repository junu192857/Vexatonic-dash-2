extends TextureRect
class_name SongHolder

@onready var artistName: Label = $ArtistName
@onready var songName: Control = $SongName
@onready var levelNumber: Label = $LevelNumber


func set_border_color(color: Color) -> void:
	TextureBorderHelper.set_border_color(self, color)


func set_song_metadata(metadata: LevelMetaData):
	artistName.text = metadata.artist
	songName._setup(metadata.name)
	var diff = PlayerManager.gameplay.selected_difficulty
	levelNumber.text = str(metadata.difficulty[diff]) if metadata.difficulty.size() > diff else "-"
