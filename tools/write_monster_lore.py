#!/usr/bin/env python3
"""The stories in the Book of Monsters (MonsterData.lore), longer ones for the leaders and the giants: writes them into data/monsters/*.tres.
Easy English: short sentences, everyday words.   python3 tools/write_monster_lore.py"""
import re
from pathlib import Path

DATA = Path(__file__).resolve().parent.parent / "data/monsters"

LORE = {
    # the seven giants
    "forgotten_knight": "A king told him: stand here until I come back. Then the king rode to war, and he never came back. That was three hundred years ago. Rain came, and snow, and his friends were buried around him one by one. He did not move. Roots grew through his armor and held him up when his legs could not. He no longer knows the king's name. He only knows the order. When somebody walks among the graves, he lifts his sword and asks for the king's word. Nobody has it.",
    "ancient_treant": "He counts winters, not years. He has counted a thousand. He remembers when there was no town, no road and no axe. Birds lived in his hair, and deer slept between his feet. Then the sickness came up through the ground. He held it back for the whole forest, for as long as he could, and it ate its way into his heart. Every axe you see in him belonged to somebody who thought he was only a tree. He forgave the first ten.",
    "spider_broodmother": "She has nine hundred children and loves all of them. Then she is hungry again. Once she was a small spider in a dark cellar, and a witch gave her milk every night. When the witch died, nobody brought the milk. So she went to look for something else. She has never stopped growing, and she has never stopped looking. The white threads between the trees all lead to her. Touch one, and she knows how heavy you are.",
    "orc_overlord": "Every clan had a chief. Now every clan has him. He walked from camp to camp and asked each chief one question: will you follow me? He asked it only once. The plates on his chest were knights, and he remembers all their names. He says them in the evening, before he sleeps, because a strong enemy must not be forgotten. The drums of his camp never stop. When they do, he is coming.",
    "drowned_king": "He had a city, a golden crown and a bridge with a hundred towers. One spring the river rose. His people ran for the hills. He went down to the water and told it to stop at his feet, because he was the king. It didn't stop. The city is still down there, and on quiet nights you can hear its bells. He is still wearing the crown. He is still telling the water what to do. Now it listens.",
    "ancient_grizzly": "It lay down for a sleep once, and there was a hill for sixty years. Trees grew on its back. People built a hut on it, and they had a good well. Then one morning the hill stood up. It isn't evil. It was asleep, and somebody cut down the wrong tree. Hunters have looked for it ever since, and some of them found it. You can see their arrows in its fur, small as needles.",
    "ancient_shellback": "It is older than the rivers. They say that they go round it because they learned to. Grass grows on its shell, and flowers, and a small tree. Two families had a picnic up there on a warm day. The first came home and told everybody how nice it was. The second did not come home. It eats once a year, and it is never in a hurry. It doesn't have to be.",
    # the leaders
    "goblin_warchief": "Every goblin wants to be chief. This one still is. He started as a grunt with a broken knife, and he bit the chief before him. His armor comes from knights who came to his camp before you, one piece from each. He sleeps with one eye open, because there are forty goblins out there who can bite, too.",
    "goblin_captain": "He is twice as big as the others and can count to a hundred. That is why he is the captain. He was a soldier for men once, and they paid him in old bread. He learned how they march, how they stand and when they get scared. Then he went home and taught the goblins.",
    "undead_champion": "He won every fight of his life. Kings bet their castles on him, and no one ever bet on the other man. In the end there was nobody left to fight, so he asked death to come out and try. Nobody won that one. But he didn't lose, either. He is still waiting for the next man to step into the ring.",
    "corrupted_guardian": "The old trees chose him to keep the forest safe. They gave him a spear of living wood, and he walked the borders every night, and nothing bad got in. Then the bad thing came from below, and there is no border there. He still keeps the forest safe. He has only forgotten from whom.",
    "alpha_wolf": "When it howls, every dog in the town gets under a bed. It has led the pack for twenty winters, and no wolf lives that long. It lost one eye to a bear. The bear lost more. Old hunters leave it the best part of the deer, and they don't talk about it.",
    "giant_venom_spider": "The small ones bring it food. If there isn't any, they are the food. Long ago it ate something in the sick forest that should have killed it. It has burned green from the inside ever since. Where it walks, the grass turns yellow, and nothing builds a nest there again.",
    "mireborn_chieftain": "He speaks for the river. The river has never said that it wants that. He wears the bones of his father, who was chief before him, and the bones of his father's father. When the water is low he throws in gold, and when it is high he throws in people. So far he thinks that it works.",
    "alpha_stalker": "There is a boot in its belly. And the other boot. And, well. The fishermen know the place where it lives, and they row past it without a word. It is so old that moss grows on it, and young trees. Some nights it lies across the river from bank to bank, and somebody takes it for a bridge.",
    "orc_warlord": "Every scar has a name, and he can say them all. He would like to add yours. He could have been the overlord, and he says so when the drums are loud enough. They fought for it from morning to night. He lost, and he got the biggest scar. That one he doesn't say.",
    # the others, where there was only a line
    "mire_hopper": "A frog with teeth. Somebody should say sorry for that. It grows as long as it eats, and it eats as long as something walks past. At night a whole pond of them sings. When they stop, they have seen you.",
    "blood_leech": "The healer would pay for one. A small one. These have lived in dead water for years, and a cow drank there, and now they know what is in a cow.",
    "river_stalker": "You saw two bubbles. That was all you were going to get. It can lie under the water for an hour without a breath, and it doesn't mind waiting for two.",
    "venom_toad": "The green on its back is not moss. Birds that sit down there don't get up again. It looks sad, and it isn't.",
    "grizzly": "It eats berries, mostly. Mostly. In spring it is thin and in a bad mood, and in autumn it is fat and in a bad mood. Its claw marks are on the trees higher than you can reach.",
    "dire_wolf": "It is as high as a horse. The horse knew that, and ran in time. Dire wolves don't need a pack, but sometimes a pack walks behind one and eats what it leaves.",
    "wild_wolf": "One wolf looks at you. It is the others that you should look for. They know every path here, and they know how tired you are. In a hard winter they come up to the town wall and listen.",
    "wild_boar": "It minds its own business. Do the same. It digs for acorns all day, and it is sure that you have come for them. Its skin is as thick as a shield, and its head is harder.",
    "war_boar": "The orcs put iron on it. Nobody asked the boar. It was angry before, so it is hard to say if it minds. They feed it only after a fight, so it likes fights.",
    "rootling_wild": "A root that got tired of waiting for the rain. It pulled itself out one night and went to look for water. It found you. You are mostly water.",
    "thornling": "The blackberries were good last year. This year they walk. Children from the town went to pick them in August and came home very fast, without the basket.",
    "bramble_beast": "Somewhere inside there is a man. He went in to save his dog. The thorns closed, and they kept growing, and they stood up. On some evenings it stops and turns its head, as if somebody had barked.",
    "spore_crawler": "Under the mushrooms there was a hedgehog once. Maybe there still is. It goes where the mushrooms want to go, and they want to go everywhere.",
    "mire_brute": "A ship lost its anchor in the river. He found it. He sleeps with it. Then he wanted the rest of the ship, and that is why there are no ships on the river now.",
    "mire_spearman": "They lived in the river before there was a word for river. They don't fish. They hunt. They never took anything from the land until somebody built a mill on their water.",
    "mire_shaman": "She sings to the river, and sometimes the river sings back. Then you should go home. Her lamps are made of fish that still shine, and she knows what the weather will do before the clouds do.",
    "orc_warrior": "He learned to fight before he learned to talk. He is still not good at talking. He has one rule: never run first. All orcs have this rule, so their fights take a long time.",
    "orc_shaman": "He says the storm talks to him. The storm says the same thing every time: hit that one. Lightning found him three times when he was young. The fourth time he caught it.",
    "orc_berserker": "The red hands on his chest are his own. He puts a new one there after every fight he wins. When there is no more room he washes, and starts again.",
    "orc_shieldguard": "The others call him the door. He doesn't mind. Nobody goes through this door. His shield was a real door once. He liked the house, too, but it was too heavy.",
    "ogre": "He isn't an orc, and he isn't angry. He is hungry. For you it makes no difference. The orcs let him walk with them because he carries the tents, and they always cook one pot more.",
    "spiderling": "It is only small. The other two hundred are small, too. They ride on their mother's back for a week, and then she begins to count them.",
    "woodland_spider": "It built a very beautiful web. It would like you to come and look at it. It has lived under the same root for years, and the birds there are very quiet.",
    "venom_spider": "Yellow and green mean: don't. Every animal in the forest can read that. The healer boils its poison for three days and makes a good medicine from it. Two days are not enough.",
    "webspinner": "White, thin and quiet. She works all night. You are walking on her work. She has never killed anything herself. She only holds it for the others.",
    "armored_spider": "Somebody's sword is in its back. Somebody's sword is all there is left of him. It sheds its skin every spring, and every spring the new one is thicker.",
}

for name, lore in LORE.items():
    f = DATA / f"{name}.tres"
    if not lore or not f.exists():
        continue
    t = f.read_text()
    new = re.sub(r'^lore = ".*?"$', lambda _: 'lore = "%s"' % lore, t, count=1, flags=re.M | re.S)
    assert new != t or lore in t, name
    f.write_text(new)
    print(name, len(lore))
