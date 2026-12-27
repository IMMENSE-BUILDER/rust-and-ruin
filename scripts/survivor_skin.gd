class_name SurvivorSkin
## Applies a SKIN_CATALOG palette to the single-mesh survivor models.

const MALE_SHADER := preload("res://shaders/survivor_skin.gdshader")
const FEMALE_SHADER := preload("res://shaders/female_jiggle.gdshader")
const MALE_MASK := preload("res://assets/textures/survivor_skin_mask.png")
const FEMALE_MASK := preload("res://assets/textures/survivor_female_skin_mask.png")
const MALE_LUMINANCE := 0.15
const FEMALE_LUMINANCE := 0.018


static func apply(model_root: Node3D, is_female: bool, skin: Dictionary) -> void:
	var mi := _find_body_mesh(model_root)
	if mi == null:
		return
	var mat := mi.get_surface_override_material(0) as ShaderMaterial
	if mat == null:
		mat = create_material(mi, FEMALE_SHADER if is_female else MALE_SHADER)
		if mat == null:
			return
		mi.set_surface_override_material(0, mat)
	mat.set_shader_parameter("skin_mask", FEMALE_MASK if is_female else MALE_MASK)
	mat.set_shader_parameter("reference_luminance", FEMALE_LUMINANCE if is_female else MALE_LUMINANCE)
	mat.set_shader_parameter("vest_color", skin["vest"])
	mat.set_shader_parameter("sleeves_color", skin["sleeves"])
	mat.set_shader_parameter("pants_color", skin["pants"])
	mat.set_shader_parameter("pack_color", skin["pack"])
	mat.set_shader_parameter("accent_color", skin["visor"])
	mat.set_shader_parameter("accent_glow", skin["visor_emission_energy"])


## Copies the imported PBR textures into a ShaderMaterial. Returns null if there is no albedo texture.
static func create_material(mi: MeshInstance3D, shader: Shader) -> ShaderMaterial:
	var std := mi.mesh.surface_get_material(0) as StandardMaterial3D
	if std == null or std.albedo_texture == null:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("albedo_tex", std.albedo_texture)
	if std.normal_texture:
		mat.set_shader_parameter("normal_tex", std.normal_texture)
	if std.roughness_texture:
		mat.set_shader_parameter("roughness_tex", std.roughness_texture)
	if std.metallic_texture:
		mat.set_shader_parameter("metallic_tex", std.metallic_texture)
	mat.next_pass = std.next_pass
	return mat


static func _find_body_mesh(model_root: Node3D) -> MeshInstance3D:
	if not is_instance_valid(model_root):
		return null
	for node in model_root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.skin != null and mi.mesh != null:
			return mi
	return null
