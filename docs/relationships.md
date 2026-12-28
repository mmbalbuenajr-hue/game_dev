# Friends and foes: the relationship system

How each of the twelve townsfolk feels about each player. Code `game/town/relations/`, data `data/town/relations/`
(designer-editable; first made by `tools/relationship_builder.gd`, `-- force` overwrites). It sits under the minds (docs/town.md):
what they say, forgive, give and charge asks `Relations`.

## Four things kept apart

| | Where | What it is |
|---|---|---|
| Relationship | `Relations.score(npc, player)` -100..100 | what one of them thinks of one player |
| Happiness | `Person.happy` 0..100 | how he is: house, food, warmth, safety |
| Morale | `Person.morale` 0..100 | his will to work and bear hard times; under 25 he skips the shared work |
| Reputation | `Relations.repute(player)` -100..100 | what the town as a whole thinks of a player |

(`Person.bonds` 0..100 is what they think of each other.)

## Levels
Hostile -100, Disliked -75, Neutral -25, Acquaintance 20, Friendly 40, Trusted 60, Close Friend 80 (the lowest score of each;
`RelationshipRules.levels`). `RelationshipProfile.starts_at` says where a townsman begins.

## What moves it
Everything goes through `Relations.happen(npc, event, facts, player)`. `rules.tres` gives each event its points, how often a day it
counts, a cooldown, whether it is help (x1.3 in winter and the Long Dusk) and how much of it the whole town hears of. The
townsman's traits scale it, `pace` slows or quickens every gain.

Up: talk, trade, a drink, company (30 s near him), a feast, gifts, food when he is hungry, what he asked for, favours, his house put
right, monsters killed near him, the stores filled, great beasts felled. Down: blows, theft, broken promises, bad gifts.
`neglect` is in the rules but nothing sets it off: the town feeds itself, so the player is responsible for nobody yet.

No farming: talk counts once a day, one gift a day and three a week, the same gift within 14 days is worth half and then a quarter,
the stores only count what is given beyond all that was ever taken out.

**Theft**: taking from a chest in a townsman's house. Seen (anybody awake in the room): at once. Unseen: he misses it at dawn. What the
player put there himself he may take back. From the farmer's fields: `crop_theft` / `saw_theft`, docs/farm.md "Stealing". **Promises**: say yes when he asks, while talking, to give your word; three days, then it is broken.

## What it brings
Per townsman (`benefits`: `at`, `kind`): `present`, `discount`, `recipe` (`Recipe.taught_by`: hidden at the workbench until taught), `secret`
(a den, a treasure), `rare` (once), `aid` (comes to him after a knock-out). Stories of his life one by one, favours (`quests`), new lines by level.
Foes charge more (x1.2 / x1.5), a hostile one takes no gifts.

He lets slip who he is as he warms: traits, tastes, hobby, food, fear (`secret()` / `learn()`); a gift shows its own taste.

## Screens
- **Hints at gifts**: `RelationshipProfile.about` (who he is), `wants` and `avoids` in easy words, never the item's name. On the Folk page from the first day (each goes once all its loved / hated gifts are found out), `wants` also over the bag while giving. Write all three for every new townsman (two lines, two lines, one line).
- Talking (F, `Conversation`): hearts by his name; favours, wishes and gifts are choices in the list. The shop panel shows hearts too.
- Menu, **Folk** (`PeoplePage`): the scale, nature, tastes (? until found out), what he asks, what happened lately. **Quests** (`QuestPage`): what was promised.
- **F8** (`debug_folk`, `RelationDebugPanel`): move a score, jump to a level, set off any event, clear the limits, reveal, make them wish, happiness and morale. Host only.

## Co-op
`books[player]`: "me" for the player at this PC, a guest's id for the others. The host keeps them all; a guest asks (`relate`, `learnt`, `promise`,
`quest`, `stole`) and is sent the books (`relations`). Saved with the Settlement.

## Among themselves
So far: bonds grow by talk, trade, gifts and shared evenings, and drift each night by neighbourhood and fitting traits
(`TownMinds._neighbours`). Next step, not built: friendships and quarrels that change where they sit, whom they help and what they say.

## A new townsman
Give him a `RelationshipProfile` in `data/town/relations/` (without one he is neutral and plain).

## Crown & Conquest
Events `match` (a game with him), `match_won` (he was beaten and doesn't mind), `match_first` (first win against somebody experienced), `match_first_master`, `swap` (a trade).
The second game of a day counts half, then there is a daily limit. Proud ones don't like to lose. See docs/conquest.md.
