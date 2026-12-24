extends Node
## Game-feel helpers: screen shake, hit-stop, floating text, telegraphs and
## spawning things into the current map's layers.

var shake_strength := 0.0
var entities = null
var ground_fx = null
var top_fx = null
## The current map's squad director (see Squad), or null.
var squad: Squad = null
## Whatever's attack is landing right now (set by Telegraph while it hits),
## so the player can tell the hooded figure's blows apart (HoodedFigure.spare).
var hitter = null
var _area_frame := -1
var _hitstop := false
## Damage numbers and effect texts on screen, oldest first (see number, text).
var _numbers: Array = []
var _texts: Array = []
## At most this many damage numbers at once: the oldest go first.
const MAX_NUMBERS := 10
## Hits on the same target this close together share one number.
const MERGE_TIME := 0.45
const CRIT_FEEL_GAP := 300
var _last_crit_feel := -100000


## The part of the world the camera shows, updated every frame.
var view_rect := Rect2()


func _process(delta: float) -> void:
	shake_strength = move_toward(shake_strength, 0.0, 30.0 * delta)
	var vp := get_viewport()
	if vp != null:
		view_rect = vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()


## True when pos is on screen or within margin pixels of it.
func near_view(pos: Vector2, margin: float) -> bool:
	return view_rect.grow(margin).has_point(pos)


func set_layers(p_entities: Node2D, p_ground: Node2D, p_top: Node2D) -> void:
	entities = p_entities
	ground_fx = p_ground
	top_fx = p_top


## The game's normal speed: 1, except when a video speeds a fight up.
var base_scale := 1.0


func clear_layers() -> void:
	entities = null
	ground_fx = null
	top_fx = null
	squad = null
	Engine.time_scale = base_scale
	_hitstop = false
	shake_strength = 0.0


func _valid(n) -> bool:
	return n != null and is_instance_valid(n) and n.is_inside_tree()


func shake(amount: float) -> void:
	if not Settings.screen_shake:
		return
	shake_strength = maxf(shake_strength, amount)


func hitstop(duration: float = 0.05) -> void:
	if _hitstop:
		return
	_hitstop = true
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = _rest_scale()
	_hitstop = false


## Slow motion for [param seconds] of real time (a perfect dodge). A hit-stop
## during it goes back to slow motion, not full speed.
const SLOW_SCALE := 0.3
var _slow_until := 0


func slowmo(seconds: float) -> void:
	_slow_until = Time.get_ticks_msec() + int(seconds * 1000.0)
	if not _hitstop:
		Engine.time_scale = SLOW_SCALE
	await get_tree().create_timer(seconds, true, false, true).timeout
	if not _hitstop and Time.get_ticks_msec() >= _slow_until - 5:
		Engine.time_scale = base_scale


func _rest_scale() -> float:
	return SLOW_SCALE if Time.get_ticks_msec() < _slow_until else base_scale


func add_entity(node: Node2D) -> bool:
	if not _valid(entities):
		node.queue_free()
		return false
	entities.add_child(node)
	return true


func add_ground(node: Node2D) -> bool:
	if not _valid(ground_fx):
		node.queue_free()
		return false
	ground_fx.add_child(node)
	return true


func add_top(node: Node2D) -> bool:
	if not _valid(top_fx):
		node.queue_free()
		return false
	top_fx.add_child(node)
	return true


## A short floating message (pickups, "Miss", skill names). A new one
## that would land on top of another recent one moves up above it.
func text(pos: Vector2, txt: String, color: Color = Color.WHITE, font_size: int = 16) -> void:
	_texts = _texts.filter(func(n) -> bool: return is_instance_valid(n) and not n.is_queued_for_deletion())
	for n in _texts:
		var other := n as FloatText
		if other.age < 0.45 and absf(other.position.x - pos.x) < 70.0 and absf(other.position.y - pos.y) < 20.0:
			pos.y = other.position.y - 20.0
	var t := FloatText.new()
	t.text = txt
	t.color = color
	t.font_size = font_size
	t.position = pos
	if add_top(t):
		_texts.append(t)


## Damage numbers get bigger as they grow, Disgaea-style, and are shortened
## (12.4K, 3.10M) so they never cover the fight. Quick hits on the same
## target add up into one number, and only MAX_NUMBERS show at once.
func number(pos: Vector2, amount: float, crit: bool, color: Color, target: Object = null) -> void:
	_numbers = _numbers.filter(func(n) -> bool: return is_instance_valid(n) and not n.is_queued_for_deletion())
	var id := target.get_instance_id() if target != null else 0
	if id != 0:
		for n in _numbers:
			var ft := n as FloatText
			if ft.owner_id == id and ft.age < MERGE_TIME:
				# A critical hit in the mix shows the total as critical.
				var total := ft.amount + amount
				ft.crit = ft.crit or crit
				ft.color = Color(1.0, 0.85, 0.2) if ft.crit else ft.color
				ft.merge(pos, amount, _number_text(total, ft.crit), _number_size(total, ft.crit))
				return
	# Don't land on top of a number that's still rising there.
	for n in _numbers:
		var other := n as FloatText
		if other.age < 0.6 and absf(other.position.x - pos.x) < 60.0 and absf(other.position.y - pos.y) < 22.0:
			pos.y = other.position.y - 22.0
	while _numbers.size() >= MAX_NUMBERS:
		var old = _numbers.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var t := FloatText.new()
	t.text = _number_text(amount, crit)
	t.color = Color(1.0, 0.85, 0.2) if crit else color
	t.font_size = _number_size(amount, crit)
	t.position = pos
	t.is_number = true
	t.owner_id = id
	t.amount = amount
	t.crit = crit
	if add_top(t):
		_numbers.append(t)
	if amount >= 1000000.0:
		shake(3.0)


func _number_text(amount: float, crit: bool) -> String:
	return CombatMath.fmt_short(amount) + ("!" if crit else "")


func _number_size(amount: float, crit: bool) -> int:
	var digits := str(int(absf(amount))).length()
	var size := 17 + clampi(digits - 3, 0, 6) * 2
	return size + 6 if crit else size


## A critical hit you land: a brief freeze and a small shake, so big hits
## feel big (ordinary hits don't shake the screen).
## At most one every CRIT_FEEL_GAP seconds, so fast critical builds don't
## stutter.
func crit_feel() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_crit_feel < CRIT_FEEL_GAP:
		return
	_last_crit_feel = now
	hitstop(0.06)
	shake(3.0)


func burst(pos: Vector2, color: Color, radius: float = 30.0, duration: float = 0.35) -> void:
	var b := Burst.new()
	b.color = color
	b.max_radius = radius
	b.duration = duration
	b.position = pos
	add_top(b)


## Everyone an attack aimed at [param group] can hit. The hooded figure
## fights everyone: monsters' and the Banner's attacks hit him too, and his
## own attacks hit everyone but him.
func victims(tree: SceneTree, group: String, source) -> Array:
	var list: Array = tree.get_nodes_in_group(group)
	if group == "enemies":
		# Your side's attacks also light explosive barrels (see Barrel).
		list.append_array(tree.get_nodes_in_group("breakables"))
	var h := HoodedFigure.active
	if h == null or h.is_dead:
		return list
	if source != null and is_instance_valid(source) and source == h:
		list = tree.get_nodes_in_group("player_side")
		for n in tree.get_nodes_in_group("enemies"):
			if n != h:
				list.append(n)
	elif group == "player_side":
		list.append(h)
	return list


## What your own attacks can hit: the monsters and explosive barrels.
func player_targets(tree: SceneTree) -> Array:
	return tree.get_nodes_in_group("enemies") + tree.get_nodes_in_group("breakables")


## One of your area skills (only counted once per frame: Thunderstorm's
## strikes are one cast).
func _note_player_area(target_group: String, source) -> void:
	if target_group != "enemies" or (source != null and not (source is Player)):
		return
	var f := Engine.get_physics_frames()
	if f == _area_frame:
		return
	_area_frame = f
	Journal.note_area()


func telegraph_circle(pos: Vector2, radius: float, duration: float, damage: float,
		element: String, target_group: String, source) -> Telegraph:
	_note_player_area(target_group, source)
	var t := Telegraph.new()
	t.shape = "circle"
	t.radius = radius
	t.duration = duration
	t.damage = damage
	t.element = element
	t.target_group = target_group
	t.source = source
	t.position = pos
	add_ground(t)
	return t


func telegraph_line(origin: Vector2, dir: Vector2, length: float, width: float, duration: float,
		damage: float, element: String, target_group: String, source) -> Telegraph:
	_note_player_area(target_group, source)
	var t := Telegraph.new()
	t.shape = "line"
	t.dir = dir.normalized()
	t.length = length
	t.width = width
	t.duration = duration
	t.damage = damage
	t.element = element
	t.target_group = target_group
	t.source = source
	t.position = origin
	add_ground(t)
	return t
