class_name PoseTrail
extends RefCounted
## Where another player's mage has been, played back a moment later. Messages over the internet come early, late, in
## clumps or in the wrong order; the short wait lets the mage walk evenly all the same. The wait grows on a bad
## connection and shrinks on a good one.

const TICK := 1.0 / 60.0  # one pose is sent every physics frame
const LEAST := 0.02
const MOST := 0.16
const GUESS := 0.1  # how long to keep walking when nothing comes in
const LEAP := 4.0  # further than this between two poses is a jump, not a walk
const WINDOW := 2.0

var wait := 0.05  # how far behind the newest pose we would like to be

var _poses: Array[Dictionary] = []  # "at" in the sender's seconds, "where", "yaw"; oldest first
var _head := 0.0  # the moment being shown, in the sender's seconds
var _clock := 0.0  # ours
var _early := INF  # smallest gap between the two clocks lately: the messages that took no detour
var _early_before := INF
var _window := 0.0
var _late := 0.0  # how much longer the slow messages take


func clear() -> void:
	_poses.clear()


func is_empty() -> bool:
	return _poses.is_empty()


## A message with the sender's frame number.
func add(frame: int, where: Vector3, yaw: float) -> void:
	var at := frame * TICK
	var gap := _clock - at
	if _clock - _window > WINDOW:
		_window = _clock
		_early_before = _early
		_early = INF
	_early = minf(_early, gap)
	_late = maxf(_late, gap - minf(_early, _early_before))
	var pose := {"at": at, "where": where, "yaw": yaw}
	var i := _poses.size()
	while i > 0 and _poses[i - 1].at > at:
		i -= 1
	if i > 0 and _poses[i - 1].at == at:
		return
	if _poses.is_empty():
		_head = at - wait
	_poses.insert(i, pose)


## Moves on in time and gives the pose to show: "where" and "yaw". Empty when nothing has come in yet.
func play(delta: float) -> Dictionary:
	_clock += delta
	if _poses.is_empty():
		return {}
	_late = maxf(0.0, _late - delta * 0.01)  # forgets a hiccup in a few seconds
	wait = clampf(_late + TICK, LEAST, MOST)
	# Catch up or hold back a little rather than skip.
	var ideal := _clock - minf(_early, _early_before) - wait
	var off := ideal - _head - delta
	_head += delta * (1.0 + clampf(off * 4.0, -0.12, 0.12)) if absf(off) < 0.3 else ideal - _head
	while _poses.size() > 2 and _poses[1].at <= _head:
		_poses.pop_front()
	var from := _poses[0]
	if _poses.size() == 1 or _head <= from.at:
		return from
	var to := _poses[1]
	if from.where.distance_to(to.where) > LEAP:
		return from if _head < to.at else to
	var part := minf((_head - from.at) / (to.at - from.at), 1.0 + GUESS / (to.at - from.at))
	return {"where": from.where + (to.where - from.where) * part, "yaw": lerp_angle(from.yaw, to.yaw, minf(part, 1.0))}
