extends RefCounted
## Analytic film-space motion. No physics state is retained between samples.
## Distances and heights use world units, time is in seconds.

## Air drag acts during the initial flight. Ground friction then slows the
## fragment, including during its small settling bounces.
static func distance(t: float, lift: float, gravity: float, speed: float,
		air_drag: float, ground_drag: float) -> float:
	var time := maxf(t, 0.0)
	var flight := 2.0 * maxf(lift, 0.0) / maxf(gravity, 0.01)
	var air_time := minf(time, flight)
	var air := maxf(air_drag, 0.001)
	var ground := maxf(ground_drag, 0.001)
	var airborne := speed * (1.0 - exp(-air * air_time)) / air
	var landing_speed := speed * exp(-air * air_time)
	return airborne + landing_speed * (1.0 - exp(-ground * maxf(0.0, time - flight))) / ground

## Each bounce loses vertical speed. Three diminishing hops are enough for
## the visible settling period; the final position is exactly on the floor.
static func height(t: float, lift: float, gravity: float, restitution: float) -> float:
	var remaining := maxf(t, 0.0)
	var velocity := maxf(lift, 0.0)
	var g := maxf(gravity, 0.01)
	var loss := clampf(restitution, 0.0, 0.75)
	for _hop in range(4):
		var flight := 2.0 * velocity / g
		if remaining <= flight:
			return maxf(0.0, velocity * remaining - 0.5 * g * remaining * remaining)
		remaining -= flight
		velocity *= loss
	return 0.0

## Angular travel slows continuously after the first ground contact.
static func spin_time(t: float, lift: float, gravity: float, friction: float) -> float:
	var time := maxf(t, 0.0)
	var flight := 2.0 * maxf(lift, 0.0) / maxf(gravity, 0.01)
	var spin_drag := maxf(friction * 0.65, 0.001)
	return minf(time, flight) + (1.0 - exp(-spin_drag * maxf(0.0, time - flight))) / spin_drag
