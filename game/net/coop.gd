class_name Coop
extends Node
## Online co-op for up to MAX_PLAYERS (autoload "CoopSession"; docs/coop.md). One game hosts its world, the
## others join it over ENet (UDP, PORT). Off by default: everything here is idle in a solo game.
##
## Who decides what:
##   the host   monsters (they are simulated only there; guests see puppets), the clock, the weather, the
##              bonfire and the kiln;
##   each player his own knight: he moves, swings, blocks and is hurt on his own PC and tells the others
##              (RemotePlayer draws them). Loot is each player's own;
##   everyone   what they break, cut, till, plant and water: told to all as an event and repeated there.
## Joining: the host sends his world as a saved game (SaveGame.capture), the guest loads it. The guest's own
## knight (bag, gear, book of monsters) is kept in the host's save under the guest's id.
##
## Other scripts use the statics: Coop.active(), Coop.guest(), Coop.players(tree), Coop.pause(tree, on),
## Coop.tell(kind, args).

## The session, the roster or the status line changed (the menu's page redraws).
signal changed
## Something to tell him ("ANNA JOINED").
signal notice(text: String)

enum Mode { OFF, HOST, JOINING, GUEST }

const PORT := 24565
const MAX_PLAYERS := 4
## Raise it whenever what is sent changes: only equal versions play together.
const PROTOCOL := 67
const COLORS: Array[Color] = [Color("f2e3b8"), Color("7fc4ff"), Color("8fe07a"), Color("ff9ac2")]
const SETTINGS := "user://settings.cfg"
const JOIN_TIMEOUT := 25.0
const PATIENCE := 40000 ## ms without a word before a connection counts as lost: a slow PC says nothing while it loads the world
const STATE_RATE := 1.0 / 20.0
const MONSTER_RATE := 1.0 / 15.0
const TIME_RATE := 0.25
const MONSTER_REACH := 500.0 ## px round a guest in which he is told of monsters
const FORGET := 2.0 ## s without news before a guest drops a monster

static var me: Coop
## A pausing screen is open during co-op: the world goes on, but his knight ignores the keys.
static var busy: bool = false

var mode: Mode = Mode.OFF
var status: String = ""
## peer id -> {"name", "color" (index), "id" (the player's own lasting id), "here" (in the world)}
var roster: Dictionary = {}
var my_name: String = "HUNTER"
var my_id: String = ""
var last_address: String = ""
## What the host knows about reaching him from outside ("" until found out).
var public_address: String = ""

var _guests: Dictionary = {} # guest id -> {"name", "player", "bestiary"}: saved with the host's world
var _bodies: Dictionary = {} # peer id -> RemotePlayer
var _in_world: bool = false
var _waiting_events: Array = [] # events that came while the world was loading
var _entering: bool = false # the host's world is loading
var _join_left: float = 0.0
var _state_left: float = 0.0
var _monster_left: float = 0.0
var _time_left: float = 0.0
var _slow_left: float = 0.0
var _deaf: float = 0.0 # s he has heard no keys without a screen being open
var _last_look: int = 0
var _last_boat: int = 0
var _was_aboard: bool = false
var _next_monster: int = 1
var _monsters: Dictionary = {} # net id -> Monster
var _heard: Dictionary = {} # net id -> s since a guest last heard of it
var _kinds: Array[MonsterData] = []
var _plots_known: Dictionary = {} # cell -> state as everyone has it
var _fire_known: Array = []
var _kiln_known := Vector2i(-1, -1)
var _upnp: Thread


# ---------------------------------------------------------------- for other scripts

static func active() -> bool:
	return me != null and (me.mode == Mode.HOST or me.mode == Mode.GUEST)


static func hosting() -> bool:
	return me != null and me.mode == Mode.HOST


## Playing in someone else's world (or loading it).
static func guest() -> bool:
	return me != null and (me.mode == Mode.GUEST or me._entering)


## Every knight in the world: this PC's player first, then the others.
static func players(tree: SceneTree) -> Array[Player]:
	var out: Array[Player] = []
	var own := tree.get_first_node_in_group(&"player") as Player
	if own:
		out.append(own)
	if active():
		for node in tree.get_nodes_in_group(&"remote_player"):
			out.append(node as Player)
	return out


## Screens that stop the game call this instead of setting tree.paused: with others in the world time goes
## on, only his own knight stands still.
static func pause(tree: SceneTree, on: bool) -> void:
	busy = on and active()
	tree.paused = on and not active()


static func is_paused(tree: SceneTree) -> bool:
	return tree.paused or busy


## Tells the others about something he did (see _apply_event for the kinds).
static func tell(kind: StringName, args: Array) -> void:
	if active() and me._in_world:
		me._event.rpc(kind, args)


## Asks the host to do something (from a guest).
static func ask(kind: StringName, args: Array) -> void:
	if guest() and me._in_world:
		me._event.rpc_id(1, kind, args)


## Tells one of them alone.
static func tell_to(peer: int, kind: StringName, args: Array) -> void:
	if active() and me._in_world and me.roster.has(peer):
		me._event.rpc_id(peer, kind, args)


## What the host keeps of a guest's knight ({}: nothing yet).
func kept_knight(peer: int) -> Dictionary:
	return (_guests.get(roster[peer]["id"], {}) as Dictionary).get("player", {}) if roster.has(peer) else {}


## Can this build play together? (Browsers can't open the connections.)
static func available() -> bool:
	return not OS.has_feature("web") and ClassDB.class_exists(&"ENetMultiplayerPeer")


# ---------------------------------------------------------------- session

func _ready() -> void:
	me = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"coop")
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	my_name = String(cfg.get_value("coop", "name", my_name))
	my_id = String(cfg.get_value("coop", "id", ""))
	last_address = String(cfg.get_value("coop", "address", ""))
	if my_id == "":
		my_id = Crypto.new().generate_random_bytes(8).hex_encode()
		_remember()
	multiplayer.peer_disconnected.connect(_on_peer_gone)
	multiplayer.peer_connected.connect(_be_patient)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func() -> void: _failed("COULD NOT REACH THAT ADDRESS"))
	multiplayer.server_disconnected.connect(_on_host_gone)
	var hud := CanvasLayer.new()
	hud.layer = 9 # under the HUD's screens
	hud.name = "Hud"
	hud.add_child(CoopHud.new())
	add_child(hud)


func _exit_tree() -> void:
	if _upnp and _upnp.is_started():
		_upnp.wait_to_finish()


func _remember() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("coop", "name", my_name)
	cfg.set_value("coop", "id", my_id)
	cfg.set_value("coop", "address", last_address)
	cfg.save(SETTINGS)


func set_player_name(text: String) -> void:
	my_name = clean_name(text)
	_remember()


static func clean_name(text: String) -> String:
	var out := ""
	for c in text.strip_edges().to_upper().left(12):
		if (c >= "A" and c <= "Z") or (c >= "0" and c <= "9") or c in [" ", "-", "_"]:
			out += c
	return out.strip_edges() if out.strip_edges() != "" else "HUNTER"


## Opens this world to others. False (see `status`) if it can't.
func host(port: int = PORT) -> bool:
	if mode != Mode.OFF or not available():
		return false
	var peer: MultiplayerPeer = ClassDB.instantiate(&"ENetMultiplayerPeer")
	if int(peer.call(&"create_server", port, MAX_PLAYERS - 1)) != OK:
		_say("PORT %d IS IN USE: IS ANOTHER GAME HOSTING?" % port)
		return false
	multiplayer.multiplayer_peer = peer
	mode = Mode.HOST
	roster = {1: {"name": my_name, "color": 0, "id": my_id, "here": true, "version": GameVersion.NUMBER}}
	_in_world = true
	_reset_known()
	_say("YOUR WORLD IS OPEN")
	_repause()
	if port == PORT:
		_open_router(port)
	return true


## Joins a world at "address" or "address:port".
func join(address: String) -> bool:
	if mode != Mode.OFF or not available():
		return false
	var host_name := address.strip_edges()
	var port := PORT
	if host_name.count(":") == 1:
		port = int(host_name.get_slice(":", 1))
		host_name = host_name.get_slice(":", 0)
	if host_name == "" or port <= 0:
		_say("TYPE THE HOST'S ADDRESS FIRST")
		return false
	var peer: MultiplayerPeer = ClassDB.instantiate(&"ENetMultiplayerPeer")
	if int(peer.call(&"create_client", host_name, port)) != OK:
		_say("THAT ADDRESS IS NOT RIGHT")
		return false
	last_address = address.strip_edges()
	_remember()
	multiplayer.multiplayer_peer = peer
	mode = Mode.JOINING
	_in_world = false
	_join_left = JOIN_TIMEOUT
	_waiting_events.clear()
	_say("CONNECTING...")
	return true


## Closes the session. A guest plays on alone in a copy of the world.
func leave() -> void:
	if mode == Mode.OFF:
		return
	if mode == Mode.GUEST and _in_world:
		_send_own_state()
		await get_tree().create_timer(0.2, true).timeout # let it go out before hanging up
	_close("YOU LEFT")


func is_joining() -> bool:
	return mode == Mode.JOINING


func _say(text: String) -> void:
	status = text
	changed.emit()


func _failed(why: String) -> void:
	if mode == Mode.JOINING:
		_close(why)


func _close(why: String) -> void:
	var was_guest := mode == Mode.GUEST and _in_world
	var world := {}
	if was_guest:
		world = _saves().capture() if _saves() else {}
	for peer: int in _bodies.keys():
		_remove_body(peer)
	_free_boat()
	roster.clear()
	mode = Mode.OFF
	_in_world = false
	_entering = false
	_monsters.clear()
	_heard.clear()
	public_address = ""
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_say(why)
	_repause()
	if was_guest and not world.is_empty(): # his copy of the world, with monsters of its own again
		busy = false
		notice.emit(why + ": YOU PLAY ON ALONE")
		_saves().start(world)


## A pausing screen is open while the session starts or ends: stop or free the world accordingly.
func _repause() -> void:
	var menu := get_tree().root.find_child("SettingsMenu", true, false) as Control
	if menu and menu.visible:
		pause(get_tree(), true)
	elif mode == Mode.OFF:
		busy = false


func _saves() -> SaveGame:
	return get_tree().get_first_node_in_group(&"save_game") as SaveGame


func _own() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _reset_known() -> void:
	_plots_known.clear()
	var farm := get_tree().get_first_node_in_group(&"farm_land") as FarmLand
	if farm:
		for cell: Vector2i in farm.plots:
			_plots_known[cell] = farm.plot_state(cell)
	_bind_world()
	_fire_known = []
	_kiln_known = Vector2i(-1, -1)
	_last_look = 0


func _bind_world() -> void:
	var farm := get_tree().get_first_node_in_group(&"farm_land") as FarmLand
	if farm and not farm.plot_changed.is_connected(_on_plot_changed):
		farm.plot_changed.connect(_on_plot_changed)
	var weather := get_tree().get_first_node_in_group(&"weather") as Weather
	if weather and not weather.forecast_changed.is_connected(_on_weather):
		weather.forecast_changed.connect(_on_weather)
	var player := _own()
	if player and not player.attack_started.is_connected(_on_attack):
		player.attack_started.connect(_on_attack)
		player.hurt.connect(func(_amount: float) -> void: tell(&"hurt", []))


# ---------------------------------------------------------------- finding the way in

## The addresses others can use on the same network or VPN: [[address, what it is], ...].
static func local_addresses() -> Array:
	var out: Array = []
	for a in IP.get_local_addresses():
		if a.contains(":") or a.begins_with("127.") or a.begins_with("169.254."):
			continue
		var second := int(a.get_slice(".", 1))
		if a.begins_with("100.") and second >= 64 and second <= 127:
			out.push_front([a, "TAILSCALE"])
		elif a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and second >= 16 and second <= 31):
			out.append([a, "SAME WI-FI"])
	return out


## Asks the router (UPnP) to let the others in, and what the outside address is. In the background.
func _open_router(port: int) -> void:
	public_address = "ASKING YOUR ROUTER..."
	if not ClassDB.class_exists(&"UPNP") or (_upnp and _upnp.is_started()):
		public_address = ""
		return
	_upnp = Thread.new()
	_upnp.start(func() -> void:
		var found := ""
		var upnp: RefCounted = ClassDB.instantiate(&"UPNP")
		if int(upnp.call(&"discover", 2500, 2, "InternetGatewayDevice")) == 0:
			var gateway: Variant = upnp.call(&"get_gateway")
			if gateway and bool(gateway.call(&"is_valid_gateway")) \
					and int(upnp.call(&"add_port_mapping", port, port, "Monster Hunting RPG", "UDP", 0)) == 0:
				found = String(upnp.call(&"query_external_address"))
		_router_answered.call_deferred(found))


func _router_answered(address: String) -> void:
	_upnp.wait_to_finish()
	if mode == Mode.HOST:
		# Behind a provider's shared address (CGNAT) the opened port leads nowhere.
		var second := int(address.get_slice(".", 1)) if address.count(".") == 3 else 0
		var shared := address.begins_with("100.") and second >= 64 and second <= 127
		public_address = "" if shared or address.begins_with("10.") or address.begins_with("192.168.") else address
		changed.emit()


# ---------------------------------------------------------------- joining

func _on_connected() -> void:
	_say("ASKING TO JOIN...")
	_hello.rpc_id(1, PROTOCOL, my_name + "\n" + GameVersion.NUMBER, my_id) # (his version rides on his name, so that older games can still be told no)


@rpc("any_peer", "call_remote", "reliable")
func _hello(protocol: int, their_name: String, their_id: String) -> void:
	if mode != Mode.HOST:
		return
	var peer := multiplayer.get_remote_sender_id()
	if protocol != PROTOCOL:
		_refuse(peer, "THE GAME VERSIONS DIFFER: THE HOST HAS %s" % GameVersion.NUMBER)
		return
	if roster.size() >= MAX_PLAYERS:
		_refuse(peer, "THE CAMP IS FULL")
		return
	var taken: Array = roster.values().map(func(r: Dictionary) -> int: return r["color"])
	var color := 1
	while color in taken:
		color += 1
	var version := their_name.get_slice("\n", 1).left(16) if their_name.contains("\n") else "?"
	roster[peer] = {"name": clean_name(their_name.get_slice("\n", 0)), "color": color, "id": their_id.left(32), "here": false, "version": version}
	var world := _saves().capture()
	for own: String in ["player", "bestiary", "coop"]:
		world.erase(own)
	var camp := _own().respawn_point + Vector2(18.0 * color, 26.0)
	_welcome.rpc_id(peer, world, _guests.get(their_id.left(32), {}), camp)
	_send_roster()


## Gives the other side time (ENet alone gives up after about 5 s).
func _be_patient(peer: int) -> void:
	if mode != Mode.HOST and peer != 1: # (the other guests are only known by way of the host)
		return
	var link := multiplayer.multiplayer_peer
	if link and link.has_method(&"get_peer"):
		var packets: Object = link.call(&"get_peer", peer)
		if packets:
			packets.call(&"set_timeout", 64, PATIENCE, PATIENCE * 2)


func _refuse(peer: int, why: String) -> void:
	_refused.rpc_id(peer, why)
	await get_tree().create_timer(0.5, true).timeout
	if mode == Mode.HOST and peer in multiplayer.get_peers():
		multiplayer.multiplayer_peer.disconnect_peer(peer)


@rpc("authority", "call_remote", "reliable")
func _refused(why: String) -> void:
	_close(why)


## The host's world, and this player's knight as it was kept there (or {}: he brings the one he has).
@rpc("authority", "call_remote", "reliable")
func _welcome(world: Dictionary, kept: Dictionary, camp: Vector2) -> void:
	if mode != Mode.JOINING:
		return
	_say("ENTERING THE WORLD...")
	_join_left = 60.0
	var knight: Dictionary = kept.get("player", {})
	if knight.is_empty() and _own():
		knight = _own().save_state()
	# everybody comes in by the host's bonfire: where he once left a house, a wall or a tree may stand by now
	knight["position"] = camp
	knight["on_boards"] = false
	var book: Dictionary = kept.get("bestiary", {})
	if book.is_empty():
		var bestiary := get_tree().get_first_node_in_group(&"bestiary")
		book = bestiary.call(&"save_state") if bestiary else {}
	world["player"] = knight
	world["bestiary"] = book
	busy = false
	_waiting_events.clear()
	_entering = true
	_saves().start(world)


## SaveGame: a loaded world is ready.
func world_ready() -> void:
	busy = false
	_bodies.clear()
	_monsters.clear()
	_heard.clear()
	if mode != Mode.JOINING:
		return
	mode = Mode.GUEST
	_entering = false
	_in_world = true
	_reset_known()
	_say("YOU ARE IN")
	_own().step_free(_own().global_position)
	get_tree().paused = false
	_repause() # he opened the menu while the world was loading
	if roster.has(multiplayer.get_unique_id()): # places of their own at the stable
		for m: Mount in _beasts():
			m.home = Stable.place(int(roster[multiplayer.get_unique_id()]["color"]), m.data.id)
			m.lose_rider()
	for e: Array in _waiting_events:
		_apply_event(e[0], e[1], e[2])
	_waiting_events.clear()
	_arrived.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _arrived() -> void:
	var peer := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and roster.has(peer):
		roster[peer]["here"] = true
		_send_roster()
		_last_look = 0
		_fire_known = []
		_kiln_known = Vector2i(-1, -1)
		notice.emit("%s JOINED" % roster[peer]["name"])
		ConquestDuels.of(get_tree()).welcome(peer)


func _send_roster() -> void:
	_roster.rpc(roster)
	changed.emit()


@rpc("authority", "call_remote", "reliable")
func _roster(list: Dictionary) -> void:
	for peer: int in list:
		if mode == Mode.GUEST and peer != multiplayer.get_unique_id() and bool(list[peer]["here"]) \
				and (not roster.has(peer) or not bool(roster[peer]["here"])):
			if not roster.is_empty() and peer != 1:
				notice.emit("%s JOINED" % list[peer]["name"])
	for peer: int in roster:
		if not list.has(peer):
			_remove_body(peer)
	roster = list
	_last_look = 0 # newcomers must be told what he wears
	changed.emit()


func _on_peer_gone(peer: int) -> void:
	if mode == Mode.HOST and roster.has(peer):
		notice.emit("%s LEFT" % roster[peer]["name"])
		roster.erase(peer)
		_remove_body(peer)
		_send_roster()


func _on_host_gone() -> void:
	if mode == Mode.JOINING:
		_close("THE HOST CLOSED THE WORLD")
	elif mode == Mode.GUEST:
		_close("THE HOST LEFT")


# ---------------------------------------------------------------- every step

func _physics_process(delta: float) -> void:
	if mode == Mode.OFF:
		return
	if mode == Mode.JOINING:
		_join_left -= delta
		if _join_left <= 0.0:
			_close("NO ANSWER FROM THAT ADDRESS")
		return
	if not _in_world:
		return
	_free_him(delta)
	_state_left -= delta
	if _state_left <= 0.0:
		_state_left = STATE_RATE
		_send_state()
	if mode == Mode.HOST:
		_track_monsters()
		_monster_left -= delta
		if _monster_left <= 0.0:
			_monster_left = MONSTER_RATE
			_send_monsters()
		_time_left -= delta
		if _time_left <= 0.0:
			_time_left = TIME_RATE
			_send_time()
	else:
		for id: int in _heard.keys():
			_heard[id] += delta
			if _heard[id] > FORGET:
				_heard.erase(id)
				var m := _monsters.get(id) as Monster
				_monsters.erase(id)
				if is_instance_valid(m) and m.state != Monster.State.DEAD:
					m.queue_free()
	_slow_left -= delta
	if _slow_left <= 0.0:
		_slow_left = 8.0
		if mode == Mode.GUEST:
			_send_own_state()
	_check_stations()


## Nothing may hold a knight once the screen that held him is gone: together the game never stands still, and he hears
## his keys again half a second after the last such screen closed, however it went away.
func _free_him(delta: float) -> void:
	var p := _own()
	if p == null:
		return
	var tree := get_tree()
	if tree.paused:
		tree.paused = false
		busy = true
	var map := tree.get_first_node_in_group(&"world_map")
	var hud := map.get_parent() if map else null
	var held := false
	var spoken := false
	for screen in hud.get_children() if hud else []:
		if screen is CanvasItem and (screen as CanvasItem).visible:
			held = held or screen is SettingsMenu or screen is WorldMap or screen is CraftingPanel
			spoken = spoken or screen is Conversation or screen is ConquestScreen or screen is ConquestBookScreen or screen is FigurineTradeScreen or screen is DuelLobby
	_deaf = _deaf + delta if (busy and not held) or (p.talking and not spoken) else 0.0
	if _deaf > 0.5:
		_deaf = 0.0
		busy = busy and held
		p.talking = p.talking and spoken


# ---------------------------------------------------------------- players

func _send_state() -> void:
	var p := _own()
	if p == null or roster.size() < 2:
		return
	var look := _look_of(p)
	if look.hash() != _last_look:
		_last_look = look.hash()
		_look.rpc(look)
	var flags := (1 if p.combat_stance else 0) | (2 if p.is_sprinting() else 0) | (4 if p.is_dashing() else 0) \
		| (8 if p.is_knocked_out() else 0) | (16 if p.in_boat() else 0) | (32 if p._blocking else 0)
	var state: Array = [p.global_position, p.sprite.animation, p.sprite.frame, p.sprite.speed_scale, p.facing, flags,
		p.health / p.max_health, p.shield_share(), p._drawing, p.lift, p.rest.state(), _beasts().map(func(m: Mount) -> Array: return [m.data.id, m.tell_state()])]
	if p.boat:
		state.append_array([p.boat.global_position, p.boat.heading, p.boat.oar, p.boat.id])
		_was_aboard = true
		_last_boat = p.boat.id
	elif _was_aboard:
		_was_aboard = false
		var boat := Boats.find(get_tree(), _last_boat)
		if boat:
			tell(&"boat_left", [boat.global_position, boat.heading, boat.id])
	_state.rpc(state)


func _beasts() -> Array[Node]:
	return get_tree().get_nodes_in_group(&"mount")


## What he wears and holds: sent when it changes.
func _look_of(p: Player) -> Dictionary:
	var held := p.inventory.selected_item()
	return {"gear": p.equipment.save_state(), "held": held.resource_path if held else ""}


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _state(state: Array) -> void:
	var body := _body_of(multiplayer.get_remote_sender_id())
	if body:
		body.heard(state)


@rpc("any_peer", "call_remote", "reliable")
func _look(look: Dictionary) -> void:
	var peer := multiplayer.get_remote_sender_id()
	if roster.has(peer):
		roster[peer]["look"] = look
	var body := _body_of(peer)
	if body:
		body.wear(look)


## The knight of another player, made when first heard of (null while this world isn't ready).
func _body_of(peer: int) -> RemotePlayer:
	if not _in_world or not roster.has(peer):
		return null
	var body := _bodies.get(peer) as RemotePlayer
	if body and is_instance_valid(body):
		return body
	var own := _own()
	if own == null:
		return null
	body = RemotePlayer.make(own.get_parent(), roster[peer], peer)
	_bodies[peer] = body
	if roster[peer].has("look"):
		body.wear(roster[peer]["look"])
	return body


func _remove_body(peer: int) -> void:
	var body := _bodies.get(peer) as RemotePlayer
	_bodies.erase(peer)
	if is_instance_valid(body):
		if body.aboard:
			_free_boat(body.boat_id)
		for m: Mount in body.beasts.values():
			m.queue_free()
		body.knight.queue_free()


## Boats somebody had: one of them, or all (-1).
func _free_boat(id: int = -1) -> void:
	for boat: Boat in get_tree().get_nodes_in_group(&"boat"):
		if id < 0 or boat.id == id:
			boat.taken = false


func body(peer: int) -> RemotePlayer:
	return _bodies.get(peer) as RemotePlayer


## The others in the world: [[name, colour, health share, RemotePlayer], ...].
func others() -> Array:
	var out: Array = []
	for peer: int in _bodies:
		var b := _bodies[peer] as RemotePlayer
		if is_instance_valid(b) and roster.has(peer):
			out.append([roster[peer]["name"], COLORS[int(roster[peer]["color"]) % COLORS.size()], b.health_share, b])
	return out


## A guest's own knight, for the host to keep with his world.
## Before something the host checks against it.
func send_own_state() -> void:
	if mode == Mode.GUEST and _in_world:
		_send_own_state()


func _send_own_state() -> void:
	var p := _own()
	var book := get_tree().get_first_node_in_group(&"bestiary")
	if p and not p.is_knocked_out() and not p.in_boat():
		_keep.rpc_id(1, p.save_state(), book.call(&"save_state") if book else {})


@rpc("any_peer", "call_remote", "reliable")
func _keep(knight: Dictionary, book: Dictionary) -> void:
	var peer := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and roster.has(peer):
		_guests[roster[peer]["id"]] = {"name": roster[peer]["name"], "player": knight, "bestiary": book}


## A monster on the host struck the knight of peer `peer`: his own PC works out dash, block and armor.
func strike_player(peer: int, amount: float, from: Vector2, monster: Monster) -> void:
	_struck.rpc_id(peer, amount, from, monster.net_id if monster else 0)


@rpc("authority", "call_remote", "reliable")
func _struck(amount: float, from: Vector2, monster_id: int) -> void:
	var p := _own()
	if p and _in_world:
		p.take_hit(amount, from, _monsters.get(monster_id) as Monster)


func _on_attack(attack: AttackData, _sequence: String) -> void:
	var p := _own()
	tell(&"attack", [attack.resource_path, p._attack_weapon.resource_path if p._attack_weapon else "", p._attack_aim, p._attack_at])


# ---------------------------------------------------------------- monsters

func _track_monsters() -> void:
	for node in get_tree().get_nodes_in_group(&"monster"):
		var m := node as Monster
		if m and m.net_id == 0:
			m.net_id = _next_monster
			_next_monster += 1
			_monsters[m.net_id] = m
			m.damaged.connect(func(who: Monster, amount: float) -> void: tell(&"mhurt", [who.net_id, amount]))
			m.armor_weakened.connect(func(who: Monster, seconds: float) -> void: tell(&"mweak", [who.net_id, seconds]))
			m.status_shown.connect(func(who: Monster, look: StringName, seconds: float) -> void: tell(&"mlook", [who.net_id, look, seconds]))
			m.thrown_up.connect(func(who: Monster, high: float, up: float) -> void: tell(&"mup", [who.net_id, high, up]))
			m.died.connect(func(who: Monster) -> void:
				tell(&"mdied", [who.net_id, who.global_position, who.facing])
				_monsters.erase(who.net_id))


func _kind_index(data: MonsterData) -> int:
	if _kinds.is_empty():
		var book := get_tree().get_first_node_in_group(&"bestiary") as Bestiary
		if book:
			_kinds = book.kinds
	return _kinds.find(data)


## Each guest hears of the monsters round him: id, kind, place, state, facing, aim, health, poise, clip frame.
func _send_monsters() -> void:
	for peer: int in _bodies:
		var b := _bodies[peer] as RemotePlayer
		if not is_instance_valid(b) or not bool(roster[peer]["here"]):
			continue
		var out := StreamPeerBuffer.new()
		for id: int in _monsters.keys():
			if not is_instance_valid(_monsters[id]): # it left with its season
				_monsters.erase(id)
				continue
			var m := _monsters[id] as Monster
			var kind := _kind_index(m.kin)
			if kind < 0 or m.state == Monster.State.DEAD or m.global_position.distance_to(b.knight.global_position) > MONSTER_REACH:
				continue
			out.put_u32(id)
			out.put_u8(kind)
			out.put_float(m.global_position.x)
			out.put_float(m.global_position.y)
			out.put_u8(m.state)
			out.put_u8(maxi(MonsterPage.FACINGS.find(m.facing), 0))
			out.put_float(m._aim.angle())
			out.put_u8(clampi(roundi(m.health / m.data.max_health * 255.0), 1, 255))
			out.put_u8(clampi(roundi(m.poise / maxf(m.data.max_poise, 0.1) * 255.0), 0, 255))
			out.put_u16(m.net_frame())
			out.put_u16(m.look_number())
			out.put_u8(int(m.get_meta(&"elite", 0)))
		if out.get_size() > 0:
			_monster_news.rpc_id(peer, out.data_array)


@rpc("authority", "call_remote", "unreliable_ordered")
func _monster_news(bytes: PackedByteArray) -> void:
	var p := _own()
	if not _in_world or p == null:
		return
	var from := StreamPeerBuffer.new()
	from.data_array = bytes
	while from.get_available_bytes() >= 26:
		var id := from.get_u32()
		var kind := from.get_u8()
		var at := Vector2(from.get_float(), from.get_float())
		var state := from.get_u8()
		var facing: StringName = MonsterPage.FACINGS[from.get_u8() % 4]
		var aim := Vector2.RIGHT.rotated(from.get_float())
		var health := from.get_u8() / 255.0
		var poise := from.get_u8() / 255.0
		var frame := from.get_u16()
		var number := from.get_u16()
		var elite := from.get_u8()
		_kind_index(null)
		if kind >= _kinds.size():
			continue
		var m := _monsters.get(id) as Monster
		if m == null or not is_instance_valid(m):
			m = _kinds[kind].brain.new() if _kinds[kind].body != "" else Monster.new()
			m.data = _kinds[kind]
			m.set_meta(&"number", number)
			if elite > 0:
				m.set_meta(&"elite", elite)
			m.puppet = true
			m.net_id = id
			m.position = at
			m.name = "Puppet%d" % id
			p.get_parent().add_child(m)
			_monsters[id] = m
		_heard[id] = 0.0
		m.heard(at, state, facing, aim, health * m.data.max_health, poise * m.data.max_poise, frame)


## A guest hit a monster: the host works it out with his gear. `attack` is null for a plain tool swing.
func hit_monster(m: Monster, hit: DamageCalc.Hit, from: Vector2) -> void:
	var p := _own()
	var weapon := hit.weapon if hit.weapon else p._attack_weapon if p._attack else p._using # (a field strikes on when his swing is long over)
	ask(&"hit", [m.net_id, hit.attack.resource_path if hit.attack else "", weapon.resource_path if weapon else "", from, p._revenge.resource_path if p._revenge_now else "", hit.share, hit.again])


# ---------------------------------------------------------------- events

@rpc("any_peer", "call_remote", "reliable")
func _event(kind: StringName, args: Array) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if not _in_world:
		if _entering:
			_waiting_events.append([kind, args, sender])
		return
	_apply_event(kind, args, sender)


func _book_of(sender: int) -> String:
	return String(roster[sender]["id"]) if roster.has(sender) and sender != 1 else Relations.ME


func _relate(kind: StringName, args: Array, by: String) -> void:
	var rel := Relations.of(get_tree())
	if args[0] != &"" and not rel.town.folk.has(args[0]):
		return
	match kind:
		&"relate":
			if args[0] == &"":
				rel.happen_to_all(args[1], args[2], by)
			else:
				rel.happen(args[0], args[1], args[2], by)
		&"learnt":
			var what := String(args[1])
			if what == "story":
				rel.story_told(args[0], by)
			elif what.begins_with("had:"):
				rel.give_once(args[0], StringName(what.trim_prefix("had:")), by)
			else:
				rel.learn(args[0], what, by)
		&"promise":
			rel.promise(args[0], by)
		&"quest":
			if bool(args[1]):
				rel.quest_done(args[0], by)
			else:
				rel.take_quest(args[0], by)
		&"stole":
			rel.card(args[0], by)["missed"] = int(rel.card(args[0], by)["missed"]) + int(args[1])


func _apply_event(kind: StringName, args: Array, sender: int) -> void:
	var tree := get_tree()
	match kind:
		&"chat": # [words, emote]
			var chat := ChatBox.of(tree)
			if chat and args.size() == 2 and args[0] is String and args[1] is String:
				chat.hear(sender, args[0], args[1])
		&"ping": # [kind, place, what stands there, its key, its name] (Pings)
			var pings := Pings.of(tree)
			if pings:
				pings.hear(sender, args)
		&"club": # [what, more]: figurines and matches in the town (ConquestClub)
			var club := ConquestClub.of(tree)
			if club:
				club.remote(sender, String(args[0]), args[1])
		&"duel": # [what, more]: a match between two hunters (ConquestDuels)
			ConquestDuels.of(tree).hear(sender, String(args[0]), args[1])
		&"spar": # [what, more]: a duel with steel between two hunters (KnightDuels)
			if KnightDuels.now and args.size() == 2 and args[0] is String and args[1] is Array:
				KnightDuels.now.hear(sender, args[0], args[1])
		# --- the world
		&"broke": # [place, tool, from, did it break]
			(tree.get_first_node_in_group(&"harvesting") as Harvesting).remote_hit(args[0], args[1], args[2], args[3])
		&"cut": # [cells, from]
			(tree.get_first_node_in_group(&"tall_grass") as TallGrass).remote_cut(args[0], args[1], args[2])
		&"grow": # host -> all: [tree's place, its new stage]
			if sender == 1:
				(tree.get_first_node_in_group(&"harvesting") as Harvesting).regrowth.step(args[0], args[1])
		&"mark": # host -> all: [where a chest is buried]
			if sender == 1:
				(tree.get_first_node_in_group(&"treasure") as BuriedTreasure).mark(args[0])
		&"treasure": # [the chest he dug up]
			(tree.get_first_node_in_group(&"treasure") as BuriedTreasure).unearth(args[0], false)
		&"fort_piece", &"fort_stairs", &"fort_gone", &"fort_gate", &"fort_fuel": # Fort.remote
			(tree.get_first_node_in_group(&"fort") as Fort).remote(kind, args)
		&"home_put", &"home_gone", &"home_open", &"home_store", &"home_fuel", &"home_picked", &"home_deed": # Home.remote
			(tree.get_first_node_in_group(&"home") as Home).remote(kind, args)
		&"herd": # [its house, how the herd stands now]
			(tree.get_first_node_in_group(&"livestock") as Livestock).remote(args[0], args[1])
		&"grave": # [place, name, day]
			(tree.get_first_node_in_group(&"gravestones") as Gravestones).raise(args[0], clean_name(String(args[1])), int(args[2]))
		&"slept": # host -> all: everyone is in bed, the night passes
			if sender == 1 and _own().is_resting():
				_own().rest.sleep()
		&"folk": # host -> all: [townsman -> where he is and what he does]
			var town := tree.get_first_node_in_group(&"settlement") as Settlement
			if town and sender == 1:
				town.remote_folk(args[0])
		&"field": # host -> all: [how far the rows are, what lies about]
			if sender == 1 and TownField.now:
				TownField.now.work.load_state(args[0])
		&"steal": # guest -> host: [bed, row, which plant] (CropTheft)
			var thief: Player = null
			for one in players(tree):
				if one.remote_peer == sender:
					thief = one
			if mode == Mode.HOST and TownField.now and thief and args.size() == 3:
				tell_to(sender, &"stolen", [TownField.now.theft.take(thief, int(args[0]), int(args[1]), int(args[2]))])
		&"stolen": # host -> that guest: [[item, how many]]
			if sender == 1 and TownField.now:
				TownField.now.theft.stolen(args[0])
		&"cross": # host -> that guest: [who saw her steal, how long he won't talk]
			var man := (tree.get_first_node_in_group(&"settlement") as Settlement).man(args[0])
			if sender == 1 and man:
				man.cross = float(args[1])
		&"ox": # host -> all: [the plough ox]
			if sender == 1 and TownField.now:
				TownField.now.work.take_ox(args[0])
		&"town": # host -> all: [townsman -> what is his]
			var town := tree.get_first_node_in_group(&"settlement") as Settlement
			if town and sender == 1:
				town.take_people(args[0])
		&"say": # host -> all: [townsman, words, emote, seconds]
			var town := tree.get_first_node_in_group(&"settlement") as Settlement
			var man := town.man(args[0]) if town and sender == 1 else null
			if man:
				town.talk.show_words(man, args[1], args[2], args[3])
		&"talk": # guest -> host: [townsman]
			var man := (tree.get_first_node_in_group(&"settlement") as Settlement).man(args[0])
			if man:
				man.listen()
		&"wish": # guest -> host: [townsman whose wish she granted]
			var man := (tree.get_first_node_in_group(&"settlement") as Settlement).man(args[0])
			if man and mode == Mode.HOST:
				man.town.minds.granted(man.person, _book_of(sender))
		&"gift": # guest -> host: [townsman, what she gave him]
			var man := (tree.get_first_node_in_group(&"settlement") as Settlement).man(args[0])
			if man and mode == Mode.HOST and Settlement.item(args[1]):
				man.town.minds.given(man.person, args[1], _book_of(sender))
		&"relate", &"learnt", &"promise", &"quest", &"stole": # guest -> host: what is between her and a townsman (Relations)
			if mode == Mode.HOST:
				_relate(kind, args, _book_of(sender))
		&"relations": # host -> all: everybody's books; each takes his own
			if sender == 1:
				Relations.of(tree).take_books(args[0])
		&"rumour": # guest -> host: [townsman he stood a drink]
			var man := (tree.get_first_node_in_group(&"settlement") as Settlement).man(args[0])
			if man and mode == Mode.HOST:
				man.town.rumours.tell(man)
		&"rumours": # host -> all: [the dens on the map]
			if sender == 1:
				(tree.get_first_node_in_group(&"settlement") as Settlement).rumours.take_marks(args[0])
		&"trade": # guest -> host: [townsman, item, how many he has more, gold he has more]
			(tree.get_first_node_in_group(&"settlement") as Settlement).remote_trade(args)
		&"plot": # [cell, state or {}]
			_plots_known[args[0]] = args[1]
			(tree.get_first_node_in_group(&"farm_land") as FarmLand).set_plot(args[0], args[1])
		&"fuel_add": # guest -> host: [item, count]
			if mode == Mode.HOST:
				(tree.get_first_node_in_group(&"campfire") as Campfire).add_fuel(SaveGame.resource(args[0]) as ItemData, args[1])
		&"fuel_take": # guest -> host: [slot]
			if mode == Mode.HOST:
				(tree.get_first_node_in_group(&"campfire") as Campfire).take_fuel(args[0])
		&"shrine": # [which was kindled]
			(tree.get_first_node_in_group(&"shrines") as Shrines).kindle(int(args[0]))
		&"roots": # host -> all: [where the Warden drives them up]
			if sender == 1:
				RootBurst.erupt(_own().get_parent(), args[0])
		&"gob": # host -> all: [what is seen of a goblin's blow, its particulars]
			if sender == 1:
				GoblinFx.heard(_own().get_parent(), args[0], args[1])
		&"gcamp": # [chief / fell / loot, its particulars]
			if sender == 1 or args[0] == &"loot":
				GoblinCamps.of(tree).callv(&"heard", args)
		&"camp_cook": # [does the pot hang, what cooks in it]
			(tree.get_first_node_in_group(&"campfire") as Campfire).take_cook(args[0], args[1])
		&"kiln": # guest -> host: [logs more, charcoal more]
			if mode == Mode.HOST:
				var kiln := tree.get_first_node_in_group(&"charcoal_kiln") as CharcoalKiln
				kiln.logs = clampi(kiln.logs + int(args[0]), 0, kiln.log_capacity)
				kiln.charcoal = clampi(kiln.charcoal + int(args[1]), 0, kiln.charcoal_capacity)
		&"stations": # host -> all: [fire state, kiln state]
			if sender == 1:
				_take_stations(args[0], args[1])
		&"weather":
			if sender == 1:
				var weather := tree.get_first_node_in_group(&"weather") as Weather
				if weather.current == null or weather.current.id != args[0]["current"]:
					weather.set_weather(args[0]["current"])
				weather.foretell(args[0]["upcoming"], args[0]["time_left"])
		&"mount_called", &"mount_comes": # [which, where] (MountCall)
			var b := _body_of(sender)
			if b and args.size() == 2 and args[0] is StringName and args[1] is Vector2 and args[0] in MountWheel.all():
				if kind == &"mount_comes":
					b.beast_comes(args[0], args[1])
				if kind == &"mount_called" or b.knight.mount:
					MountCall.show_for(b.knight, args[0], kind == &"mount_comes")
		&"boat_left": # [place, heading]
			var boat := Boats.find(tree, args[2])
			if boat:
				boat.follow(args[0], args[1], 0)
				boat.taken = false
		&"boat_new", &"boat_gone":
			(tree.get_first_node_in_group(&"boats") as Boats).remote(kind, args)
		# --- players
		&"attack":
			var b := _body_of(sender)
			var attack := SaveGame.resource(args[0]) as AttackData
			if b and attack:
				b.attack(attack, SaveGame.resource(args[1]) as ItemData, args[2], float(args[3]))
		&"hurt":
			var b := _body_of(sender)
			if b:
				b.flash = 1.0
		&"blocked": # [toward, power, share left, broken]
			var b := _body_of(sender)
			if b:
				b.blocked(args[0], args[1], args[2], args[3])
		# --- monsters
		&"hit": # guest -> host
			if mode == Mode.HOST:
				_take_hit(sender, args)
		&"poise":
			if mode == Mode.HOST and is_instance_valid(_monsters.get(args[0])):
				(_monsters[args[0]] as Monster).take_poise(args[1])
		&"mark": # a boon of his answers whoever struck him
			if mode == Mode.HOST and is_instance_valid(_monsters.get(args[0])):
				(_monsters[args[0]] as Monster).be_marked(load(args[1]) as StatusEffectData if String(args[1]).begins_with("res://data/status/") else null, clampf(args[2], 0.0, 300.0), args[3])
		&"stop":
			if mode == Mode.HOST and is_instance_valid(_monsters.get(args[0])):
				(_monsters[args[0]] as Monster).hitstop(minf(args[1], 0.3))
		&"mhurt":
			if sender == 1 and is_instance_valid(_monsters.get(args[0])):
				(_monsters[args[0]] as Monster).show_damage(args[1])
		&"mweak": # its armor gave: the mark is shown by everyone
			if sender == 1 and is_instance_valid(_monsters.get(args[0])):
				(_monsters[args[0]] as Monster).show_weakened(args[1])
		&"mlook": # it burns, bleeds, freezes ...
			if sender == 1 and is_instance_valid(_monsters.get(args[0])):
				(_monsters[args[0]] as Monster).show_status(args[1], args[2])
		&"mup": # thrown into the air
			if sender == 1 and is_instance_valid(_monsters.get(args[0])):
				(_monsters[args[0]] as Monster).rise(args[1], args[2])
		&"mdied":
			if sender == 1 and is_instance_valid(_monsters.get(args[0])):
				var m := _monsters[args[0]] as Monster
				_monsters.erase(args[0])
				_heard.erase(args[0])
				m.global_position = args[1]
				m.facing = args[2]
				m._die()


func _take_hit(sender: int, args: Array) -> void:
	var b := _body_of(sender)
	var m: Variant = _monsters.get(args[0])
	if b == null or not is_instance_valid(m):
		return
	var weapon := SaveGame.resource(args[2]) as ItemData
	var attack := SaveGame.resource(args[1]) as AttackData
	if attack == null:
		if weapon == null:
			return
		attack = b.knight._basic_attack(weapon)
	b.knight._revenge_told = SaveGame.resource(args[4]) as StatusEffectData if String(args[4]).begins_with("res://data/status/vengeance") else null
	AttackResolver.hit(m as Monster, attack, weapon, b.knight, args[3], b.knight.equipment.total(&"offense"),
		b.knight.equipment.total(&"precision"), null, {"told": [clampf(float(args[5]), 0.0, 6.0), args[6]]})


# ---------------------------------------------------------------- the shared world

func _on_plot_changed(cell: Vector2i) -> void:
	if mode == Mode.OFF:
		return
	var farm := get_tree().get_first_node_in_group(&"farm_land") as FarmLand
	var state := farm.plot_state(cell)
	if _plots_known.get(cell, {}) == state:
		return
	_plots_known[cell] = state
	tell(&"plot", [cell, state])


func _on_weather(_next: WeatherType) -> void:
	if mode == Mode.HOST:
		tell(&"weather", [(get_tree().get_first_node_in_group(&"weather") as Weather).save_state()])


func _send_time() -> void:
	var clock := get_node(^"/root/GameClock")
	var puddles := get_tree().get_first_node_in_group(&"puddles") as Puddles
	_time.rpc(int(clock.get(&"day")), float(clock.get(&"elapsed")), puddles.wetness if puddles else 0.0, clock.get(&"season"))


## The host's clock: a guest's runs by itself and is brought in step (never back: it waits).
@rpc("authority", "call_remote", "unreliable_ordered")
func _time(day: int, elapsed: float, wetness: float, season: StringName) -> void:
	if not _in_world:
		return
	var clock := get_node(^"/root/GameClock")
	var ahead := (day - int(clock.get(&"day"))) * float(clock.get(&"DAY_SECONDS")) + elapsed - float(clock.get(&"elapsed"))
	clock.set(&"paused", ahead < -0.3)
	if ahead > 0.3:
		clock.call(&"advance", ahead)
	if clock.get(&"season") != season and clock.get(&"day") == day: # (the host jumped)
		clock.set(&"season", season)
		clock.set(&"segments", clock.call(&"segments_for", season, clock.get(&"day_in_season")))
	var puddles := get_tree().get_first_node_in_group(&"puddles") as Puddles
	if puddles and absf(puddles.wetness - wetness) > 0.1:
		puddles.set_wetness(wetness)


## The bonfire and the kiln: the host tells their state; what a guest does to them goes to him.
func _check_stations() -> void:
	var fire := get_tree().get_first_node_in_group(&"campfire") as Campfire
	var kiln := get_tree().get_first_node_in_group(&"charcoal_kiln") as CharcoalKiln
	if fire == null or kiln == null:
		return
	var now := Vector2i(kiln.logs, kiln.charcoal)
	if mode == Mode.HOST:
		var pieces: Array = fire.save_state()["fuel"]
		pieces.append(int(fire.burn_left / 5.0))
		if pieces != _fire_known or now != _kiln_known:
			_fire_known = pieces
			_kiln_known = now
			tell(&"stations", [fire.save_state(), kiln.save_state()])
	elif _kiln_known.x >= 0 and now != _kiln_known:
		ask(&"kiln", [now.x - _kiln_known.x, now.y - _kiln_known.y])
		_kiln_known = now


func _take_stations(fire_state: Dictionary, kiln_state: Dictionary) -> void:
	var fire := get_tree().get_first_node_in_group(&"campfire") as Campfire
	var kiln := get_tree().get_first_node_in_group(&"charcoal_kiln") as CharcoalKiln
	if fire.save_state()["fuel"] != fire_state["fuel"]:
		fire.load_state(fire_state)
	fire.burn_left = float(fire_state["burn_left"])
	if _kiln_known.x >= 0: # what she has just put in or taken out goes to him first: it isn't in his state yet, and would be lost
		var more := Vector2i(kiln.logs, kiln.charcoal) - _kiln_known
		if more != Vector2i.ZERO:
			ask(&"kiln", [more.x, more.y])
	kiln.load_state(kiln_state)
	_kiln_known = Vector2i(kiln.logs, kiln.charcoal)


# ---------------------------------------------------------------- saving (SaveGame)

## The guests' knights, kept with the host's world.
func save_state() -> Dictionary:
	return {"guests": _guests.duplicate(true)}


func load_state(state: Dictionary) -> void:
	_guests = (state.get("guests", {}) as Dictionary).duplicate(true)
