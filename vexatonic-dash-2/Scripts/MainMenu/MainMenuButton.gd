extends TextureRect
class_name MainMenuButton


func set_border_color(color: Color) -> void:
	TextureBorderHelper.set_border_color(self, color)
	TextureBorderHelper.set_border_color($LeftNoteTexture, color)
	TextureBorderHelper.set_border_color($RightNoteTexture, color)


func activate():
	$ReferenceRect.visible = true

func deactivate():
	$ReferenceRect.visible = false
