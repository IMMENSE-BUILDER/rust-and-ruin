class_name ArmorVisuals
extends RefCounted


static func _make_mat(color: Color, metallic: float = 0.15, roughness: float = 0.72, emission_col: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission_col
		m.emission_energy_multiplier = emission_energy
	return m


static func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 12
	cm.material = mat
	mi.mesh = cm
	mi.position = pos
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


## Builds a 3D wearable armor/jacket model onto `parent_root`.
## When `for_shop_display` is true, also builds a sleek tactical mannequin stand base so the jacket/armor reads unmistakably in the 3D shop.
static func build_armor(parent_root: Node3D, armor_id: String, level: int, for_shop_display: bool = false) -> Node3D:
	if not is_instance_valid(parent_root):
		return null

	var old := parent_root.get_node_or_null("ArmorVisualRoot")
	if old:
		parent_root.remove_child(old)
		old.queue_free()

	if armor_id == "" and not for_shop_display:
		return null

	var root := Node3D.new()
	root.name = "ArmorVisualRoot"
	parent_root.add_child(root)

	var lv := clampi(level, 1, 3)

	# When attached to the player TorsoPivot, torso local center is around y = 0.24..0.28 above hip pivot (0.78).
	# For shop display, center nicely around y = 0.34 above the pedestal top.
	var y_off := 0.34 if for_shop_display else 0.26

	var m_dark := _make_mat(Color(0.12, 0.13, 0.15), 0.15, 0.78)
	var m_olive := _make_mat(Color(0.24, 0.29, 0.19), 0.08, 0.82)
	var m_tan := _make_mat(Color(0.48, 0.39, 0.26), 0.10, 0.76)
	var m_steel := _make_mat(Color(0.26, 0.29, 0.33), 0.82, 0.36)
	var m_gunmetal := _make_mat(Color(0.16, 0.18, 0.21), 0.85, 0.34)
	var m_kevlar := _make_mat(Color(0.18, 0.20, 0.22), 0.22, 0.65)
	var m_brass := _make_mat(Color(0.84, 0.64, 0.22), 0.85, 0.30)
	var m_hazard := _make_mat(Color(0.92, 0.56, 0.14), 0.20, 0.45, Color(0.92, 0.56, 0.14), 0.35 if lv >= 2 else 0.15)
	var m_glow := _make_mat(Color(0.25, 0.90, 1.0), 0.0, 0.25, Color(0.25, 0.90, 1.0), 1.15)
	var m_lv3_amber := _make_mat(Color(1.0, 0.62, 0.20), 0.0, 0.25, Color(1.0, 0.62, 0.20), 1.2)

	if for_shop_display:
		# Sleek dark mannequin core spine & shoulder bar
		var m_mannequin := _make_mat(Color(0.09, 0.10, 0.11), 0.55, 0.45)
		_add_cyl(root, 0.035, 0.56, Vector3(0.0, 0.28, 0.0), m_mannequin)
		_add_cyl(root, 0.15, 0.05, Vector3(0.0, 0.03, 0.0), m_steel)
		_add_box(root, Vector3(0.14, 0.11, 0.12), Vector3(0.0, y_off + 0.30, 0.0), m_mannequin)

	match armor_id:
		"tactical_jacket":
			# Olive field jacket body + layered collar + sleeves + coyote chest rig
			_add_box(root, Vector3(0.46, 0.50, 0.28), Vector3(0.0, y_off, 0.0), m_olive) # Jacket torso shell
			_add_box(root, Vector3(0.48, 0.10, 0.30), Vector3(0.0, y_off - 0.22, 0.0), m_olive) # Hem flare
			# High tactical collar
			_add_box(root, Vector3(0.24, 0.10, 0.045), Vector3(0.0, y_off + 0.27, 0.11), m_olive)
			_add_box(root, Vector3(0.05, 0.10, 0.22), Vector3(-0.11, y_off + 0.27, 0.01), m_olive)
			_add_box(root, Vector3(0.05, 0.10, 0.22), Vector3(0.11, y_off + 0.27, 0.01), m_olive)
			# Front zipper & chest plate carrier
			_add_box(root, Vector3(0.035, 0.46, 0.02), Vector3(0.0, y_off, -0.145), m_dark)
			_add_box(root, Vector3(0.30, 0.26, 0.055), Vector3(0.0, y_off + 0.05, -0.155), m_tan) # Chest rig
			_add_box(root, Vector3(0.30, 0.24, 0.050), Vector3(0.0, y_off + 0.05, 0.155), m_tan) # Back plate
			# Shoulder straps
			_add_box(root, Vector3(0.075, 0.045, 0.27), Vector3(-0.14, y_off + 0.25, 0.0), m_tan)
			_add_box(root, Vector3(0.075, 0.045, 0.27), Vector3(0.14, y_off + 0.25, 0.0), m_tan)
			# Tactical chest mag pouches
			for px in [-0.09, 0.0, 0.09]:
				_add_box(root, Vector3(0.068, 0.11, 0.045), Vector3(px, y_off - 0.06, -0.185), m_dark)
				_add_box(root, Vector3(0.064, 0.025, 0.048), Vector3(px, y_off - 0.01, -0.186), m_tan)
			# Utility belt
			_add_box(root, Vector3(0.49, 0.065, 0.31), Vector3(0.0, y_off - 0.19, 0.0), m_dark)
			_add_box(root, Vector3(0.09, 0.075, 0.03), Vector3(0.0, y_off - 0.19, -0.16), m_brass)

			if for_shop_display:
				# Sleeves & elbow pads for clear jacket silhouette
				_add_box(root, Vector3(0.13, 0.38, 0.14), Vector3(-0.30, y_off + 0.04, 0.0), m_olive, Vector3(0.0, 0.0, -10.0))
				_add_box(root, Vector3(0.13, 0.38, 0.14), Vector3(0.30, y_off + 0.04, 0.0), m_olive, Vector3(0.0, 0.0, 10.0))
				_add_box(root, Vector3(0.145, 0.08, 0.155), Vector3(-0.31, y_off + 0.18, 0.0), m_tan, Vector3(0.0, 0.0, -10.0))
				_add_box(root, Vector3(0.145, 0.08, 0.155), Vector3(0.31, y_off + 0.18, 0.0), m_tan, Vector3(0.0, 0.0, 10.0))
			else:
				# Shoulder pads attached on torso sides
				_add_box(root, Vector3(0.11, 0.12, 0.18), Vector3(-0.26, y_off + 0.18, 0.0), m_tan, Vector3(0.0, 0.0, 12.0))
				_add_box(root, Vector3(0.11, 0.12, 0.18), Vector3(0.26, y_off + 0.18, 0.0), m_tan, Vector3(0.0, 0.0, -12.0))

			if lv >= 2:
				# Composite Kevlar side plates + shoulder radio module
				_add_box(root, Vector3(0.055, 0.22, 0.18), Vector3(-0.24, y_off + 0.01, 0.0), m_kevlar)
				_add_box(root, Vector3(0.055, 0.22, 0.18), Vector3(0.24, y_off + 0.01, 0.0), m_kevlar)
				_add_box(root, Vector3(0.06, 0.09, 0.04), Vector3(-0.12, y_off + 0.15, -0.18), m_steel)
				_add_box(root, Vector3(0.018, 0.018, 0.02), Vector3(-0.12, y_off + 0.18, -0.20), m_glow)

			if lv >= 3:
				# Spec-Ops ceramic chest insert + glowing stim pack strip
				_add_box(root, Vector3(0.22, 0.14, 0.03), Vector3(0.0, y_off + 0.11, -0.185), m_steel)
				_add_box(root, Vector3(0.14, 0.022, 0.025), Vector3(0.0, y_off + 0.14, -0.202), m_glow)

		_:
			# "heavy_armor": Bulky Ballistic Armor Vest + Pauldrons + Trauma Plates
			_add_box(root, Vector3(0.50, 0.50, 0.34), Vector3(0.0, y_off, 0.0), m_kevlar) # Ballistic core carrier
			# Angled front & back steel trauma plates
			_add_box(root, Vector3(0.38, 0.34, 0.075), Vector3(0.0, y_off + 0.04, -0.185), m_gunmetal)
			_add_box(root, Vector3(0.30, 0.22, 0.045), Vector3(0.0, y_off + 0.07, -0.215), m_steel)
			_add_box(root, Vector3(0.38, 0.36, 0.075), Vector3(0.0, y_off + 0.04, 0.185), m_gunmetal)
			# Reinforced ballistic collar guard
			_add_box(root, Vector3(0.32, 0.11, 0.065), Vector3(0.0, y_off + 0.26, 0.14), m_steel)
			_add_box(root, Vector3(0.07, 0.10, 0.26), Vector3(-0.14, y_off + 0.26, 0.0), m_steel)
			_add_box(root, Vector3(0.07, 0.10, 0.26), Vector3(0.14, y_off + 0.26, 0.0), m_steel)
			# Heavy abdominal & groin armor apron
			_add_box(root, Vector3(0.34, 0.14, 0.065), Vector3(0.0, y_off - 0.18, -0.185), m_gunmetal, Vector3(-8.0, 0.0, 0.0))
			# Heavy belt & armor side ribs
			_add_box(root, Vector3(0.54, 0.08, 0.36), Vector3(0.0, y_off - 0.18, 0.0), m_dark)
			_add_box(root, Vector3(0.06, 0.24, 0.24), Vector3(-0.26, y_off - 0.02, 0.0), m_steel)
			_add_box(root, Vector3(0.06, 0.24, 0.24), Vector3(0.26, y_off - 0.02, 0.0), m_steel)
			# Heavy shoulder pauldrons
			_add_box(root, Vector3(0.16, 0.16, 0.26), Vector3(-0.31, y_off + 0.18, 0.0), m_gunmetal, Vector3(0.0, 0.0, 16.0))
			_add_box(root, Vector3(0.16, 0.16, 0.26), Vector3(0.31, y_off + 0.18, 0.0), m_gunmetal, Vector3(0.0, 0.0, -16.0))
			_add_box(root, Vector3(0.17, 0.04, 0.22), Vector3(-0.32, y_off + 0.22, 0.0), m_hazard, Vector3(0.0, 0.0, 16.0))
			_add_box(root, Vector3(0.17, 0.04, 0.22), Vector3(0.32, y_off + 0.22, 0.0), m_hazard, Vector3(0.0, 0.0, -16.0))

			if for_shop_display:
				# Armored forearm gauntlets floating in formation
				_add_box(root, Vector3(0.13, 0.24, 0.14), Vector3(-0.34, y_off - 0.04, 0.0), m_steel, Vector3(0.0, 0.0, -8.0))
				_add_box(root, Vector3(0.13, 0.24, 0.14), Vector3(0.34, y_off - 0.04, 0.0), m_steel, Vector3(0.0, 0.0, 8.0))

			if lv >= 2:
				# Layered ceramic-titanium upper chest & heavy pauldron secondary plates
				_add_box(root, Vector3(0.26, 0.10, 0.04), Vector3(0.0, y_off + 0.15, -0.23), m_steel)
				_add_box(root, Vector3(0.15, 0.11, 0.22), Vector3(-0.35, y_off + 0.10, 0.0), m_steel, Vector3(0.0, 0.0, 14.0))
				_add_box(root, Vector3(0.15, 0.11, 0.22), Vector3(0.35, y_off + 0.10, 0.0), m_steel, Vector3(0.0, 0.0, -14.0))

			if lv >= 3:
				# Juggernaut exo-frame chest core & shoulder emitters
				_add_box(root, Vector3(0.16, 0.032, 0.03), Vector3(0.0, y_off + 0.12, -0.245), m_lv3_amber)
				_add_box(root, Vector3(0.09, 0.12, 0.08), Vector3(-0.22, y_off + 0.29, 0.12), m_gunmetal)
				_add_box(root, Vector3(0.09, 0.12, 0.08), Vector3(0.22, y_off + 0.29, 0.12), m_gunmetal)
				_add_box(root, Vector3(0.05, 0.03, 0.03), Vector3(-0.22, y_off + 0.34, 0.12), m_lv3_amber)
				_add_box(root, Vector3(0.05, 0.03, 0.03), Vector3(0.22, y_off + 0.34, 0.12), m_lv3_amber)

	return root
