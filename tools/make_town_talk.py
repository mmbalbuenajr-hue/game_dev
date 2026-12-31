#!/usr/bin/env python3
"""Writes data/town/talk.json: the small talk of the townsfolk (TownTalk): chats of two, words said alone, greetings.
A chat: who speaks | when it fits (time, place, weather, season, feast), then the lines, a first; {a} and {b} are their names.
Edit here and run it again.

How they talk (all of the town's words, make_town_speech.py too): easy English for people who learn it. "You", never "thou".
Short sentences, everyday words, one joke at a time, and the joke must be clear from the words alone. The world is medieval (kings,
bread, mud, wolves), the language is not. No idioms, no old church days, no rare words. At most 62 letters a line."""
import json
from pathlib import Path
from make_town_speech import talk

CHATS = """
any any | time=morning
a: Good morning, {b}!
b: Is it? I did not hear the rooster.
a: We ate him yesterday. /laugh

any any | time=morning
a: Did you sleep well, {b}?
b: No. There was a mouse in my bed.
a: Did you catch it?
b: No. It sleeps very well there. /laugh

any any
a: How is your back?
b: It hurts when I work.
a: Then do not work!
b: That is what my back says too. /laugh

any any
a: A man sold me a magic stone.
b: What does it do?
a: Nothing yet.
b: It took your money, {a}. That is magic. /sweat

any any
a: Any news from the road?
b: The king needs money.
a: That is not news.
b: The king needs more money. /anger

any any
a: I count sheep to fall asleep.
b: Does it work?
a: No. One is always missing. /sweat

any any
a: My grandfather fought a bear.
b: Who won?
a: We never met the bear again. Or him. /dots

any any
a: Have you ever seen a dragon?
b: Yes. My wife, before breakfast.
a: Shh! She is behind you! /sweat

any any | time=morning
a: I dreamed that I was a king.
b: What did you eat?
a: Cabbage.
b: Even in your dream? /laugh

any any
a: Our hunter went out again.
b: Is he brave or stupid?
a: He forgot his lunch.
b: Stupid, then. /laugh

any any
a: They say the world is round.
b: Then why do we not fall off?
a: ...I will hold on to this wall. /dots

any any
a: A singer is coming to town!
b: The one who sings very loud?
a: Yes.
b: Close the gate. /sweat

any any
a: I saw a knight by the river.
b: Was he fighting?
a: No. He was stuck in the mud. /laugh

any any
a: You owe me a coin.
b: I will pay you tomorrow.
a: You said that yesterday!
b: And I will say it tomorrow. /anger

any any
a: I washed today!
b: Why? What happened?
a: I fell in the pond. /laugh

any any
a: Can you read, {b}?
b: Yes. I can read my name.
a: Then read this.
b: That is not my name. /dots

any any
a: A stranger asked me the way.
b: What did you tell him?
a: I told him: the tavern.
b: But where did he want to go?
a: He did not say. /laugh

any any | time=morning day
a: The moon was red last night!
b: That means something bad!
a: What?
b: Cabbage soup again. /sweat

any any
a: New boots, {b}?
b: Old boots. New mud. /laugh

any any
a: There is a witch in the forest.
b: How do you know?
a: She sold me a cheese.
b: Was it good?
a: Very good! /laugh

any any
a: Who left the gate open?
b: Not me!
a: Then why is your face red?
b: It is always red! /anger

any any | time=morning
a: Did you hear the wolf last night?
b: That was Bart. He was singing.
a: I like the wolf more. /laugh

any any
a: One day I will be a knight!
b: You have no sword.
a: I have a big spoon.
b: Then I feel sorry for the soup. /laugh

hob godric
a: Here is more iron for you.
b: Half of this is stone!
a: The other half is not. /laugh

godric hob
a: How deep is your mine now?
b: Very deep. I met a worm.
a: What did it say?
b: "Go home, Hob." /laugh

hob godric
a: What?
b: I said nothing.
a: What?
b: The hammer made us both deaf. /laugh

godric rowan
a: You used my spear as a shovel!
b: I did not!
a: There is a carrot on it.
b: The carrot attacked me. /laugh

godric jocelin
a: A lord wants a new sword.
b: Will he pay?
a: He says he will be very thankful.
b: You cannot eat "thankful". /coin

godric tam
a: You took my charcoal!
b: The town needs light.
a: It was in my hand!
b: Your hand was very helpful. /anger

bart perrin
a: What did you catch today?
b: A cold.
a: I cannot cook a cold.
b: You cook worse things. /anger

perrin bart
a: The fish was as big as a boat!
b: And where is it?
a: It went home. /sweat

bart osric
a: What do we have today?
b: Cabbage.
a: And tomorrow?
b: The rest of the cabbage. /laugh

osric bart
a: What did you do to my turnips?
b: I cooked them.
a: For how long?
b: Since Monday. /laugh

osric jocelin
a: My ox is sick. I need another.
b: I will sell you a donkey.
a: Is it young?
b: It was young once. /coin

jocelin osric
a: Three coins for a cabbage.
b: You sell it for six!
a: It travels a long way.
b: Across the street? /anger

rowan wat
a: You scared my boar away!
b: Your boar scared me!
a: It ran home to its mother.
b: So did I. /laugh

wat rowan
a: Did you see any good trees?
b: Yes. One was walking.
a: Where to?
b: To me. /sweat

aldous jocelin
a: This drink helps with everything!
b: Does it help with an empty purse?
a: It costs ten coins.
b: So it makes it worse. /dots

aldous hob
a: You must drink this, Hob.
b: What does it do?
a: I do not know yet.
b: Then you drink it! /laugh

aldous godric
a: One day I will make gold from iron!
b: What do you make now?
a: Smoke. /sweat

jocelin aldous
a: A man drank this and turned green!
b: Only his ears.
a: I will take twelve. /coin

tam aldous
a: What burns blue, Aldous?
b: My special powder. Why?
a: My arm is blue.
b: Do not move! It is so pretty! /sweat

wat tam
a: I cut the wood. You burn it.
b: We are a good team!
a: The tree does not think so. /laugh

tam wat | time=dusk day
a: Who watches the gate tonight?
b: The cat.
a: Good. The cat is awake all night. /laugh

perrin rowan
a: Fish do not bite you, Rowan.
b: Then it is boring.
a: I still have ten fingers.
b: ...That is a good point. /dots

rowan perrin
a: Old Mossback. Is that fish real?
b: Yes. He took my hat.
a: Did you get it back?
b: No. It looks good on him. /laugh

osric tam
a: You woke up my hens!
b: You have no hens.
a: Because they ran away! /anger

wat osric
a: I cut down that thin tree for you.
b: That was my scarecrow!
a: ...It did not say anything. /anger

jocelin perrin
a: Will this fish stay fresh?
b: For one day.
a: And after that?
b: Stand far away from it. /sweat

aldous bart | place=tavern
a: What is the purple thing in the soup?
b: I thought you put it there.
a: I thought you did!
b: ...Stop eating, everybody! /sweat

any any | place=tavern
a: To the hunter!
b: To good friends!
a: To the man who pays! /mug

any any | place=tavern
a: Is this my cup?
b: It was full when I found it.
a: And now it is empty!
b: Then yes, it is yours. /mug

any any | place=tavern
a: Sing us a song, {b}!
b: The long one?
a: No! Any song but the long one! /note

any any | place=tavern
a: One more cup, then I go to bed.
b: You said that three cups ago.
a: And I was right every time! /mug

any any | place=tavern
a: There is something in my soup.
b: Do not look at it.
a: It is looking at me! /sweat

any any | place=tavern
a: Let us play dice, {b}!
b: With your dice? No.
a: Why not?
b: They only know the number six. /coin

any any | place=tavern
a: Tell us a scary story!
b: One day, Bart had no beer left.
a: Stop! Too scary! /mug

bart any | place=tavern
a: How is the soup?
b: Hot.
a: And how does it taste?
b: Very hot. /anger

any bart | place=tavern
a: What is good tonight, Bart?
b: The chair.
a: I mean the food!
b: The chair. /laugh

any any | time=dusk
a: It is getting dark.
b: Then the work is over!
a: You did not work today.
b: And now it is over. /mug

any any | time=dusk
a: We should have a bell for bedtime.
b: Bart can hit a pot.
a: He does that when he cooks.
b: Then we would sleep all day. /laugh

any any | weather=rain
a: It is raining again.
b: My roof has a hole.
a: Then fix it!
b: In this rain? /sweat

osric any | weather=rain
a: What beautiful weather!
b: I am wet to my bones!
a: The cabbages love it. /laugh

any any | weather=fog
a: I cannot see anything!
b: Who is there?
a: It is me, {a}!
b: That is what a ghost would say. /laugh

any any | weather=snow
a: So much snow!
b: I cannot feel my nose.
a: It is still there. It is blue. /laugh

any any | season=spring
a: Spring is here! I want to dance!
b: Last year you danced into the well.
a: And I was very clean after. /laugh

any any | season=summer time=day
a: It is too hot today!
b: Take off your hat.
a: Never. My hair looks bad.
b: We know. We remember. /sweat

any any | season=autumn
a: The harvest is almost done!
b: Who worked the most?
a: Me!
b: Who slept under the tree?
a: Also me. /laugh

osric any | season=autumn
a: The food store is almost full.
b: Then you can rest!
a: Almost, I said. /sweat

any any | season=winter
a: How long until spring?
b: Count the cabbages we have.
a: Twenty.
b: Then twenty days. I hope. /dots

any any | season=winter
a: Where is the big log for the fire?
b: Tam burned it.
a: When?!
b: In summer. /anger

any any | season=long_dusk
a: Stay close to the light, {b}.
b: I am standing in the fire!
a: Good. That is close enough. /laugh

any any | season=long_dusk time=morning day
a: Something knocked on my door!
b: Did you open it?
a: No!
b: Good. That was not me. /sweat

hob godric
a: Here is your iron.
b: Put it over there.
a: You put it there. It is heavy. /sweat

bart osric
a: Do you have cabbages for my soup?
b: Six fresh ones.
a: This one has a worm.
b: No extra cost! /laugh

perrin bart
a: A fresh fish for you!
b: It is looking at me.
a: It likes you.
b: Now I cannot cook it! /sweat

rowan bart
a: Boar meat for you. Be careful.
b: Why?
a: My arrow is still in it.
b: Where?
a: That is why. /sweat

godric osric
a: Your plough is fixed.
b: Thank you! It was the stones.
a: Then do not plough the stones. /laugh

wat tam
a: Good dry wood for your fires.
b: Thank you, Wat!
a: You could also say it with a coin. /coin

aldous jocelin
a: Here is the cream for your shop.
b: It smells very bad!
a: That is how you know it works. /sweat

any any | feast
a: Good food!
b: Good friends!
a: Good beer! /mug

any any | feast
a: Dance with me, {b}!
b: I dance like a cow.
a: I like cows! /laugh

any any | feast
a: Who gave Perrin a flute?
b: Not me.
a: Who can take it away? /note

any any | feast
a: No work today!
b: The turnips are still growing.
a: Then the turnips work for us! /laugh

any any | season=long_dusk
a: I saw two eyes at the gate.
b: Whose eyes?
a: I did not ask. I ran. /sweat

any any
a: That brown horse bit me!
b: What did you do to him?
a: I ate his apple.
b: Then he was right. /laugh

any any | place=tavern
a: It is your turn to pay, {b}.
b: I paid last time!
a: That was a year ago!
b: What a good night it was. /laugh

any any | place=tavern
a: Let us drink to the hunter!
b: And to his horse!
a: The horse first. He does all the walking. /laugh

any any | place=tavern
a: What is in this soup?
b: Do not ask.
a: Is it good?
b: Do not ask. /sweat

any any | place=tavern season=winter
a: It is so cold outside!
b: Sit by the fire, then.
a: Godric is sitting there. And he bites. /laugh

godric perrin | place=tavern
a: Perrin! You are here! With people!
b: My roof has a hole.
a: Sit down! Drink!
b: One cup. Then I go home. /dots

hodge bart
a: Five eggs for you. One is broken.
b: Who broke it?
a: The hen. She was angry. /laugh

bart hodge
a: Is this milk from today?
b: It is from the cow.
a: That was not my question. /dots

osric hodge
a: Your goat is eating my leeks!
b: She says they are the best in the land.
a: ...Well. She may have one more. /laugh

hodge osric
a: Do you have old turnips?
b: For your soup?
a: For my pig.
b: My pig and I eat the same. /sweat

hodge tam
a: Here is fat for your candles.
b: It smells like a pig.
a: So do I. And you still like me. /laugh

hodge rowan
a: There was a wolf last night.
b: Did you see it?
a: No. But the sheep slept in my bed. /sweat

hodge jocelin
a: Look at this fine wool!
b: There is grass in it.
a: The grass is free. /coin

hodge any | season=spring
a: A new calf was born last night!
b: Is it well?
a: It stood up faster than I do! /laugh

any hodge | season=summer
a: Did you cut the sheep's wool, {b}?
b: Yes, three. One was a dog.
a: We have no dog.
b: Then whose dog was it? /sweat

hodge any | season=autumn
a: The pig looks at me strangely.
b: Winter is coming. He knows.
a: Now I cannot eat him. /dots

any hodge | season=winter
a: Are you cold, {b}?
b: No. I sleep between two cows.
a: Is that nice?
b: Yes. But they say I snore. /laugh
"""

D = {
 "solo": {
  "osric": ["Grow, little cabbages. Slowly, slowly.", "Hello, turnip. You look good today.", "Dig, plant, wait. Mostly wait."],
  "perrin": ["Come here, little fish...", "One day, Mossback. One day.", "Shh. The fish can hear me."],
  "godric": ["Bang, bang, bang... Lunch!", "Almost straight. Almost.", "A good sword. I made that!"],
  "hob": ["Stone. Stone. Stone. ...Stone.", "Gold! ...No. Stone.", "This stone is my friend now"],
  "rowan": ["Tracks! ...Oh. They are mine.", "Shh! ...It is only a bush.", "The wind is different today"],
  "aldous": ["A little of this... Oh no.", "It should smoke. I think.", "Where are my eyebrows?"],
  "bart": ["Who took my big spoon?", "More salt. Always more salt.", "It is not burned. It is brown."],
  "jocelin": ["Fresh cabbages! Almost new!", "Buy one, pay for two!", "What do you need? I have it!"],
  "tam": ["Thirty-nine, forty... Forty again?", "Ow! Hot! Why is fire always hot?", "Who blows this one out every night?"],
  "wat": ["Look out below! ...Sorry. Habit.", "One more hit. Then one more.", "My father's axe. It has a new handle."],
  "hodge": ["Good cow. Good, good cow.", "One, two... Stand still, please!", "Who ate my hat? ...Goat!"],
  "edmund": ["Two times measure. One time cut.", "Who made this door? ...Not me.", "Good wood. Good, good wood."],
  "garrick": ["Again. Shield up.", "Four gates. All shut.", "What was that? ...The cat."],
  "edith": ["Over, under, over, under.", "Where is my needle? In my mouth.", "This green is just right!"],
  "oswin": ["Stop eating my hat!", "Who is a good girl? You are!", "One day, to the sea!"],
  "isolde": ["Do not breathe. ...There.", "Quartz. Quartz. Oh!", "Forty years old, and one crack."],
  "barnaby": ["Zzz... Halt! ...Oh. A cat.", "I am guarding. Quietly.", "Is it evening yet? ...No. Hm."],
  "wilkin": ["Hic! Pardon me, tree.", "One shoe is enough. I have one good foot.", "Stand still, ground!"],
  "lucan": ["What rhymes with goat? Boat! Coat!", "Terrible. ...No! Brilliant!", "La, la, la... lower. La."],
 },
 "answer": ["And you, {1}!", "Yes, yes.", "I must hurry!", "I am very well!", "Hmph.", "Hello, hello!"],
 "player": ["Hello, hunter!", "Keep the wolves away, please!", "Nice helmet! Is it heavy?", "Bring us some meat!",
  "You are still alive! Good!", "Is that your blood?", "Good luck out there!"],
 "ouch": ["Stop! That hurts!", "Do I look like a slime?", "Hit a wolf, not me!", "Ow! I give up!"],
 "rain": ["My clothes were dry. Were.", "Rain. How nice."],
 "snow": ["Brrr!", "I cannot feel my toes"],
 "fog": ["Hello? Who is there?"],
 "storm": ["The sky is angry today"],
 "long_dusk": ["Do not look into the dark", "Is it day? I cannot tell"],
 "greet_morning": ["Good morning, {1}!", "A new day, {1}!", "You are up early, {1}!"],
 "greet_day": ["Hello, {1}!", "How are you, {1}?", "Still alive, {1}?", "Be careful, {1}. Mud!"],
 "greet_dusk": ["Good evening, {1}!", "Is your work done, {1}?", "Come, {1}! Time for beer!"],
 "player_dusk": ["Good evening, hunter!", "The gates close soon, hunter", "Come and drink with us!", "Stay away from the old graves",
  "I saw lights in the graveyard again"],
 "tavern_self": ["Ahh. Beer.", "My feet love this chair", "Who will sing tonight?", "One cup. Maybe two.", "Bart! One more, please!", "Is the hunter back yet?",
  "Good beer, warm fire", "Keep a chair for the hunter"],
 "home_self": ["First I eat. Then I work.", "Where are my shoes?", "A warm fire. A good house."],
 "greet_night": ["Good night, {1}!", "Go to bed, {1}!", "Sleep well, {1}"],
 "meal_self": ["Bread and cheese. The best!", "Time to eat, at last!", "My belly is very happy"],
 "feast_self": ["Sing! Sing!", "To all of us!", "My feet want to dance!", "I want this every day!"],
 "together": {
  "spring": ["Dig a straight line, friends!", "Good seeds, good summer!"],
  "summer": ["Cut the hay while it is dry!", "Be careful with that blade!"],
  "autumn": ["Work fast! Winter is coming!", "When we finish, we drink!"],
  "winter": ["Small pieces burn better", "This wood keeps us all warm"],
  "long_dusk": ["Who is there?", "All is quiet... I hope", "Hold the light up high"],
 },
 "social_self": ["Come closer to the fire", "Who knows a good story?", "What a nice evening", "Your coat is too close to the fire!"],
 "shop_self": ["What is new today?", "That costs too much!", "Do you have this in blue?", "I will buy it. No. Yes!"],
 "stroll_self": ["The air is so good tonight", "One walk, then bed", "All gates are closed. Good.", "The hunter's horse eats well"],
}


def chats():
    out = []
    for block in CHATS.strip().split("\n\n"):
        head, rest = block.split("\n", 1)
        who, _, when = head.partition("|")
        chat = {"who": who.split(), "lines": [[l[0], l[1].replace("{a}", "{0}").replace("{b}", "{1}")] + l[2:] for l in talk(rest)[0]]}
        for part in when.replace(" day", "_day").split():
            key, eq, value = part.partition("=")
            chat[key] = value.replace("_day", " day") if eq else True
        out.append(chat)
    return out


if __name__ == "__main__":
    path = Path(__file__).resolve().parent.parent / "data/town/talk.json"
    path.write_text(json.dumps({"chats": chats(), **D}, indent=1, ensure_ascii=False) + "\n")
    print("wrote", path, len(chats()), "chats")
