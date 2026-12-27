class_name WeaponVisuals
extends RefCounted


static func _make_mat(color: Color, metallic: float = 0.72, roughness: float = 0.42, emission_col: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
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


static func _add_cyl(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3(90.0, 0.0, 0.0)) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 10
	cm.material = mat
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


static func build_weapon(parent_pivot: Node3D, weapon_id: String, level: int, gun_color: Color, sight_color: Color) -> Dictionary:
	if not is_instance_valid(parent_pivot):
		return {}

	var old := parent_pivot.get_node_or_null("WeaponVisualRoot")
	if old:
		parent_pivot.remove_child(old)
		old.queue_free()

	var root := Node3D.new()
	root.name = "WeaponVisualRoot"
	parent_pivot.add_child(root)

	var lv := clampi(level, 1, 3)
	var m_gun := _make_mat(gun_color, 0.80, 0.40)
	var m_steel := _make_mat(gun_color.lightened(0.18), 0.88, 0.32)
	var m_poly := _make_mat(Color(0.11, 0.12, 0.13), 0.12, 0.78)
	var m_tan := _make_mat(Color(0.38, 0.32, 0.22), 0.10, 0.74)
	var m_olive := _make_mat(Color(0.22, 0.27, 0.18), 0.18, 0.70)
	var m_brass := _make_mat(Color(0.86, 0.68, 0.24), 0.90, 0.26)
	var m_sight := _make_mat(sight_color, 0.0, 0.28, sight_color, 0.85 if lv >= 2 else 0.55)
	var m_lv3_glow := _make_mat(Color(1.0, 0.55, 0.18), 0.0, 0.25, Color(1.0, 0.55, 0.18), 1.15)

	var muzzle_local := Vector3(0.0, 0.02, -0.78)
	var mag_size_vec := Vector3(0.06, 0.16, 0.08)
	var mag_color := Color(0.18, 0.19, 0.20)

	match weapon_id:
		"pistol":
			# Compact tactical 9mm pistol
			_add_box(root, Vector3(0.056, 0.052, 0.28), Vector3(0.0, 0.022, -0.10), m_gun) # Slide
			_add_box(root, Vector3(0.050, 0.036, 0.25), Vector3(0.0, -0.012, -0.09), m_poly) # Lower frame
			_add_box(root, Vector3(0.046, 0.115, 0.064), Vector3(0.0, -0.065, 0.01), m_poly, Vector3(14.0, 0.0, 0.0)) # Grip
			_add_box(root, Vector3(0.016, 0.014, 0.018), Vector3(0.0, 0.054, 0.01), m_sight) # Rear sight
			_add_box(root, Vector3(0.012, 0.014, 0.016), Vector3(0.0, 0.054, -0.22), m_sight) # Front sight
			_add_cyl(root, 0.014, 0.08, Vector3(0.0, 0.020, -0.25), m_steel) # Barrel tip
			mag_size_vec = Vector3(0.04, 0.12, 0.05)
			mag_color = Color(0.15, 0.16, 0.18)
			muzzle_local = Vector3(0.0, 0.024, -0.32)

			if lv >= 2:
				# Extended mag baseplate + ported compensator
				_add_box(root, Vector3(0.048, 0.045, 0.068), Vector3(0.0, -0.125, 0.028), m_steel, Vector3(14.0, 0.0, 0.0))
				_add_box(root, Vector3(0.052, 0.050, 0.095), Vector3(0.0, 0.016, -0.28), m_steel)
				muzzle_local = Vector3(0.0, 0.024, -0.37)

			if lv >= 3:
				# Tactical suppressor + underbarrel laser module
				_add_cyl(root, 0.024, 0.20, Vector3(0.0, 0.020, -0.40), m_poly)
				_add_box(root, Vector3(0.036, 0.030, 0.085), Vector3(0.0, -0.034, -0.19), m_tan)
				_add_box(root, Vector3(0.010, 0.010, 0.018), Vector3(0.0, -0.034, -0.24), m_lv3_glow)
				muzzle_local = Vector3(0.0, 0.024, -0.52)

		"smg":
			# Compact PDW-45 Vector SMG
			_add_box(root, Vector3(0.072, 0.092, 0.36), Vector3(0.0, 0.02, -0.10), m_gun) # Receiver
			_add_box(root, Vector3(0.048, 0.062, 0.18), Vector3(0.0, 0.012, 0.14), m_poly) # Folding stock
			_add_box(root, Vector3(0.048, 0.10, 0.06), Vector3(0.0, -0.065, 0.01), m_poly, Vector3(12.0, 0.0, 0.0)) # Pistol grip
			_add_box(root, Vector3(0.044, 0.19, 0.056), Vector3(0.0, -0.105, -0.14), m_steel, Vector3(-16.0, 0.0, 0.0)) # Stick mag
			_add_box(root, Vector3(0.038, 0.095, 0.042), Vector3(0.0, -0.070, -0.26), m_poly) # Vertical foregrip
			_add_cyl(root, 0.017, 0.14, Vector3(0.0, 0.024, -0.34), m_steel) # Barrel
			_add_box(root, Vector3(0.038, 0.034, 0.065), Vector3(0.0, 0.082, -0.08), m_poly) # Optic frame
			_add_box(root, Vector3(0.024, 0.018, 0.022), Vector3(0.0, 0.086, -0.08), m_sight) # Reflex lens
			mag_size_vec = Vector3(0.045, 0.19, 0.055)
			mag_color = Color(0.20, 0.21, 0.23)
			muzzle_local = Vector3(0.0, 0.024, -0.44)

			if lv >= 2:
				# Extended drum/twin mag + muzzle brake
				_add_cyl(root, 0.062, 0.075, Vector3(0.0, -0.14, -0.15), m_poly, Vector3(90.0, 0.0, 0.0))
				_add_box(root, Vector3(0.046, 0.046, 0.085), Vector3(0.0, 0.024, -0.42), m_steel)
				muzzle_local = Vector3(0.0, 0.024, -0.50)

			if lv >= 3:
				# Vented barrel shroud + holo sight upgrade
				_add_cyl(root, 0.032, 0.18, Vector3(0.0, 0.024, -0.38), m_tan)
				_add_box(root, Vector3(0.048, 0.044, 0.095), Vector3(0.0, 0.088, -0.08), m_steel)
				_add_box(root, Vector3(0.028, 0.022, 0.030), Vector3(0.0, 0.092, -0.08), m_lv3_glow)
				muzzle_local = Vector3(0.0, 0.024, -0.54)

		"shotgun":
			# M590 pump-action shotgun
			_add_box(root, Vector3(0.076, 0.098, 0.34), Vector3(0.0, 0.02, -0.08), m_gun) # Receiver
			_add_box(root, Vector3(0.058, 0.095, 0.26), Vector3(0.0, -0.012, 0.20), m_olive, Vector3(-6.0, 0.0, 0.0)) # Stock
			_add_box(root, Vector3(0.050, 0.105, 0.062), Vector3(0.0, -0.068, 0.04), m_olive, Vector3(16.0, 0.0, 0.0)) # Grip
			_add_cyl(root, 0.026, 0.52, Vector3(0.0, 0.040, -0.50), m_steel) # Barrel
			_add_cyl(root, 0.022, 0.44, Vector3(0.0, -0.012, -0.46), m_gun) # Magazine tube
			_add_box(root, Vector3(0.076, 0.070, 0.18), Vector3(0.0, -0.012, -0.44), m_olive) # Pump
			_add_box(root, Vector3(0.014, 0.018, 0.018), Vector3(0.0, 0.074, -0.74), m_sight) # Bead sight
			var m_shell := _make_mat(Color(0.74, 0.14, 0.10), 0.05, 0.55)
			for s_idx in range(4):
				_add_box(root, Vector3(0.022, 0.066, 0.024), Vector3(0.050, 0.026, -0.18 + float(s_idx) * 0.036), m_shell)
				_add_box(root, Vector3(0.024, 0.018, 0.026), Vector3(0.050, -0.010, -0.18 + float(s_idx) * 0.036), m_brass)
			mag_size_vec = Vector3(0.03, 0.07, 0.03)
			mag_color = Color(0.74, 0.14, 0.10)
			muzzle_local = Vector3(0.0, 0.040, -0.80)

			if lv >= 2:
				_add_cyl(root, 0.036, 0.09, Vector3(0.0, 0.040, -0.76), m_gun)
				_add_cyl(root, 0.024, 0.14, Vector3(0.0, -0.012, -0.70), m_steel)
				muzzle_local = Vector3(0.0, 0.040, -0.84)

			if lv >= 3:
				_add_box(root, Vector3(0.062, 0.022, 0.30), Vector3(0.0, 0.072, -0.42), m_tan)
				_add_box(root, Vector3(0.044, 0.042, 0.08), Vector3(0.0, 0.092, -0.06), m_steel)
				_add_box(root, Vector3(0.028, 0.024, 0.026), Vector3(0.0, 0.096, -0.06), m_lv3_glow)

		"lmg":
			# M249 Heavy SAW LMG
			_add_box(root, Vector3(0.105, 0.115, 0.54), Vector3(0.0, 0.02, -0.12), m_gun) # Heavy receiver
			_add_box(root, Vector3(0.072, 0.085, 0.24), Vector3(0.0, 0.005, 0.22), m_olive) # Heavy buttstock
			_add_box(root, Vector3(0.054, 0.11, 0.065), Vector3(0.0, -0.075, 0.04), m_poly, Vector3(12.0, 0.0, 0.0)) # Grip
			_add_box(root, Vector3(0.155, 0.145, 0.18), Vector3(-0.025, -0.105, -0.16), m_olive) # Box ammo drum
			_add_cyl(root, 0.040, 0.34, Vector3(0.0, 0.028, -0.50), m_steel) # Perforated shroud
			_add_cyl(root, 0.022, 0.30, Vector3(0.0, 0.024, -0.72), m_gun) # Heavy barrel
			_add_box(root, Vector3(0.026, 0.032, 0.14), Vector3(0.0, 0.098, -0.26), m_poly) # Carry handle
			# Folded bipod legs
			_add_cyl(root, 0.014, 0.26, Vector3(-0.048, -0.035, -0.56), m_steel)
			_add_cyl(root, 0.014, 0.26, Vector3(0.048, -0.035, -0.56), m_steel)
			_add_box(root, Vector3(0.026, 0.028, 0.032), Vector3(0.0, 0.094, -0.04), m_sight) # Iron/optic sight
			mag_size_vec = Vector3(0.13, 0.14, 0.15)
			mag_color = Color(0.24, 0.28, 0.19)
			muzzle_local = Vector3(0.0, 0.024, -0.90)

			if lv >= 2:
				# Expanded double box mag + heavy fluted muzzle booster
				_add_box(root, Vector3(0.20, 0.16, 0.21), Vector3(-0.03, -0.115, -0.16), m_tan)
				_add_cyl(root, 0.034, 0.11, Vector3(0.0, 0.024, -0.86), m_steel)
				muzzle_local = Vector3(0.0, 0.024, -0.95)

			if lv >= 3:
				# Visible brass ammo belt + thermal holo sight + titanium heat-shield
				for b in range(5):
					var bx := -0.075 + float(b) * 0.018
					var by := -0.035 + float(b) * 0.018
					_add_box(root, Vector3(0.016, 0.014, 0.055), Vector3(bx, by, -0.15), m_brass, Vector3(0.0, 0.0, -28.0))
				_add_box(root, Vector3(0.056, 0.048, 0.11), Vector3(0.0, 0.102, -0.04), m_steel)
				_add_box(root, Vector3(0.032, 0.026, 0.034), Vector3(0.0, 0.106, -0.04), m_lv3_glow)
				muzzle_local = Vector3(0.0, 0.024, -0.98)

		"launcher":
			# MGL-32 Rotary Multi-Shot Grenade / Rocket Launcher
			_add_box(root, Vector3(0.095, 0.105, 0.40), Vector3(0.0, 0.03, -0.10), m_gun) # Frame
			_add_box(root, Vector3(0.062, 0.088, 0.22), Vector3(0.0, 0.005, 0.20), m_olive) # Stock
			_add_box(root, Vector3(0.052, 0.115, 0.065), Vector3(0.0, -0.070, 0.04), m_olive, Vector3(14.0, 0.0, 0.0)) # Grip
			_add_box(root, Vector3(0.046, 0.11, 0.052), Vector3(0.0, -0.092, -0.44), m_poly) # Vertical foregrip
			# Bulky 6-chamber rotary cylinder drum
			_add_cyl(root, 0.108, 0.175, Vector3(0.0, -0.015, -0.16), m_steel)
			for c_idx in range(6):
				var ang := float(c_idx) * (TAU / 6.0)
				var cx := cos(ang) * 0.062
				var cy := -0.015 + sin(ang) * 0.062
				_add_cyl(root, 0.026, 0.185, Vector3(cx, cy, -0.16), m_olive)
			# Heavy flared launcher barrel & top Picatinny rail
			_add_cyl(root, 0.046, 0.36, Vector3(0.0, 0.032, -0.46), m_steel)
			_add_cyl(root, 0.058, 0.085, Vector3(0.0, 0.032, -0.66), m_gun) # Flared muzzle brake
			_add_box(root, Vector3(0.052, 0.022, 0.34), Vector3(0.0, 0.096, -0.26), m_poly) # Top rail
			_add_box(root, Vector3(0.038, 0.036, 0.075), Vector3(0.0, 0.124, -0.18), m_poly) # Sight housing
			_add_box(root, Vector3(0.024, 0.020, 0.024), Vector3(0.0, 0.126, -0.18), m_sight) # Optic lens
			mag_size_vec = Vector3(0.16, 0.16, 0.17)
			mag_color = Color(0.24, 0.27, 0.21)
			muzzle_local = Vector3(0.0, 0.032, -0.74)

			if lv >= 2:
				# Extended titanium shroud + side brass band + tactical laser module
				_add_box(root, Vector3(0.098, 0.085, 0.28), Vector3(0.0, 0.032, -0.45), m_tan)
				_add_cyl(root, 0.114, 0.04, Vector3(0.0, -0.015, -0.16), m_brass)
				_add_box(root, Vector3(0.036, 0.032, 0.09), Vector3(0.058, 0.032, -0.52), m_poly)
				_add_box(root, Vector3(0.012, 0.012, 0.02), Vector3(0.058, 0.032, -0.57), m_sight)
				muzzle_local = Vector3(0.0, 0.032, -0.78)

			if lv >= 3:
				# Thermal dual-optic + glowing warhead chamber ring + heavy compensator
				_add_cyl(root, 0.034, 0.15, Vector3(0.0, 0.132, -0.18), m_steel)
				_add_box(root, Vector3(0.020, 0.018, 0.085), Vector3(0.0, 0.160, -0.18), m_lv3_glow)
				_add_cyl(root, 0.066, 0.12, Vector3(0.0, 0.032, -0.72), m_steel)
				muzzle_local = Vector3(0.0, 0.032, -0.84)

		_:
			# "ar": MK-16 Carbine Assault Rifle
			_add_box(root, Vector3(0.072, 0.095, 0.44), Vector3(0.0, 0.02, -0.10), m_gun) # Receiver
			_add_box(root, Vector3(0.054, 0.088, 0.22), Vector3(0.0, 0.005, 0.20), m_poly) # Buttstock
			_add_box(root, Vector3(0.048, 0.105, 0.06), Vector3(0.0, -0.070, 0.02), m_poly, Vector3(14.0, 0.0, 0.0)) # Pistol grip
			_add_box(root, Vector3(0.050, 0.175, 0.074), Vector3(0.0, -0.105, -0.16), m_steel, Vector3(-12.0, 0.0, 0.0)) # Curved mag
			_add_box(root, Vector3(0.064, 0.068, 0.24), Vector3(0.0, 0.022, -0.40), m_poly) # Railed handguard
			_add_cyl(root, 0.018, 0.28, Vector3(0.0, 0.024, -0.62), m_steel) # Barrel
			_add_box(root, Vector3(0.036, 0.034, 0.082), Vector3(0.0, 0.088, -0.06), m_poly) # Red-dot housing
			_add_box(root, Vector3(0.022, 0.018, 0.026), Vector3(0.0, 0.090, -0.06), m_sight) # Red-dot lens
			mag_size_vec = Vector3(0.055, 0.16, 0.075)
			mag_color = Color(0.18, 0.19, 0.20)
			muzzle_local = Vector3(0.0, 0.024, -0.78)

			if lv >= 2:
				# Angled foregrip + tan rail covers + muzzle brake
				_add_box(root, Vector3(0.042, 0.075, 0.058), Vector3(0.0, -0.045, -0.42), m_tan, Vector3(-28.0, 0.0, 0.0))
				_add_box(root, Vector3(0.076, 0.034, 0.20), Vector3(0.0, 0.022, -0.40), m_tan)
				_add_box(root, Vector3(0.042, 0.042, 0.078), Vector3(0.0, 0.024, -0.76), m_steel)
				muzzle_local = Vector3(0.0, 0.024, -0.82)

			if lv >= 3:
				# Magnified ACOG optic + coupled twin mags + extended match barrel
				_add_box(root, Vector3(0.050, 0.175, 0.074), Vector3(0.058, -0.105, -0.16), m_tan, Vector3(-12.0, 0.0, 0.0))
				_add_cyl(root, 0.026, 0.14, Vector3(0.0, 0.096, -0.07), m_steel)
				_add_box(root, Vector3(0.016, 0.014, 0.09), Vector3(0.0, 0.124, -0.07), m_lv3_glow)
				_add_cyl(root, 0.020, 0.12, Vector3(0.0, 0.024, -0.82), m_gun)
				muzzle_local = Vector3(0.0, 0.024, -0.90)

	return {
		"root": root,
		"muzzle_local": muzzle_local,
		"mag_size_vec": mag_size_vec,
		"mag_color": mag_color,
	}
