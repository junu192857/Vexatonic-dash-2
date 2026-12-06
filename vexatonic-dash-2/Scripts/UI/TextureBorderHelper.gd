extends RefCounted
class_name TextureBorderHelper

const UNIQUE_MATERIAL_META := &"_texture_border_material_is_unique"


static func set_border_color(target: CanvasItem, color: Color) -> void:
	if target == null:
		return

	var shader_material := target.material as ShaderMaterial
	if shader_material == null:
		push_warning("TextureBorderHelper requires a ShaderMaterial: %s" % target.get_path())
		return

	if not target.has_meta(UNIQUE_MATERIAL_META):
		shader_material = shader_material.duplicate() as ShaderMaterial
		target.material = shader_material
		target.set_meta(UNIQUE_MATERIAL_META, true)

	shader_material.set_shader_parameter("border_color", color)
