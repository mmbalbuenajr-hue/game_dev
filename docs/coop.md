# Co-op (2 to 4 players)

One PC hosts its world, the others join it. Windows version only: a browser can't open these connections.
Everyone needs the **same version** of the game (`Coop.PROTOCOL`).

## Connecting

**Host:** Esc → PLAY TOGETHER → type a name → OPEN MY WORLD. Allow the game if Windows Firewall asks.
Give the others one of the addresses shown (a click copies it).
**Others:** Esc → PLAY TOGETHER → type a name → type or paste the address → JOIN.

Which address:

| Where the other PC is | Use |
|---|---|
| Same house | the SAME WI-FI address (192.168...) |
| Somewhere else | the TAILSCALE address (100...), see below |
| Somewhere else, no Tailscale | the OVER THE INTERNET address if the page shows one (the router opened the port), or forward **UDP 24565** to the host PC on the router. Doesn't work with providers that share one address between homes (CGNAT). |

Tailscale (free for personal use): the host and each friend install it from tailscale.com and sign in. The host opens
the Machines page of the admin console, picks his PC, **Share**, and sends the link; the friend accepts it.
Then host, and give them the 100... address.

"NO ANSWER FROM THAT ADDRESS": is the host's world open, did the firewall ask, is the address right, is Tailscale on
on both PCs? "THE GAME VERSIONS DIFFER": give everyone the same .exe. The version stands under every page of the menu, and beside each name on PLAY TOGETHER (red: another build).

## What is shared

- Host's PC decides: monsters, clock and weather, bonfire, kiln. **T** works for the host only.
- The town lives on the host's PC (docs/town.md); everyone may trade there and use its stores.
- Host decides too: trees growing back, where treasure is buried.
- Told to everyone: broken and cut things, dug-up chests, gravestones, farm plots, the boat, the horses, attacks, blocks, gear and held items.
- Each player's own: bag, gear, health, loot (a kill drops loot for each hunter who can see the monster), book of
  monsters, critters, items on the ground, the explored map, fish.
- Screens (menu, map, workbench) don't stop the world while playing together.
- Only the host saves. The guests' knights are kept in his save, under each guest's own id (`user://settings.cfg`),
  sent every 8 s and on leaving. A guest's first visit brings the knight he has.
- When the host leaves, a guest plays on alone in a copy of the world.

Not shown yet: another player's fishing line.

## Chat and emotes

**Enter** opens the line, Enter sends, Esc (or a click beside it) closes. **B** opens the emotes alone: 1 to 0, or a click.
While writing, a click on an emote sends it with the words; `/laugh hello` does the same. Words and emotes stand in a
`SpeechBubble` over his head and in the chat at the lower left (gone after 12 s, back while writing). The world goes
on; he stands still while writing. Works alone, too: then nobody hears it. Everybody hears it, however far away.

`ChatBox` (`game/ui/chat_box.gd`, HUD, group `chat_box`), event `&"chat"` [words, emote]. What comes from others is
cleaned again (`clean`: 100 letters, no line breaks). `ChatBox.typing` makes the Player deaf and lets go of every key
other code polls (T would speed time up). New emote: its picture in `SpeechBubble.EMOTES`, a line in `ChatBox.EMOTES`.

## Pings

**A click on the wheel** (or the key chosen on the menu's Keys page) marks the spot ("Look here"; on a monster "Attack the wolf!"). Held, or pulled away, it opens a wheel of eight:
danger, attack, on my way, meet here, help, go back, what is this, look here. Letting go in the middle says "look here"; right click or
Esc takes it back. A click with the wheel on the open world map marks a spot there. A mark lies on the ground for 7 s, follows a monster, a hunter or
one of the townsfolk, shows at the edge of the screen when it is out of view, on the minimap and the world map, and as a line in the chat.
Three quickly, then one every 1.5 s; each hunter has at most three marks.

`Pings` (`game/ui/pings.gd`, HUD, group `pings`), event `&"ping"` [kind, place, what, key, name]: `what` is `&"monster"` (key: `net_id`),
`&"hunter"` (peer), `&"folk"` (townsman id), `&"thing"` or `&""`. Kinds and words in `Pings.KINDS`, pictures `p_<kind>` in `SpeechBubble.EMOTES`.

## Code

- `game/net/coop.gd` (autoload `CoopSession`, class `Coop`): session, roster, all messages. ENet is only reached through
  `ClassDB`, because the web build has no such class. Players 20 times a second and monsters near each guest 15 times a
  second (unreliable); everything else is one reliable `_event(kind, args)` (`_apply_event`).
- `game/net/remote_player.gd`: another player's knight, a `player.tscn` with `remote = true`, group `remote_player`.
- Guests' monsters are puppets (`Monster.puppet`, `heard()`); their hits go to the host, who works them out with that
  player's gear. A monster that strikes a remote knight tells that player's PC, which works out dash, block and armor.
- `game/net/coop_hud.gd`, `game/ui/menu/coop_page.gd`.

Rules for new features:
- New lasting world state: `save_state()` / `load_state()` (joining uses the saved game) and, if it changes in play, an
  event kind: `Coop.tell(kind, args)` where it happens, a case in `_apply_event`.
- Something random or timed that all must see the same: only when `not Coop.guest()`, then tell the result.
- Whoever joins comes in on free ground by the host's bonfire (`Player.step_free`), never where he once left: a house or a wall may stand there by now. Shut in on every side (`is_stuck`), a knight who pushes for 0.6 s gets out.
- `Coop._free_him` gives a knight his keys back if a screen that held them (`busy`, `Player.talking`) is gone, and never lets the game stand still while playing together. A new screen that holds him must be added to its lists.
- Never set `get_tree().paused`: use `Coop.pause(tree, on)`. Never assume one player: `Coop.players(tree)`.
- Raise `Coop.PROTOCOL` (see `Coop.PROTOCOL`) when a message changes.

Test: `python3 tests/run_coop_test.py` (two real games over loopback; must print COOP TEST: PASS).
Windows build: `godot --headless --path . --export-release "Windows" builds/windows/MonsterHuntingRPG.exe`.

Connections are given `Coop.PATIENCE` (40 s) without a word before they count as lost: a slow PC is silent while it loads the world.

## Crown & Conquest
`&"club"` carries the townsfolk's boxes, records, stock, tables, and a guest's matches and deals (`ConquestClub.remote`); `&"duel"` hunter against hunter (`ConquestDuels.hear`).
`Coop.tell_to(peer, kind, args)` tells one hunter only: armies stay secret until both are ready.

## Duels (steel)
One against one, asked for like a game of Crown & Conquest: F beside another hunter (`HunterTalk`), "Let's fight a duel"; the other says yes there or on the plate at the top (`DuelInvite`, Enter).
- `KnightDuels` (`game/net/knight_duels.gd`, `KnightDuels.now`): asking, the count of three, the fight, the end, the score since they met. Messages `&"spar"` go straight between the two PCs.
- A ring of 150 px (`DuelRing`) with their colours; who is outside for 4 s loses. Who is down to nothing gives up on one knee (`Player.take_damage` stops at 1): nobody dies, both get back the health they came with. No potions, no food. All skills are ready at the start.
- Each PC puts a `KnightFoe` (a `Monster` that is never seen, group `foe_knight`, not `monster`) where the other stands; `AttackResolver.foes()` gives it to every attack, skill and field. What it receives goes to the other PC, where `Player.take_hit` decides (dash, shield, guard, armor) and says what it did. **New attacks must look for foes with `AttackResolver.foes(tree)`**, never through group `monster`.
- Balance: `HARM` 1.2, a flinch at most every 1.5 s, a stun (Shield Slam) is 0.7 s on one knee, at most every 7 s, slows chill him for a moment.
- Screen: `DuelBars`. Others near see the ring and are told who won.
- Test: `python3 tests/run_coop_test.py steel` (STEEL TEST: PASS; `shots` for pictures).
