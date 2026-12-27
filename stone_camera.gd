extends RefCounted

const Profile = preload("res://cinematic_profile.gd")

enum Event { ORDINARY, ROOK_CAPTURE, PROMOTION, QUEEN_CAPTURE, MATE }

var profile: Profile = Profile.new()
var event: int = Event.ORDINARY
var weight := 0.0
var room := 0.0
var focus := Vector3.ZERO
var anchor := Vector3.ZERO
var heading := 0.0
var yaw := 0.0
var distance := 4.8
var height := 1.4
var framing := 2.8
var destination := Vector3.ZERO
var king := Vector3.ZERO
var forward := Vector3.ZERO
var mate_attacker := Vector3.ZERO
var mate_king := Vector3.ZERO
var mate_pan := 0.0
var strike_actor := Vector3.ZERO
var strike_other := Vector3.ZERO
var strike_fit := 0.0


static func classify(capture: String, promotion: String, mate: bool) -> int:
	if mate:
		return Event.MATE
	if capture.to_lower() == "q":
		return Event.QUEEN_CAPTURE
	if not promotion.is_empty():
		return Event.PROMOTION
	if capture.to_lower() == "r":
		return Event.ROOK_CAPTURE
	return Event.ORDINARY


func begin(kind: int, from: Vector3, to: Vector3, checked_king: Vector3, baseline: float) -> void:
	reset()
	event = kind
	destination = to
	king = checked_king
	forward = (to - from).normalized()
	match event:
		Event.QUEEN_CAPTURE, Event.ROOK_CAPTURE:
			heading = _side_heading(forward, baseline)
			anchor = to - forward * 0.25
		Event.PROMOTION:
			heading = baseline - 25.0
			anchor = to
		Event.MATE:
			heading = baseline - 33.0
			anchor = to.lerp(king, 0.58)


func sample(progress: float, contact: float, actor: Vector3, lens_follow := 0.084,
		opponent := Vector3.INF, assembling := false) -> void:
	match event:
		Event.QUEEN_CAPTURE:
			weight = _window(progress, 0.06, contact - 0.05, 0.73, 0.99)
			room = _window(progress, 0.13, contact - 0.05, 0.70, 0.97)
			var hold := smoothstep(contact - 0.19, contact - 0.045, progress)
			strike_actor = actor
			strike_other = opponent if opponent.is_finite() else destination + forward * 0.21
			strike_fit = smoothstep(0.13, 0.36, progress)
			if profile.match_room_cut:
				# Frame the pair before cutting on the approach, using the same view in both rooms.
				room = _window(progress, 0.19, contact - 0.04, 0.72, 0.95)
				strike_fit = smoothstep(0.13, contact - 0.145, progress)
			var follow := profile.follow(inverse_lerp(contact + profile.queen_hold, 0.76, progress))
			focus = actor.lerp(strike_other, 0.51).lerp(destination - forward * 0.23, hold)
			focus += forward * follow * (profile.queen_follow_distance + lens_follow)
			focus.y = 0.56 + follow * profile.queen_follow_height
			yaw = heading + (1.0 - hold) * profile.queen_approach + follow * profile.queen_follow_yaw
			distance = 4.10
			height = lerpf(1.52, 1.02, hold) + follow * profile.queen_follow_height * 1.04
			framing = 2.50 + actor.distance_to(destination) * (1.0 - hold) * 0.59 + follow * lens_follow * 1.8
			if assembling:
				var reveal := smoothstep(contact + 0.09, 0.82, progress)
				focus = focus.lerp(destination + Vector3.UP * 0.77, reveal * 0.85)
				height += profile.promotion_rise * reveal * 0.52
				yaw += profile.promotion_orbit * reveal * 0.46
		Event.ROOK_CAPTURE:
			weight = 0.94 * _window(progress, 0.11, contact - 0.035, 0.69, 0.96)
			room = 0.96 * _window(progress, 0.16, contact, 0.67, 0.95)
			var brace := smoothstep(contact - 0.21, contact - 0.035, progress)
			var follow := profile.follow(inverse_lerp(contact + 0.025, 0.73, progress))
			strike_actor = actor
			strike_other = opponent if opponent.is_finite() else destination + forward * 0.22
			strike_fit = smoothstep(0.16, 0.40, progress)
			focus = actor.lerp(strike_other, 0.51).lerp(destination - forward * 0.22, brace)
			focus += forward * follow * lens_follow * 1.7
			focus.y = lerpf(0.52, 0.48, brace) + follow * profile.rook_follow_height
			yaw = heading + lerpf(profile.rook_approach, -2.0, brace) + follow * profile.rook_follow_yaw
			distance = 4.48
			height = lerpf(1.79, 1.18, brace) + follow * profile.rook_follow_height
			framing = 2.78 + actor.distance_to(destination) * (1.0 - brace) * 0.64 + follow * lens_follow * 1.8
		Event.PROMOTION:
			weight = _window(progress, 0.13, 0.44, 0.75, 0.98)
			room = 0.91 * _window(progress, 0.20, 0.49, 0.74, 0.95)
			var rise := smoothstep(contact + 0.035, 0.80, progress)
			var settle := smoothstep(0.77, 0.90, progress)
			focus = actor.lerp(destination, 0.7)
			focus.y = 0.45 + profile.promotion_rise * rise - 0.07 * settle
			yaw = heading + profile.promotion_orbit * (rise - settle * 0.10)
			distance = 4.5
			height = lerpf(0.78, 1.34 + profile.promotion_rise * 0.56, rise)
			framing = lerpf(3.21, 2.78, rise) + 0.09 * settle
		Event.MATE:
			weight = _window(progress, 0.06, 0.37, 0.82, 0.99)
			room = _window(progress, 0.16, 0.42, 0.79, 0.97)
			var pan := smoothstep(0.25, 0.52, progress)
			var finish := smoothstep(0.54, 0.78, progress)
			mate_attacker = actor
			mate_king = opponent if opponent.is_finite() else king
			mate_pan = pan
			focus = actor.lerp(king, pan * 0.54)
			focus.y = lerpf(0.57, 0.75, pan) + profile.mate_drop * finish
			yaw = heading + profile.mate_pan * pan + profile.mate_drop * 9.0 * finish
			distance = 4.5
			height = lerpf(1.27, 1.05, pan) + profile.mate_drop * finish
			framing = maxf(3.22, 1.7 + actor.distance_to(king) * lerpf(0.34, 0.81, pan))


func fit_mate(close_offset: Vector3, stage: Vector2, viewport_height: float, base: float) -> float:
	var view := close_offset.normalized()
	var horizontal := view.cross(Vector3.UP).normalized()
	var vertical := horizontal.cross(view)
	var fit := base
	for subject in [mate_attacker, mate_king]:
		var offset: Vector3 = subject + Vector3.UP * 0.53 - focus
		fit = maxf(fit, (absf(offset.dot(horizontal)) + 0.48) * 2.0 * viewport_height / stage.x)
		fit = maxf(fit, (absf(offset.dot(vertical)) + 0.62) * 2.0 * viewport_height / stage.y)
	return lerpf(base, fit, maxf(0.68, mate_pan))


func fit_capture(close_offset: Vector3, stage: Vector2, viewport_height: float, base: float) -> float:
	var view := close_offset.normalized()
	var horizontal := view.cross(Vector3.UP).normalized()
	var vertical := horizontal.cross(view)
	var portrait_padding := lerpf(0.49, 0.66, 1.0 - smoothstep(0.60, 1.20, stage.aspect()))
	var fit := base
	for subject in [strike_actor, strike_other]:
		for level: float in [0.02, 1.17]:
			var offset: Vector3 = subject + Vector3.UP * level - focus
			fit = maxf(fit, (absf(offset.dot(horizontal)) + portrait_padding) * 2.0 * viewport_height / stage.x)
			fit = maxf(fit, (absf(offset.dot(vertical)) + 0.29) * 2.0 * viewport_height / stage.y)
	return lerpf(base, fit, strike_fit)


func reset() -> void:
	event = Event.ORDINARY
	weight = 0.0
	room = 0.0
	strike_fit = 0.0


static func _window(progress: float, fade_in: float, full: float, fade_out: float, end: float) -> float:
	return smoothstep(fade_in, full, progress) * (1.0 - smoothstep(fade_out, end, progress))


static func _side_heading(direction: Vector3, baseline: float) -> float:
	var side := rad_to_deg(atan2(direction.x, direction.z)) + 90.0
	var angle := rad_to_deg(angle_difference(deg_to_rad(baseline), deg_to_rad(side)))
	if absf(angle) > 90.0:
		angle -= 180.0 * signf(angle)
	return baseline + angle
