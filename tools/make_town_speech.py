#!/usr/bin/env python3
"""Writes data/town/speech.json: what the townsfolk say about what really happens to them (TownMinds; docs/town.md "Minds").
{a} speaks first, {b} is the other, {s} whom a tale is about, {w} the other one in it, {goods} "three carrots", {item} "carrots",
{pay} "six", {ask} what he asked first, {dream}. A line starting with * is the moment the thing is done (coins, goods, a promise).
Edit here and run it again, or edit the json itself. How they talk: easy English, see make_town_talk.py.
Nothing later than about 1500."""
import json
from pathlib import Path
from town_voices import pairs, voices

def talk(text):
    """a: words /emote   -> [[0, words, emote], ...]"""
    out = []
    for block in text.strip().split("\n\n"):
        lines = []
        for l in block.strip().split("\n"):
            who, words = l.strip().split(": ", 1)
            row = [0 if who == "a" else 1]
            if " /" in words:
                words, e = words.rsplit(" /", 1)
                row += [words, e]
            else:
                row += [words]
            lines.append(row)
        out.append(lines)
    return out

def one(text):
    return [l.strip() for l in text.strip().split("\n")]

S = {}
S["buy"] = talk("""
a: {b}! Do you have {goods} for me?
b: Yes, for {pay} coins.
a: *Good! Here you are. /coin

a: I need {goods}, {b}. I cannot work without it.
b: Then you are lucky. {Pay} coins.
a: *Thank you! You saved my day. /coin

a: How much for {goods}?
b: {Ask} coins.
a: {Ask}! Is it made of gold?
b: *{Pay}, then. Please stop shouting. /coin

a: {Goods}, please.
b: You said please! {Pay} coins.
a: *I say thank you, too. /coin

a: I came for {item}.
b: Nobody asks how I am.
a: How are you, {b}?
b: *Very well! {Pay} coins. /laugh

a: Is this the best you have?
b: It is the only one I have.
a: *Then it is the best! {Pay} coins. /coin

a: {Goods}, {b}, and fast! My soup is on the fire!
b: Again?
a: *Yes, again! Here, {pay} coins! /sweat

a: Can I pay you with a chicken?
b: You have no chicken.
a: *I hoped you did not know. {Pay} coins. /coin

a: Everyone says you have the best {item}.
b: Who says that?
a: *You do. Every day. {Pay} coins? /laugh
""")
S["buy_friend"] = talk("""
a: {b}, my friend! Do you have {goods}?
b: For you, {pay} coins. For others, more.
a: *I am so happy that I am me. /coin

a: I need {goods}. How much?
b: {Pay} coins, and you drink with me tonight.
a: *The coins are the hard part. Here! /laugh

a: You make a good price today, {b}.
b: *Because it is you. {Pay} coins. /coin
""")
S["buy_cold"] = talk("""
a: {Goods}. You sell it, yes?
b: Yes. {Ask} coins.
a: That is far too much!
b: *{Pay}. And do not come back. /anger

a: I do not like to ask you.
b: I do not like to sell to you. {Pay} coins.
a: *Good. We agree. /coin
""")
S["buy_food"] = talk("""
a: {b}, I am so hungry that I could eat my hat!
b: Eat this. {Goods}, {pay} coins.
a: *Thank you. My hat thanks you too. /laugh

a: My belly is talking to me.
b: What does it say?
a: *It says {goods}. Here, {pay} coins. /coin

a: What can I eat here?
b: {Goods}. Still warm!
a: *You are a good man. {Pay} coins. /coin

a: I smelled {item} from my house!
b: That is why my window is open.
a: *You are very clever. {Pay} coins. /coin
""")
S["sell"] = talk("""
a: {b}! I have {goods} for you.
b: How much?
a: {Pay} coins.
b: *That is fair. Put it there. /coin

a: You need {item}, {b}.
b: How do you know?
a: You are standing there and doing nothing.
b: *Ha! You are right. {Pay} coins. /laugh

a: {Goods}, fresh today!
b: You said that last time.
a: And was it fresh?
b: *Almost. {Pay} coins. /coin

a: I have too much {item}!
b: And I have too little.
a: *Then we are both lucky! {Pay} coins. /laugh

a: Feel how heavy this is!
b: *My purse feels it too. {Pay} coins. /coin
""")
S["sell_merchant"] = talk("""
a: {Goods}, Jocelin. What do you pay?
b: {Pay} coins.
a: You will sell it for twice as much!
b: *Of course. That is my job. /coin

a: Look at this {item}! Look how good it is!
b: I am looking. I see {pay} coins.
a: Look again!
b: *Still {pay} coins. /coin

a: Where will my {item} go, Jocelin?
b: Far away, to a man with a very big hat.
a: *Tell him that {a} says hello! /coin

a: Do you pay well today?
b: *{Pay} coins for {goods}. Today I am nice. /coin

b: Ah, {a}! What do you have for me?
a: {Goods}, and a sad story.
b: *{Pay} coins. You can keep the story. /laugh
""")
S["mend"] = talk("""
a: This blade does not cut anything, {b}.
b: What did you do with it?
a: I hit a stone. Many times. /sweat
b: *{Pay} coins, and stop hitting stones. /coin

a: Can you fix this, {b}?
b: I can fix it. I cannot fix you.
a: *Only the tool, please. {Pay} coins. /coin

a: My tool makes a strange sound.
b: What sound?
a: "Crack." /sweat
b: *Give it to me. {Pay} coins. /coin

a: The handle fell off, {b}.
b: Again? What do you do with them?
a: *I work! You should try it. Here, {pay} coins. /coin
""")
S["gift"] = talk("""
a: You look hungry, {b}. Eat this.
b: I cannot pay you.
a: *I know. Eat it.
b: ...Thank you, {a}. You are a good friend.

a: {Goods}, for you. I had too much.
b: You never have too much!
a: *Be quiet and eat. /laugh

a: When did you last eat, {b}?
b: What day is it today?
a: *Here. Sit down and eat.
b: I will never forget this.

a: *Oh no, I made too much food. Please help me, {b}. /laugh
b: You are a bad liar and a good friend.
""")
S["visit"] = talk("""
a: I was just walking by, {b}.
b: But you work on the other side of town!
a: I walk a lot. /laugh
b: Then sit down for a moment.

a: I wanted to see a friendly face.
b: And you came to me?
a: All the others were busy. /laugh

a: I need nothing, {b}. I only came to say hello.
b: Then say it.
a: Hello.
b: Hello, my friend. That was nice.

a: Tell me something, {b}. Anything.
b: A snail is never far from home.
a: ...I will think about that all day. /dots

a: Do you remember the winter with all the snow?
b: We burned a chair to stay warm.
a: You were still sitting on it! /laugh

a: If you could go anywhere, {b}, where would you go?
b: To the sea. I have never seen it.
a: Can I come too?
b: Only if you carry the food. /laugh

a: How long have we been friends?
b: I do not know. My hair was brown.
a: You had hair?! /laugh
""")
S["invite_yes"] = talk("""
a: Are you coming to the tavern tonight, {b}?
b: Is Bart cooking?
a: Yes.
b: *Then I will only drink. /mug

a: I have two coins, {b}. They want to be beer.
b: *Then we must help them! Tonight! /mug

a: You worked so hard today, {b}. Come and drink with me!
b: *Yes! My legs say yes too! /mug

a: Keep a chair for me tonight, {b}.
b: *I will. But please do not sing.
a: I will sing a little. /note
""")
S["invite_no"] = talk("""
a: Are you coming to the tavern tonight, {b}?
b: No. My bed is waiting for me.
a: Your bed can wait!
b: It gets angry. /laugh

a: Come and drink with us, {b}!
b: I cannot. My purse is empty.
a: Another night, then. /dots

a: Will you come out tonight, {b}?
b: And see people?
a: Yes!
b: No, thank you. /laugh

a: One cup, {b}! Only one!
b: Last time, "one" was seven.
a: ...That is true. /mug
""")
S["tiff"] = talk("""
a: You walk like this is your street, {b}!
b: And you talk like this is your town!
a: Hmph! /anger

a: Someone said bad things about me.
b: Do you think it was me?
a: Was it you?
b: Not today. /anger

a: Where is the thing I gave you, {b}?
b: Which one?
a: There is more than one?! /anger
b: ...No. Forget it. /sweat

a: That is my place, {b}!
b: I do not see your name on it.
a: You cannot read!
b: ...That is not the point! /anger
""")
S["peace"] = talk("""
a: I said bad things to you, {b}. I am sorry.
b: How sorry?
a: Very sorry.
b: *Good. Then we are friends again.

a: Are you still angry with me?
b: I was. Then I got hungry and forgot.
a: *So we are friends, {b}? /laugh
b: Friends. Until next time.
""")
# How goes it? The answer is the truth.
S["how"] = {
 "hungry": talk("""
a: How are you, {b}?
b: I dreamed about bread. Then I woke up.
a: Go and eat something! /sweat

a: You look pale, {b}.
b: I shared my last bread with a mouse.
a: That was kind of you.
b: The mouse did not ask. /sweat
"""),
 "poor": talk("""
a: How is work, {b}?
b: My purse is empty. A spider lives in it now.
a: Tomorrow will be better. /dots

a: Can you lend me a coin, {b}?
b: I wanted to ask you the same thing.
a: Then we are both poor. Good to know! /laugh
"""),
 "rich": talk("""
a: You have a lot of money now, {b}!
b: Who told you?
a: I can hear you walk.
b: Shh! Not so loud! /coin

a: What will you do with all your money, {b}?
b: Count it.
a: And then?
b: Count it again. Slowly. /coin
"""),
 "tired": talk("""
a: You look tired, {b}.
b: I sat down, and my legs said thank you.
a: Go to bed early tonight.

a: Did you sleep last night?
b: No. I counted my problems. There are many. /zzz
a: Go home early today.
"""),
 "low": talk("""
a: What is wrong, {b}?
b: I do not know. I am just sad today.
a: Come. Walk with me a little.
b: ...Yes. That helps. Thank you.

a: You have not laughed for three days, {b}.
b: Then say something funny.
a: Bart can cook.
b: ...Ha! Thank you. /laugh
"""),
 "idle": talk("""
a: You are not working, {b}?
b: I have nothing to work with.
a: Ask Jocelin. She sells everything.

a: It is very quiet at your place today.
b: I am waiting for my goods. /dots
a: I will tell you if I see any.
"""),
 "dream": talk("""
a: Are you still saving for {dreamt}, {b}?
b: Yes. I need {left} more coins.
a: Then drink less beer!
b: Do not say such terrible things. /laugh

a: What will you buy one day, {b}?
b: {Dream}. I think about it every night.
a: You will get it. I am sure.

a: Where does all your money go, {b}?
b: Into a pot. One day it will be {dream}.
a: And today?
b: Today it is a pot. /coin
"""),
 "well": talk("""
a: How are you, {b}?
b: I ate, I slept, and nothing bit me.
a: That is a very good day!

a: You look happy, {b}.
b: The sun is out, and nobody wants my money. /laugh
a: The day is still young.

a: Any news, {b}?
b: I found my other shoe!
a: Where was it?
b: On the goat. /laugh

a: Why are you smiling, {b}?
b: I do not know. It just happened.
a: Be careful. It can spread. /laugh

a: It is good to be alive, {b}!
b: Yes. The dead do not get any cheese. /laugh
a: You are so wise, {b}.

a: You have flour on your nose, {b}.
b: That is not flour. I am just old.
a: It looks good on you.

a: What are you eating tonight?
b: An onion.
a: And with the onion?
b: Another onion. /laugh

a: You are early today, {b}!
b: No. I am late from yesterday. /laugh
a: Now I understand your hair.

a: Is everything good, {b}?
b: Yes. And that makes me nervous. /laugh
a: Do not worry. It will not last.

a: What are you singing, {b}?
b: I was not singing. I was talking.
a: ...Do it again. It was nice. /note
"""),
}
# Tales they pass on. _own: it happened to the teller; _of: to someone else ({s}).
S["news"] = {
 "match_own": talk("""
a: I beat {w} at Crown & Conquest!
b: Again? Poor {w}.
a: He says the table is crooked. /laugh

a: Ask me who won. Go on, ask me!
b: Who won?
a: I did! Against {w}! /laugh
"""),
 "match_of": talk("""
a: {S} and {w} played Crown & Conquest. {S} won.
b: Did {w} cry?
a: No. But he looked at the wall for a long time. /laugh

a: Did you see the game? {S} beat {w}.
b: I like the little horses best.
a: Everybody likes the little horses.
"""),
 "sale_own": talk("""
a: I sold {goods} to {w} today!
b: Did he pay you?
a: Yes! At once! I almost fell over. /laugh

a: {W} bought {goods} from me. {Pay} coins!
b: Good! Then you pay for the beer tonight.
a: ...I should not talk so much. /sweat
"""),
 "sale_of": talk("""
a: {S} sold {goods} to {w}. {Pay} coins!
b: So much?
a: I said nothing. I only looked at him.
b: For how long?
a: Very long. /laugh

a: Did you hear? {W} bought {item} from {s}.
b: Why?
a: He told me why. I fell asleep. /laugh
"""),
 "gift_own": talk("""
a: {W} gave me {goods}, {b}. For free!
b: {W}? Are you sure it was {w}?
a: I looked twice.
b: Then there are good people here.
"""),
 "gift_of": talk("""
a: {W} gave food to {s} when {she} was hungry.
b: He never told me that.
a: He asked me to tell nobody. So tell nobody!
b: I will only tell my friends. /laugh
"""),
 "tiff_own": talk("""
a: Do not talk to me about {w}!
b: I said nothing.
a: Good. Now ask me what he did!
b: ...What did he do?
a: I do not want to talk about it! /anger
"""),
 "tiff_of": talk("""
a: {S} and {w} had a fight today.
b: A big one?
a: Very loud. I heard it twice. /laugh
"""),
 "dream_own": talk("""
a: I did it, {b}! {Dream}! It is mine!
b: After all this time! I am so happy for you!
a: I slept next to it last night. /laugh
b: I would do the same.
"""),
 "dream_of": talk("""
a: {S} bought {dreamh} at last!
b: Good for him! It took so many coins.
a: Now he has it, and he has no money.
b: But he is smiling. /laugh
"""),
 "hunger_of": talk("""
a: {S} went to bed hungry last night.
b: Did nobody give {shim} any bread?
a: ...I hoped that you did. /sweat
"""),
 "slew_of": talk("""
a: Our hunter killed {goods} in the forest!
b: Alone?
a: Only he and his sword.
b: Tonight I will sleep well! /laugh

a: The hunter killed {goods}!
b: I heard it was twice as many.
a: By tonight it will be a hundred. /laugh

a: The hunter came home red all over! He met {goods}!
b: Was it his blood?
a: Some of it was green. So, no. /sweat
"""),
 "boss_of": talk("""
a: The hunter did it, {b}! He killed {goods}!
b: You are drunk.
a: Go and look! It is bigger than your house!
b: ...I will buy that man a drink. Ten drinks! /mug
"""),
 "fell_of": talk("""
a: They found the hunter in the forest. On his back!
b: Is he dead?!
a: No. He was snoring.
b: That man is very lucky. /laugh

a: The hunter was beaten badly.
b: By what?
a: He says ten wolves. Rowan says one. /laugh
"""),
 "kind_own": talk("""
a: The hunter brought me {goods}, as I asked!
b: What did he want for it?
a: A fair price and a smile.
b: He is a strange man. I like him.
"""),
 "kind_of": talk("""
a: The hunter brought {goods} to {s}.
b: Just because he asked?
a: Yes! Now I want to ask for a cow. /laugh
"""),
 "struck_own": talk("""
a: The hunter hit me with his sword!
b: What did you do?
a: Nothing! I was just standing there!
b: You do stand there a lot. /laugh
"""),
 "struck_of": talk("""
a: The hunter hit {s} with a sword!
b: Why?!
a: Nobody knows!
b: Then I will stand behind you today. /sweat
"""),
}
# To the hunter.
S["hunter"] = {
 "stranger": one("""
Hello! Please do not step on the cabbages.
Are you the hunter? I thought you were taller.
We do not know each other yet. I am {a}.
Where do you come from, hunter? Tell me over a beer!"""),
 "liked": one("""
There he is! Sit down! Or stand, like a hero.
Hunter! I was just talking about you. Only good things!
It is always nice to see you. You smell like a wolf, but it is nice.
I would come with you into the forest! But my knee hurts. Both knees.
Do you need something? My door is open. Push hard, it is an old door."""),
 "loved": one("""
My friend! We all sleep better because of you.
For you, a special price. Do not tell Jocelin!
I gave a hen your name. She is very brave.
You do more for us than the king. And the king has a very big hat."""),
 "disliked": one("""
Hmph. You again.
Put your sword away. Then we can talk.
I must work. You could try that too.
I forget many faces. I hope I forget yours."""),
 "slew": one("""
I heard about it! You killed {goods}! Everybody is talking about it.
{Goods}? I would run away. I would still be running now!
You killed {goods}? Was your sword very big, or were they very small?"""),
 "boss": one("""
You killed {goods}, and you are still standing! Can I touch your arm?
I will tell this to my children! First I need some children."""),
 "fell": one("""
You look better today. They had to carry you home!
Next time, run. That is all I know about fighting.
How is your head? You were calling for your mother."""),
 "kind": one("""
You brought me {item}. I did not forget that. You are a good man.
I needed {item}, and you helped me. Thank you, my friend."""),
 "struck": one("""
You hit me with that sword! It still hurts!
Stand over there, please. I want to see your hands."""),
 "hungry": one("""
I am sorry. I have not eaten today. It is hard to think.
Do you have some bread? No? It is all right. I just asked."""),
 "poor": one("""
My purse is empty, and so am I.
Do you want to buy something? Anything? I have a very nice stone."""),
 "tired": one("""
It was a long day. My feet do not talk to me any more.
If I close my eyes, please go on talking. I am listening."""),
 "low": one("""
Some days are just grey. Even when the sun is out.
Do not worry about me. Tomorrow will be better."""),
 "idle": one("""
I want to work, but I have nothing to work with!
I am only standing here today. I am very good at it."""),
 "dream": one("""
Can I tell you a secret? I am saving for {dream}. I need {left} more coins!
I put every coin into a pot. One day I will have {dream}!
Do you dream about something? I do! {Dream}."""),
 "content": one("""
I have everything I ever wanted. What do I do now?
I bought {dream}! Did you see it? Come and see it! Everybody must see it!"""),
 "plan": one("""
{W} and I are going to the tavern tonight. Come with us!
I am meeting {w} at the tavern tonight. I even washed!"""),
 "sale": one("""
I sold {goods} to {w} today. {Pay} coins! I am almost rich!
{W} paid me {pay} coins today. {Whe} was not happy. I was."""),
 "gift": one("""
{W} gave me {goods} when I had nothing. I will never forget it.
There are good people here. {W} is one of them."""),
 "tiff": one("""
If {w} is looking for me, I am not here.
{W} and I are not talking. Please tell {whim} that. Loudly."""),
 "friend": one("""
Do you know {w}? Nobody in this town is better. After me.
{W} is my good friend. We laugh at the same things. Mostly at Bart.
If you cannot find me, ask {w}. Or look in the tavern."""),
 "rival": one("""
Do not trust {w}. I trusted {whim} once. Only once.
{W}? I have nothing to say about {w}. Do you have an hour?"""),
 "errand": one("""
I am going to see {w}. Walk with me!
I cannot stop now! {W} is waiting, and {whe} hates waiting."""),
 "wish": one("""
Can you find {goods} for me, hunter? I will pay {pay} coins.
I am looking for {goods}. I will give {pay} coins for it.
Can you help me? I need {goods}, but the forest scares me. {Pay} coins!"""),
 "wish_ready": one("""
Is that {item} in your bag? I will give you {pay} coins for {goods}!
Wait, hunter! You have what I need! {Goods}, for {pay} coins!"""),
 "thanks": one("""
Thank you! {Pay} coins, and they are all yours!
You found it! I want to hug you! But you are very dirty.
That is just what I wanted! Here, {pay} coins. You are the best!"""),
 "given": one("""
For me? Really? ...What do you want from me?
Nobody ever gives me anything! Thank you so much!
You are too kind! I will take it before you change your mind."""),
 "present": one("""
Hunter, wait! {Goods}, for you. No, no, it is a gift!
Take this. {Goods}. You fight for us, so you must eat.
I kept {goods} for you. Do not say anything. Just take it."""),
 "approach": one("""
Hunter! Do you have a moment?
Hello, hunter! It is good to see you.
There you are! I was looking for you.
Stay a little! The forest will not run away."""),
 "night": one("""
You are still awake? Only owls are awake now. And you.
Lock your door tonight. Something is walking outside."""),
}
# What lies between him and the hunter (Relations; docs/relationships.md)
S["bond"] = {
 "hostile": one("""
Go away!
I have nothing to say to you. Nothing! ...Go!
You are not welcome here."""),
 "caught": one("""
Stop! That is MINE!
Thief! In my own house!
I can see you! Put that back!"""),
 "refuse_day": one("""
You already gave me something today! You are too kind.
Another gift? Keep it, my friend. One a day is enough.
Two gifts in one day? Now I am afraid. What do you want?"""),
 "refuse_week": one("""
No more gifts this week! You will be poor soon.
My house is full of your gifts. Maybe next week!"""),
 "refuse_hostile": one("""
I do not want anything from you.
Take it away. And go with it."""),
 "loved": one("""
{Goods}? For me? I... I do not know what to say! And I always talk!
Oh! {Goods}! How did you know?!
I have wanted {goods} since I was a child! Thank you!"""),
 "liked": one("""
That is very kind! I can use this.
{Goods}! Yes, I like it very much!
A good gift! Thank you, my friend."""),
 "neutral": one("""
For me? Oh. Thank you.
Oh. {Goods}. I will... put it somewhere."""),
 "disliked": one("""
Oh. {Goods}. You really did not have to do that. Really.
Is this a joke? ...No? Hm."""),
 "hated": one("""
{Goods}?! Take it away! Please!
Who told you to give me that? Were you both drunk?"""),
 "relief": one("""
Food! Thank you! I had nothing to eat.
I was so hungry. I will never forget this, my friend."""),
 "taste_loved": one("""
Do you know what I love most? {Item}! I would give my left boot for it.
Can I tell you a secret? {Item}. I even dream about it."""),
 "taste_liked": one("""
I like {item}. I like it a lot.
{Item}? Yes, please! Always."""),
 "taste_disliked": one("""
I do not really like {item}.
{Item}? No, thank you. Not for me."""),
 "taste_hated": one("""
Never bring me {item}! I mean it!
I hate {item}. I never want to see it again."""),
 "hobby": one("""
Do you know what I do in the evening? {Dream}!
Everybody needs some fun. For me, it is {dream}. Do not laugh!"""),
 "food": one("""
My favourite food? {Item}! For that, I will do anything.
I love {item}. My mother made it. It was terrible. I still love it."""),
 "fear": one("""
I will tell you what I am afraid of. It is {dream}. Now you know.
Everybody is afraid of something. For me, it is {dream}."""),
 "promise": one("""
You promise? Good! I believe you.
Then I will wait. I am bad at waiting, so please be fast!"""),
 "broken": one("""
You promised to help me. I waited and waited.
You did not keep your promise, hunter. That makes me sad."""),
 "recipe": one("""
Sit down. I will show you how I make it. Tell nobody!
I never showed this to anybody. Watch my hands."""),
 "rare": one("""
I kept this for somebody special. It is you! {Goods}.
Here. {Goods}. Do not thank me, or I will cry."""),
 "aid": one("""
They told me you were hurt! Take this. And sit down!
You look terrible! Here, this will help. No, I do not want money."""),
 "level_up": one("""
You are not a stranger any more. You know that, yes?
I am happy that you came to our town."""),
 "trait_gruff": one("""
I say what I think. It is faster.
Do not worry if I am angry. Worry if I am nice!"""),
 "trait_cheerful": one("""
I laugh every day. It is free!
Why be sad? The beer gets warm while you cry."""),
 "trait_proud": one("""
I am the best at my work. Nobody needs to tell me. But they can.
I never ask for help. I just look sad until somebody comes."""),
 "trait_shy": one("""
Too many people make me nervous. I never know what to do with my hands.
I like one friend more than ten. And no friend more than... no, you can stay."""),
 "trait_greedy": one("""
A coin is a small, round friend.
I love money. And money loves me. We are very happy."""),
 "trait_generous": one("""
What is mine is yours. That is why I have nothing!
I like to give things away. Then nobody can steal them."""),
 "trait_curious": one("""
What is behind that hill? And behind the next one? I must know!
I followed a snail all day once. It went home. It was a good day."""),
 "trait_superstitious": one("""
I put salt at my door every night. No ghosts yet! You see? It works.
Never sing in the dark. Something may sing back."""),
 "trait_stubborn": one("""
They told me it was not possible. They still tell me. I still do it.
I changed my mind once. It was a mistake."""),
 "trait_patient": one("""
Good things need time. So I sit and wait.
I waited three years for my first apple. It was a very good apple."""),
 "trait_brave": one("""
Wolves? I am not afraid of wolves! Only of Bart's soup.
If something knocks at night, I open the door. I want to see it!"""),
 "trait_gentle": one("""
I carried a beetle out of my house today. It took a long time. He is well.
I cannot see a sad dog. Then I am sad too. Then we are both sad."""),
 "trait_hardworking": one("""
I rest one hand while the other hand works.
I get up before the rooster. I wake him up!"""),
 "trait_gossip": one("""
I never say a thing twice. So listen well the first time!
Did you hear the news? No? Oh, sit down, sit down!"""),
}
S["hunter_news"] = {
 "sale_of": one("""
{S} sold {goods} to {w}. I saw it all!
{W} bought {goods} from {s}. For {pay} coins! Can you believe it?"""),
 "gift_of": one("""
{W} gave food to {s} when {she} was hungry. But I told you nothing!"""),
 "tiff_of": one("""
{S} and {w} are not talking. It is so quiet now! I like it.
Do not sit between {s} and {w} tonight."""),
 "dream_of": one("""
{S} bought {dreamh}. Everybody has seen it. Two times."""),
 "hunger_of": one("""
{S} has no food at home. If you have some bread, please help {shim}."""),
 "kind_of": one("""
{S} told me that you brought {shim} {goods}. That was good of you."""),
 "struck_of": one("""
{S} says you hit {shim} with your sword. Please tell me it was an accident."""),
}
S["alone"] = {
 "hungry": one("""
Bread... cheese... soup...
My belly is louder than a wolf."""),
 "poor": one("""
One coin, two coins... no, that is a button."""),
 "tired": one("""
Five more, then I sit down. Four more...
Why are the days so long?
Even my shadow is tired."""),
 "dream": one("""
{Left} more coins, and then... {dream}!
No beer tonight. I must save. ...One beer.
{Dream}. I see it when I close my eyes.
I could sell my hat... No. I need my hat.
One day I will have {dream}!
My pot of coins is getting heavy!"""),
 "sale": one("""
{Pay} coins from {w}! A good day.
Did I count it right? {Pay}. Yes, {pay}.
{W} paid and said nothing. That is strange."""),
 "tiff": one("""
And another thing, {w}! ...That is what I should have said."""),
 "plan": one("""
The tavern tonight, with {w}! Where is my clean shirt?"""),
}
S["arrive"] = one("""
Hello, everybody!
Is there a place by the fire?
What a day! Bart! A big one, please!""")
# The talk screen (Conversation): what he says at each turn. {n} {left} are numbers.
S["talk"] = {
 "greet": one("""
Hello, hunter! What can I do for you?
Good day! How can I help you?
Yes? What is it?"""),
 "greet_friend": one("""
My friend! It is so good to see you!
There you are! Come, talk to me!
Hello, hello! I always have time for you."""),
 "greet_cold": one("""
You again. What do you want?
Be fast. I have work to do."""),
 "greet_hostile": one("""
Go away. I do not want to talk to you.
You? No. Just no."""),
 "greet_night": one("""
It is late, hunter. What is wrong?
You are still awake? So am I. Talk to me."""),
 "greet_wet": one("""
You are so wet! Did you fall into the river?
Look at you! Even the fish are drier.
Please do not come in. My floor is clean!"""),
 "greet_ready": one("""
Hunter! Do I see {item} in your bag?!
Wait! You have {item}! I can see it!"""),
 "else": one("""
Anything else?
What more can I do for you?
Yes? Tell me."""),
 "later": one("""
That is all right. Maybe later!
Oh. Well. I will ask again tomorrow."""),
 "remind": one("""
I need {goods}. Bring me {left} more, please!
{Goods}, remember? You still need {left} more."""),
 "bag_full": one("""
Your bag is too full! Make some room and come back."""),
 "gift": one("""
For me? What is it?
A gift? Show me! Show me!"""),
 "woken": one("""
Mm? What? I am awake!
Oh! You woke me up."""),
 "asleep": one("""
Mmm. No. Mine."""),
 "about_done": one("""
Now you know everything about me! Almost.
That is all for today. My life is not that long!"""),
 "about_cold": one("""
I do not know you well. Ask me again when we are friends.
Why do you want to know? Let us talk more first."""),
 "news_none": one("""
No news today. The cow is still a cow.
Nothing new. A quiet day is a good day!
I heard nothing. Ask Bart! He hears everything."""),
 "bye": one("""
Goodbye, my friend! Be careful out there!
See you soon! Come back alive!
Goodbye! Do not feed the wolves!"""),
 "bye_cold": one("""
Good. Goodbye.
Yes, yes. Go."""),
}
# What the player may say.
S["you"] = {
 "ask_quest": "You look worried. Can I help you?", "ask_wish": "Do you need anything?", "bring": "I have {goods} for you.", "again": "What did you need again?",
 "yes": "Yes, I will help you.", "no": "Not now. Sorry.", "shop": "What do you sell?", "shop_sell": "Let us buy and sell.", "how": "How are you today?",
 "about": "Tell me about yourself.", "news": "Is there any news?", "drink": "Let me buy you a drink.", "give": "I have a gift for you.", "back": "I changed my mind.", "bye": "Goodbye.",
}
S["numbers"] = ["none", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty"]
# one, many, and the thing itself: always with the word the item carries in the bag, so that a player finds it
S["names"] = {k: list(v) for k, v in {
 "iron_ore": ("a piece of iron ore", "pieces of iron ore", "iron ore"), "charcoal": ("a piece of charcoal", "pieces of charcoal", "charcoal"), "logs": ("a log", "logs", "logs"), "sticks": ("a stick", "sticks", "sticks"),
 "stones": ("a stone", "stones", "stones"), "plant_fiber": ("a bundle of plant fiber", "bundles of plant fiber", "plant fiber"), "iron_ingot": ("an iron ingot", "iron ingots", "iron ingots"), "iron_tools": ("a set of iron tools", "sets of iron tools", "iron tools"),
 "leather": ("a piece of leather", "pieces of leather", "leather"), "barley": ("a bag of barley", "bags of barley", "barley"), "cabbage": ("a cabbage", "cabbages", "cabbage"), "leek": ("a leek", "leeks", "leeks"),
 "mud_carp": ("a mud carp", "mud carp", "mud carp"), "silver_roach": ("a silver roach", "silver roach", "silver roach"), "reed_perch": ("a reed perch", "reed perch", "reed perch"), "spotted_tench": ("a spotted tench", "spotted tench", "spotted tench"),
 "boar_meat": ("a piece of boar meat", "pieces of boar meat", "boar meat"), "boar_hide": ("a boar hide", "boar hides", "boar hides"), "mushrooms": ("a mushroom", "mushrooms", "mushrooms"), "marshwort": ("a marshwort plant", "marshwort plants", "marshwort"),
 "salve": ("a pot of salve", "pots of salve", "salve"), "ale": ("a jug of ale", "jugs of ale", "ale"), "barley_bread": ("a loaf of bread", "loaves of bread", "bread"), "fish_soup": ("a bowl of fish soup", "bowls of fish soup", "fish soup"),
 "boar_pottage": ("a bowl of boar pottage", "bowls of boar pottage", "boar pottage"), "mutton_stew": ("a bowl of mutton stew", "bowls of mutton stew", "mutton stew"), "hearty_stew": ("a bowl of hearty stew", "bowls of hearty stew", "hearty stew"), "roast_boar": ("a plate of roast boar", "plates of roast boar", "roast boar"),
 "fish_pie": ("a fish pie", "fish pies", "fish pie"), "herb_omelette": ("a herb omelette", "herb omelettes", "herb omelette"), "roast_fowl": ("a roast fowl", "roast fowls", "roast fowl"), "cheese_tart": ("a cheese tart", "cheese tarts", "cheese tart"),
 "milk": ("a bucket of milk", "buckets of milk", "milk"), "egg": ("an egg", "eggs", "eggs"), "cheese": ("a cheese", "cheeses", "cheese"), "butter": ("a piece of butter", "pieces of butter", "butter"), "wool": ("a bag of wool", "bags of wool", "wool"),
 "hay": ("a bundle of hay", "bundles of hay", "hay"), "mutton": ("a piece of mutton", "pieces of mutton", "mutton"), "beef": ("a piece of beef", "pieces of beef", "beef"), "pork": ("a piece of pork", "pieces of pork", "pork"), "fowl": ("a fowl", "fowls", "fowl"),
 "animal_fat": ("a pot of animal fat", "pots of animal fat", "animal fat"), "raw_hide": ("a raw hide", "raw hides", "raw hides"), "feathers": ("a feather", "feathers", "feathers"), "torch": ("a torch", "torches", "torches"), "slime_gel": ("a jar of slime gel", "jars of slime gel", "slime gel"),
 "wolf_pelt": ("a wolf pelt", "wolf pelts", "wolf pelts"), "wolf_fang": ("a wolf fang", "wolf fangs", "wolf fangs"), "spider_silk": ("a roll of spider silk", "rolls of spider silk", "spider silk"), "wild_garlic": ("a wild garlic", "wild garlic", "wild garlic"),
 "nuts": ("a handful of nuts", "handfuls of nuts", "nuts"), "bilberries": ("a handful of bilberries", "handfuls of bilberries", "bilberries"), "barley_seeds": ("a bag of barley seeds", "bags of barley seeds", "barley seeds"),
 "heartwood": ("a piece of heartwood", "pieces of heartwood", "heartwood"), "boar_tusk": ("a boar tusk", "boar tusks", "boar tusks"), "root_fiber": ("a bundle of root fiber", "bundles of root fiber", "root fiber"), "living_bark": ("a piece of living bark", "pieces of living bark", "living bark"),
}.items()}

M = {  # friends (0-100, 50 when not named), what they dream of [words, cost], what they ask the hunter for
 "osric": {"bonds": {"hodge": 90, "bart": 72, "jocelin": 38, "wat": 60}, "dreams": [["a new plough", 135], ["a second field", 240], ["a soft bed", 330]], "asks": ["earthworm", "wild_garlic", "nuts"]},
 "perrin": {"bonds": {"rowan": 86, "bart": 46, "godric": 58}, "dreams": [["a boat without holes", 120], ["a big new net", 195], ["a small house by the lake", 360]], "asks": ["earthworm", "spider_silk", "root_fiber"]},
 "godric": {"bonds": {"hob": 78, "ansel": 74, "tam": 36, "bart": 68, "perrin": 58}, "dreams": [["a bigger anvil", 225], ["a sign with a golden hammer", 315], ["a sword for myself", 450]], "asks": ["iron_ore", "boar_tusk", "heartwood"]},
 "hob": {"bonds": {"godric": 78, "aldous": 44, "wat": 90}, "dreams": [["boots without holes", 90], ["a donkey named Gertrude", 210], ["my own mine", 345]], "asks": ["mushrooms", "wild_garlic", "slime_gel"]},
 "rowan": {"bonds": {"perrin": 86, "aldous": 76, "ansel": 72, "hodge": 62, "wat": 40}, "dreams": [["a better bow", 130], ["a good dog", 210], ["a warm fur coat", 330]], "asks": ["wolf_fang", "boar_tusk", "spider_silk"]},
 "aldous": {"bonds": {"rowan": 76, "tam": 46, "bart": 44, "hob": 44, "jocelin": 60}, "dreams": [["a big glass bottle", 150], ["a book from far away", 285], ["a stone that makes gold", 600]], "asks": ["slime_gel", "marshwort", "spider_silk", "living_bark"]},
 "bart": {"bonds": {"osric": 72, "jocelin": 76, "godric": 66, "aldous": 44, "perrin": 46}, "dreams": [["a giant cooking pot", 165], ["a bag of real pepper", 255], ["a second kitchen", 360]], "asks": ["mushrooms", "wild_garlic", "bilberries", "nuts"]},
 "jocelin": {"bonds": {"bart": 76, "osric": 38, "aldous": 60, "hodge": 44}, "dreams": [["a cart with red wheels", 630], ["a very fine hat", 720], ["a house in the city", 1050]], "asks": ["wolf_pelt", "boar_hide", "spider_silk"]},
 "tam": {"bonds": {"godric": 36, "aldous": 46, "wat": 70, "hodge": 66}, "dreams": [["a longer ladder", 90], ["a golden lamp", 180], ["one full night of sleep", 270]], "asks": ["sticks", "plant_fiber", "slime_gel"]},
 "wat": {"bonds": {"hob": 90, "tam": 70, "rowan": 44, "osric": 60}, "dreams": [["an axe with my name on it", 120], ["a cart for my wood", 225], ["a chair I did not make", 300]], "asks": ["mushrooms", "nuts", "leather"]},
 "ansel": {"bonds": {"rowan": 82, "godric": 74, "bart": 64, "aldous": 64, "tam": 66, "jocelin": 42}, "dreams": [["a set of German knives", 140], ["a piece of real ebony", 260], ["a small shop with a big window", 480]], "asks": ["heartwood", "sticks", "living_bark"]},
 "hodge": {"bonds": {"osric": 90, "tam": 66, "rowan": 58, "jocelin": 44, "bart": 60}, "dreams": [["a bell for every cow", 110], ["a strong young bull", 240], ["a dog that listens", 315]], "asks": ["wild_garlic", "plant_fiber", "wolf_pelt"]},
 "edmund": {"bonds": {"wat": 86, "ansel": 72, "osric": 62, "godric": 60}, "dreams": [["a saw from the city", 130], ["a stone bridge for the town", 260], ["a big market hall", 520]], "asks": ["heartwood", "living_bark", "logs"]},
 "garrick": {"bonds": {"godric": 90, "tam": 84, "rowan": 76, "oswin": 40}, "dreams": [["a warm coat for the wall", 100], ["a dog for the night", 210], ["a small garden with roses", 330]], "asks": ["leather", "iron_ingot", "wolf_fang"]},
 "edith": {"bonds": {"jocelin": 84, "hodge": 76, "bart": 64, "isolde": 58}, "dreams": [["a roll of real silk", 150], ["a big mirror", 270], ["a dress for a queen", 480]], "asks": ["spider_silk", "wool", "feathers"]},
 "oswin": {"bonds": {"hodge": 90, "rowan": 76, "osric": 68, "garrick": 42}, "dreams": [["a new saddle", 110], ["a map of the whole world", 240], ["a ship with room for horses", 540]], "asks": ["carrot", "leather", "hay"]},
 "isolde": {"bonds": {"aldous": 84, "godric": 68, "hob": 56, "jocelin": 54, "edith": 58}, "dreams": [["a better glass for my eye", 160], ["a pearl from the south", 320], ["a crown to work on", 620]], "asks": ["slime_core", "spider_silk", "wolf_fang", "boar_tusk"]},
 "barnaby": {"bonds": {"hodge": 84, "bart": 78, "garrick": 66, "perrin": 60, "wat": 54}, "dreams": [["a pillow of goose feathers", 90], ["a bell that rings by itself", 180], ["a bed right next to the gate", 380]], "asks": ["feathers", "hay", "wool"]},
 "wilkin": {"bonds": {"bart": 76, "barnaby": 80, "edmund": 72, "lucan": 70, "hob": 66}, "dreams": [["a left shoe", 60], ["a barrel of my own, full", 160], ["my old tools back", 340]], "asks": ["ale", "barley_bread", "boar_pottage"]},
 "lucan": {"bonds": {"bart": 86, "hob": 82, "wat": 80, "rowan": 62, "edith": 62}, "dreams": [["new strings for my lute", 90], ["a hat with two feathers", 170], ["a song that the king knows", 400]], "asks": ["feathers", "scrolls", "nuts"]},
}
S["folk"] = M
for _id, _one, _many, _all in (("garnet", "a garnet", "garnets", "garnets"), ("moonstone", "a moonstone", "moonstones", "moonstones"), ("toadstone", "a toadstone", "toadstones", "toadstones"),
        ("linen_tunic", "a linen tunic", "linen tunics", "linen tunics"), ("padded_gambeson", "a padded gambeson", "padded gambesons", "padded gambesons"), ("peasant_hood", "a hood", "hoods", "hoods"),
        ("patched_trousers", "a pair of trousers", "pairs of trousers", "trousers"), ("scrolls", "a bundle of scrolls", "bundles of scrolls", "scrolls"), ("ring_garnet", "a garnet ring", "garnet rings", "garnet rings"),
        ("ring_moonstone", "a moonstone ring", "moonstone rings", "moonstone rings"), ("amulet_toadstone", "a toadstone amulet", "toadstone amulets", "toadstone amulets"), ("home_chair", "a chair", "chairs", "chairs"),
        ("home_stool", "a stool", "stools", "stools"), ("home_round_table", "a small table", "small tables", "small tables"), ("home_chest", "a chest", "chests", "chests"), ("home_bench", "a bench", "benches", "benches"),
        ("home_rug_small", "a small rug", "small rugs", "small rugs"), ("home_banner", "a banner", "banners", "banners"), ("slime_core", "a slime core", "slime cores", "slime cores"),
        ("carrot", "a carrot", "carrots", "carrots"), ("wheat", "a bag of wheat", "bags of wheat", "wheat"), ("pumpkin", "a pumpkin", "pumpkins", "pumpkins"), ("pea", "a bowl of peas", "bowls of peas", "peas"),
        ("bean", "a bowl of beans", "bowls of beans", "beans"), ("onion", "an onion", "onions", "onions"), ("kale", "a bunch of kale", "bunches of kale", "kale"), ("apple", "an apple", "apples", "apples"),
        ("flax", "a bundle of flax", "bundles of flax", "flax"), ("linen_cloth", "a piece of linen cloth", "pieces of linen cloth", "linen cloth"), ("wheat_bread", "a loaf of wheat bread", "loaves of wheat bread", "wheat bread"),
        ("turnip", "a turnip", "turnips", "turnips"), ("any_grain", "a bag of grain", "bags of grain", "grain")):
    S["names"].setdefault(_id, [_one, _many, _all])
S["you"].update({"jewels": "Can you make me a ring or an amulet?", "song": "Play me a song.", "tale": "Have you heard any good stories?", "enough": "Maybe later."})
S["talk"]["song"] = ["Which one? I know them all! I wrote them all!", "A song! For you, always! Which one?"]
S["talk"]["song_done"] = ["And that was that! No clapping? You are too moved. I understand.", "Take it with you out there. A song weighs nothing!"]
S["talk"]["song_again"] = ["Again? One song a day! My poor fingers! Ask me tomorrow!"]
S["you"].update({"play": "Let's play Crown & Conquest.", "swap": "Let's trade figurines.", "figures": "Show me your figurines.", "sell_figures": "I want to sell some figurines."})

# Crown & Conquest (ConquestClub, ConquestTables). {0} and {1}: names. One line each, short, easy.
S["conquest"] = {k: one(v) for k, v in {
 "yes": """Yes! I have a new plan.\nSure. Show me your army!\nOh, I hoped you would ask!\nFine. But do not cry when you lose.\nLet me get my box.""",
 "yes_break": """My work can wait a little.\nA short break? Yes!\nGood! I am tired of working.""",
 "yes_again": """Again? You never get tired, do you?\nAnother game? Good!\nThis time I will win.""",
 "yes_rival": """You! I waited all day for this.\nToday I will beat you. I feel it.""",
 "busy": """Maybe later. I have to work now.\nNot now. The work does not do itself.\nAsk me this evening!""",
 "night": """Now? It is the middle of the night!\nI want to sleep. Ask me tomorrow.""",
 "at_table": """I am playing already. Maybe later?\nWait, wait. I am in the middle of a game!""",
 "never": """Little wooden soldiers? No, thank you.\nI do not play. I have real work.\nThat game? I never understood it.""",
 "cold": """With you? No.\nI only play with friends.""",
 "won": """Ha! I win! Well played.\nThat was fun! For me.\nGood game. You will get better.""",
 "won_close": """Oh, that was close!\nOne more hit and you had me!""",
 "lost": """Well played.\nYou win this time.\nI need a better army.""",
 "lost_close": """So close! Next time!\nThat was closer than I thought.""",
 "lost_better": """You have got better!\nYou practise at night, right?""",
 "lost_proud": """Hm. The sun was in my eyes.\nYou had luck. Only luck.\nI do not want to talk about it.""",
 "lost_rival": """Tomorrow. Same time. I will be ready.\nI will find out how you did that!""",
 "lost_respect": """You are good. Very good. I like that.\nFinally somebody who can play!""",
 "draw": """Nobody left? Then nobody wins!\nA draw! That does not happen often.""",
 "swap": """Let me see. What do you have?\nTrade? Always!\nShow me your box, and I show you mine.""",
 "swap_no": """My figurines stay with me.\nI do not want to trade today.""",
 "deal": """Done! A good trade.\nYes! Take it, before I change my mind.""",
 "deal_low": """No, no. Mine is worth more.\nYou want to rob me? A little more, please.\nHm. Not enough.""",
 "deal_loved": """That one? Never! It is my best friend.\nNo. I love that one.""",
 "deal_army": """Then I can not make an army any more!\nI need some for myself, you know.""",
 "deal_poor": """I do not have that much gold.""",
 "deal_empty": """And what do we trade?""",
 "shop": """Every one cut by hand! Look at the little noses.\nTake your time. They do not run away. I think.\nNew ones come every few days.""",
 "shop_sell": """Let me look. Oh, this one had a hard life.\nI pay fair. Not much, but fair.""",
 "new_here": """Good day! I am Ansel. I cut little soldiers out of wood. I will stay here for a while.""",
 "t_ask": """{1}, a game?\nCrown & Conquest, {1}?\nI brought my box. You have time?""",
 "t_yes": """Why not!\nSit down. I will beat you.\nYes! But a quick one.""",
 "t_setup": """Let me try something new.\nI have waited to use this knight.\nYour archers will not help you today.\nThat is a strange army.\nLet us see what you have.\nWait... no. Here. Yes.\nDo not look yet!""",
 "t_setup_rival": """You will not win this time.\nI have practised!\nYou got better since yesterday. Me too.""",
 "t_start": """Go, go, go!\nNow it starts!\nForward!""",
 "t_any": """Hold the line!\nCome on!\nWhat are you doing? Go left!\nThat was a clever plan.\nI can not look.\nStay together!""",
 "t_lost_guardian": """There goes my guardian.\nMy wall is down!""", "t_lost_archer": """My archers! No!\nI should watch my archers more.""", "t_lost_king": """My leader! Oh no.""",
 "t_lost_any": """That was a good one.\nAuch!\nHe was my favourite!""", "t_lost_dear": """Do you know what that one cost?!\nNot that one!""",
 "t_assassin": """Not that knife man again!\nBehind you! Behind you!""", "t_charge": """My rider is through!\nHere comes the horse!""", "t_kill": """Got one!\nHa! Did you see that?\nOne less!""",
 "t_raise": """He is waking the dead again!\nI beat that one already! Lie down!\nThey do not stay dead. Not fair!""", "t_undying": """That knight does not want to fall!\nWhy does he still stand?!""", "t_roots": """Those roots hold all my soldiers.\nMove! Why do you not move?\nMy men stick to the floor!""",
 "t_fire": """Everything is on fire!\nGet out of the fire, you fools!""", "t_frost": """They are cold as stone.\nIce! I hate ice.""", "t_stopped": """My riders had no chance.\nSpears! Of course he has spears.""", "t_thrown": """He throws my men around like toys!\nMy line! Where is my line?""",
 "t_great": """What a hit!\nOh, that was beautiful.\nLook at that! Look!""", "t_new": """I have never seen that figurine before.\nWhat IS that thing?\nWhere did you get that one?""", "t_guarded": """My guard took it for him. Good man!\nNot so quick! I have a guard.""", "t_dark": """Who put out the light?\nI can not see my own men!""",
 "t_calls": """More of them? Where do they come from?\nThat is not fair. There were fewer before!""", "t_pack": """They all go for the same one!\nRun, little one, run!""",
 "t_winning": """This looks good!\nYou can give up now, you know.""", "t_losing": """This does not look good.\nIt is not over yet!""",
 "t_won": """I win!\nThat is one more for me.\nWell played. Same time tomorrow?\nVictory!""", "t_lost": """I need a better plan.\nYou win this time.\nI will get you next time.\nWell played.""",
 "t_lost_proud": """The table is crooked.\nThat does not count.""", "t_draw": """Both dead? Really?\nNobody wins. Again?""", "t_stop": """I have to go. We finish it another day.""",
 "gossip_won": """I beat {1} at Crown & Conquest!\nAsk {1} who won yesterday. Go on, ask!""", "gossip_lost": """{1} beat me at Crown & Conquest. I do not want to talk about it.\n{1} is better at that game than I thought.""",
 "gossip_rival": """{1} and I play all the time. It is {w} to {l} now.""", "gossip_best": """Nobody here plays better than {1}.\nDo not play against {1}. You will lose.""", "gossip_box": """{1} has a {goods}! A real one!\nDid you see the {goods} of {1}? Beautiful.""",
}.items()}

# ---------------------------------------------------------------- voices of their own
# Whoever has a voice here says these instead of the words everybody shares: "voices" -> who -> group (talk, bond, hunter, alone,
# conquest, how, self: talk.json's lines to himself) -> kind. A kind that is missing falls back to the shared words.
# "season": what is on his mind then, to the hunter and to himself.
# Write a person, not jokes: what does he care for, what does he fear, what does he always come back to?
S["voices"] = {
 # Osric, 48, the farmer: warm, patient, works hard. The town is his family, and he counts the food for all of them. He is afraid of
 # winter, he can't see food thrown away, and he still talks of Maud, his wife. After a good harvest he sits in the tavern and is glad.
 "osric": {
  "talk": {
   "greet": ["Good day, hunter. Have you eaten?", "Ah, a visitor! Careful, the soil is soft there.", "Good to see you. Sit on the wall, it is warm from the sun."],
   "greet_friend": ["There you are! I was hoping you would come by.", "Come here, let me look at you. You are too thin again.", "My friend! I put an apple aside for you. Then I ate it. I am sorry."],
   "greet_cold": ["Yes? I have two more rows to finish.", "Say it, then. The field is waiting."],
   "greet_hostile": ["No. Not today. Please leave my field.", "I was good to you once. Go."],
   "greet_night": ["You cannot sleep either? I lie there and count sacks.", "It is late. Is somebody hurt?"],
   "greet_wet": ["You are so wet! Come in, before you get sick.", "The field needs this rain. You do not."],
   "greet_ready": ["Wait. Is that {item} in your bag?", "You found {item}? You really went and looked for me?"],
   "else": ["What else, my friend?", "I am listening. My hands can work alone.", "Is there more? Take your time."],
   "later": ["That is all right. The soil has taught me to wait.", "Of course. You have enough to carry."],
   "remind": ["It was {goods}. You still need {left} more. No hurry.", "{Left} more, and then it is {goods}. Thank you for trying."],
   "bag_full": ["Your bag is full. Eat something out of it, then come back."],
   "gift": ["For me? You should keep something for yourself.", "Oh. Let me clean my hands first."],
   "about_done": ["You know all my stories now. Come tomorrow, and I will tell them again.", "There is not much more. I plant, I wait, I give it away."],
   "about_cold": ["There is not much to say. I grow what we eat.", "Help me with one row, and I will tell you. Not today."],
   "news_none": ["Nothing new. The leeks grew a little. For me, that is news.", "It is quiet. I like quiet. Quiet means everybody has eaten."],
   "bye": ["Go well. Come home before dark, please.", "Take care of yourself. We are not so many here.", "Goodbye, my friend. There is always a place at my table."],
   "bye_cold": ["Close the gate behind you.", "Goodbye, then."],
  },
  "hunter": {
   "stranger": ["You are new here. Nobody is a stranger for long in this town.", "I am Osric. If you ate bread today, we have met already.", "You keep the wolves away, and I fill the pots. That is a fair trade."],
   "liked": ["You came back. Good. I always look at the gate when you are out there.", "I tell the young ones: look at the hunter. He finishes his plate.", "When you are out there, do you eat well? Tell me the truth."],
   "loved": ["You are family now. That means you help with the harvest. I do not make the rules.", "Maud would have liked you. She would have made you wash first.", "A good harvest is worth more than a chest full of silver. So is a good friend."],
   "disliked": ["I have to feed you too, so I will be polite.", "You walked over my seedlings last week. I saw your boots."],
   "slew": ["You killed {goods}? Then I can work by the trees again. Thank you.", "I heard about {goods}. I slept well last night. The whole night!"],
   "boss": ["They say you killed {goods}. I put down my hoe when I heard it. I never put down my hoe."],
   "fell": ["They carried you past my field. I could not work after that.", "You look better. Eat. Then rest. Then eat again."],
   "kind": ["I still think about {item} you brought me. It was a small thing. Not for me.", "You remembered {item}. My own brother never remembered anything."],
   "struck": ["You hit me. I am an old farmer, and you hit me.", "My shoulder still hurts where you hit it. I dig with that shoulder."],
   "hungry": ["The farmer has an empty belly. Funny, yes? I gave my part to the store.", "I ate a raw turnip this morning. It was not bad. It was not good."],
   "poor": ["I have no coins. I have soil under my nails, and that is all.", "Money comes with the harvest. And the harvest comes when it wants."],
   "tired": ["My back is older than the rest of me.", "I sat down for a moment. That was some time ago."],
   "low": ["I lost a row of cabbages. It is only cabbages. It is not only cabbages.", "On days like this I water her tree. It helps."],
   "idle": ["There is nothing to do on the field. I do not like it. I keep walking there."],
   "dream": ["I am saving for {dream}. {Left} more coins. I can wait. I am a farmer.", "With {dream}, I could feed more people. That is all I want it for."],
   "content": ["I have {dream} now. And do you know what? I still get up before the sun."],
   "plan": ["{W} and I will have a beer tonight. I washed my hands two times.", "Tonight I sit in the tavern with {w}. Come, if you want. I will keep a chair."],
   "sale": ["I sold {goods} to {w}. {Pay} coins. It will be on somebody's table tonight. I like that."],
   "gift": ["{W} gave me {goods}. People are good, if you give them time."],
   "tiff": ["I was too loud with {w}. I will bring {whim} a cabbage tomorrow. That is how I say sorry."],
   "friend": ["{W} has a good heart. If {whe} does not eat, tell me.", "I can sit with {w} for an hour, and we say nothing. That is a good hour."],
   "rival": ["{W} threw away half a loaf. Half a loaf! I will not forget that soon."],
   "errand": ["Walk with me. {W} is waiting, and I am slow."],
   "wish": ["I need {goods}, and I cannot leave the field. Can you help me? I pay {pay} coins.", "If you see {item} out there, think of me. {Pay} coins for {goods}."],
   "wish_ready": ["That is {item}! I looked for it everywhere. {Pay} coins for {goods}, all right?"],
   "thanks": ["You did that for an old farmer? {Pay} coins. And my thanks. The thanks are worth more.", "Thank you. {Pay} coins, as I said. Sit down for a moment. You ran, I can see it."],
   "given": ["You give me something? But I am the one who gives. Thank you, my friend.", "I will use it. Nothing is wasted in my house."],
   "present": ["Here, {goods}. I grew it. No, you do not pay me. You ate too little this week.", "Take {goods}. It is better in you than in the store."],
   "approach": ["Hunter, do you have a moment for me?", "Good that I see you. Wait, my knees are slow.", "There you are. I thought about you this morning."],
   "night": ["Go home, my friend. The night is not for people.", "I check the store door again. It is closed. I know. I check it again."],
   "sale_of": ["I heard {s} sold {goods} to {w}. Good. Coins must move, like water."],
   "hunger_of": ["{S} has not eaten well. Did you know? I will bring {shim} something tonight."],
  },
  "season": {
   "spring": ["Smell that? That is wet soil. There is no better smell.", "Every seed is a small promise. I made four hundred of them today.", "The first green is up! Look! No, there. You are standing on it."],
   "summer": ["No rain for days. I look at the sky more than at my feet.", "The barley is as high as my belt. Soon, my friend. Soon.", "Too much sun, too much rain. A farmer is never happy in summer."],
   "autumn": ["A good harvest is worth more than a chest full of silver.", "The store is filling up. I go in sometimes, only to look at it.", "Tonight I drink a beer. Tomorrow I count the sacks again."],
   "winter": ["I count the sacks every night. The number is good. I count again.", "In winter the field sleeps. I do not.", "Eat slowly in winter. And never throw away the bread."],
   "long_dusk": ["Nothing grows without light. I tell the others it is all right.", "I keep one bag of seeds by my bed. For the day the sun comes back."],
  },
  "alone": {
   "hungry": ["The soup can wait. ...No. It cannot."],
   "poor": ["Three coins. A roof needs more than three coins."],
   "tired": ["One more row. For Maud. ...One more row.", "My back! Yes, yes, I hear you."],
   "dream": ["{Left} more coins. The barley will pay for it. Maybe.", "{Dream}. What would Maud say? 'Buy it, you old donkey.'"],
   "sale": ["{Pay} coins. That is seed for the spring."],
   "tiff": ["I was too loud with {w}. I will bring {whim} a cabbage."],
   "plan": ["Beer with {w} tonight. Where is my other shirt?"],
  },
  "bond": {
   "hostile": ["I give bread to everybody. But I do not have to talk to you.", "Please go. I do not like to be angry."],
   "refuse_day": ["One gift is enough for one day. Give the next one to somebody hungry."],
   "refuse_week": ["Stop now, my friend. My shelf is full, and yours is empty."],
   "loved": ["{Goods}... Where did you find it? Maud and I... Thank you. Really.", "Oh, my friend. {Goods}! I have to sit down for a moment."],
   "liked": ["{Goods}! That is a useful thing. I like useful things.", "Good, good! I know just where to put it."],
   "neutral": ["Thank you. I will find a use for it. I always do.", "That is kind. Nothing gets thrown away here."],
   "disliked": ["Hm. {Item}. Well. The pig may like it.", "Thank you... Somebody will need it. Not me."],
   "hated": ["Take that away from my field, please! It kills the soil!", "{Item}? Here? Between the vegetables? No!"],
   "taste_loved": ["{Item}. That makes me happy for a whole week.", "If you ever find {item}, think of me. I would like that very much."], "taste_liked": ["I can always use {item}. A farm eats everything.", "{Item}? Yes. That is a good, honest thing.", "I like {item}. I know, I am easy to please."],
   "taste_disliked": ["{Item}? I say thank you, and then I give it to the pig.", "I do not like {item}. But I would not throw it away. Never.", "{Item}. Hm. No. Give it to somebody who likes it."], "taste_hated": ["Keep {item} far away from my field. I mean it.", "{Item}? No! Not near my vegetables!"],
   "hobby": ["Do not laugh. In the evening I walk along the rows, {dream}. They grow better. I think."],
   "food": ["{Item}. Maud made it on Sundays. I still smell it on Sundays."],
   "fear": ["You want to know what keeps me awake? It is {dream}."],
   "promise": ["Thank you. A promise is like a seed. I will not dig it up every day to look."],
   "broken": ["You said you would help. I waited at the gate. It is all right. It is not all right."],
   "rare": ["This is the best I have. {Goods}. I want you to have it, not the store."],
   "aid": ["Sit. Drink. Eat this. We talk later."],
   "level_up": ["I put a second bowl on my table. It is yours.", "You know, I count you too now. When I count the sacks. One more mouth. I am glad."],
   "trait_hardworking": ["I tried to stay in bed once. I lay there and listened to the weeds grow."],
   "trait_patient": ["I put a seed in the ground and wait four months. What is one more hour?"],
   "trait_generous": ["Of course I give it away. What should I do with forty cabbages?"],
  },
  "how": {
   "hungry": [[[0, "Osric, did you eat today?"], [1, "The others ate. That is almost the same."], [0, "It is not the same. Come, sit.", "dots"]]],
   "tired": [[[0, "You look tired, Osric."], [1, "I am a farmer. This is my face."], [0, "Go home. The field will be here tomorrow."], [1, "That is why I am tired.", "laugh"]]],
   "low": [[[0, "What is wrong, Osric?"], [1, "I found bread in the mud today. A whole piece."], [0, "It was only bread."], [1, "It was four months of work.", "dots"]]],
   "poor": [[[0, "How is the farm, Osric?"], [1, "The store is full. My purse is empty."], [0, "Better than the other way."], [1, "That is what I tell my purse.", "laugh"]]],
   "rich": [[[0, "I hear you had a good harvest!"], [1, "Shh. The sky can hear you."]]],
   "well": [[[0, "How are the cabbages, Osric?"], [1, "Round. Green. Quiet. How are the children?"], [0, "I have no children."], [1, "Then take a cabbage.", "laugh"]], [[0, "You are happy today!"], [1, "It rained last night. Slowly. All night."], [0, "I did not sleep, the roof is broken."], [1, "What a beautiful rain.", "heart"]]],
  },
  "conquest": {
   "yes": ["Yes, let me sit down for once. Careful, my hands are dirty.", "A game? Good. I play slowly. You know that."],
   "yes_break": ["A short one. The turnips will not run away.", "Yes. My back asked for a break an hour ago."],
   "busy": ["After the last row, my friend. Ask me this evening."],
   "won": ["Oh! I won? I only planted them in a good place.", "You see? Wait long enough, and it grows."],
   "lost": ["Well done. Now help my poor farmers back into the box.", "You were faster. Everybody is faster."],
   "t_setup": ["You go here. And you beside him, so he is not alone.", "First the strong ones. Like fence posts."],
   "t_lost_any": ["Oh, little one. You did your best."],
   "t_won": ["I won! Drinks for... no. One drink. For both of us."],
  },
  "self": {
   "tavern_self": ["A full store and a full cup", "Did everybody get some bread?", "To the ones who dug!", "Who left this crust? Give it here."],
   "home_self": ["Two bowls... No. One bowl.", "Boots off. Maud's rule.", "I should fix that chair. Tomorrow."],
   "meal_self": ["I know this cabbage!", "Eat it all, please. All of it.", "Slowly. It took four months."],
   "feast_self": ["Look at them. All of them eating!", "This is why I dig", "Maud, you should see this table"],
   "social_self": ["Is there enough for the winter? There is.", "Look, the young ones are laughing", "Come closer, it is cold there"],
   "shop_self": ["I do not need it. ...It is a good one, though.", "Can that be repaired? Then I repair mine."],
   "stroll_self": ["Good evening, tree. Were you thirsty?", "No clouds. Hm. No clouds.", "The store door is closed. I will check it."],
   "greet_morning": ["Good morning, {1}! Did you eat?", "Up already, {1}? Good."],
   "greet_day": ["Hello, {1}. How is your back?", "{1}! Take a carrot with you!"],
   "greet_dusk": ["Enough for today, {1}. Go and eat.", "Good evening, {1}. We did well today."],
   "greet_night": ["Good night, {1}. Close your window.", "Sleep well, {1}. Is your fire on?"],
   "player": ["There is our hunter!", "Are you eating well out there?", "Come home before dark!", "Not on the seedlings, please!"],
   "player_dusk": ["Good, you are back. I looked for you.", "Come in, the soup is still warm"],
   "answer": ["Good to see you, {1}.", "Ah, {1}! Yes, yes. Slowly.", "And you, {1}. Eat something!"],
   "work": ["Come up, little one. The sun is out.", "Not you, weed. You go.", "Four hundred and twelve... or thirteen.", "Good soil. Look at that. Good soil.", "Slowly. Roots do not like a hurry.", "You are a crooked one. Never mind."],
  },
 },
}

S["voices"].update(voices())
S["pairs"] = pairs()

if __name__ == "__main__":
    out = Path(__file__).resolve().parent.parent / "data/town/speech.json"
    out.write_text(json.dumps(S, indent=1, ensure_ascii=False) + "\n")
    n = lambda v: 1 if isinstance(v, str) else sum(map(n, v.values() if isinstance(v, dict) else v))
    print("wrote", out)
