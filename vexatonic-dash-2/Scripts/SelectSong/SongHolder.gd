extends TextureRect
class_name SongHolder

const RANK_FILL := {
	GameEnums.Rank.None: 0.0,
	GameEnums.Rank.D: 0.0,
	GameEnums.Rank.C: 0.10,
	GameEnums.Rank.B: 0.25,
	GameEnums.Rank.A: 0.40,
	GameEnums.Rank.AA: 0.55,
	GameEnums.Rank.AAA: 0.70,
	GameEnums.Rank.S: 0.80,
	GameEnums.Rank.SS: 0.90,
	GameEnums.Rank.SSS: 0.97,
	GameEnums.Rank.V: 1.0,
}

@onready var artistName: Label = $ArtistName
@onready var songName: Control = $SongName
@onready var levelNumber: Label = $LevelNumber


func set_difficulty_style(color: Color, gradient: GradientTexture2D, pipe_shading: float,
		pulse_period: float, pulse_strength: float) -> void:
	TextureBorderHelper.set_border_color(self, color)
	var paint := material as ShaderMaterial
	paint.set_shader_parameter(&"v_rank_gradient", gradient)
	paint.set_shader_parameter(&"v_rank_pipe_shading", pipe_shading)
	paint.set_shader_parameter(&"v_rank_pulse_period", pulse_period)
	paint.set_shader_parameter(&"v_rank_pulse_strength", pulse_strength)


func set_song_metadata(metadata: LevelMetaData, diff: int, rank: int) -> void:
	artistName.text = metadata.artist
	songName._setup(metadata.name)
	levelNumber.text = str(metadata.difficulty[diff]) if metadata.difficulty.size() > diff else "-"
	set_instance_shader_parameter(&"fill_ratio", RANK_FILL.get(rank, 0.0))
	# 곡이 다른 슬롯으로 이동해도 붓 자국은 그대로 유지한다.
	set_instance_shader_parameter(&"brush_seed", float(metadata.name.hash() % 1024))
