extends Control

# Same hues as SelectManager's difficulty accents; the textures control brightness.
const TINTS := [Color(0.6, 1.0, 0.4), Color(1.0, 0.65, 0.2), Color(0.8, 0.4, 1.0)]

func setup(metadata: LevelMetaData, difficulty: int) -> void:
	var tint: Color = TINTS[difficulty]
	$DifficultyPanel.color = tint
	$SongPanel.color = tint
	var level := str(metadata.difficulty[difficulty]) if difficulty < metadata.difficulty.size() else "-"
	$DifficultyPanel/Difficulty.text = "%s  %s" % [GameConstants.DIFFICULTY_NAMES[difficulty], level]

	var title: Label = $SongPanel/SongTitle
	title.text = metadata.name
	var font := title.get_theme_font("font")
	var font_size := 36
	while font_size > 19 and font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > title.size.x:
		font_size -= 1
	title.add_theme_font_size_override("font_size", font_size)
