"""The six who came later (docs/town.md "The new quarter"): how they talk, and what binds them to the others.
Same rules and same kinds of lines as town_voices.py, which reads this file."""

TEXT = {
"edmund": """
# 46. Patient, practical, dependable. Proud of what lasts. Cannot look at a crooked door. Wants this to be a real town one day. Knocks on every wall.
talk.greet: Good day. Mind the wood on the floor. | Hello. Come in. That door does not squeak. I made it. | Good day to you. Sit down. That chair holds.
talk.greet_friend: Ah, there you are. Sit in the good chair. | My friend. I heard you on the step. The third board knows you. | Good to see you. I was about to stop anyway.
talk.greet_cold: Yes. What do you need? | I am measuring. Please be quick.
talk.greet_hostile: Close the door behind you. From the outside.
talk.greet_night: It is late. Wood should not be cut in the dark, and people should not walk in it.
talk.greet_wet: You are dripping on my boards. Well. That is what boards are for.
talk.greet_ready: Is that {item}? Good. Straight and dry. I can see it from here. | {Item}! You kept your word. That is worth more than oak.
talk.else: Anything else? I have time. Wood teaches you that. | Yes? Take your time.
talk.later: Later is fine. Oak takes a hundred years. | No hurry. Fast work falls down.
talk.remind: {Goods}. I still need {left}. | {Left} more. Then I can start.
talk.gift: For me? I usually only give things. Let me see.
talk.about_done: That is all of me. The rest is wood. | I told you everything. Now you must live in a house of mine.
talk.about_cold: I build things. They stay up. That is all you need to know.
talk.news_none: Nothing fell down today. That is good news. | No news. The roofs are dry.
talk.bye: Go well. And close the door gently. | Goodbye. Build something today. | Come back whole.
talk.bye_cold: Goodbye.
hunter.stranger: Edmund, carpenter. If it is made of wood and it stands straight, it is mine. | You live in the house by the square? Good walls. Whoever built it knew something.
hunter.liked: Do you know why the old gate squeaks? Somebody was in a hurry. Never be in a hurry with a gate. | I walked round your house today. Only to look. The north corner is very good. | One day there will be a stone bridge here, and a market hall. I have drawn it already.
hunter.loved: I made a chair for you. It is not finished. It will be ready when it is ready. | When I came here, there were tents. Look at it now. We did that. You too. | I put my name under every table. On your table I put yours.
hunter.disliked: You kicked a door. I heard it from here. A door never did anything to you.
hunter.slew: {Goods}, I hear. Good. They scratch the walls.
hunter.boss: {Goods} is dead? Then we can build outside the walls one day. I must draw that.
hunter.fell: They told me you fell. I started to measure wood for a bed. Only for a bed. Please do not make me measure anything else.
hunter.kind: {Item}. It is on my shelf. I made the shelf for it.
hunter.struck: You hit me. I hit wood all day. The wood deserves it more than I do.
hunter.hungry: I forgot to eat again. Yesterday, too. The table got finished, though.
hunter.poor: No coins this week. But six chairs. You cannot eat chairs. I looked at one for a long time.
hunter.tired: My arms are heavy. A good day makes heavy arms.
hunter.low: I found rot in a beam. It looked fine from the outside. That makes me think too much.
hunter.idle: No wood left. I swept the floor. Twice. Now I am talking to you.
hunter.dream: I am saving for {dream}. {Left} coins. I drew it already. It is a good drawing.
hunter.friend: {W} is like a good beam. You do not see it. But the roof stays up.
hunter.rival: {W} put a nail in with a stone. With a STONE.
hunter.plan: I go to the tavern with {w} tonight. I also want to look at Bart's roof.
hunter.wish: I need {goods}. I pay {pay} coins. No hurry, but soon would be nice.
hunter.thanks: That is good wood. {Pay} coins, as I said.
hunter.present: Here. {Goods}. I made one too many. That never happens. So it was for you.
hunter.approach: Hunter. A moment. Do you have a wall that needs looking at?
hunter.night: Go to bed. Tomorrow the wood is still there.
season.spring: The wood is wet in spring. You must wait. Everybody hates that. I like it. | New year, new roofs. I have a list.
season.summer: Long light. Good for work. I can see every bad corner now. | Dry wood, dry roofs. This is the time to build.
season.autumn: I look at every roof before the rain comes. Yours is good. | The big trees are coming down now. Wat sings to them. It helps, he says.
season.winter: Snow is heavy. A cubit of snow is like forty men on your roof. I count at night. | In winter I make chairs. There is nothing better than a chair and a fire.
season.long_dusk: I put a second bar on every door. Good oak. It will hold. | When it is dark, people need a door that closes. That is my work. I do my work.
alone.hungry: First the corner. Then the bread.
alone.tired: One more board. ...No. A tired man cuts his thumb.
alone.dream: {Left} coins to go. Slowly. The good things are slow.
alone.sale: {Pay} coins for {goods}. It will outlive the man who bought it.
alone.tiff: I was right about the nail. But I could have said it better to {w}.
bond.loved: {Goods}. Look at this. Look how straight that is. I will not cut it. Not for a year. | You brought me this? I have looked for something like it for ten years.
bond.liked: Good. Solid. Thank you. | {Goods}. I know exactly where that goes.
bond.neutral: Thank you. I will find a place for it.
bond.disliked: {Item}. Hm. It will not hold anything. But thank you.
bond.hated: No. Not that. That eats wood. Take it outside, please.
bond.food: {Item}. My mother made that when a house was finished.
bond.fear: I am afraid of {dream}. I built the first one too fast. That was a long time ago. I still hear it.
bond.hobby: In the evening I like {dream}. Wat says it is also work. It is not. Nobody pays me.
bond.promise: Good. A word is like a joint. It holds, or it does not.
bond.broken: You said you would come. I kept the wood dry for you.
bond.level_up: Come to me if something breaks. Any hour. I mean that.
bond.rare: {Goods}. I made it in the evenings. Nobody ordered it. It is yours.
how.well: a: That wall is not straight, Edmund. / b: The wall is straight. You are not. ~laugh || a: Is the bench ready? / b: You are sitting on it. / a: ...It is very good! ~heart
how.tired: a: You have wood in your hair. / b: I have wood everywhere. / a: Sit down for once! / b: On that chair? Who made that? ~dots
conquest.yes: A game? Yes. But I think slowly. Bring something to eat. | Good. Let me see if the board is flat first.
conquest.won: Slow and steady. That is the whole secret.
conquest.lost: You broke my wall. I will build a better one.
conquest.t_setup: First the wall. Then everything else. | Every piece carries another one. Like a roof.
self.tavern_self: This table moves. Give me that bit of wood. | Good beam, that. Old. Good.
self.home_self: Quiet. Dry. All four corners right. | If the bridge went here... no. Here.
self.meal_self: Good bread. Bad plate. I will make him a better one.
self.stroll_self: That gate again. Tomorrow I do that gate. | Straight. Straight. Not straight.
self.greet_morning: Morning, {1}. Did the door hold?
self.greet_day: Good day, {1}. How is the roof?
self.greet_dusk: Good evening, {1}. Lock your door. It is a good lock.
self.player: Ah, hunter. Mind the ladder. | Knock on wood. Any wood. It is all mine.
self.player_dusk: In time for supper. Well done.
self.answer: Good day, {1}. | {1}. Watch the step.
self.work: Measure two times. Cut one time. | Come on. You were a tree. You are strong. | A hair more. ...There. | Who left a nail in here?
""",
"garrick": """
# 44. The retired soldier. Few words. Watches doors. Lost his men at a bridge long ago and never says it. Walks the walls before bed. Kind under it all.
talk.greet: Hunter. | Good day. All quiet. | I saw you before you saw me.
talk.greet_friend: Good. You are back. I can stop counting. | There you are. Any wounds? Show me. | Friend. Stand here. The wall is good for your back.
talk.greet_cold: Yes. | State your business.
talk.greet_hostile: I watch you. Remember that. | Keep your hands where I can see them.
talk.greet_night: Who goes there? ...Ah. You. Walk on. | Sleep. I am awake. That is enough for all of us.
talk.greet_wet: Dry your boots tonight. Wet boots killed more men than swords.
talk.greet_ready: You have {item}. Good. I like people who do what they say.
talk.else: More? | I am listening.
talk.later: As you like. | Later. Understood.
talk.remind: {Goods}. {Left} still missing. | {Left} more. Then it is done.
talk.gift: What is this? ...I do not get many presents.
talk.about_done: That is enough of the old days. | You know it now. Leave it there, please.
talk.about_cold: I was a soldier. Now I am not. That is the story.
talk.news_none: Nothing. Nothing is good. | All four gates closed last night. All four opened again.
talk.bye: Sleep peacefully. I will keep watch. | Come back. That is an order. | Eyes open out there.
talk.bye_cold: Move along.
hunter.stranger: Garrick. I watch the gates. You look for trouble, trouble finds you. You look for me, I come. | You hold your sword well. Who taught you?
hunter.liked: Sleep with your boots next to your bed. Always the same side. One day you will thank me. | You lift your shield too late. Come to the training ground. I will show you. | I hear you go alone. A second pair of eyes would be better. But I understand.
hunter.loved: I had a troop once. You would have been a good one in it. | I sleep now. Some nights. That started when you came. | If you do not come home one night, I will go and get you. I want you to know that. I will not stay at the bridge again.
hunter.disliked: You draw your weapon in the street. People live here.
hunter.slew: {Goods}. I saw the marks on your shield. Clean work. | {Goods}? Good. One less at the wall tonight.
hunter.boss: You killed {goods}. ...I have seen a hundred men run from less. Stand still. Let me shake your hand.
hunter.fell: You fell. You got up again. The second one is what counts.
hunter.kind: {Item}. I keep it in the guardhouse. By the window.
hunter.struck: You hit a guard. I will forget it one time. That was the one time.
hunter.hungry: I have been hungrier than this. It does not make it nicer.
hunter.poor: The town pays me in soup. I have had worse pay.
hunter.tired: Long night. Something walked along the north wall until morning. It never came closer.
hunter.low: Bad dreams. Old ones. It will pass.
hunter.dream: I put coins away for {dream}. {Left} more. Do not tell anybody. They would laugh.
hunter.friend: {W} never asks. {Whe} only puts a cup in front of me. That is a friend.
hunter.rival: {W} left the gate open. OPEN. All night.
hunter.plan: One cup with {w} tonight. Then my round.
hunter.wish: I need {goods} for the guardhouse. {Pay} coins. It is for all of us.
hunter.thanks: Good. {Pay} coins. The town thanks you. So do I.
hunter.present: Take this. {Goods}. You need it more out there than I do in here.
hunter.approach: Hunter. A word about the north gate. | Stop. ...No, nothing is wrong. I only want to see you in one piece.
hunter.night: Inside, please. I count people at night. You make my count wrong.
season.spring: Wolves have young ones now. They come closer. I look at the walls twice. | Mud. I marched through mud for nine years. I still do not like it.
season.summer: Everybody sleeps with open windows. I walk past them and listen. They all snore. It is nice. | Too quiet. Too warm. I do not trust summer.
season.autumn: Fog in the morning. In fog you must listen, not look. | The harvest is in. Now everything that is hungry looks at our wall.
season.winter: Snow is a good guard. It shows me every foot. | Cold steel sticks to your hand. Wear gloves, hunter.
season.long_dusk: Nobody goes out alone now. Nobody. You are the only one I cannot stop. | I do not sleep in the long dark. I tried. It is easier on the wall. | It stands at the edge of the light and looks at me. I look back. We do that every night.
alone.hungry: Eaten worse. Eaten less.
alone.tired: One more round. Then sleep. Maybe.
alone.dream: {Left} more coins. Garrick, you old fool.
alone.tiff: I shouted at {w} like at a new man. {Whe} is not a soldier. I must remember that.
bond.loved: {Goods}. ...I had one like this. I lost it at the bridge. How did you know? | I do not have the right words. So: thank you.
bond.liked: Good steel. Good thinking. Thank you. | {Goods}. That will be used well.
bond.neutral: Kind of you.
bond.disliked: {Item}. What does a guard do with that? ...Thank you.
bond.hated: Take it away from the wall. Now, please. That smell brings them.
bond.food: {Item}. Hot. You do not know how good hot is until you had nine years of cold.
bond.fear: Since you ask: {dream}. It happened once. It will not happen again. Not here.
bond.hobby: I like {dream}. Yes. Me. Do not look at me like that.
bond.promise: Good. I believe you. I do not believe many people.
bond.broken: You gave your word. Men have died waiting for a man who gave his word.
bond.level_up: You can knock on my door at any hour. I am awake anyway.
bond.rare: {Goods}. I carried it for a long time. It should go out there again. With you.
how.well: a: Did you sleep, Garrick? / b: Four hours. / a: That is not much! / b: That is two more than last week. ~heart || a: The dog barked last night. / b: At me. We talked about it. ~laugh
how.low: a: You were up on the wall all night. / b: Yes. / a: Was something there? / b: ...No. Not this time. ~dots
conquest.yes: Yes. This war ends when we say so. I like that. | Sit. Show me your line.
conquest.won: You left your side open. Never leave your side open.
conquest.lost: Good. You kept your men together. That is what counts.
conquest.t_setup: Shields in front. Always. | Nobody stands alone. Nobody stays behind.
self.tavern_self: Back to the wall. Eyes on the door. Good. | Two windows. One door. Eleven people.
self.home_self: Boots here. Sword here. Good. | Quiet night. Let it stay one.
self.meal_self: Hot soup. The war is over, Garrick. Eat slowly.
self.stroll_self: North gate, closed. | That shadow was not there yesterday. ...A barrel. Good.
self.greet_morning: {1}. You slept well. I heard you.
self.greet_day: {1}. All quiet.
self.greet_dusk: Close your windows, {1}.
self.greet_night: Halt! ...Good evening, {1}. Go home.
self.player: Back in one piece. Good. | Hunter. Shield up. | Clean your blade before supper.
self.player_dusk: Last one in. I close the gate now.
self.answer: {1}. | All well, {1}.
self.work: Again. Shield up. Again. | Too slow, old man. | Feet. Always the feet. | For the ones at the bridge.
""",
"edith": """
# 34. Woman. Elegant, artistic, caring. Sees every loose thread and every sad face. Warm clothes before the first snow. Likes the tavern and a good story.
talk.greet: Good day! Stand still. You have a thread, just there. ...Better. | Hello, dear. Oh, those poor sleeves. | Welcome! Do not step on the green one. It is still wet.
talk.greet_friend: There you are! Turn round. Yes. You look tired, but you look well. | My dear! I was just thinking of you. Blue. You need something blue. | Come in, come in. I kept the warm corner for you.
talk.greet_cold: Good day. Please do not touch the cloth. | Yes? I am counting stitches.
talk.greet_hostile: I sew for everybody. For you I sew more slowly.
talk.greet_night: So late, and without a cloak! What am I going to do with you?
talk.greet_wet: You are soaked! Take that off, take this. No, do not argue with me.
talk.greet_ready: You have {item}! Oh, let me touch it. | Is that {item}? I know already what it will become!
talk.else: And what else, dear? | Go on. I can sew and listen.
talk.later: Of course. Later. I will still be here, with a needle in my mouth.
talk.remind: {Goods}, dear. {Left} more. | Only {left} left to find. You are doing very well.
talk.gift: Is this for me? You kind person. Wait, I must put the needle down first.
talk.about_done: That is my whole story. It has a few holes. I sewed most of them. | You know all my secrets now. Wear them well.
talk.about_cold: I make clothes. They keep people warm. That is enough for one life, I think.
talk.news_none: Nobody tore anything today. It is almost sad. | No news, but Hob has lost another belt. That is not news.
talk.bye: Keep warm, dear. | Goodbye! Mind your sleeves out there. | Come back before that hole gets bigger.
talk.bye_cold: Good day.
hunter.stranger: I am Edith. I made half of what you see in the street. The better half. | You have good shoulders. It is a pity about that shirt.
hunter.liked: Everybody shows me a coat. Nobody sees that they show me their week, too. A lost belt, a wet hem, a hole from biting. | Godric came for new gloves. He said the old ones were too soft. He had sewn a flower on them himself! | I like people who sit at the edge of the room. They have the best faces.
hunter.loved: I sewed a small star into your cloak. On the inside. Nobody can see it. You know it is there, that is enough. | You carry your left arm lower today. Did you fall? You can tell me. | Even a warrior deserves something comfortable to wear. You most of all.
hunter.disliked: You wiped your blade on my curtain. On my curtain!
hunter.slew: {Goods}! And your cloak is still whole? Now I am proud of us both.
hunter.boss: You killed {goods}! And you came home with only four holes! Sit down, I will count again.
hunter.fell: I sewed all night when they brought you in. Not for you. Only to keep my hands still.
hunter.kind: I am still so happy about {item}. I showed it to everybody. Twice.
hunter.struck: You hit me. I made that sleeve you hit me with.
hunter.hungry: I worked right through supper. Again. The dress looks wonderful, and I feel terrible.
hunter.poor: I gave two coats away. A family on the road was cold. So, no coins. But nobody is cold.
hunter.tired: My eyes see double. Two needles! And I need only one.
hunter.low: I made a little dress today. Nobody ordered it. Sometimes my hands remember things.
hunter.idle: No wool, no thread. I have sewn my own apron three times.
hunter.dream: {Dream}! Can you see it? {Left} coins more, and I can touch it!
hunter.friend: {W} wore my first bad shirt for a whole year and said nothing. That is love, dear.
hunter.rival: {W} washed wool in HOT water. I had to sit down.
hunter.plan: I will be in the tavern with {w} tonight! Come too. Wear the good shirt.
hunter.wish: I am looking for {goods}. {Pay} coins, and my thanks. Only the pretty ones, if you can choose.
hunter.thanks: Oh, that is just right! {Pay} coins, dear, and you may choose a colour.
hunter.present: This is for you. {Goods}. I saw you shiver last week. No, no money.
hunter.approach: Wait, dear! One moment. That strap will break tomorrow. | Hunter! Come here, turn round, lift your arm. ...Good, thank you.
hunter.night: Go to bed. No, first take this blanket. Then go to bed.
season.spring: Green everywhere! I tried to make that green all winter. | Everybody wants light clothes now. And tomorrow it will snow again, you will see.
season.summer: I dry my wool on the fence. A goat ate a sleeve. A good sleeve! | Linen, linen, linen. And everybody still complains.
season.autumn: I start the winter coats now. When the snow comes it is too late. | Red, gold, brown. I look at the trees and I am so jealous.
season.winter: Is anybody cold? Tell me. I have four cloaks ready and nobody asks! | The fire, the needle, the snow outside. I would not change with a queen.
season.long_dusk: I sew white bands on all the sleeves. So we can see each other in the dark. | It is too dark for fine work. So I make thick things. Thick and warm and ugly. I am almost proud.
alone.hungry: Just this one row. ...That is what I said at noon.
alone.tired: In, out, in, ouch.
alone.dream: Only {left} more coins. Oh, I have dreamed of the colour already.
alone.sale: {Pay} coins for {goods}. It walked out of the door, and it looked good from behind.
alone.tiff: I was sharp with {w}. A needle should be sharp. I should not.
bond.loved: {Goods}! Oh. Oh, feel that. No, you cannot, you have gloves on. Oh! | Do you know what this is? Queens have asked for less!
bond.liked: How lovely! I can make something of that. I can make TWO somethings! | {Goods}! You have a good eye, dear.
bond.neutral: How kind of you! I will find a use for it. I always do.
bond.disliked: {Item}. It is... very sticky, dear. Thank you.
bond.hated: Not near the cloth! Please! Out, out, out!
bond.food: {Item}! Sit, we share it. Mind the green wool.
bond.fear: What am I afraid of? {Dream}. I make many blankets. Now you know why.
bond.hobby: I love {dream}. Oh, the things you see when you only sit and look!
bond.promise: Lovely! I will tie a thread round my finger, and you tie one round yours.
bond.broken: You did not come. I untied the thread again. It is all right.
bond.level_up: I made a new page in my book with your name on it. Arms, legs, neck. That means you are one of us.
bond.rare: {Goods}. The best I ever made. Do not say it is too good for you. I decide that.
how.well: a: How are you, Edith? / b: Lift your arm. / a: What? / b: I knew it. A hole! Now I am very well! ~laugh || a: Is that a new dress? / b: It is an old dress with new friends. ~heart
how.tired: a: You sew with closed eyes, Edith! / b: And? Is it straight? / a: ...Yes! / b: Then let me sleep. ~laugh
conquest.yes: Oh, yes! May I dress them first? No? Then we play. | I would love to! Your little men look cold.
conquest.won: I pulled one thread, and your whole army came apart!
conquest.lost: Oh! Well, they looked wonderful to the end.
conquest.t_setup: The green one next to the red one. No, that looks awful. There! | Strong ones outside, soft ones inside. Like a good coat.
self.tavern_self: Look at that sleeve. No. I am not working. ...Look at that sleeve. | What a face! I must remember that face.
self.home_self: Just one more row. | Quiet. Only the needle and me.
self.meal_self: Not on the apron. Not on the apron. ...On the apron.
self.stroll_self: That red! Where did that flower get that red? | Everybody is wearing something of mine. How nice.
self.greet_morning: Good morning, {1}! Did the blanket help?
self.greet_day: Hello, {1}! That colour is good on you!
self.greet_dusk: {1}, put on a cloak!
self.player: There he is! And what have you torn today? | Stand still! ...A leaf. Go on. | You look well, dear!
self.player_dusk: Come to the fire, dear, you are cold!
self.answer: Hello, dear {1}! | {1}! Lovely day!
self.work: Over, under, over, under. | You will be a sleeve. Yes, you will. | Oh, that is beautiful. Who made that? Me! | Where is my needle? ...In my mouth.
""",
"oswin": """
# 28. The free spirit. Always moving, always smiling, straw in his hair. Horses first, people second. Wants to see what is behind the last hill. Left home at fifteen.
talk.greet: Hello, hello! Mind the back end of that one. | Good day! You smell of forest. I like it. | Hey! Do you have an apple? No? She will be sad. ME too.
talk.greet_friend: You! Finally! I have to show you something. It has four legs! | My friend! Shall we ride? Say yes. Say yes! | There you are! Your horse asked about you. I said you are fine.
talk.greet_cold: Hm? Oh. Good day. Quietly, please, you scare them. | Yes? Say it from over there.
talk.greet_hostile: The horses do not like you. I agree with them.
talk.greet_night: You cannot sleep either? The stars are good for that. And hay.
talk.greet_wet: Ha! You look like a horse after the river! A happy one!
talk.greet_ready: You have {item}! I can see it in your bag! So can she, look at her ears!
talk.else: What else? Quick, I cannot stand still! | And? And?
talk.later: Later, tomorrow, next year! The road does not run away. I hope!
talk.remind: {Goods}! {Left} more! | {Left} still to go. You are fast. It is nothing for you!
talk.gift: For me? Not for the horse? For ME?
talk.about_done: That is all! The rest has not happened yet! | You know everything up to today. Come back in ten years!
talk.about_cold: I look after horses. Ask them about me.
talk.news_none: Nothing! Nobody came, nobody went! How do you people live like this? | No news. I even asked the donkey man on the road. He had no news either.
talk.bye: Ride well! | Off you go! Look at everything for me! | Bye! If you see the sea, tell me all of it!
talk.bye_cold: Bye, then.
hunter.stranger: Oswin! I have the stable. Well, the horses have the stable. I may sleep near it. | You have been out there? Behind the big hill? What is there? Tell me!
hunter.liked: A horse knows your heart before you do. Yours likes you. So you are all right. | A man on the road told me about a land where it never rains. They ride animals with a hill on the back! I believe him. | I took your horse out this morning. She ran like the wind was late.
hunter.loved: One day I will go. And you come with me. We take two horses and no map! | I never stay anywhere. Two years, that is my longest. I have been here for three now. That is you, partly. | The world is much bigger when you have a good horse under you. And a good friend next to you.
hunter.disliked: You came home on a horse with foam on her mouth. Never do that again. Walk her. Always walk her.
hunter.slew: {Goods}? You? And did it chase you? Did you run? How FAST?
hunter.boss: You killed {goods}?! Wait, wait. From the beginning! No, I will get the horse, she wants to hear it too!
hunter.fell: I rode out to look for you. At night. In the rain. Do not do that again. Well, I liked the riding.
hunter.kind: I still have {item}! It hangs over the stable door. They all look at it.
hunter.struck: Ow! A horse kicked me once. That was nicer. She was sorry.
hunter.hungry: I ate the horse's carrot. She saw it. We do not talk now.
hunter.poor: I had coins. Then a man had a saddle. It was a very good saddle!
hunter.tired: We rode to the old stones and back! Before breakfast! My legs are still there, I think.
hunter.low: I looked at the hill for a long time today. My mother lives behind that hill. And behind three more.
hunter.idle: No feed left. They look at me. Do you know how a hungry horse looks at you?
hunter.dream: {Dream}! {Left} more coins! I have told everybody already. Twice!
hunter.friend: {W} let me talk for the whole evening. {Whe} only said hm. It was wonderful.
hunter.rival: {W} says horses are only cows for running. I had to leave the room!
hunter.plan: Tavern tonight, with {w}! And then maybe a ride under the moon! We will see!
hunter.wish: I need {goods}! {Pay} coins! I would go myself, but they cry when I leave.
hunter.thanks: Ha! You did it! {Pay} coins, and she gives you a kiss. The horse, I mean.
hunter.present: Here! {Goods}! I found it on the road. The road gives, you know?
hunter.approach: Hey! Hey, hunter! Wait for me! | Do you have a minute? Do you have ten? Do you have a horse?
hunter.night: Look at the stars! They are the same everywhere. Is that not great?
season.spring: Grass! Fresh grass! You should see them dance! | The roads are dry again. I can feel it in my feet. They want to go!
season.summer: We swam in the river, all of us! I was the slowest swimmer. | It is light so late! We can ride to the end of the world and be home for supper. Nearly.
season.autumn: The geese fly south again. They never take me with them. | Their winter hair is coming. Mine too, look! A beard! ...Nearly.
season.winter: I sleep in the hay between two horses. The warmest bed in town! | Snow! Have you ever ridden in fresh snow? It is like flying, only colder!
season.long_dusk: They will not go out. Not one. A horse is never wrong about such things. | I sing to them now. They shake less. So do I.
alone.hungry: That oat looks good. No. That is hers.
alone.tired: I will only sit for a second. ...Good night.
alone.dream: Only {left} more! And then: whoosh!
alone.tiff: Why did I say that to {w}? The horse would never say that.
bond.loved: {Goods}! Are you serious? You are! You are SERIOUS! | This comes from so far away! Smell it! It smells of far away!
bond.liked: Ha! Good one! Thank you! | {Goods}! I like it, she likes it, we all like it!
bond.neutral: Oh! Thanks! What does it do?
bond.disliked: {Item}? Hm. She will not eat it. I tried. Thank you, though!
bond.hated: Whoa, no, no! They smell the wolf on that! Look at their eyes!
bond.food: {Item}! I ate that on the road the first night I was free! Best supper of my life!
bond.fear: Me? Afraid? ...{Dream}. That is why I leave before it happens.
bond.hobby: I love {dream}! Come with me one day!
bond.promise: Yes! I knew it! I told her you would say yes!
bond.broken: You did not come. It is fine. People ride on. I know that better than anybody.
bond.level_up: I will teach you to call her without a sound. I never showed anybody that.
bond.rare: {Goods}! I carried it through four countries! It is yours. It wants to travel, not to lie in my box.
how.well: a: Why are you so happy, Oswin? / b: She sneezed on me! / a: That is why? / b: It means she likes me! ~laugh || a: There is hay in your hair. / b: There is hair in my hay, too! ~laugh
how.low: a: You look at the road again. / b: Only looking. / a: You would miss us. / b: ...I know. That is new. ~heart
conquest.yes: Yes! Fast! Let me play the riders! | A game! Good! I always go left. Oh. I should not have told you that.
conquest.won: Ha! Did you see them RUN?
conquest.lost: Oh well! It was a good ride!
conquest.t_setup: Horses first! Everything else walks behind! | Fast, faster, there!
self.tavern_self: ...and THEN it started to rain fish! I swear it! | Has anybody here seen the sea? Anybody?
self.home_self: This room has walls. Four of them. Hm. | One day I need a bigger window. Or a road.
self.meal_self: Half for me, half for my pocket. She likes bread.
self.stroll_self: Where does this street go? Oh. To the end. | Hello, moon!
self.greet_morning: {1}! What a morning! Smell it!
self.greet_day: Hey, {1}! Want to see a trick?
self.greet_dusk: Good evening, {1}! Look at that sky!
self.player: Hunter! Your horse says hello! | Where were you? Tell me everything! | Ha! Look at those boots! You were FAR away!
self.player_dusk: You are late! So something good happened!
self.answer: Hey, {1}! | {1}! Good to see you!
self.work: There, there. Who is the prettiest? | Foot up. Thank you, my lady. | Stop eating my shirt! | One day, you and me, all the way to the sea.
""",
"isolde": """
# 38. Woman. Refined, clever, exact. A silver streak in black hair. Loves stones more than company. Sure that some stones do things. Lights up when a monster has left something rare.
talk.greet: Good day. Please do not breathe on that one. | Good day. Come into the light. What do you carry? | Ah. A visitor. Wipe your feet, please.
talk.greet_friend: You. Good. I have something to show you. Close the door. | I hoped it was you. Everybody else only asks what it costs. | Come in. Sit. Look at this, and do not say anything for a moment.
talk.greet_cold: Yes? | I am in the middle of something small. Be brief.
talk.greet_hostile: I know the worth of things. Good day.
talk.greet_night: You are awake too. Good stones are best seen by one candle.
talk.greet_wet: Stay there. On the mat. Water and gold do not mind each other. Water and my books do.
talk.greet_ready: You have {item}. I saw how you hold the bag. Show me. Slowly. | {Item}. At last. Put it here, on the cloth.
talk.else: Was there something else? | Go on. I am listening with one ear.
talk.later: As you wish. A stone can wait. It has practice.
talk.remind: {Goods}. {Left} are still missing. | {Left} more. I counted.
talk.gift: For me? Let me get my glass.
talk.about_done: You have heard it all now. It was less than you thought. | That is the whole stone. No hidden side.
talk.about_cold: I work with small things. They ask fewer questions than you.
talk.news_none: Nothing rare today. | People had news. I did not listen. Was it important?
talk.bye: Bring me something I have never seen. | Goodbye. Look down now and then. The best things lie on the ground. | Be careful. You are not common either.
talk.bye_cold: Good day.
hunter.stranger: Isolde. I set stones. Not for everybody. | You walk through half the forest and see only what bites. Do you ever look at the ground?
hunter.liked: Beauty is common. True rarity is something else entirely. | People say a toadstone grows in the head of a toad. I have looked. It does not. But it works. | A moonstone is colder at night. I measured it. Aldous did not believe me. Then he touched it.
hunter.loved: I do not show people my book. Here. That page is yours. Everything you ever brought me. | When you are out there I look at the garnet. It is silly. If it stays red, you are alive. It is always red. It is a garnet. I look anyway. | I made one ring too small on purpose, so that you would have to come back.
hunter.disliked: You called it a pretty pebble. I have not forgotten.
hunter.slew: {Goods}? Did it leave anything? A tooth? An eye? Think, please.
hunter.boss: You killed {goods}. What was in it? There is ALWAYS something in it. Sit. Tell me. Do you want wine? Sit!
hunter.fell: I put a stone under your pillow while you slept. Do not ask. You woke up, did you not?
hunter.kind: {Item}. I have looked at it every evening. I still find new things in it.
hunter.struck: You raised your hand to me. I work with my hands. I know what a hand is worth. Yours just lost some.
hunter.hungry: I forgot about food. Stones do that to me.
hunter.poor: Gold on the table, and none of it mine. That is the joke of my trade.
hunter.tired: I cut one stone for eleven hours. Then I saw the line in it. Then I started again.
hunter.low: I broke a good one today. It made a very small sound.
hunter.idle: No stones, no silver. I have cleaned my glass until it became smaller.
hunter.dream: I am saving for {dream}. {Left} coins. I dream of it in detail.
hunter.friend: {W} knows when to be silent. That is rarer than a garnet.
hunter.rival: {W} bit into a pearl to see if it was real. It WAS.
hunter.plan: I will go to the tavern with {w}. Yes, I. For one hour.
hunter.wish: I am looking for {goods}. I pay {pay} coins. If it is damaged, bring it all the same.
hunter.thanks: Exactly what I wanted. {Pay} coins. You have a careful hand.
hunter.present: Take this. {Goods}. It suits you. I do not say that to be kind.
hunter.approach: You. One moment. What is that on your boot? ...No. Only mud. What a pity. | Hunter. I have a question about teeth.
hunter.night: Quiet hours are the best hours. Come in, if you can be quiet.
season.spring: The rivers bring new stones down in spring. Look at the banks. For me. | Everybody looks at flowers. In a week they are gone. I do not see the point.
season.summer: At noon the light is white. Then you can see every lie in a stone. | It is loud outside. Bees. Hob.
season.autumn: Amber weather. The whole forest looks like the inside of an amber. | I buy lamp oil now. The long evenings are mine.
season.winter: Look at the frost on the window. No two are the same. And nobody made them. It annoys me. | Snow makes everything quiet. I get so much done.
season.long_dusk: The moonstones glow. By themselves. I should be afraid. I am taking notes. | There is a stone in the heart of those things. I would give a finger to see it. A small one.
alone.hungry: There was bread here. Yesterday? Last week?
alone.tired: My eyes. One more look. Only one.
alone.dream: {Left}. Then it is mine.
alone.sale: {Pay} coins. For {goods}. They did not even see the flaw. I told them. They did not mind.
alone.tiff: I was cold to {w}. I am always cold to people when I am unsure. How tiresome.
bond.loved: {Goods}. Do not move. Do not speak. ...Oh, you are beautiful. The stone, I mean. | Where did you find this? No, do not tell me. I would go there and never come back.
bond.liked: Good colour. Good weight. Thank you. I mean it. | {Goods}. You are learning to look.
bond.neutral: That is common. But the thought is not. Thank you.
bond.disliked: {Item}. I see. Put it... outside, perhaps.
bond.hated: Take that slime off my table. It is on the silk. It is ON THE SILK.
bond.food: {Item}. You noticed that I do not eat. How exact of you.
bond.fear: You ask me what I fear. {Dream}. My hands are all I have.
bond.hobby: In the evening I enjoy {dream}. Alone. Usually.
bond.promise: Good. I will write it down. I write everything down.
bond.broken: You did not come. I wrote that down, too.
bond.level_up: I gave you a drawer. It has your name on it. Nobody else has a drawer.
bond.rare: {Goods}. I never sell this one. I am not selling it now, either. Take it.
how.well: a: You are smiling, Isolde! / b: No. / a: You are! / b: ...It is a very good garnet. ~laugh || a: What does this one cost? / b: More than your house. / a: It is so small! / b: So is your house. ~laugh
how.tired: a: Have you slept at all? / b: What day is it? / a: Friday. / b: Then no. ~dots
conquest.yes: Yes. Quietly, please. | A game of pure thinking. Finally.
conquest.won: There was a flaw in your left side. I saw it at once.
conquest.lost: Interesting. I did not see that. Show me again.
conquest.t_setup: One rare one is worth ten common ones. | Everything has its exact place. There.
self.tavern_self: So loud. And yet I came. | That cup is real silver. Does Bart know?
self.home_self: Now the good candle. | Page two hundred. Teeth, unknown.
self.meal_self: Bread. It is quite good. Why do I always forget?
self.stroll_self: A white one. Quartz. Quartz. Quartz. ...Mud. | The moon has a good cut tonight.
self.greet_morning: Good morning, {1}. Not so loud.
self.greet_day: {1}. Good day.
self.greet_dusk: Good evening, {1}. The light is lovely now.
self.player: Hunter. Your pockets, please. | You have something. I can tell. | Did it have an eye? What colour?
self.player_dusk: Back at last. What did you find?
self.answer: {1}. | Yes, good day, {1}.
self.work: Closer. Closer. Do not breathe. | Who hid you in there, little one? | One wrong tap, and forty years are gone. | Turn. There. Now you have fire.
""",
"lucan": """
# 26. The bard. Charming, funny, dramatic. Makes a legend out of a lost shoe. Sings about the hunter and gets half of it wrong. Collects old tales of the dark. Never admits he is lonely.
talk.greet: The hunter! In my own street! Wait, let me find a rhyme. | Good day, good day! Do something brave, quickly, I have ink! | Ah! A face like yours needs a song. A sad one. No! A great one!
talk.greet_friend: My hero! My friend! My best customer who never pays! | You are here! I have a new verse! You are taller in it! | At last! Sit, breathe, and tell me everything that tried to eat you!
talk.greet_cold: Oh. You. I have a verse about you. It is short. | Good day. No songs today.
talk.greet_hostile: You are in my new song, you know. You are not the hero.
talk.greet_night: The moon, the silence, and you! It is almost too good! | Shh! I am listening to the dark. It has a terrible sense of time.
talk.greet_wet: The hero rose out of the water! ...You fell in, right? I will not write that. I will write that.
talk.greet_ready: Is that {item}? It IS! There will be a verse for this! Two verses!
talk.else: Go on! I live for this! | And then? What happened then?
talk.later: Later! The best part always comes later!
talk.remind: {Goods}! {Left} more! Like in the old tales, only with less singing! | {Left} to go! The hero must not give up now!
talk.gift: A gift? For a poor singer? I may cry. I cry very well.
talk.about_done: That was my life! In the next telling there will be a dragon! | You know me by heart now. That makes one of us.
talk.about_cold: I sing. You listen. That is the whole arrangement.
talk.news_none: No news! None! I will have to make some up! | Quiet as a stone! Even Bart had nothing, and Bart ALWAYS has something!
talk.bye: Go! Do something foolish! I need a third verse! | Farewell! Every legend begins with somebody foolish enough to try! | Come back alive! The sad songs do not pay!
talk.bye_cold: Farewell, I suppose.
hunter.stranger: Lucan! Singer, player, teller of tales! You have never heard of me? You will say later that you had! | You are the hunter? THE hunter? I thought you would be bigger. Never mind, I can fix that.
hunter.liked: I sang about your wolf last night. In my song it was the size of a barn. You are welcome! | There is an old tale about the Long Dusk. The oldest one. In it, the sun is not gone. It is hiding. From what? They do not say! | Rowan told me about a boar in nine words. I made forty verses of it!
hunter.loved: Everybody laughs when I come in. Nobody asks how I am. You ask. | I have one true song. I never sing it. Tonight I will sing it for you. Quietly. | In a hundred years nobody will know who the king was. But they will sing about you. I will make sure of that.
hunter.disliked: You left in the middle of my song. In the MIDDLE!
hunter.slew: {Goods}! I have it already! "He raised his blade, and..." What rhymes with claws?
hunter.boss: You killed {goods}! YOU! Give me a moment. Give me a chair! This will be the song of my life! Ask me to play it!
hunter.fell: You fell! I have a very sad song ready. Please never let me sing it.
hunter.kind: {Item}! It is in a song now. The song is better because of it.
hunter.struck: He hit the bard! With his hand! In the street! ...That is a good first line, actually.
hunter.hungry: They paid me in clapping. I tried to eat it.
hunter.poor: Fame, yes! Coins, no! It is always one or the other. Mostly no.
hunter.tired: I sang until the candles went out. Then I sang in the dark. Nobody had asked me to.
hunter.low: I played today and nobody was there. It was a good one, too.
hunter.idle: No paper, no ink. I have eleven verses in my head, and they fight.
hunter.dream: {Dream}! {Left} coins! Every coin in my hat has its own little sound!
hunter.friend: {W} claps in the wrong place. Every time. I would not want it any other way.
hunter.rival: {W} said my song was too long. It has only sixty verses!
hunter.plan: Tonight! The tavern! {W} and me! There will be singing, there will be crying, there will be soup!
hunter.wish: I need {goods}! For my art! {Pay} coins! That is all my coins!
hunter.thanks: You wonderful person! {Pay} coins! And you are in the second verse!
hunter.present: For you! {Goods}! A lady threw it at me. I think she liked me.
hunter.approach: Hunter! One question! Was the monster more grey or more silver? It is important! | Stop! Stay like that! With the wind! ...Oh, it is gone.
hunter.night: Walk home slowly. A night like this wants to be remembered.
season.spring: Birds! Everywhere! And not one of them can hold a tune! | Love is in the air! Mud too! Mostly mud!
season.summer: Warm nights, open windows! The whole town hears me! They ask me to stop! They do not mean it! | I sang on the square until sunrise. Two people and a goat stayed.
season.autumn: Leaves fall, old men sigh. This is the best season for songs. | Harvest songs! They are all about cabbage, but with feeling!
season.winter: Now they cannot leave! The snow keeps them in! I can sing ALL of it! | Come to the fire. I know a tale for every log.
season.long_dusk: The old tales were true. I am a little bit happy and very much afraid. | I sing louder now. Tam asked me to. He says it does not like music. | "When the last light sleeps, wake a smaller one." That is the oldest line I know. Remember it.
alone.hungry: O bread, O bread, where did you go? ...Sad. Good. Write that down.
alone.tired: My fingers hurt. That means it was a good evening.
alone.dream: {Left} coins! Sing louder, Lucan!
alone.sale: {Pay} coins for {goods}! Somebody can read!
alone.tiff: I made a rude rhyme about {w}. It was very good. That is the problem.
bond.loved: {Goods}! I have no words! ME! Write that down, somebody! | Oh. Oh, that is... Wait. I need a moment. No, this is not acting.
bond.liked: Ha! Splendid! That is worth a verse! | {Goods}! Thank you, thank you, you are too kind, do go on!
bond.neutral: How... useful! I will think of a rhyme for it.
bond.disliked: {Item}. Every hero makes one mistake. This was yours. Thank you!
bond.hated: Aah! Take it away! Not the face! Not the HANDS!
bond.food: {Item}! My voice loves you! I love you! Let me eat!
bond.fear: A joke, quickly, a joke... No. {Dream}. There. Now I said it.
bond.hobby: {Dream}! You should try it! It costs nothing, and people look at you!
bond.promise: He gave his word! I heard it! It will be in the song!
bond.broken: You did not come. I told them you would. I had an intro ready.
bond.level_up: I have written your name on my lute. On the inside, where the sound comes from.
bond.rare: {Goods}. I sang my first song with this. Take it. I have you to sing about now.
how.well: a: You are in a good mood, Lucan. / b: A lady smiled at me! / a: She smiled at the soup. / b: ...It was still a smile! ~sweat || a: Is that song about me? / b: No! / a: It has my name in it. / b: Many men are called that! ~laugh
how.low: a: You are quiet today, Lucan. / b: Am I? / a: You have not sung once. / b: ...You noticed. Thank you. ~heart
conquest.yes: Yes! And I tell the story while we play! | A battle! Finally! Wait, I need a heroic name.
conquest.won: And the bard won the day! Nobody will believe it! I will sing it anyway!
conquest.lost: A tragic end! The best kind! Oh, you wrote a wonderful last verse!
conquest.t_setup: You, my brave one, stand here. You will not come home. | Hush, everybody. It begins.
self.tavern_self: Who wants the one about the goat? EVERYBODY wants the one about the goat! | They laughed! Did you hear? They laughed!
self.home_self: Sword, word, bird... third! | It is so quiet here. Too quiet. La la la.
self.meal_self: A feast! Well. A soup. But what a soup!
self.stroll_self: "The street lay silent..." Good evening! "...and then it did not." | Every window has a story. I can hear some of them.
self.greet_morning: {1}! I dreamed you were a king!
self.greet_day: {1}! You are in the new one!
self.greet_dusk: {1}! Come tonight! I am very good tonight!
self.player: He is back! The hero is BACK! | Hunter! How big was it? Bigger? | Make way for the legend! And his muddy boots!
self.player_dusk: Out of the darkness he came... and he wanted soup!
self.answer: {1}! My favourite audience! | Good day, dear {1}!
self.work: What rhymes with boar? Door. Floor. ...Snore! | Terrible. Terrible. ...Brilliant! | "And the hunter laughed." No. "Roared." No. "Sneezed!" | Forty-one verses. We are nearly halfway.
""",
"barnaby": """
# 30. The gate watchman. The laziest man in town, warm, clever about not working, never angry. Speaks slowly, stops to yawn. He once stayed awake nine nights to guard the last cart, and he has been tired since. He fears that one day somebody will call, and he will not wake.
talk.greet: Mm? Oh. Hello. Were you there long? | Good day. Sit down. Standing makes me tired. | Halt. Who goes... ah, you. Go on, go on.
talk.greet_friend: You! Good. I wanted to wake up anyway. | My friend. Come, there is room on this side of the wall. The warm side. | Oh, it is you. For you I open both eyes.
talk.greet_cold: Mm. Can this wait? | I am working. This is what it looks like.
talk.greet_hostile: I am asleep. | You are standing in my sun.
talk.greet_night: Why are you awake? You do not have to be. It is allowed to sleep. | Shh. The whole town is asleep. It is my favourite sound.
talk.greet_wet: You are wet. That is what happens when you go places. | You swam? On purpose?
talk.woken: Zzz... I was not asleep! I was looking inwards. | Mm? What? Is it soup? ...Oh. You. | Halt! Who... oh. Did you have to? It was such a good dream. | Five more minutes. ...No? All right. One eye.
talk.greet_ready: Is that {item}? And you carried it all the way here? I get tired just from looking.
talk.else: Is there more? | Mm. Go on. I listen with my eyes closed.
talk.later: Later. Now that is a good word. | Later is fine. Later is always fine.
talk.remind: {Goods}. {Left} more. No hurry. Really. No hurry at all. | Still {left}. I would get them myself, but... you see.
talk.gift: For me? Do I have to stand up? | A gift? Put it here, next to my hand. Thank you.
talk.about_done: That was everything. I need to lie down now. | You know it all. It was a short life. I slept through half of it.
talk.about_cold: I watch the gate. The gate does not move. We get along.
talk.news_none: News? I was asleep. It was good. | Nothing happened. I made sure of it.
talk.bye: Goodbye. Close the gate, will you? I just sat down. | Go slowly. Everything is still there tomorrow. | Mm. Bye. ...Zzz.
talk.bye_cold: Mm.
hunter.stranger: Barnaby. I watch the gates. Garrick watches me. | You are new. Or I was asleep when you came. One of the two.
hunter.liked: Do you know which wall gets the sun first? The west one, inside, by the third post. I tested all of them. | I tied a string from the gate to my toe. If somebody opens it, I wake up. Garrick calls that lazy. I call it clever. | You run a lot. I saw you today. Twice. I had to sit down.
hunter.loved: People laugh at me, and I laugh too. But the string is always on my toe. Every night. I check it three times. | When you are out there I sleep on the side that looks at the road. | I kept some of my bread for you. All right, half. All right, the smaller half.
hunter.disliked: You slammed the gate. I had just found the right position.
hunter.slew: {Goods}? All of them? In one day? I washed a cup today.
hunter.boss: You beat {goods}. Now everybody can sleep. Thank you. I mean it. I will start.
hunter.fell: They told me you fell. I did not sleep. ME. Do not do that again.
hunter.kind: {Item}. I sleep next to it now.
hunter.struck: Ow. What was that for? I was not even doing anything. I never do.
hunter.hungry: I am hungry. But the tavern is all the way over there.
hunter.poor: No coins this week. It turns out they want you to work for them.
hunter.tired: I had a hard day. I walked to the well. And back.
hunter.low: I could not sleep. Three nights. Something is not right.
hunter.idle: There is nothing for me to do. Finally.
hunter.dream: I am saving for {dream}. {Left} coins. It will take a while. That is all right.
hunter.friend: {W} brought me soup, so I did not have to get up. That is a true friend.
hunter.rival: {W} says I am lazy. {W} said it very loudly. I nearly woke up.
hunter.plan: Tonight {W} wants to go to the tavern. It is a long way. Forty steps. I may do it.
hunter.wish: Could you bring me {goods}? I pay {pay} coins. And I do not have to walk. That is the best part.
hunter.thanks: Oh, soft hands and good legs. {Pay} coins. They are in my left pocket. You must reach in yourself.
hunter.present: Here, {goods}. I found it. I was lying on it.
hunter.approach: Do not get used to this. I stood up only for you.
hunter.night: Go home. Sleep. It is the one thing I know a lot about.
season.spring: Everything grows. Without any help from me. Wonderful. | The grass is soft again. I have tested it.
season.summer: Too hot to work. Too hot to stand. Just right for lying down. | The shade moves, so I have to move too. Three times a day! It never ends.
season.autumn: Leaves fall down and stay there. They understand life. | They need help with the harvest. I hid behind the barn. It was very nice behind the barn.
season.winter: Bears sleep all winter, and nobody shouts at a bear. | My bed and I have decided to stay together until spring.
season.long_dusk: I do not sleep much now. Do not tell anybody. | It is always night, and I am always awake. That is not a good joke.
alone.hungry: Bread. Come here, bread. ...No? Fine.
alone.tired: Today was long. It had a morning AND an afternoon.
alone.dream: {Left} coins. Goose feathers. Mmm.
alone.sale: {Pay} coins for {goods}. That was nearly work.
alone.tiff: {w} shouted at me. It was very loud for that time of day.
bond.loved: Ohhh. {Goods}. So soft. I am never getting up again. | For me? Now I am awake. Look. Both eyes.
bond.liked: Oh, nice. Thank you. Very kind. | Mm. Good. That goes under my head.
bond.neutral: Thank you. I will look at it later. Lying down.
bond.disliked: {Item}. That looks like work.
bond.hated: No. No, no. That is a tool. People will see me with it. They will ask me to help.
bond.food: {Item}! And I did not have to stand up! You are the best of all people.
bond.fear: You want to know what I am afraid of? ...{Dream}. That is why there is a string.
bond.hobby: I like {dream}. It costs nothing, and you can do it lying down.
bond.promise: You will do it? And I just wait? We are a good team.
bond.broken: You forgot. It happens. I forgot to wake up once. ...It still hurts a bit.
bond.level_up: I tied a second string. It goes to your house. If you call, I come. I run, even.
bond.rare: Take this, {goods}. I guarded it for nine nights once. I was awake for all of them. Now you know why I am tired.
how.well: a: You look well today, Barnaby. / b: I slept nine hours! / a: At night? / b: Also at night. ~laugh || a: Are you AWAKE? / b: Only by accident. ~laugh
how.low: a: You are standing up. What is wrong? / b: I cannot sleep. / a: Oh. That IS bad. / b: Sit with me a while. ~heart
conquest.yes: A game you play sitting down? Yes. | Good. My little men do the running.
conquest.won: I won? I closed my eyes for a moment. Good men.
conquest.lost: Mm. You win. It was a nice sit.
conquest.t_setup: You stand there. You lean on him. Good. | Everybody comfortable?
self.tavern_self: This bench. This is a good bench. | Wake me when the soup comes.
self.home_self: Hello, bed. I missed you too. | Upper bunk. So many steps. Two.
self.meal_self: I chew slowly. It is not a race. | Soup is good. You do not have to bite it.
self.stroll_self: Why am I walking? Who said that? | Is there a bench? There was a bench here.
self.greet_morning: Is it morning ALREADY, {1}?
self.greet_day: Mm. {1}. Hello.
self.greet_dusk: Good night, {1}. ...Not yet? Pity.
self.player: You are running again. Why? | Halt. Or do not halt. You choose.
self.player_dusk: Back already? I kept the gate shut. And my eyes.
self.answer: Mm, {1}. | Yes, yes, {1}. In a moment.
self.work: Five more minutes. | I am not asleep. I am listening. With my eyes shut. | Zzz... Halt! ...Oh. A bird. | Somebody should close that gate. Somebody else.
""",
"wilkin": """
# 50. The drunkard. Once a fine cooper. Cheerful, polite to trees, clever in flashes, never mean. He made the wheels for the seven carts, and four carts were lost: he thinks it was his fault. He sleeps wherever he falls. He laughs first at himself.
talk.greet: Hic! Good day! Both of you! | Ah, a hunter! Hold still. You are moving. ...Or is it me? | Good morning! ...Evening? Good something!
talk.greet_friend: My friend! My best friend! What was your name again? No, no, I know it. I know it! | You! Come, sit. The ground is free today. | I told a barrel about you. It was very impressed. Hic!
talk.greet_cold: Hm. I am busy. I am holding this wall. | You again. I liked you more when there were two of you.
talk.greet_hostile: Go away. Even the ground is nicer than you. | Hic. No.
talk.greet_night: Shh! Not so loud! The moon is sleeping! | You do not have a bed? Me neither! It is a big room, this one. With stars.
talk.greet_wet: You are wet! On the OUTSIDE! That is the wrong side!
talk.woken: Hm? Is it my round? | I was not sleeping. I was listening to the ground. | Where am I? ...Ah. Outside. Good, good. | Five more barrels, mother. ...Oh. You are not my mother.
talk.asleep: ...no, no, that is my cup... | ...four each... four each... | ...goodnight, moon... | ...it is round, sir, it is round... | ...one more, Bart...
talk.greet_ready: Is that {item}? For me? Do not play with an old man's heart.
talk.else: More? There is always more. That is my trouble. Hic!
talk.later: Later, yes. I will be here. Or there. Or under there. | That is fine. I will forget it, and then it is a surprise!
talk.remind: {Goods}. {Left} more. I counted twice, and it was not the same. | Still {left}! Or I see double. Then it is less!
talk.gift: A gift? For ME? What did I do? | Can I drink it? ...I am only asking!
talk.about_done: That is all there is in the barrel. You have heard it to the bottom.
talk.about_cold: Buy me a cup, and I tell you all of it. Buy me two, and I tell you less.
talk.news_none: News! Yes! Somebody told me something! It was very important! ...It is gone. | The ground was very near today. That is all.
talk.bye: Goodbye! Goodbye, both of you! | Go well! Mind the ground! It jumps! | Hic! Farewell!
talk.bye_cold: Hm. Hic.
hunter.stranger: Wilkin! Cooper! Barrels, tubs and buckets! ...Well. Once. Now mostly the inside of them. | Are you new? You look new. All your shoes are on.
hunter.liked: This is where I woke up today. Not bad. Yesterday it was the cabbages. | Knock on a barrel, and it tells you how full it is. People should have that. | I had two shoes when I came here. I think a goat has the other one. She never looks me in the eye.
hunter.loved: You always stop to talk to me. Most people step over. | I drank only water yesterday. Until noon. It was a long, long morning. | If I had a son, I would say to him: be like the hunter. And drink like the hunter's horse.
hunter.disliked: You stepped on my hand. It was my good hand. Hic.
hunter.slew: {Goods}? You hit {goods}? I cannot even hit the door!
hunter.boss: You beat {goods}! That calls for a drink! ...For once I really mean it!
hunter.fell: They said you fell. I fall every day. But you must not! That is MY job!
hunter.kind: {Item}! You gave me that. I did not sell it. I want you to know that.
hunter.struck: Ow! What did I do? ...Did I do something? I am sorry, if I did something.
hunter.hungry: When did I eat? What day is it? ...Then it was a long time ago.
hunter.poor: My purse has a hole. Under the hole is Bart.
hunter.tired: My head is a smithy today. Godric is in there. With all his hammers.
hunter.low: Some nights it is too quiet. Then I hear wheels. ...Never mind. Hic.
hunter.idle: Nothing to do, and all day to do it! Hic!
hunter.dream: I am saving for {dream}! {Left} coins to go! ...It was less yesterday. I do not understand it.
hunter.friend: {W} put a blanket over me last night. In the rain. It was a wet blanket, but still.
hunter.rival: {W} walked over me today. OVER me. Not even round.
hunter.plan: Tonight, the tavern! {W} is coming too! I asked three times, and it was yes every time!
hunter.wish: I would like {goods}. I have {pay} coins! Somewhere. Take them quickly, before Bart does.
hunter.thanks: You are a good person. Here, {pay} coins. Count them. I would not trust me.
hunter.present: This is for you. {Goods}. It was under me when I woke up.
hunter.approach: I walked to you in a straight line! Did you see? Did you SEE?
hunter.night: Listen. An owl. She says WHO. Every night she asks me, and I still do not know.
season.spring: The grass is soft again! My favourite bed is back! | Flowers! They are drunk too, look at them. All that falling over.
season.summer: Warm ground, warm beer. One of them is wrong. | It does not get dark for so long! When is a man to sleep? Now? All right.
season.autumn: Leaves on me this morning. The trees put me to bed. | New ale! It is the season of new ale! Hic! Best season there is!
season.winter: I sleep by Bart's fire now. I am a fool, but I am not THAT fool. | Snow. I do not like snow. ...Is there a cup somewhere?
season.long_dusk: Is it night? Still? I thought it was only me. | I stay near the fire. There are things out there, and I am sober enough to see them.
alone.hungry: Soup. There was soup. Where did the soup go?
alone.tired: Lie down, Wilkin. Yes, Wilkin.
alone.dream: {Left} coins. One, two, hic. One.
alone.sale: {Pay} coins! We are rich, feet! Both of you!
alone.tiff: {w} called me a drunk. I said: thank you, I practise every day.
bond.loved: Oh. OH. {Goods}! Come here, you beautiful thing. ...I meant the {item}. You too! | For me? I could cry. I will! Give me a moment. Hic.
bond.liked: That is kind! That is very kind! I will not lose it! ...Where did I put it? | Oh, nice! Thank you, both of you!
bond.neutral: Thank you! What is it? No, do not tell me. It is a surprise for tomorrow.
bond.disliked: {Item}. Hm. Can you get ale out of it? No? Hm.
bond.hated: Take it away! It is WET, and it is not ale! What do you want from me, a BATH?
bond.food: {Item}! Hot! Oh, you sweet, sweet hunter. My belly says it loves you.
bond.fear: What am I afraid of? ...{Dream}. Do not ask me why today. Ask me on a good day.
bond.hobby: I like {dream}. An empty one says: come in. A full one says: hm.
bond.promise: You will? For me? I will stay awake until you are back! ...I will try.
bond.broken: You forgot. I am not angry. I forget everything. But I remembered this one.
bond.level_up: Somebody told me I should drink less. It was you. No? Then it was a voice that sounds like you. I listened. For a day.
bond.rare: I kept this from the old home. {Goods}. The best wood I ever held. I never dared to cut it. You will know what it is for.
how.well: a: You look well today, Wilkin! / b: Do I? Both of me? / a: ...Both of you. / b: He is a good man, the other one! ~laugh || a: Where did you sleep? / b: On my back! / a: I mean where. / b: Under it! ~laugh
how.low: a: You are very quiet, Wilkin. / b: I heard a cart go by. / a: ...Come. I will walk you home. / b: Which one is home? / a: The warm one. ~heart
conquest.yes: Little men! I love little men! Do they drink? | Yes! Which ones are mine? The ones that stand up?
conquest.won: I WON? Are you sure? Look again! ...I WON! Bart! BART!
conquest.lost: Good men, all of them. They fell like I do. With style.
conquest.t_setup: You go there. No, there. No... yes. Stay. | They are moving. ...Are they moving?
self.tavern_self: To the barrel! To the tree! To the man who... hic! ...to the man! | It is never quiet here. That is why I like it.
self.home_self: Home is where the keg is. | One for the way to bed. And one for the bed.
self.meal_self: Bread. The solid ale. | Eat, Wilkin. Yes, mother.
self.stroll_self: Left foot. Other left foot. | Good evening, wall. Good evening, other wall.
self.greet_morning: Not so loud, {1}! Not so loud!
self.greet_day: {1}! {1} and {1}! Both of you! Good day!
self.greet_dusk: {1}! Is it time? It is TIME!
self.player: A hunter! Two hunters! | You there! Have you seen a shoe? | Mind the ground, friend! It is loose!
self.player_dusk: Come and drink with me! You look like a man who can pay!
self.answer: Hic! Yes! What? | The same to you, {1}!
self.work: I am looking for my shoe. It is a big job. | Hic! Who said that? | One, two, three... why is there always one more? | That barrel is badly made. I should know. I made it.
""",
}

PAIRS = [
 {"who": ["wat", "edmund"], "is": ["Brings him his timber", "Buys his timber, drinks with him"], "keep": [74, 98], "does": "tavern",
  "deals": """a: {Goods}! The best of the hill! / b: Knock on it. ...Yes. Good. {Pay} coins. / a: You did not even look! / b: I listened. ~laugh
b: Is it dry? / a: It is a tree, Edmund, not a biscuit! / b: Then {pay} coins, and I wait a year. ~dots
a: {Goods}, as you wanted! / b: Straight. Straight. Straight. {Pay} coins. / a: You make me proud of a LOG! ~heart""",
  "talks": """a: I cut a big one today! / b: Did you say thank you to it? / a: I always do! / b: Good man. ~heart
a: My chair broke. / b: Who made it? / a: ...Me. / b: I will not say anything, Wat. ~laugh
b: Tavern tonight? / a: Always! / b: Bring a wedge. Bart's table moves again. ~laugh
a: How long will that roof hold? / b: Longer than us. / a: HA! That is dark! / b: That is oak. ~laugh""",
  "says": ["Edmund knocks on my logs and listens. He says they talk. They never talk to ME! | I cut it, he builds it. Half of this town is me and Edmund!",
           "Wat brings me good wood and terrible jokes. I pay him for both. | Wat says thank you to every tree. A man like that you can build with."]},
 {"who": ["edmund", "ansel"], "is": ["Shows him how wood holds", "Learns about joints from him"], "keep": [66, 94], "does": "lesson",
  "talks": """b: Um. Why no nails? / a: Because wood moves. / b: It MOVES? / a: All its life. Slowly. Like me. ~heart
a: Feel this corner. / b: I cannot feel a corner. / a: That is right. ~laugh
b: I made a chair! For a wolf! / a: How big? / b: Like my thumb. / a: ...The legs are straight. Good. ~heart
a: Measure two times. / b: I measured nine times. / a: Then cut, Ansel. / b: ...One more time. ~sweat""",
  "says": ["The boy makes little things, and I make big things. The wood does not care. | Ansel asks why. Always why. I had to think about it myself.",
           "Edmund let me hold the BIG plane. I did not drop it. I nearly dropped it. | He never says hurry up. Not once. I counted."]},
 {"who": ["garrick", "godric"], "is": ["Old friend. No need to talk", "Old friend. Mends his armour for nothing"], "keep": [80, 100], "does": "tavern",
  "talks": """b: Your shield. / a: What about it? / b: It was bad. Now it is good. / a: ...What do I owe you? / b: Shut up and drink. ~heart
a: Quiet day. / b: Hm. / a: Hm. / b: Good talk. ~laugh
b: You did not sleep. / a: No. / b: Come to the forge. It is warm. / a: ...Yes. ~heart
a: That sword is too light. / b: That sword is for a boy! / a: Then make it heavier. The world is. ~dots""",
  "says": ["Godric mended my mail nine times. He never sent me a bill. When I ask, he shouts. | We sit. We drink. We say hm. It is the best hour of my day.",
           "Garrick was a real soldier. Not like in the songs. Do not ask him about it. I asked once. | He walks the wall at night, so I sleep. I put new straps on his shield. It is not enough. It is what I have."]},
 {"who": ["garrick", "tam"], "is": ["Walks the night round with him", "Feels safe when he is near"], "keep": [78, 100], "does": "tales",
  "talks": """b: The north lamp went out. / a: I saw it. I stood there until you came. / b: In the DARK? / a: Somebody had to. ~heart
a: Forty? / b: Forty. / a: And the gates? / b: Four. All shut. / a: Good night, Tam. ~heart
b: Did you hear it last night? / a: Yes. / b: You heard it too! What was it? / a: ...An owl. Go to bed. ~sweat
b: Do you never laugh at me? / a: About the dark? No. / b: Everybody does. / a: They were never out in it. ~heart""",
  "says": ["Tam counts lamps. I count people. We meet at the well at midnight and compare. | They laugh at Tam because he fears the dark. I do not laugh. He is right.",
           "Garrick believes me. He is the only one. He never says it. He only checks his sword. | When I hear his boots at night I can sleep. Clank, clank, clank. Good."]},
 {"who": ["garrick", "rowan"], "is": ["Asks her what is out there", "Tells him what is out there"], "keep": [66, 94], "does": "tales",
  "talks": """a: What was at the wall? / b: A wolf. Old. Alone. / a: Danger? / b: No. Hungry. / a: I know the feeling. ~dots
b: You stand too near to your torch. / a: So? / b: You see less. It sees you. / a: ...Good. Thank you. ~heart
a: How many? / b: Six. They went east. / a: Sure? / b: Garrick. / a: Sorry. ~sweat""",
  "says": ["Rowan reads the ground like I read a map. If she says run, run. | I would take ten of Rowan over a hundred knights. There are not ten.",
           "Garrick listens. Most soldiers only talk. | He asked me how a boar thinks. Nobody asks that. It was a good evening."]},
 {"who": ["hodge", "edith"], "is": ["Sells her wool, and she mends his coat", "Buys his wool"], "keep": [70, 96], "does": "tavern",
  "deals": """a: {Goods}! From Molly and her sister! / b: Oh, so soft! {Pay} coins, and tell Molly thank you! / a: I will! She likes that! ~heart
b: Is it washed? / a: The rain washed it! / b: ...{Pay} coins, dear. I will wash it. ~laugh
a: {Goods}, for you! / b: There is half a field in it, Hodge! / a: That is for free! / b: {Pay} coins, and take your field home. ~laugh""",
  "talks": """b: Hold still. Your sleeve! / a: A goat had it. / b: And where is the rest? / a: The goat still has it. ~laugh
a: Can you make a coat for a calf? / b: For a CALF? / a: She is cold. / b: ...What colour are her eyes? ~heart
b: That is my scarf! On your cow! / a: She said it suits her! / b: ...It does, Hodge. It does. ~laugh""",
  "says": ["Edith made a coat for the smallest calf. A real one! With a hood! I cried a bit. | She buys every bit of my wool. She talks to it, too. She thinks I did not hear.",
           "Hodge's wool comes with straw, two flies and a long story. It is the best wool in the land. | He wears what I make until it falls off him. It is the highest praise."]},
 {"who": ["jocelin", "edith"], "is": ["Sells her cloth to the city", "Trades cloth and gossip with her"], "keep": [72, 98], "does": "swap",
  "gives": [["pewter_cup", "book_red", "clay_jug"], ["linen_tunic", "peasant_hood", "wool"]],
  "talks": """a: They wear their sleeves long in the city now. / b: How long? / a: They fall into the soup. / b: Oh, I love it! ~laugh
b: This red is from far away? / a: Very far, dear. / b: How far? / a: Nine coins far. ~coin
a: Is that my old cloak? / b: It was. Now it is a dress. / a: ...Sell it back to me! ~laugh
b: Hob looks sad this week. / a: How do you know? / b: He tied his hood on the left. / a: Edith, you frighten me. ~sweat""",
  "says": ["Edith can look at a coat and tell you who is in love. I pay good money for that sort of thing. | She sells too cheap. I tell her every week. Then I buy.",
           "Jocelin brings me colours nobody here has seen. She also brings the price, sadly. | She acts so hard. She paid for the poor people's coats last winter. I was not to tell anybody. Oh."]},
 {"who": ["hodge", "oswin"], "is": ["Shares his barn and his bread with him", "Best friend, after the horses"], "keep": [78, 100], "does": "tavern",
  "talks": """b: Horses are smarter than cows! / a: Bess opened a gate yesterday. / b: With what? / a: With the goat. ~laugh
a: You slept in my hay again. / b: It is better hay! / a: That is true. ~heart
b: Come with me one day, Hodge! To the sea! / a: Can I bring the cows? / b: ...How many? / a: All of them. ~laugh
a: She will not eat. / b: Let me talk to her. / a: She is a cow, Oswin. / b: I speak a little cow! ~heart""",
  "says": ["Oswin talks and talks, and the calves all look at him. They like him. So do I. | One day he will ride away. I put a bit of bread in his bag every day. In case it is today.",
           "Hodge is the nicest man in four countries. I have been to four countries! | Hodge thinks horses are just thin cows. I forgive him. ONLY him."]},
 {"who": ["rowan", "oswin"], "is": ["Rides out with him now and then", "Wants to hear about every track"], "keep": [68, 96], "does": "tales",
  "talks": """b: How far did you go today? / a: To the black stones. / b: And behind them? / a: More stones. / b: Wonderful! ~laugh
a: Your mare hears more than you. / b: I know! She told me you were behind the tree! ~laugh
b: Do you never want to just go? / a: I do. Every morning. Then I come back. / b: ...Huh. ~dots
a: You ride too loud. / b: I was singing! / a: Yes. ~sweat""",
  "says": ["Oswin is loud. But his horse trusts him, and I trust the horse. | He asks what is behind the hill. I tell him: another hill. He is happy with that every time.",
           "Rowan knows every path in the forest! She walks them! WALKS! Imagine her on a horse! | She smiled at me once. I think. It was dark."]},
 {"who": ["osric", "oswin"], "is": ["Sells him feed, worries about him", "Buys his feed, forgets his money"], "keep": [62, 92], "does": "tavern",
  "deals": """a: {Goods}. {Pay} coins. / b: I had coins! I had them this morning! / a: They are in your hand, Oswin. / b: ...{Pay}! There! ~laugh
b: Do you have {goods}? She dreams of it! / a: {Pay} coins. For her I add a carrot. / b: She loves you! ~heart
a: {Pay} coins for {goods}. And eat something yourself. / b: I ate a carrot! / a: That was hers. ~sweat""",
  "talks": """a: You rode through my cabbages. / b: Round them! / a: Through two of them. / b: ...Through two of them. ~sweat
b: Do you never want to travel, Osric? / a: I travelled once. I found this. / b: And? / a: And I stopped. ~heart""",
  "says": ["Oswin forgets his money, his hat and his supper. He never forgot to feed a horse. | He is like the wind. You cannot plough with the wind. But it is nice in summer.",
           "Osric puts an extra carrot in every bag. He says he counts badly. He counts BEANS, he never counts badly! | He lets me jump over his fence! Well. He sighs."]},
 {"who": ["hob", "isolde"], "is": ["Digs her stones out of the mud", "Buys his stones"], "keep": [58, 90], "does": "quarrel",
  "deals": """a: Look! {Goods}! A red one! / b: Give me that. Not with THAT hand. / a: It is my clean hand! / b: ...{Pay} coins. ~sweat
b: What did you find? / a: {Goods}! I nearly threw it away! / b: You WHAT? / a: {Pay} coins? / b: {Pay} coins. Never do that again. ~anger
a: {Goods}! I licked it! It shines! / b: Please stop licking them. {Pay} coins. ~laugh""",
  "talks": """a: Why do you like the small ones? / b: Why do you like the big ones? / a: They make more noise! / b: There it is. ~laugh
b: Do you ever look at what you break? / a: Only at my toes! ~laugh
a: I sang to the wall today. / b: And? / a: It gave me a blue one! / b: ...Sing more, Hob. ~heart""",
  "says": ["Isolde pays me for the pebbles in my shoe! I always walk home through the good corner now! | She looks at my stones like I look at supper.",
           "Hob found a moonstone and used it to hold his door open. For a YEAR. | He is loud and he is dirty. And he has the best nose for a stone that I have ever met. Do not tell him."]},
 {"who": ["godric", "isolde"], "is": ["Makes her gold wire. Swears", "Works with him on the fine things"], "keep": [62, 92], "does": "lesson",
  "talks": """b: Thinner. / a: That IS thin. / b: Thinner, Godric. / a: ...It is like working for a spider. ~laugh
a: My hands are too big for this! / b: Then hold your breath. / a: What has my breath to do with it? / b: Everything. ~dots
b: That is good work. / a: Say it again. / b: No. ~laugh
a: What is the ring for? / b: A hunter. / a: Then make it strong. / b: I made it strong. You make it round. ~heart""",
  "says": ["She wants wire like a hair. I make swords! ...I made it. It was like a hair. | Isolde never shouts. She only lifts one eyebrow. It is worse.",
           "Godric has hands like doors, and he can pull gold as thin as a hair. He is ashamed of it. How strange. | I give him a drawing, and he swears for an hour. Then it is perfect. That is how it works."]},
 {"who": ["aldous", "isolde"], "is": ["Tests what her stones can do", "Tests what her stones can do"], "keep": [72, 98], "does": "tales",
  "talks": """a: I put your toadstone in the poison! / b: And? / a: The poison lost! / b: Write that down! / a: I DID! ~heart
b: The moonstone was colder at midnight. / a: How much colder? / b: One shiver. / a: One shiver! We must measure shivers! ~laugh
a: My eyebrows, Isolde! / b: What did you do? / a: I boiled a garnet! / b: ...You boiled a garnet. ~anger
b: You talk too much. / a: And you too little! / b: Then together we are normal. ~laugh""",
  "says": ["Isolde has the finest eye in the kingdom! And the shortest answers! Together we have invented almost nothing, but with great care! | She lets me hold the stones! With gloves! From a distance!",
           "Aldous is noise and smoke. But he asks the right questions. | He believes me about the stones. He does not smile when I say it. Do you know how rare that is?"]},
 {"who": ["jocelin", "isolde"], "is": ["Enjoys every fight about a price", "Never pays the first price"], "keep": [54, 86], "does": "quarrel",
  "deals": """a: {Goods}, dear. {Pay} coins. / b: There is a line in it. / a: That is character! / b: That is a line. ~dots
b: Too much. / a: I have not said a price yet! / b: You breathed in. ~laugh
a: {Pay} coins, my last word! / b: Your last word was an hour ago. ~coin""",
  "talks": """a: Do you never smile when you buy, dear? / b: Do you ever stop when you sell? ~laugh
b: That ring in your window is glass. / a: It is very GOOD glass! / b: ...Yes. It is, actually. ~laugh
a: A lord wants your green one. / b: He may want. / a: Forty coins! / b: He may want louder. ~coin""",
  "says": ["Isolde beats me down one time in three. Nobody else ever does. I look forward to it all week. | She knows what everything is worth. It is a terrible thing in a customer.",
           "Jocelin lies beautifully. It is like watching a good cutter. | We fight over one coin for an hour. I think we both know it is not about the coin."]},
 {"who": ["bart", "lucan"], "is": ["Gives him soup for songs", "Sings for his supper"], "keep": [76, 100], "does": "tavern",
  "talks": """b: One bowl for one song! / a: One bowl for NOT singing the goat song! / b: ...Two bowls? ~laugh
a: You broke my cup! / b: It was the high note! / a: It was your ELBOW! ~laugh
b: They cried, Bart! Did you see? / a: That was the onions! / b: Let me have this! ~sweat
a: When you sing, they drink more. / b: Because of the beauty! / a: Because of the length! ~laugh""",
  "says": ["Lucan eats like three and pays like none. But the tavern is full when he sings! FULL! | He was thin like a string when he came. I said: sit. He sat. He is still sitting!",
           "Bart shouts at me every evening, and every evening there is a bowl at my place. I have never told him what that means to me. | His soup is in nine of my songs!"]},
 {"who": ["hob", "lucan"], "is": ["Sings the wrong words, loudly", "Tavern friend. Loses his voice to him"], "keep": [72, 100], "does": "tavern",
  "talks": """a: Sing the one about the miner! / b: There is no one about a miner! / a: THERE SHOULD BE! / b: ...You are right! ~laugh
b: Hob, it goes UP there. / a: I went up! / b: You went out of the window! ~laugh
a: I sing better in the mine! / b: Everybody thinks so, my friend! / a: Thank you! ...Wait. ~laugh""",
  "says": ["Lucan made a song about me! I am a giant in it! A GIANT! | He knows a hundred songs. I know one. We sing mine.",
           "Hob sings like a cart falling down a hill. I would not start an evening without him. | He told me once why he sings down there. I did not make a song of it. Some things are not for songs."]},
 {"who": ["wat", "lucan"], "is": ["Laughs at every joke. Late", "Tavern friend, best audience in town"], "keep": [70, 100], "does": "tavern",
  "talks": """b: ...so the bear says: that was MY hat! / a: ... / b: Wat? / a: HA! His HAT! ~laugh
a: Is it true about the dragon? / b: Nearly. / a: How nearly? / b: It was a duck. ~laugh
b: In my song you lift the whole tree! / a: I did lift it! / b: ...You did? I must stop lying, it is too slow! ~laugh""",
  "says": ["Lucan told me a joke on Monday. I understood it on Wednesday! HA! It was GOOD! | He says I am a hero in the third verse. I only carried a log!",
           "Tell Wat a joke and you get your laugh two days later. It is like planting something. | He believes every word I sing. It makes me want to sing better ones."]},
 {"who": ["rowan", "lucan"], "is": ["Tells him nine words", "Makes forty verses of them"], "keep": [58, 90], "does": "tales",
  "talks": """b: Tell me about the big one! / a: It was big. / b: And its eyes? / a: Two. / b: ...You are killing me, Rowan! ~laugh
a: I did not wrestle it. / b: In the song you did. / a: I shot it. From a tree. / b: Nobody dances to that! ~laugh
b: Is there anything you fear? / a: Your lute. In the forest. / b: I only played softly! / a: Everything heard you. EVERYTHING. ~sweat""",
  "says": ["Lucan asks what the monster felt. I say: my arrow. He writes a page. | In his songs I am loud. It is strange to hear.",
           "Rowan gives me nine words for a whole wolf! Nine! But they are the RIGHT nine! | I followed her once, for a song. She said good morning without turning round."]},
 {"who": ["garrick", "barnaby"], "is": ["Sleeps under him, and wakes him every day", "Shouts at him, and puts a blanket on him"], "keep": [50, 88], "does": "quarrel",
  "talks": """a: Barnaby. The gate. / b: It is still there. / a: You are LYING on it. / b: So nobody can steal it. ~anger
a: What did you see last night? / b: Sheep. / a: How many? / b: I never get past nine. ~laugh
a: Stand up. / b: Why? / a: You are a guard. / b: I guard lying down. It is harder to push me over. ~dots
b: Somebody put a blanket on me. / a: Hm. / b: It smells of your coat. / a: It was the wind. ~heart
a: Up at dawn. Every day. / b: Dawn comes to me too, Garrick. I just do not greet it. ~laugh""",
  "says": ["Barnaby sleeps at his post. In any army I would have to report it. ...He held a gate alone once. Nine nights. So I do not. | I wake him at dawn. I wake him again at nine. At ten I give up.",
           "Garrick shouts at me every morning. When he stops, I worry about him. | He thinks I do not know who puts the blanket on me at night. I know. I am awake for that part."]},
 {"who": ["bart", "barnaby"], "is": ["Eats what he leaves over", "Sends soup to the gate for him"], "keep": [68, 96], "does": "tavern",
  "talks": """a: You owe me for eleven soups! / b: Eleven? I must have been hungry. / a: That was THIS WEEK! ~laugh
b: Bart. Can you bring it to the table? / a: You are AT the table! / b: To the other side. ~laugh
a: One day I will make you wash the pots! / b: One day. That is a nice, far word. ~sweat
b: This is the best soup of my life. / a: You say that with your eyes shut! / b: So I can see it better. ~heart""",
  "says": ["Barnaby is my best guest! He never leaves! NEVER! | I send a bowl to the gate every day. He says he will pay. He also says he will get up.",
           "Bart shouts, and then there is soup. I like people like that. | I would marry his soup. But then there is a feast, and one has to dance."]},
 {"who": ["hodge", "barnaby"], "is": ["Finds him in the hay", "Sleeps in his hay"], "keep": [74, 98], "does": "tales",
  "talks": """a: There is a man in my hay. / b: Good morning, Hodge. / a: The calf thought you were her mother. / b: She was very warm. ~laugh
b: Your cows have the right idea. / a: Which one? / b: Eat, lie down, look at things. ~heart
a: You could help me with the hay. / b: I do help. I keep it from flying away. ~laugh
b: How do sheep sleep standing? / a: They lock their knees. / b: ...I must practise. ~dots""",
  "says": ["Barnaby sleeps in my barn when it rains. The animals like him. He is so quiet. | He knows all my cows by the way they breathe. In the dark. I tested him.",
           "Hodge never wakes me. He just puts the hay round me. A gentleman. | His hay is the best bed in town. Second best. The best one is mine, when Garrick is out."]},
 {"who": ["wat", "barnaby"], "is": ["Cannot believe he is awake", "Gets tired from looking at him"], "keep": [44, 78], "does": "quarrel",
  "talks": """a: I cut nine trees today! What did YOU do? / b: I saw you cut nine trees. I am worn out. ~laugh
a: HA! Get up! The sun is up! / b: The sun is paid for it. ~laugh
b: Could you do that more quietly? / a: It is an AXE! / b: Yes, but gently. ~sweat""",
  "says": ["Barnaby leaned on my tree. I said it is going to fall! He said: tell it to wait! HA! | I do not understand that man. But I left a stump for him. A flat one. For sitting.",
           "Wat gets up before the birds. On purpose. I worry about him. | He made me a stump to sit on. It is the nicest thing that anybody ever cut down for me."]},
 {"who": ["bart", "wilkin"], "is": ["Drinks on his slate", "Pours him less than he asks for"], "keep": [62, 94], "does": "tavern",
  "talks": """b: One more, Bart! / a: You said that an HOUR ago! / b: And I was right! ~laugh
a: This cup is half water! / b: Which half? / a: You did not even TASTE it? / b: I thought it was the rain. ~laugh
a: You slept under my table again! / b: It is a good table! / a: You BIT it! ~anger
b: Who made this barrel? / a: You did! Twelve years ago! / b: ...It does not leak. / a: Not one drop, Wilkin. Not one. ~heart
a: Your slate is full! BOTH sides! / b: Then buy a bigger slate! ~laugh""",
  "says": ["Wilkin made every barrel in my cellar. Not one of them leaks. That man had GOLD in his hands! | I put water in his cup. He knows. I know that he knows. We do not talk about it!",
           "Bart shouts at me, and then he puts soup in front of me. I pay him in empty cups. | He never throws me out. He says: mind the step. Every night: mind the step."]},
 {"who": ["barnaby", "wilkin"], "is": ["Finds the best places to sleep with him", "Finds the best places to sleep with him"], "keep": [70, 96], "does": "tales",
  "talks": """b: The place behind the barn is good. / a: Too windy. / b: Under the cart? / a: Now you are talking. ~laugh
a: You sleep on STONES? / b: I do not notice them. / a: That is talent. ~heart
b: Was it the wheels? / a: It was the snow, Wilkin. / b: You were there. / a: I was there. It was the snow. ~heart
a: You snore like a saw. / b: You snore like the tree! ~laugh""",
  "says": ["Wilkin asks me about the wheels when it is late. I tell him the same thing each time. I will tell him as often as he asks. | We both sleep out of doors. But I do it on purpose.",
           "Barnaby walked behind those carts for nine nights. If he says it was the snow... then maybe. | He knows every soft place in this town. I only know the hard ones."]},
 {"who": ["edmund", "wilkin"], "is": ["Learned to bend wood from him", "Taught him how to bend wood"], "keep": [66, 92], "does": "lesson",
  "talks": """a: How long do you steam it? / b: Until it stops arguing. / a: ...An hour? / b: An hour and a cup. ~laugh
b: That joint is good. / a: You taught me that one. / b: Did I? / a: You did, Wilkin. ~heart
a: Come and work with me. One day. / b: One day, yes. / a: I mean a day this week. / b: ...Oh. ~sweat
b: Why is that stave crooked? / a: It is not. You are. / b: So I am! ~laugh""",
  "says": ["Wilkin can bend a board with his eyes shut. I still learn from him. On the days when he can stand. | I leave the shop door open for him. The tools are his size.",
           "Edmund was my best boy. He never said a bad word about the wheels. He never said a word about them at all. That is how I know. | He asks me things he knows already. He thinks I do not see it."]},
 {"who": ["hodge", "wilkin"], "is": ["Lifts him out of the trough", "Wakes up among his sheep"], "keep": [58, 90], "does": "quarrel",
  "talks": """a: You are in the trough again. / b: It has a pillow! / a: That is a goat. ~laugh
b: Your goat ate my shoe! / a: She did not. / b: Look at her FACE! / a: ...I will talk to her. ~laugh
a: The sheep walked round you all night. / b: They are polite. / a: They were counting you. ~laugh""",
  "says": ["I found Wilkin with the lambs again. They were all asleep on him. I had not the heart to wake them. | He is a sad man who laughs a lot. My cows go to him. Cows know.",
           "Hodge pulled me out of the water trough. Twice. The third time he put hay in it first. | His goat has my shoe. I cannot prove it."]},
]
