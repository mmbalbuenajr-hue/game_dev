# The arts: eight skills for each weapon, remade (2 Jan 2027)

Manny, 2 January 2027: the first set was "too identical and not creative". Every skill must be memorable, one of its kind, good to look at, and make up what the weapon *is*. The fights are fast, against large
hordes. His measure for movement and pace: the game Dimraeth (shadows that strike along, skills that go on at a second press, wounds that are spent). Names, looks and rules are our own. A skill tree
comes later and will change how skills behave.

**The rule that keeps them apart:** each weapon has one thing of its own that no other has, and its skills make that thing, spend it, or move by it. No two skills may have the same shape.

## How they are built

- An attack with `AttackData.art` ("dagger/wheel") is a `WeaponArt`: `game/combat/arts/<weapon>_arts.gd`, one method for each skill (named after the slash). It decides who is hit, moves him and draws; it runs on
  every PC, but only the PC whose hunter it is deals harm.
- **Every number has a name** (`AttackData.numbers`), asked for with `n("knives")`. The skill tree adds to them: `Player.skill_mods = {&"seven_ravens": {"knives": 4}}`. No script changes for that.
- **Press again**: `next_skill`, `next_for`. The same key goes on with the skill, free of mana and rest (`Player._chains`).
- Data: `SKILLS` and `AFTER` in `tools/classes/<class>.gd`. Movements: `tools/moves_<class>.py`. Elements come by themselves (`WeaponForms`).
- On the bar they fill the first eight slots, keys 1 to 8.
- `Double`: another one of a hunter (a shadow, or himself turned head over heels). `Marks`: what the daggers leave.

## Pace

`WeaponClass`: `strike_move` (how fast he may walk while he strikes), `dash_rest` (s between two dashes on guard), `can_block` false: no guard, Shift makes him run with his weapons in hand. Quick weapons: daggers, bow, gauntlets.

## Dual Daggers: marks (made)

Every cut leaves a mark over the foe's head, five at most.

| | Skill | What happens |
|---|---|---|
| 1 | Seven Ravens, again: Come Home | seven knives in a fan; they stick in foes and ground; the same key calls them, and they fly back through everybody |
| 2 | Between Heartbeats | he is gone; a line runs from foe to foe, eight cuts; for them the heart stands still; then all cuts open at once |
| 3 | Razor Wheel | head over heels through them like a saw; it takes them along |
| 4 | Last Breath | he stands up and snaps his fingers; threads run to every mark; all of them open; five on one foe tear at those beside it; each that falls gives it back sooner |
| 5 | Shadow Left Behind, again: Trade Places | a dash; his shadow stays; the same key swaps them |
| 6 | At Your Back | behind the foe he points at; two marks; the next attack hurts far more |
| 7 | Night in a Jar | a cloud of night: nobody finds him in it, foes are slow, he hits harder |
| 8 | Three of Me | two shadows strike whatever he strikes |

## Bow: arrows that stay (planned)

Every arrow that misses or goes through stands in the ground; his skills use them.

1. **Strings of the Harp**: threads of light between all standing arrows; then he plucks them, and every line cuts.
2. **Heron's Dive**: he leaps high out of the picture, one arrow comes straight down where he points, he lands beside it.
3. **Rain on My Word**: one arrow up into the sky; the longer the key is held, the wider it rains.
4. **The Long Shot**: holds his breath; a line across the whole view; one arrow through everything, and the land behind it splits the grass.
5. **Ride the Arrow**: he holds on to his own shot and flies with it; each standing arrow he passes flies along.
6. **Dance Away**: three quick steps to where he walks, an arrow with each.
7. **Falcon**: a falcon of light sits on his arm; again: it dives on whoever he points at and comes back.
8. **Nine Strings**: eight seconds every shot is three, and he shoots while he runs.

## Staff: stars that circle him (planned)

Each spell leaves a small star that goes round him, five at most; they shield and can be spent.

1. **Throw the Moon**: a slow great ball that draws everybody to it and bursts at the second press.
2. **Door and Door**: two gates; what goes in at one (he, his spells, foes) comes out of the other.
3. **Write in the Air**: he draws a line with the mouse; it stands as a wall of runes, then falls.
4. **Call Them Down**: every star he has goes up and comes down on its own foe.
5. **Step Through the Page**: gone, and there again; a page of light stays and turns to ash on whoever stands in it.
6. **Slow River**: a circle in which everything but him goes slowly.
7. **Crown of Stars**: the stars circle wide and strike everyone they meet.
8. **Borrowed Hour**: eight seconds; then all harm he took in them is given back, as light, to those around him.

## Gauntlets: the beat (planned)

A heart beats at his feet; a blow on the beat is stronger and keeps the beat going.

1. **Knock Knock**: one short blow that goes through the first and out of the back of the second.
2. **Ring the Bell**: an uppercut that lifts them all; again in the air: he drives them down.
3. **Catch**: he takes the nearest small foe and throws it at the others.
4. **Thousand Hands**: many pale fists rain with his own, as long as the key is held.
5. **Skip Stone**: he bounces from foe to foe, a knee on each.
6. **Crack the Plate**: he strikes the ground, and it lifts him and them; he comes down where he points.
7. **Bare Chest**: he takes the next blows without moving, and every one of them goes into the next fist.
8. **Drum**: the beat gets faster and faster for ten seconds.

## Greatsword: weight (planned)

Held keys gather weight: the sword grows heavier, and so does what comes of it.

1. **Cut the Horizon**: held, then one flat cut that runs on across the view as a thin line; what stands on it slides apart a moment later.
2. **Plant the Tree**: he drives the sword in; it stands there and pulls and cracks the ground; again: he tears it out, and everything flies.
3. **Giant's Turn**: he swings round and round, each time wider, and steers while he turns.
4. **Fall of the Tower**: a ghost of the sword as long as a house falls where he points.
5. **Ride the Edge**: the sword goes first and drags him behind it, sparks along the ground.
6. **Throw and Follow**: he hurls the sword; again: he is there, hand on the hilt.
7. **Behind the Blade**: he stands behind the broad side; what strikes it is stored and goes into the next cut.
8. **Heavier**: eight seconds every step shakes the ground.

## Spear: places (planned)

Spears of light stand where he has been; he moves between them.

1. **Needle and Thread**: a thrust that pulls a thread through everyone; again: the thread draws them together.
2. **Skewer**: runs them onto the point and carries them to the wall.
3. **Hundred Points**: a fan of thrusts like a hedgehog, as long as the key is held.
4. **Lightning Rod**: he throws it into the sky; it comes down where he points, and the ring it makes stays.
5. **Vault**: he leaps over them on the shaft and comes down behind.
6. **Heel and Toe**: back with one hand on the spear; it stays planted, and whoever follows runs onto it.
7. **The Banner**: he plants a flag; in its ring he and his friends are stronger.
8. **Wheel of Rain**: the spear whirls before him; arrows and spells fall off it.

## Battleaxe: fury (planned)

Blood given and taken fills him with fury; at the full he changes.

1. **Come Back to Me**: he throws the axe; it circles out and returns, and again it turns to where he points.
2. **Butcher's Hook**: a chain on the haft drags a whole row to his feet.
3. **Split the Log**: a leap, and the ground opens in a wedge before him.
4. **Red Harvest**: round and round; each foe struck makes it one turn longer.
5. **Bull Run**: head down through them; those he meets hang on his horns till he stops.
6. **Kick the Door**: a kick that sends one foe flying like a stone.
7. **Howl**: small foes run, great ones come.
8. **The Bear Under the Skin**: at full fury he is twice as large for eight seconds.

## Sword & Shield: what he has stopped (planned)

Blows he blocks are kept in the shield; skills let them out.

1. **Skipping Shield**: thrown, it springs from foe to foe and comes home.
2. **Wall of Saints**: four pale shields rise beside his and walk forward with him.
3. **Answer**: all he has blocked goes out in one cut, as wide as it was hard.
4. **Judge and Hangman**: the sword hangs in the air over one foe; it falls when that one strikes, or at the second press.
5. **Shield Sled**: he leaps onto the shield and slides through them.
6. **Turn the Page**: a turn round his foe along the rim of its blow.
7. **Hold the Line**: a line on the ground that no foe may cross.
8. **Oath**: eight seconds his friends' wounds are his, and each makes him shine brighter.
