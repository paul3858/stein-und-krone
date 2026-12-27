extends Resource

@export_group("Bedienung")
@export_range(0.06, 0.4, 0.01) var ui_seconds := 0.16
@export_range(0.18, 0.90, 0.02) var history_capture_seconds := 0.52
@export_range(0.18, 1.2, 0.02) var menu_reveal_seconds := 0.66
@export_range(0.45, 1.6, 0.05) var menu_crown_seconds := 0.95
@export_range(0.08, 0.35, 0.01) var menu_tip_hover_seconds := 0.16
@export_range(0.20, 0.70, 0.02) var menu_tip_confirm_seconds := 0.36
@export_range(0.2, 1.2, 0.02) var menu_example_dwell := 0.46
@export_range(0.4, 1.6, 0.02) var menu_example_hold := 0.76
@export_range(0.0, 0.4, 0.01) var menu_example_volume := 0.15
@export_range(0.06, 0.4, 0.01) var selection_seconds := 0.17
@export_range(0.0, 0.18, 0.01) var selection_lift := 0.08
@export_range(0.12, 0.35, 0.01) var invalid_drop_seconds := 0.23
@export_range(5.0, 40.0, 1.0) var drag_response := 26.0
@export_range(0.12, 0.56, 0.01) var drag_lift := 0.31
@export_range(0.07, 0.22, 0.01) var stone_break_delay := 0.105
@export_range(0.16, 0.55, 0.01) var gesture_preview_seconds := 0.28
@export_range(0.1, 0.55, 0.01) var gesture_preview_strength := 0.31
@export_range(0.28, 0.8, 0.01) var spawn_seconds := 0.50

@export_group("Kamera")
@export_range(0.3, 0.55, 0.01) var side_switch_seconds := 0.37
@export_range(0.12, 0.5, 0.01) var reduced_switch_seconds := 0.26
@export_range(0.0, 0.2, 0.005) var shake_distance := 0.085
@export_range(0.1, 0.4, 0.01) var shake_seconds := 0.23
@export_range(1.7, 3.5, 0.05) var rook_shot_seconds := 2.2
@export_range(2.0, 4.3, 0.05) var promotion_shot_seconds := 2.5
@export_range(2.4, 4.7, 0.05) var queen_shot_seconds := 2.9
@export_range(2.7, 5.0, 0.05) var mate_shot_seconds := 3.25
@export_range(0.8, 2.5, 0.05) var skippable_seconds := 1.2
@export_range(0.65, 1.3, 0.01) var cinematic_framing := 1.0
@export_range(0.12, 0.34, 0.01) var room_cut_feather := 0.27
@export_range(0.0, 1.5, 0.05) var move_camera_orbit := 1.0
@export_range(0.0, 0.16, 0.005) var capture_camera_zoom := 0.105
@export_range(0.0, 0.18, 0.005) var capture_lens_follow := 0.084

@export_group("Nahaufnahmen")
@export_range(0.0, 2.0, 0.05) var closeup_key_energy := 1.24
@export_range(0.0, 1.5, 0.05) var closeup_rim_energy := 0.79
@export_range(0.0, 1.5, 0.05) var contact_light_energy := 0.86
@export_range(0.08, 0.30, 0.01) var contact_light_seconds := 0.19
@export_range(0, 64, 1) var contact_particles := 26

@export_group("Stein und Licht")
@export_range(0, 120, 1) var dust_particles := 52
@export_range(0.06, 0.26, 0.01) var capture_reaction_seconds := 0.15
@export_range(0.40, 0.72, 0.01) var capture_contact_gap := 0.58
@export_range(0.0, 1.0, 0.02) var capture_imprint_strength := 0.76
@export_range(0.22, 0.8, 0.02) var capture_imprint_seconds := 0.58
@export_range(12, 48, 1) var maximum_shards := 28
@export_range(0.0, 2.0, 0.05) var light_energy := 0.85
@export_range(0.0, 1.0, 0.05) var hall_mist := 0.58

@export_group("Arenen")
@export_range(0.0, 1.6, 0.05) var arena_floor_light := 0.8
@export_range(0.0, 1.5, 0.05) var arena_beam_strength := 0.70
@export_range(0.0, 2.0, 0.05) var arena_surface_relief := 1.0
@export_range(0.0, 2.0, 0.05) var stone_lantern_energy := 1.38

@export_group("Wald")
@export_range(0.0, 0.06, 0.001) var forest_breeze := 0.018
@export_range(0.0, 1.0, 0.01) var forest_compatibility_vault_fill := 1.0
@export_range(0.42, 0.75, 0.01) var forest_grip_fraction := 0.62
@export_range(0.24, 0.64, 0.01) var forest_sink_seconds := 0.44

@export_group("Ton")
@export_range(0.0, 1.0, 0.05) var queen_resonance_volume := 0.92
