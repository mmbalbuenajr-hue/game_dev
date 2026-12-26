#!/usr/bin/env python3
"""Writes data/town/speech.json: what the townsfolk say about what really happens to them (TownMinds; docs/town.md "Minds").
{a} speaks first, {b} is the other, {s} whom a tale is about, {w} the other one in it, {goods} "three carrots", {item} "carrots",
{pay} "six", {ask} what he asked first, {dream}. A line starting with * is the moment the thing is done (coins, goods, a promise).
Edit here and run it again, or edit the json itself. Medieval, dry, friendly; nothing later than about 1500."""
import json
from pathlib import Path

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
a: {b}! Hast thou {goods} to spare?
b: For {pay} coin I have.
a: *Done. And here is my hand on it. /coin

a: I need {goods}, {b}, or I sit idle.
b: Then sit not. {Pay} coin.
a: *Counted twice. It is all there. /coin

a: What askest thou for {goods}?
b: {Ask} coin.
a: {Ask}! Did they come from Jerusalem?
b: *{Pay}, then, and stop shouting. /coin

a: {Goods}, if it please thee.
b: It pleases me. Paying pleases me more.
a: *{Pay} coin. Be pleased. /coin

a: I've come about {item}.
b: Everyone comes about {item}. Nobody asks how I fare.
a: How farest thou?
b: *Well. {Pay} coin. /laugh

a: Is this thy best?
b: It is my only.
a: *Then it is the best. {Pay} coin, was it? /coin

a: {Goods}, {b}, and quickly. I left the fire lit.
b: Thou always leav'st the fire lit.
a: *Hence the quickly! Here, {pay} coin. /sweat

a: Wouldst take a chicken for {goods}?
b: Thou hast no chicken.
a: *I hoped it would not come up. {Pay} coin. /coin

a: My neighbour says thine are the finest {item} in the shire.
b: Which neighbour?
a: *Thou, last week. {Pay} coin? /laugh
""")
S["buy_friend"] = talk("""
a: {b}, old friend. {Goods}?
b: For thee, {pay} coin. For others, more.
a: *Say it louder, so the others hear. /coin

a: I need {goods}. What do I owe?
b: {Pay} coin and thy company tonight.
a: *The coin is easier. Here. /laugh

a: Thy scales are kind today, {b}.
b: *They know thee. {Pay} coin. /coin
""")
S["buy_cold"] = talk("""
a: {Goods}. I'm told thou sell'st them.
b: Thou'rt told right. {Ask} coin.
a: Robbery! In daylight!
b: *{Pay}. And good day to thee. /anger

a: I would not ask, were there any other.
b: I would not sell, were it not {pay} coin.
a: *Then we understand each other. /coin
""")
S["buy_food"] = talk("""
a: {b}, feed me ere I eat my own hood.
b: {Goods}. {Pay} coin.
a: *Take it. Take the hood too. /laugh

a: My belly has been talking since dawn.
b: What says it?
a: *{Goods}, it says. Here is {pay} coin. /coin

a: What is there to eat?
b: {Goods}, still warm.
a: *God bless this house. {Pay} coin. /coin

a: I smelled {item} from across the street.
b: That was the point of the open window.
a: *A cruel trade. {Pay} coin. /coin
""")
S["sell"] = talk("""
a: {b}! I've {goods} with thy name on them.
b: What does my name cost?
a: {Pay} coin.
b: *A fair name, then. Set them down. /coin

a: Thou'lt be wanting {item}, I think.
b: Now how didst thou know?
a: Thou stand'st there doing nothing.
b: *Ha! {Pay} coin, and mind thy tongue. /laugh

a: {Goods}, fresh today.
b: So thou saidst last time.
a: And was I lying?
b: *Only by a day. {Pay} coin. /coin

a: I've more {item} than sense.
b: That is not many, then.
a: *Buy them for {pay} coin and I'll forget that. /laugh

a: Feel the weight of that!
b: *I feel it in my purse. {Pay} coin. /coin
""")
S["sell_merchant"] = talk("""
a: {Goods}, Master Jocelin. What wilt thou give?
b: {Pay} coin.
a: Thou'lt sell them for twice that!
b: *That is why men call it trade. /coin

a: Look at these {item}. Look at them!
b: I look. I see {pay} coin.
a: Look longer.
b: *Still {pay}. My eyes are honest. /coin

a: Where will my {item} go, Jocelin?
b: Beyond the forest, to a man with a big hat.
a: *Tell him {a} sends them. {Pay} coin it is. /coin

a: Is the caravan paying well?
b: *It pays {pay} coin for {goods}. Today. /coin

b: Ah, {a}! What dost thou bring me?
a: {Goods}, and a sad tale.
b: *{Pay} coin for the goods. Keep the tale. /laugh
""")
S["mend"] = talk("""
a: This edge would not cut butter, {b}.
b: What hast thou done with it?
a: Butter. /laugh
b: *{Pay} coin, and give me a moment. /coin

a: Canst thou mend this, {b}?
b: I can mend anything but its owner.
a: *Only the tool, then. {Pay} coin. /coin

a: It makes a noise when I use it.
b: What noise?
a: Mostly mine. /laugh
b: *Give it here. {Pay} coin. /coin

a: The handle's loose, {b}.
b: So was the last one. Dost thou shake them?
a: *I talk with my hands. Here, {pay} coin. /coin
""")
S["gift"] = talk("""
a: Thou look'st thin, {b}. Eat this.
b: I cannot pay thee.
a: *I know. Eat it anyway.
b: ...God keep thee, {a}.

a: {Goods}. Take it. I had too much.
b: Thou never hadst too much in thy life.
a: *Hush and chew. /laugh

a: When didst thou last eat, {b}?
b: What day is it?
a: *Here. Sit. Eat.
b: I'll not forget it.

a: *This fell off my table, {b}. Into thy hands. /laugh
b: Thou'rt a poor liar and a good friend.
""")
S["visit"] = talk("""
a: I was passing by, {b}.
b: Thy work lies the other way.
a: Then I was passing by slowly. /laugh
b: Stay a while. The work won't run off.

a: I had a mind to see a friendly face.
b: And found mine instead?
a: It will have to do. /laugh

a: Nothing is amiss, {b}. I only came to stand here.
b: Then stand on that side. Thou'rt in my light.
a: 'Tis good to see thee too.

a: Tell me something, {b}. Anything.
b: A snail is all house and no door.
a: ...I'll think on that all day. /dots

a: Dost remember the winter of the great snow?
b: We burnt the bench.
a: And thou wast sitting on it! /laugh

a: If thou couldst go anywhere, {b}?
b: The sea. They say it has no other side.
a: And if I came along?
b: Then it would need one. /laugh

a: How many years have we known each other?
b: All of them, it feels like. /laugh
a: That is what I told the priest.
""")
S["invite_yes"] = talk("""
a: The tavern tonight, {b}?
b: Is Bart cooking?
a: Aye.
b: *Then I'll come for the ale. /mug

a: I've two coins that want to be ale.
b: *Then we must help them, {a}. Tonight. /mug

a: Thou hast worked enough for two, {b}. Tonight we sit.
b: *I'll bring the thirst. /mug

a: Save me a stool tonight, {b}?
b: *The one by the hearth. If thou sing'st not.
a: I promise nothing. /note
""")
S["invite_no"] = talk("""
a: The tavern tonight, {b}?
b: Nay, my bed has asked for me first.
a: Beds are very jealous. /laugh

a: Come drink with us tonight, {b}.
b: My purse says no. It says it with an echo.
a: Another night, then. /dots

a: Wilt thou come out tonight, {b}?
b: And see people? On purpose?
a: Forget I asked. /laugh

a: One cup, {b}. One!
b: Thy ones have a way of having brothers. Not tonight.
a: Alas, he knows me. /mug
""")
S["tiff"] = talk("""
a: Thou walk'st as if the street were thine, {b}.
b: I walk as if thou wert not in it.
a: Hmph! /anger

a: Someone has been speaking ill of me.
b: And thou think'st it was I?
a: Was it?
b: Not today. /anger

a: Where is what I lent thee, {b}?
b: Which?
a: There's more than one?! /anger
b: Nay. Forget I spoke. /sweat

a: That is my place, {b}.
b: Is thy name on it?
a: Canst thou read?
b: ...Thou knowest I cannot. /anger
""")
S["peace"] = talk("""
a: We had words, {b}. I've had better ones since.
b: Say them, then.
a: I was a fool.
b: *Those are good words. Here is my hand.

a: Art thou still angry with me?
b: I was. Then I grew hungry and forgot.
a: *Then peace, {b}? /laugh
b: Peace. Till next time.
""")
# How goes it? The answer is the truth.
S["how"] = {
 "hungry": talk("""
a: How goes it, {b}?
b: I dreamt of bread. I woke chewing my sleeve.
a: Then go and eat, man! /sweat

a: Thou'rt pale, {b}.
b: The granary mouse and I share one crust.
a: And who gets the bigger half?
b: He is quicker. /sweat
"""),
 "poor": talk("""
a: How is trade, {b}?
b: My purse is so light I must hold it down.
a: Tomorrow is another market. /dots

a: Lend me a coin, {b}?
b: I was about to ask thee.
a: Then we are both safe. /laugh
"""),
 "rich": talk("""
a: Trade goes well, I hear.
b: Who says so?
a: Thy purse. It walks into the room before thee.
b: Shh! The reeve has ears. /coin

a: What wilt thou do with all that coin, {b}?
b: Count it.
a: And then?
b: Count it again, slower. /coin
"""),
 "tired": talk("""
a: Thou look'st weary, {b}.
b: I sat down at noon and my legs thanked me by name.
a: To bed early, then.

a: Didst thou sleep at all?
b: I lay down. The bed did the rest. Badly. /zzz
a: Go home when the bell goes.
"""),
 "low": talk("""
a: What ails thee, {b}?
b: Nothing. Everything. The left boot.
a: Come, walk with me a little.
b: ...Aye. That helps.

a: Thou hast not laughed in three days, {b}.
b: Tell me something droll, then.
a: The reeve is wooing a turnip.
b: ...Is she kind to him? /laugh
"""),
 "idle": talk("""
a: Not at work, {b}?
b: With what? I've naught to work with.
a: Ask Jocelin. He has everything, twice over.

a: Thy tools are quiet today.
b: They wait for goods, as do I. /dots
a: I'll keep my ears open for thee.
"""),
 "dream": talk("""
a: Still saving for {dreamt}, {b}?
b: I'm {left} coin short.
a: So near! Drink less.
b: I said near, not desperate. /laugh

a: What would'st thou buy, had'st thou the coin?
b: {Dream}. I've thought of little else.
a: Then I shall think of it too. Two is stronger.

a: Whither goes all thy coin, {b}?
b: Into a jar. It will be {dream} one day.
a: And today?
b: Today it is a jar. /coin
"""),
 "well": talk("""
a: How fares it with thee, {b}?
b: I ate, I slept, nothing bit me.
a: A king could ask no more.

a: Thou'rt cheerful, {b}.
b: The sun rose and nobody asked me for rent. /laugh
a: 'Tis early yet.

a: Any news with thee, {b}?
b: I found my other shoe.
a: Where was it?
b: On the goat. /laugh

a: What art thou smiling at, {b}?
b: Nothing. It just came over me.
a: See Aldous about that. /laugh

a: Good day to be alive, {b}.
b: Compared to which?
a: To the others. /laugh

a: Thou hast flour on thy nose, {b}.
b: That is no flour. That is age.
a: It suits thee.

a: What is for supper with thee?
b: Hope. And an onion. /laugh
a: Bring the onion, I've cheese.

a: Thou'rt early today, {b}.
b: I'm late from yesterday. /laugh
a: That explains the hair.

a: All well, {b}?
b: So well that I grow suspicious. /laugh
a: I felt that way in spring. Then came the goat.

a: Thou'rt whistling, {b}.
b: Was I? In which key?
a: Several. /note
"""),
}
# Tales they pass on. _own: it happened to the teller; _of: to someone else ({s}).
S["news"] = {
 "sale_own": talk("""
a: I sold {goods} to {w} today.
b: Did he pay?
a: At once! I nearly fell over. /laugh

a: {W} bought {goods} of me. For {pay} coin!
b: Then the next round is thine.
a: ...I should have said three. /sweat
"""),
 "sale_of": talk("""
a: {S} sold {goods} to {w}. {Pay} coin.
b: For those?
a: I said naught. I only raised a brow.
b: Which one?
a: Both. /laugh

a: Hast heard? {W} is buying {item} off {s}.
b: What does he want with them?
a: He would not say. He said it at length. /laugh
"""),
 "gift_own": talk("""
a: {W} gave me {goods}, {b}. For naught.
b: {W}? Our {w}?
a: I looked twice too.
b: There's good in folk yet.
"""),
 "gift_of": talk("""
a: {W} fed {s} when he had naught.
b: He never spoke of it.
a: He begged me not to. So keep it close.
b: I'll tell only those who ask. /laugh
"""),
 "tiff_own": talk("""
a: Speak not to me of {w}.
b: I said nothing.
a: Good. Now ask me what he did.
b: ...What did he do?
a: He knows! /anger
"""),
 "tiff_of": talk("""
a: {S} and {w} had words by the road.
b: Which words?
a: Short ones. /laugh
"""),
 "dream_own": talk("""
a: I've done it, {b}. {Dream}! Mine!
b: After all this time?
a: I slept beside it. /laugh
b: I would have too.
"""),
 "dream_of": talk("""
a: {S} has bought {dreamh} at last.
b: Good for him. He ate cabbage for it.
a: We all ate cabbage. He got something. /laugh
"""),
 "hunger_of": talk("""
a: {S} went to bed without supper.
b: Has nobody a crust for him?
a: I was asking thee. /sweat
"""),
 "slew_of": talk("""
a: Our hunter slew {goods} out yonder.
b: Alone?
a: He and his sword.
b: Then I'll sleep with but one eye open. /laugh

a: {Goods}! Dead by the hunter's hand.
b: I heard it was twice as many.
a: It will be, by supper. /laugh

a: The hunter came home bloody. {Goods}, they say.
b: His blood?
a: Some of it was very green. /sweat
"""),
 "boss_of": talk("""
a: He felled it, {b}. {Goods}. The hunter did.
b: Thou'rt drunk.
a: Go and look! It takes up half the glade.
b: ...I'll buy that man a barrel. /mug
"""),
 "fell_of": talk("""
a: They found the hunter on his back in the wood.
b: Dead?!
a: Snoring. He woke by our fire and asked for his boots.
b: God looks after fools and hunters. /laugh

a: The hunter took a beating.
b: From what?
a: He says ten wolves. Rowan says one, twice. /laugh
"""),
 "kind_own": talk("""
a: The hunter brought me {goods}, as I'd asked.
b: And what did he want for it?
a: A fair price and a kind word.
b: Strange man. I like him.
"""),
 "kind_of": talk("""
a: The hunter fetched {goods} for {s}.
b: Just because he asked?
a: Aye. I'm thinking of asking for a cow. /laugh
"""),
 "struck_own": talk("""
a: The hunter swung his sword at me!
b: What hadst thou done?
a: Stood there!
b: I've often wished to do it myself. /laugh
"""),
 "struck_of": talk("""
a: The hunter near cut {s} in two.
b: Which half was he after?
a: This is no jest! /anger
b: The upper, then. That is the loud one. /laugh
"""),
}
# To the hunter.
S["hunter"] = {
 "stranger": one("""
Good day, sir. Mind the cabbages.
Thou'rt the hunter? I thought thee taller.
We've not spoken much, sir. I'm {a}.
Whence comest thou, hunter? ...Nay, keep it for the tavern."""),
 "liked": one("""
There he is! Sit, sit. Or stand, as heroes do.
Hunter! I was telling them of thee. Only the good parts.
Ever a pleasure. Thou smell'st of wolf, but ever a pleasure.
Were I thirty years younger I'd come with thee. Halfway.
If thou need'st aught, my door is open. It sticks, so push."""),
 "loved": one("""
My friend! The town sleeps better for thee.
For thee, a friend's price. Tell not Jocelin.
I named a hen after thee. She is very brave.
Thou hast done more for this place than the earl. And he has a horse with a hat."""),
 "disliked": one("""
Hmph. Thou again.
Put that sword away and then we'll talk.
I've work to do. Thou could'st try it.
I forget faces. I'm trying hard to forget thine."""),
 "slew": one("""
I heard about the {item}. {Goods}! The whole town talks of it.
{Goods}, was it? I'd have run. I'd be running yet.
They say thou slew'st {goods}. Was it a very large sword or very small beasts?"""),
 "boss": one("""
{Goods}... and there thou stand'st. Let me touch thy sleeve.
My grandchildren will not believe me. I have none yet, but they won't."""),
 "fell": one("""
Thou look'st better than when they carried thee in.
Next time, duck. That is all I know of fighting.
How is the head? Thou lay'st two hours calling for thy mother."""),
 "kind": one("""
I've not forgotten the {item}. Thou'rt a good man.
Thanks to thee I had {item} when none was to be had."""),
 "struck": one("""
I still have the mark of that sword of thine.
Stand there, where I can see both thy hands."""),
 "hungry": one("""
Forgive me, sir. I've not eaten. The words come slowly.
Hast thou a crust about thee? No matter. Forget I asked."""),
 "poor": one("""
My purse and I are both empty today.
Buy something, sir? Anything? I have a very fine stone."""),
 "tired": one("""
A long day. My feet have started a quarrel.
If I close my eyes while thou speak'st, 'tis no offence."""),
 "low": one("""
Some days the wall feels very high from the inside.
Ah, never mind me. It will pass. It did last time."""),
 "idle": one("""
I'd work, had I aught to work with.
Idle hands, sir. The priest warned me of them."""),
 "dream": one("""
Between us? I'm saving for {dream}. {Left} coin to go.
Every coin I spare goes into a jar. One day: {dream}!
Dost thou save for something, sir? I do. {Dream}."""),
 "content": one("""
I have all I ever wished for. What does a man do then?
I got {dream}, sir. Hast seen it? Come and see it. Everyone must."""),
 "plan": one("""
Tonight {w} and I drink at the Tipsy Stag. Join us!
I've promised {w} an evening at the tavern. I even washed."""),
 "sale": one("""
I sold {goods} to {w} this day. {Pay} coin! I'm nearly a lord.
{W} drives a hard bargain. I drove it back."""),
 "gift": one("""
{W} gave me {goods} when I had naught. Think on that.
There are good folk here. {W}, for one."""),
 "tiff": one("""
If {w} asks for me, I'm at sea.
{W} and I are not speaking. Thou may'st tell him so, loudly."""),
 "friend": one("""
Hast met {w}? The best man in this town. After me.
{W} and I go back a long way. To about that tree.
If I'm ever missing, sir, ask {w}. Then ask the tavern."""),
 "rival": one("""
Trust {w} as far as thou canst throw him. I've tried. Not far.
{W}? Hmph. I've nothing to say of {w}. Hast thou an hour?"""),
 "errand": one("""
I'm off to {w}. Walk with me, if thou canst keep pace.
Can't stay, sir! {W} waits, and he waits badly."""),
 "wish": one("""
Should'st thou come by {goods}, hunter, I'd pay {pay} coin.
I'm looking for {goods}. {Pay} coin to whoever brings it.
A favour, sir? I need {goods}, and the wood is full of teeth. {Pay} coin."""),
 "wish_ready": one("""
Is that {item} I see in thy pack? I'd give {pay} coin for {goods}!
Hold, hunter! {Goods}, that is all I need. {Pay} coin!"""),
 "thanks": one("""
Bless thee! {Pay} coin, and worth each one.
Thou found'st it! I could kiss thee. I shan't.
Just what I wanted! Here, {pay} coin, and my thanks for life. Or a year."""),
 "given": one("""
For me? Truly? ...What dost thou want?
I've had naught given me since my christening. God bless thee!
Thou'rt too good, sir. I'll take it before thou think'st better."""),
 "present": one("""
Hunter, wait! {Goods}. For the road. Put thy purse away.
Take this, {goods}. A man who fights for us shall not go hungry.
I put {goods} by for thee. Say nothing. Eat."""),
 "approach": one("""
Hunter! A word, if thou hast a moment.
Ho there, hunter! Well met.
There thou art! I hoped to find thee.
Stay a little, sir. The wood will still be there."""),
 "night": one("""
Up so late, sir? Only owls and fools... and thee.
Bar thy door tonight. Something walks by the west road."""),
}
# What lies between him and the hunter (Relations; docs/relationships.md)
S["bond"] = {
 "hostile": one("""
Get thee gone.
I've nothing for thee. Not a word. ...Not another word.
Thou hast the gall to stand there?"""),
 "caught": one("""
Hands off! That is MINE!
Thief! In mine own house!
I see thee! Put that back!"""),
 "refuse_day": one("""
Nay, thou gav'st me enough today. I'd not know where to look.
Again? Keep it. My mother warned me of men with two gifts.
One a day, friend. Else I start to wonder what thou want'st."""),
 "refuse_week": one("""
Thou'lt beggar thyself. No more this week.
My shelf is full of thy kindness. Next week, perhaps."""),
 "refuse_hostile": one("""
I want naught of thine.
Take it away. And thyself with it."""),
 "loved": one("""
{Goods}? For me? I... I don't know what to say. I never don't know!
Oh! {Goods}! How didst thou know?
I've wanted {goods} since I was so high. Bless thee!"""),
 "liked": one("""
Now that is kind. I'll make good use of it.
{Goods}! Aye, that will do nicely.
Thou hast an eye. I thank thee."""),
 "neutral": one("""
For me? Well. Thank thee.
Oh. {Goods}. I'll... find a place for it."""),
 "disliked": one("""
Ah. {Goods}. Thou shouldst not have. Truly.
Is this a jest? ...No? Hm."""),
 "hated": one("""
{Goods}?! Take it out of my sight!
Who told thee to bring me that? Was it a wager?"""),
 "relief": one("""
Food... God bless thee. I had none.
I'll not forget this, friend. Not in a hundred winters."""),
 "taste_loved": one("""
Dost know what I'd give my left boot for? {Item}.
Between us... {item}. I dream of {item}."""),
 "taste_liked": one("""
I'm partial to {item}, me.
A man could do worse than {item}."""),
 "taste_disliked": one("""
I never cared for {item}.
{Item}? Nay. Not for me."""),
 "taste_hated": one("""
Bring me {item} and we're quarrelled.
If I never see {item} again, I'll die content."""),
 "hobby": one("""
What do I do of an evening? {Dream}, if thou must know.
Everyone has something. With me it is {dream}. Laugh if thou wilt."""),
 "food": one("""
Set {item} before me and I'm thine for the evening.
My favourite? {Item}. My mother made it. Badly. I love it still."""),
 "fear": one("""
I'll tell thee what I'm afraid of. {Dream}. There. It's out.
Every man fears something. I fear {dream}."""),
 "promise": one("""
Thy word on it? Good. I'll count on thee.
Then I'll wait. I'm not good at it, so be quick."""),
 "broken": one("""
Thou gav'st me thy word. I waited.
A promise is a promise, hunter. Or it was, when I was young."""),
 "recipe": one("""
Sit down. I'll show thee how it is done. Tell no one.
I've never taught this to anybody. Watch my hands."""),
 "rare": one("""
I kept this for somebody. I think it was thee. {Goods}.
Here. {Goods}. Don't thank me, I'll weep."""),
 "aid": one("""
They told me thou wast hurt. Take this. And sit!
Thou look'st dreadful. Here, for the wounds. No, I'll hear no word of coin."""),
 "level_up": one("""
Thou'rt no stranger any more, thou know'st.
I'm glad thou cam'st to this town."""),
 "trait_gruff": one("""
I say what I think. It saves time.
If I growl, it's nothing. If I'm polite, run."""),
 "trait_cheerful": one("""
I laughed at a funeral once. He'd have laughed too.
Why weep? It only salts the ale."""),
 "trait_proud": one("""
I'll be told many things, but not how to do my work.
I ask no favours. I may hint."""),
 "trait_shy": one("""
Crowds make my hands grow. I never know where to put them.
I'm better with one than with ten. Best with none, but thou'rt all right."""),
 "trait_greedy": one("""
A penny is a small round friend.
I'm not mean. I'm careful, loudly."""),
 "trait_generous": one("""
What's mine is anybody's. That's why there's so little of it.
Give it away and it can't be stolen, I say."""),
 "trait_curious": one("""
What's behind that hill? And behind the next? It keeps me up.
I once followed a snail all day. It was going home."""),
 "trait_superstitious": one("""
I put salt on the sill. Nothing has come in yet. Thou seest?
Never whistle after dark. I shan't say why."""),
 "trait_stubborn": one("""
They told me it could not be done. They're still telling me.
I've changed my mind once. I was wrong to."""),
 "trait_patient": one("""
It will come. Most things do, if thou sitt'st still.
I waited three years for a pear tree. Good pears."""),
 "trait_brave": one("""
Wolves? I've been to my cousin's wedding. I fear no wolves.
If something knocks at night, I open. How else would one know?"""),
 "trait_gentle": one("""
I carried a beetle out of the house today. It took a while.
I can't abide a sad dog. Or a sad anything."""),
 "trait_hardworking": one("""
Rest is what thou dost while the other hand works.
Up before the cock. I wake him, most days."""),
 "trait_gossip": one("""
I never repeat a thing. So listen well the first time.
Hast heard? No? Oh, sit down, sit down!"""),
}
S["hunter_news"] = {
 "sale_of": one("""
{S} sold {goods} to {w}. I have it from the wind.
{W} bought {goods} off {s}. For {pay} coin! Think of it."""),
 "gift_of": one("""
{W} fed {s} when he was hungry. Thou didst not hear it from me."""),
 "tiff_of": one("""
{S} and {w} are not speaking. The whole street enjoys the quiet.
Best not sit between {s} and {w} tonight."""),
 "dream_of": one("""
{S} bought {dreamh}. He shows it to everyone. Twice."""),
 "hunger_of": one("""
{S} has naught in his larder, poor soul. If thou hast a loaf..."""),
 "kind_of": one("""
{S} says thou brought'st him {goods}. That was well done."""),
 "struck_of": one("""
{S} says thou swung'st at him. I told him thou must have missed."""),
}
S["alone"] = {
 "hungry": one("""
Bread... or cheese... or that candle...
My belly growls louder than Rowan's wolves."""),
 "poor": one("""
One coin, two coins... that is a button."""),
 "tired": one("""
Five more, then I sit. Four more, then I sit...
Who made the days so long?
Even my shadow has sat down."""),
 "dream": one("""
{Left} more coin, and then... {dream}!
Not a coin on ale tonight. Well. One coin on ale.
{Dream}. I can see it when I close my eyes.
If I sold my hat... nay. I need the hat.
One day I'll have {dream}, and they'll all come to look.
The jar grows heavier. Or I grow weaker."""),
 "sale": one("""
{Pay} coin off {w}. Not a bad day.
Did I count it right? {Pay}. Aye, {pay}.
{W} paid without a word. Now I worry."""),
 "tiff": one("""
And another thing, {w}! ...That is what I should have said."""),
 "plan": one("""
The Stag tonight, with {w}. I'd best find a clean shirt."""),
}
S["arrive"] = one("""
God save all here!
Is there room by the fire?
What a day. Bart! The large one.""")
S["numbers"] = ["none", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty"]
# one, many, and the thing itself
S["names"] = {k: list(v) for k, v in {
 "iron_ore": ("a lump of ore", "lumps of ore", "ore"), "charcoal": ("a piece of charcoal", "pieces of charcoal", "charcoal"), "logs": ("a log", "logs", "logs"), "sticks": ("a stick", "sticks", "sticks"),
 "stones": ("a stone", "stones", "stones"), "plant_fiber": ("a bundle of fibre", "bundles of fibre", "fibre"), "iron_ingot": ("a bar of iron", "bars of iron", "iron"), "iron_tools": ("a set of iron tools", "sets of iron tools", "iron tools"),
 "leather": ("a piece of leather", "pieces of leather", "leather"), "barley": ("a measure of barley", "measures of barley", "barley"), "cabbage": ("a cabbage", "cabbages", "cabbages"), "leek": ("a leek", "leeks", "leeks"),
 "mud_carp": ("a carp", "carp", "carp"), "silver_roach": ("a roach", "roach", "roach"), "reed_perch": ("a perch", "perch", "perch"), "spotted_tench": ("a tench", "tench", "tench"),
 "boar_meat": ("a joint of boar", "joints of boar", "boar"), "boar_hide": ("a boar hide", "boar hides", "boar hides"), "mushrooms": ("a mushroom", "mushrooms", "mushrooms"), "marshwort": ("a sprig of marshwort", "sprigs of marshwort", "marshwort"),
 "salve": ("a pot of salve", "pots of salve", "salve"), "ale": ("a jug of ale", "jugs of ale", "ale"), "barley_bread": ("a loaf", "loaves", "bread"), "fish_soup": ("a bowl of fish soup", "bowls of fish soup", "fish soup"),
 "boar_pottage": ("a bowl of pottage", "bowls of pottage", "pottage"), "mutton_stew": ("a bowl of mutton stew", "bowls of mutton stew", "mutton stew"), "hearty_stew": ("a bowl of stew", "bowls of stew", "stew"), "roast_boar": ("a cut of roast boar", "cuts of roast boar", "roast boar"),
 "fish_pie": ("a fish pie", "fish pies", "fish pie"), "herb_omelette": ("an omelette", "omelettes", "omelette"), "roast_fowl": ("a roast fowl", "roast fowls", "roast fowl"), "cheese_tart": ("a cheese tart", "cheese tarts", "cheese tart"),
 "milk": ("a pail of milk", "pails of milk", "milk"), "egg": ("an egg", "eggs", "eggs"), "cheese": ("a cheese", "cheeses", "cheese"), "butter": ("a pat of butter", "pats of butter", "butter"), "wool": ("a fleece", "fleeces", "wool"),
 "hay": ("an armful of hay", "armfuls of hay", "hay"), "mutton": ("a leg of mutton", "legs of mutton", "mutton"), "beef": ("a joint of beef", "joints of beef", "beef"), "pork": ("a side of pork", "sides of pork", "pork"), "fowl": ("a fowl", "fowls", "fowl"),
 "animal_fat": ("a crock of tallow", "crocks of tallow", "tallow"), "raw_hide": ("a raw hide", "raw hides", "hides"), "feathers": ("a feather", "feathers", "feathers"), "torch": ("a torch", "torches", "torches"), "slime_gel": ("a blob of slime", "blobs of slime", "slime"),
 "wolf_pelt": ("a wolf pelt", "wolf pelts", "wolf pelts"), "wolf_fang": ("a wolf fang", "wolf fangs", "wolf fangs"), "spider_silk": ("a skein of spider silk", "skeins of spider silk", "spider silk"), "wild_garlic": ("a bunch of wild garlic", "bunches of wild garlic", "wild garlic"),
 "nuts": ("a handful of nuts", "handfuls of nuts", "nuts"), "bilberries": ("a handful of bilberries", "handfuls of bilberries", "bilberries"), "barley_seeds": ("a pinch of barley seed", "pinches of barley seed", "barley seed"),
 "heartwood": ("a piece of heartwood", "pieces of heartwood", "heartwood"), "boar_tusk": ("a boar tusk", "boar tusks", "boar tusks"), "root_fiber": ("a tangle of root", "tangles of root", "root fibre"), "living_bark": ("a strip of living bark", "strips of living bark", "living bark"),
}.items()}

M = {  # friends (0-100, 50 when not named), what they dream of [words, cost], what they ask the hunter for
 "osric": {"bonds": {"hodge": 34, "bart": 72, "jocelin": 38, "wat": 60}, "dreams": [["a new plough", 135], ["a second field", 240], ["a feather bed", 330]], "asks": ["earthworm", "wild_garlic", "nuts"]},
 "perrin": {"bonds": {"rowan": 74, "bart": 42, "godric": 58}, "dreams": [["a boat that does not leak", 120], ["a net of Flanders cord", 195], ["a quiet hut by the lake", 360]], "asks": ["earthworm", "spider_silk", "root_fiber"]},
 "godric": {"bonds": {"hob": 82, "tam": 36, "bart": 68, "perrin": 58}, "dreams": [["an anvil from Cologne", 225], ["a sign with a gilded hammer", 315], ["a sword for myself", 450]], "asks": ["iron_ore", "boar_tusk", "heartwood"]},
 "hob": {"bonds": {"godric": 82, "aldous": 40, "wat": 66}, "dreams": [["boots without holes", 90], ["a mule named Gertrude", 210], ["a pit of my own", 345]], "asks": ["mushrooms", "wild_garlic", "slime_gel"]},
 "rowan": {"bonds": {"perrin": 74, "hodge": 62, "wat": 40}, "dreams": [["a yew bow", 130], ["a good hound", 210], ["a cloak lined with marten", 330]], "asks": ["wolf_fang", "boar_tusk", "spider_silk"]},
 "aldous": {"bonds": {"tam": 70, "bart": 38, "hob": 40, "jocelin": 60}, "dreams": [["a glass alembic", 150], ["a book out of Araby", 285], ["the philosopher's stone", 600]], "asks": ["slime_gel", "marshwort", "spider_silk", "living_bark"]},
 "bart": {"bonds": {"osric": 72, "godric": 68, "aldous": 38, "perrin": 42}, "dreams": [["a copper cauldron", 165], ["a pepper mill, with pepper", 255], ["a second chimney", 360]], "asks": ["mushrooms", "wild_garlic", "bilberries", "nuts"]},
 "jocelin": {"bonds": {"osric": 38, "aldous": 60, "hodge": 44}, "dreams": [["a cart with painted wheels", 630], ["a velvet hat", 720], ["a house in the city", 1050]], "asks": ["wolf_pelt", "boar_hide", "spider_silk"]},
 "tam": {"bonds": {"godric": 36, "aldous": 70, "wat": 72}, "dreams": [["a taller ladder", 90], ["a brass lantern", 180], ["one whole night's sleep", 270]], "asks": ["sticks", "plant_fiber", "slime_gel"]},
 "wat": {"bonds": {"tam": 72, "rowan": 40, "hob": 66, "osric": 60}, "dreams": [["an axe with my name on it", 120], ["a cart to haul the logs", 225], ["a chair I did not make", 300]], "asks": ["mushrooms", "nuts", "leather"]},
 "hodge": {"bonds": {"osric": 34, "rowan": 62, "jocelin": 44, "bart": 60}, "dreams": [["a bell for every cow", 110], ["a bull of good family", 240], ["a dog that listens", 315]], "asks": ["wild_garlic", "plant_fiber", "wolf_pelt"]},
}
S["folk"] = M

if __name__ == "__main__":
    out = Path(__file__).resolve().parent.parent / "data/town/speech.json"
    out.write_text(json.dumps(S, indent=1, ensure_ascii=False) + "\n")
    n = lambda v: 1 if isinstance(v, str) else sum(map(n, v.values() if isinstance(v, dict) else v))
    print("wrote", out)
