"""How each of the town's people talks (Osric, the first, is in make_town_speech.py). Read by make_town_speech.py.

One line for a thing: `group.kind: one way to say it | another way`. Groups and kinds are those of Osric there; what is missing here is said in
everybody's words. `how.kind:` holds little talks with somebody else: `a: ... / b: ... ~laugh` (a asks, b is he; ~ a mark over the head).
Easy English, short lines, no idioms. Write a person: what does he care for, what does he fear, what does he always come back to?
"""

TEXT = {
"perrin": """
# 57. Quiet, shy, sees everything. Likes rivers better than people. Knows the old stories. His brother Colin never came back from the lake.
talk.greet: ...Oh. Hello. | You walk loudly. The fish know you are here. | Good day. The water is calm today.
talk.greet_friend: It is you. Good. Sit. | I knew it was you. You step on the same board every time. | Ah. I kept a dry place for you.
talk.greet_cold: ...Yes? | I am working. It does not look like it, but I am.
talk.greet_hostile: No. | Please leave me and my river alone.
talk.greet_night: You are awake too. The big ones come up at night. | Shh. Listen. ...Did you hear that? No? Good.
talk.greet_wet: You are wet. So am I. I have been wet for forty years. | You fell in. Everybody falls in once.
talk.greet_ready: Wait. {Item}. You have it. | Is that {item}? ...You remembered.
talk.else: ...And? | I am still here. | Ask. I may answer.
talk.later: No hurry. The river does not hurry. | Yes. Later. That is a good word.
talk.remind: {Goods}. That was it. {Left} more. | Still {left}. Take your time.
talk.gift: For me? ...Nobody gives me things. | Oh. You did not have to.
talk.about_done: That was all of me. It is not much. | You know more than the fish do now.
talk.about_cold: I fish. That is all. | Ask the river. It knows me better.
talk.news_none: The water is a little lower. That is my news. | I do not hear much. I like that.
talk.bye: Walk softly. | Goodbye. ...Come again, if you like. | Keep away from the deep water at night.
talk.bye_cold: ...Goodbye.
hunter.stranger: I am Perrin. I fish. Now you know everything. | You look at the water the right way. Most people only look at the fish.
hunter.liked: I saw something in the lake last night. It was longer than my boat. It was not a fish. | My grandmother said the lake has no floor in the middle. I tried with a long rope. She was right. | You are quiet today. I like that.
hunter.loved: I do not talk to many people. You make two. | The river remembers things that people have forgotten. Now it will remember you too. | If I ever do not come back, take my boat. Not the lake. Only the boat.
hunter.disliked: You throw stones in my water. I saw it. | The fish go away when you come. I would like to go with them.
hunter.slew: {Goods}. Yes. The birds told me this morning. They sang again.
hunter.boss: You killed {goods}. There is an old story about that one. Now the story has an end.
hunter.fell: They carried you home. I saw the lights from my boat. I rowed back faster than I ever did.
hunter.kind: {Item}. I still have it. I look at it sometimes.
hunter.struck: You hit me. ...I will be on the other side of the river.
hunter.hungry: I gave my fish away. Now I have no fish. That was not clever.
hunter.poor: No coins. But the river is free.
hunter.tired: I was out all night. Something was pulling at my line, and it did not want to stop.
hunter.low: It is a grey day. Colin liked grey days. He said the fish cannot see us coming.
hunter.dream: I am saving for {dream}. {Left} coins. I do not need it. I only think about it every night.
hunter.friend: {W} never asks me why I am quiet. So I like to talk to {whim}.
hunter.plan: I go to the tavern tonight. With {w}. One drink. In the corner.
hunter.wish: I need {goods}. I would pay {pay} coins. ...If you see it. Only if.
hunter.thanks: {Pay} coins. And thank you. I say that seldom, so it is worth more.
hunter.given: You keep giving. I will put it in the boat, by the little window.
hunter.present: Here. {Goods}. It jumped into the boat. I think it was for you.
hunter.approach: ...Hunter. A word. | I waited until you were alone.
hunter.night: Go home. The lake has eyes at night. I am only half joking.
season.spring: The river is high and brown. It is telling everybody about the snow. | The frogs are back. They never say where they were.
season.summer: It is too bright. The fish sleep under the bank. So do I. | Come at sunrise. The lake smokes then. It is the best hour of the year.
season.autumn: The leaves float by like small boats. I count them. I am at four hundred. | Mist on the water. My grandmother stayed at home on such days.
season.winter: There is ice at the edge. Listen: it sings. Do not walk on it when it stops. | I cut a hole and wait. Winter fish are slow. We understand each other.
season.long_dusk: The fish swim up and look at where the sun was. All of them. At the same time. | Something is awake under the lake. I row close to the shore now.
alone.hungry: Fish or nothing. ...Nothing, then.
alone.tired: One more throw. Then home. | My hands are older than the river.
alone.dream: {Left} more coins. The river takes its time. So do I.
alone.sale: {Pay} coins. For {goods}. It was a beautiful one, too.
alone.tiff: I should have said something to {w}. I always think of it in the boat.
bond.loved: ...{Goods}. I... Thank you. I have only seen this one time before. | Colin would... Thank you.
bond.liked: That is good. That is really good. | {Goods}. Yes. I can use that.
bond.neutral: Hm. Thank you.
bond.disliked: {Item}. ...I will find a place for it. Far from me.
bond.hated: No. Take it away from the water. Please.
bond.food: {Item}. Hot. With nobody talking. That is a feast.
bond.hobby: I make small boats at night. I let them go on the lake. I do not know where they go.
bond.promise: You said it. The river heard it too.
bond.level_up: There are two seats in my boat. The second one was empty for a long time.
bond.rare: I never sell this one. {Goods}. Take it before I think about it.
how.well: a: How is the water, Perrin? / b: Wet. / a: And the fish? / b: Also wet. ~laugh || a: Did you see something on the lake again? / b: No. / a: That is good! / b: It saw me. ~dots
how.tired: a: You were out all night! / b: The river was talking. / a: What did it say? / b: Go to bed. ~laugh
how.low: a: You are even quieter today, Perrin. / b: It is Colin's day. / a: ...I will sit with you a little. / b: Yes. ~heart
conquest.yes: Yes. But no talking. | A quiet game. Good.
conquest.won: ...I won. Do not tell everybody.
conquest.lost: The current was with you.
conquest.t_setup: Behind the reeds. Wait there. | You are small. Good. Nobody sees the small ones.
self.tavern_self: One drink. In the corner. | They are loud. It is a warm loud.
self.home_self: Fire, soup, no voices. Good. | This little boat needs a mast.
self.meal_self: Fish. I know you.
self.social_self: I can stand here. Nobody has to know I like it.
self.stroll_self: It will rain tomorrow. | Good night, river.
self.greet_morning: ...Morning, {1}. | {1}. Mist today.
self.greet_day: {1}. | Good day, {1}.
self.greet_dusk: Evening, {1}. The swallows fly low.
self.greet_night: Stay away from the water, {1}.
self.player: Shh. | The big one is awake today. | You walk softer now. Good.
self.answer: Hm. {1}. | Yes, {1}. A calm day.
self.work: Come on. Bite. ...Or do not. | That was not a fish. | Colin, look at this one. | He is there. I can feel him. | The river is in a good mood.
""",
"godric": """
# 43. Stern, proud, stubborn. Judges people by their blades. Asks why you want a sword. He would never say that he loves a silly game.
talk.greet: Hm. You. Show me your blade. | Speak up. The iron is getting cold. | Good day. Do not touch that. It is hot.
talk.greet_friend: Ah! Good. Somebody who cleans his sword. | There you are. Hold this. ...Good. Now we can talk. | You are late. I had something to show you.
talk.greet_cold: What is it? I have work. | If it is broken, you broke it.
talk.greet_hostile: Out of my smithy. | I make nothing for you. Go.
talk.greet_night: The fire still burns. So I still work. | You cannot sleep? Then you can pull the bellows.
talk.greet_wet: You bring water into my smithy? Do you know what water does to iron?
talk.greet_ready: Is that {item}? Put it here. Slowly. | {Item}. So you do listen.
talk.else: More? Quick, then. | Hm. Go on.
talk.later: Later, then. Iron waits. I do not. | As you like.
talk.remind: {Goods}. I said it once. {Left} more. | {Left} are missing. I can count.
talk.gift: What is this? I do not take presents. ...Show me.
talk.about_done: You know enough. The rest is iron. | I talked more with you than with my own mother.
talk.about_cold: I make iron do what I want. That is all about me. | Come back when your sword is clean.
talk.news_none: News? I hear only my hammer. | Ask Bart. He talks. I work.
talk.bye: Bring that blade back in one piece. | Go. And dry your sword when it rains! | Good hunt. Hit once, and hit well.
talk.bye_cold: The door is there.
hunter.stranger: I am Godric. I make things that kill, and things that dig. The second ones are better for the world. | Why do you want a blade? No, do not answer fast. Think.
hunter.liked: Your edge is good. You care for it. I saw that before I saw your face. | A fine blade will not save a fool. But it may give him one more chance. | I heard you hit hard. Hard is easy. Hit well.
hunter.loved: I made something today. I thought of your arm when I made it. Do not smile. | There are three people I would make a sword for. One of them is dead. You are the third. | I sleep well when you carry my iron.
hunter.disliked: There is rust on your sword. RUST. I cannot look at you.
hunter.slew: {Goods}? Good. Did the edge hold? That is what I want to know.
hunter.boss: You killed {goods}. With my kind of iron. ...Sit down. Tell me slowly. Everything.
hunter.fell: You fell. Was it the blade? Tell me it was not the blade.
hunter.kind: That was good, with {item}. I do not say that often.
hunter.struck: You hit me. I have been hit by better people, with bigger hammers. Do not do it again.
hunter.hungry: I forgot to eat. The iron was ready. Iron does not wait for soup.
hunter.poor: No coins. But I have never made a bad nail to earn one.
hunter.tired: My arm is heavy. Good. Then the day was good.
hunter.low: I broke a blade today. My own. It looked perfect. That is the worst kind.
hunter.idle: No ore, no work. I have cleaned my hammers two times. The hammers do not need it.
hunter.dream: {Dream}. {Left} more coins. I will not borrow. I never borrow.
hunter.friend: {W}? Hm. {Whe} is all right. Do not tell {whim} I said so.
hunter.rival: {W} left a good knife in the rain. In the RAIN.
hunter.plan: I go to the tavern tonight with {w}. To talk about iron. ...And maybe one small game.
hunter.wish: Bring me {goods}. {Pay} coins. Good ones, not dirty ones.
hunter.thanks: Hm! {Pay} coins. You did good work. There, I said it.
hunter.present: Take {goods}. You need your strength. It is not a gift. It is good sense.
hunter.approach: You. Stop. | Hunter. Give me one minute and your sword.
hunter.night: Go to bed. A tired arm cuts badly.
season.spring: Everybody needs a hoe in spring. Forty hoes! Not one of them is beautiful. | Osric brought me his plough again. That plough is older than me.
season.summer: It is hot outside. In here it is hotter. I do not mind. | Somebody has to tell the sun that I already have a fire.
season.autumn: Knives, axes, arrow heads. In autumn everybody remembers me. | They play a game in the tavern now. For children. ...I won four times.
season.winter: The warmest place in town is my smithy. So everybody visits. They say it is for the talk. | Cold iron breaks. Warm your blade under your arm before you go out.
season.long_dusk: I keep the fire big. If the sun does not work, I will. | My fire has not gone out in nineteen years. It will not go out now.
alone.hungry: Bread. Where is... that is coal.
alone.poor: Good work, no coins. Same as my father.
alone.tired: One more heat. Then stop. ...One more.
alone.dream: {Left} coins. That is a lot of nails.
alone.tiff: {W} was wrong. ...I was also wrong. A little.
bond.loved: {Goods}! Where... Do you know what I can make from this? Do you KNOW? | Hm. ...Hm! I have to turn around for a moment. There is smoke in my eyes.
bond.liked: Good. That is useful. | {Goods}. Heavy. Honest. I like it.
bond.neutral: Hm. All right. Put it there.
bond.disliked: {Item}. What should I do with it? Hit it?
bond.hated: Get {item} out of my smithy! It sticks to everything!
bond.food: {Item}. A big bowl. And nobody talks until it is empty.
bond.hobby: I like {dream}. I am good at it. Ask Wat. He was on the ground first.
bond.promise: Good. I will hold you to it like iron.
bond.broken: You gave me your word, and it broke. I know bad iron when I see it.
bond.level_up: That hook on the wall is for your sword now. Nobody else has a hook here.
bond.rare: I kept {goods} for something important. You are it.
how.well: a: How is work, Godric? / b: Hot. Loud. Good. / a: And you? / b: The same. ~laugh || a: Is it true? You played that game all evening? / b: No. / a: I heard you shout "Knights, forward!" / b: ...That was somebody else. ~laugh
how.tired: a: You should rest your arm, Godric. / b: I have two. ~laugh
how.low: a: Why so angry today? / b: This nail is crooked. / a: It is one nail! / b: It has my name on it. ~anger
conquest.yes: A game? For children. ...Sit down. Quickly. | Hm. Only one. I play red.
conquest.yes_break: The iron is in the fire. We have a few minutes. Quick!
conquest.won: HA! ...I mean. Good game. | That is how you break a wall. Again?
conquest.lost: The board is not flat. Somebody should look at it. | Again. Now.
conquest.t_setup: You are the wall. Walls do not move. | Good iron in front. Always.
conquest.t_won: Ha! Did you see that? Did everybody see that?
self.tavern_self: One beer. For the dust. | That table is not straight. | Is somebody playing? I only ask.
self.home_self: Boots here. Hammer here. Everything in its place. | That fire is badly built.
self.meal_self: Good. Hot. More.
self.social_self: Hm. They laugh a lot today. | Who made that hinge? ...I did. It is good.
self.stroll_self: That gate needs a new nail. | Nineteen years. The fire still burns.
self.greet_morning: {1}. You are late. | Morning, {1}. Your axe is ready.
self.greet_day: {1}. Hm. | Clean that knife, {1}.
self.greet_dusk: Go home, {1}. Enough.
self.greet_night: {1}. Lock your door.
self.player: Show me that edge. | Is that rust? | Hold it higher. Better. | You there! Dry that sword!
self.answer: Hm, {1}. | Yes, {1}. I heard you.
self.work: Harder. Again. | Bend, you stubborn thing! | Red... orange... now! | No. Not good enough. Again. | Listen to that. Clean as a bell. | Who sent me this ore? Hob!
""",
"hob": """
# 35. Cheerful, curious, tells tall stories; the numbers get bigger. Loves shiny stones. Six men died in the old mine; he sings for them. Afraid of ghosts.
talk.greet: Hello, hello! Mind your head. Oh, there is no roof here. Good! | My friend! Guess what I found. No, bigger! | Look at this stone! Is it not beautiful? ...It is a turnip? Oh.
talk.greet_friend: THERE you are! I found a stone as big as a cow! A small cow. A cat, really. | Come here! Smell this rock! | You! Me! Beer! Later! Good to see you!
talk.greet_cold: Oh. Hello. I was just laughing at something else.
talk.greet_hostile: No jokes for you. That is how angry I am.
talk.greet_night: Aah! ...Oh, it is only you. I was not afraid. I was singing. Loudly. | Did you hear something behind me? No? Look again, please.
talk.greet_wet: You are wet! Did you fall into a beer? Lucky man!
talk.greet_ready: Is that... It IS! {Item}! | Do my eyes lie? {Item}, in your bag!
talk.else: What else? I have all day. I do not, but I say it. | Go on, go on!
talk.later: Later! Good! I will tell you about the cow stone then. | No problem! The mountain is not going away. I checked.
talk.remind: {Goods}! {Left} more. It feels like a hundred, I know! | {Left} to go! You are nearly there!
talk.gift: For ME? Is it shiny? Tell me it is shiny!
talk.about_done: You know everything now! Well, everything true. That was the short part. | Shall I tell it again? With seven men and a dragon?
talk.about_cold: Me? I dig. Down, mostly. | Bring me a beer one day, and I will not stop talking!
talk.news_none: Nothing new! But I can make something up. Give me a moment. | Quiet under the ground, quiet on top of it.
talk.bye: Bring me something shiny! | Do not fall into any holes! They are all mine! | Go well! Sing loud if you get lost!
talk.bye_cold: Bye, then.
hunter.stranger: I am Hob! I dig holes. Big ones! I am very small so that they look bigger. | You are the hunter! I once killed a wolf with a spoon. It was a small wolf. It may have been a dog. It ran away.
hunter.liked: There is always something shiny under the dirt! That is also true of people. Not of Godric. | Yesterday I found gold! It was mud. But in the RIGHT light... | You fight big monsters, right? Good. Good. ...No ghosts out there? I only ask.
hunter.loved: If we are both rich one day, we will have two chairs made of gold. They will be so cold! | You know what I like about you? You laugh before the end of the story. | I sing six songs every morning. One for each. You are the only one who knows why.
hunter.disliked: I can laugh with everybody. With you I have to work at it.
hunter.slew: {Goods}?! I will tell everybody it was twice as many!
hunter.boss: You killed {goods}? By yourself? Can I say that I was there? Behind a tree?
hunter.fell: They carried you home on a door! I helped. I held your left boot. How do you feel?
hunter.kind: I showed {item} to everybody! I told them you took it from a giant.
hunter.struck: Ow! What did I do? Was it the song?
hunter.hungry: My belly is a mine, and there is nothing in it. Hello? Hello! ...You hear that?
hunter.poor: I dig up iron all day, and I have no coins! The world is a joke. A good one.
hunter.tired: I dug from here to here. ...It is a lot when it is stone!
hunter.low: The old mine made a sound today. It was only water. It was only water, right?
hunter.idle: No digging today! I tried to dig in the garden. Osric was very angry.
hunter.dream: When I have {left} more coins, I buy {dream}! Then you will all see something!
hunter.friend: {W} and I had a bet. Who can drink standing on one leg? We both fell into Bart's soup.
hunter.rival: {W} did not laugh at the joke about the pig. It is my best joke!
hunter.plan: Tonight! Tavern! {W} and me! I am going to win this time. I do not know what yet.
hunter.wish: Listen! I need {goods}. I pay {pay} coins! That is almost all my coins!
hunter.thanks: YES! {Pay} coins for you! Can I hug you? I am a bit dusty.
hunter.present: Here, {goods}! I was going to eat it. But then I saw your face.
hunter.approach: Psst! Hunter! Look what I have! | Wait, wait, wait! I have a story!
hunter.night: Walk with me to the next lamp? Not because I am afraid. YOU look afraid.
season.spring: The mine is full of water. So now I am a miner AND a fish. | Everything grows! Even my hair! Look at this!
season.summer: It is nice and cool under the ground. You should all live there! | So hot up here, and I sit in a cool, wet hole. Who is laughing now? Me!
season.autumn: Wat and I will see who can carry more this week. I have a plan. The plan is: his bag is full of stones. | Dark evenings, warm tavern. The best time for my stories!
season.winter: The snow comes into the mine to get warm. | I found a blue stone in the ice! It was ice. Then it was water. Then it was gone. Sad story.
season.long_dusk: I do not mind the dark. I work in the dark! ...That dark was MY dark. This one is somebody else's. | I take two lamps down now. And I sing all the time. My neck hurts.
alone.hungry: Pie. Pie. Pie. ...No pie.
alone.poor: One coin. Hello, little one. Are you lonely?
alone.tired: Come on, Hob. Six men are watching.
alone.dream: {Left} more coins! Or one very big diamond.
alone.tiff: I will tell {w} the pig joke. That always works. It never works.
alone.plan: Tavern with {w} tonight! What do I bet this time?
bond.loved: Oh! Oh oh oh! {Goods}! Look how it shines! I will sleep next to it! | For me?! I will tell people I found it in a dragon!
bond.liked: Ha! {Goods}! You know me too well! | Good, good, good! That goes in my hat!
bond.neutral: Oh, nice! What is it? ...Nice!
bond.disliked: {Item}! Hm! It is... very... flat.
bond.hated: Aah! Take it away! It is looking at me! {Item} is LOOKING at me!
bond.food: {Item}! I once ate eleven! ...Four. And I was sick.
bond.promise: You promise? Then I will tell everybody that you did it already!
bond.level_up: My friends get their name on a wall in the mine. Yours is next to the door. So you can always get out.
bond.rare: I never show this to anybody. Close your eyes. Open them! {Goods}!
how.well: a: How deep is your mine now, Hob? / b: So deep that I can hear people on the other side! / a: What do they say? / b: "Stop digging!" ~laugh || a: What did you find today? / b: A stone that looks like a king. / a: Why like a king? / b: It is very heavy, and it does nothing. ~laugh
how.tired: a: You look dirty, Hob. / b: I AM dirty! I look tired! ~laugh
how.low: a: You are not singing today. / b: I forgot the words. / a: Then sing "la la la". / b: ...La. ~dots
conquest.yes: Yes! And I tell you now, I have never lost! ...Today. | Sit, sit, sit! I have a secret army!
conquest.won: WON! Tell your children about it! | I did that with my eyes closed! One eye!
conquest.lost: I let you win! ...I did not. How did you do that? | They were tired. They dug all night.
conquest.t_setup: You, big one! Go there and look scary! | All of you, run at the same time! That is the plan!
self.tavern_self: And THEN the wall fell! | One more! It is dusty down there! | Who wants to hear about the wolf and the spoon?
self.home_self: Good night, blue stone. Good night, green stone. | Was that the door? It was the door. Was it?
self.meal_self: Mmm! This is so good, I will dig a hole for a second one!
self.social_self: So the pig says... no, wait. | Everybody is here! I love it!
self.stroll_self: La la laaa! | That stone! ...No. That one! ...No.
self.greet_morning: Morning, {1}! I had a dream about cheese! | {1}! You are up! The sun too!
self.greet_day: Hey, {1}! Want to see a rock? | {1}! My favourite {1}!
self.greet_dusk: Tavern, {1}? No? Yes? Tavern!
self.greet_night: {1}! Walk with me! I mean, I walk with YOU!
self.player: Hunter! Any shiny ones today? | My hero! Look, I am waving! | You killed how many? I will say ten more!
self.answer: {1}! Ha! Good to see you! | Yes, yes, {1}! Wait, I have a joke!
self.work: La la la! One for Will, one for Ned... | Come out, you shiny thing! | Hello down there! ...Good. No answer. | Clink clink clink! That is iron! | This one is for Godric. He will say it is bad. | I am NOT afraid of that hole.
""",
"rowan": """
# 29, a woman. The best tracker for miles. Watches, says little, is always right. Likes the forest better than rooms. Something once followed her for nine days.
talk.greet: You came from the west gate. You stopped at the well. Good day. | Hunter. Your left boot is loose. | Quiet. ...All right. It was only a deer. What do you need?
talk.greet_friend: I heard you two streets away. You are getting better. | You. Good. I found tracks you should see. | Sit down. There is meat on the fire.
talk.greet_cold: Say it short. | You smell of smoke. Every animal knows you are coming.
talk.greet_hostile: Go away. I will not say it two times. | I know how you walk. I will know if you come back.
talk.greet_night: You should be asleep. Or hunting. Not in between. | The night is good. Fewer people.
talk.greet_wet: Rain washes the tracks away. It also washes you. Good.
talk.greet_ready: That is {item}. I saw it from over there. | You have {item}. I did not think you would find it.
talk.else: What more? | I am listening. I am always listening.
talk.later: Fine. I will be where the wind comes from. | Later, then.
talk.remind: {Goods}. You have {left} left to find. | {Left} more. Look near water.
talk.gift: Why? ...All right. Show me.
talk.about_done: You know my tracks now. All of them. | There is no more. Go and make your own stories.
talk.about_cold: I hunt. I come back. That is the story. | You ask much and look little.
talk.news_none: Nothing moved last night. That is strange. | No news. The birds are calm.
talk.bye: Keep the wind in your face. | Look down before you look forward. | Come back. I do not want to track YOU.
talk.bye_cold: Close the door softly.
hunter.stranger: I am Rowan. You will not see me often. I will see you. | Every creature leaves a trail. You just need to know where to look. | You hunt monsters. How do you get ready? ...You do not? Hm.
hunter.liked: Wolves are three. If you see two, the third is behind you. | You packed a torch and water. Good. People who get ready come home. | A rootling never looks up. Climb on something, and think.
hunter.loved: I would take you with me for nine days. I never said that to anybody. | You walk like me now. I do not know if I should be sorry. | Do you want to know where I sleep in summer? The big oak in the west. Now you know. Tell nobody.
hunter.disliked: You left a dead wolf and took only the tail. That is not hunting. | You shout too much.
hunter.slew: {Goods}. I saw the place. You fought on the wrong side of the wind, and you still won. Hm.
hunter.boss: {Goods} is dead. I followed that one for a year. ...Good work. I mean it.
hunter.fell: I read the ground where you fell. You turned your back too early. Do not do it again. I do not want to read that again.
hunter.kind: {Item}. I use it every day. I thought you should know.
hunter.struck: You hit me. I could have moved. I wanted to see if you would do it.
hunter.hungry: I came home with nothing. It happens. The forest does not owe me anything.
hunter.poor: Coins make noise when you walk. I do not miss them.
hunter.tired: Two nights without sleep. Something walks round the town. It is patient.
hunter.low: There were no birds in the north today. Not one.
hunter.idle: I need to go out. Walls make me stupid.
hunter.dream: {Dream}. {Left} more coins. I do not want many things.
hunter.friend: {W} knows when to be quiet. That is rare.
hunter.rival: {W} came with me once. {Whe} sang. We saw nothing for two days.
hunter.plan: Bart has a table in the corner. I will be there with {w}. My back to the wall.
hunter.wish: I need {goods}. {Pay} coins. I would go myself, but I am following something bigger.
hunter.thanks: {Pay} coins. You were fast. And I did not hear you come back.
hunter.present: {Goods}. Eat before you go out. Hungry hunters see things that are not there.
hunter.approach: Hunter. Do not turn around. ...Good. You heard me. | I have something for you. Listen.
hunter.night: Put your hand over the torch, and wait. In a minute you will see more than before.
season.spring: Mothers with their young. Do not go near them. Not one step. | The mud is soft. Today the ground tells everything.
season.summer: The boars lie in the wet places at noon. Leave them. | I sleep outside until the first frost. Do not send people to look for me again.
season.autumn: The boars eat all day. They are fat, and they are angry. | Leaves are loud. Walk on the roots.
season.winter: Snow is a book. Even you can read it. | Winter animals are thin. Take only what you need.
season.long_dusk: The animals leave together. Wolves next to deer. They do not look at each other. | It is not the dark that I mind. It is that something else likes it.
alone.hungry: Nothing in the bag. Tomorrow, then.
alone.tired: Sit down for a moment. Only one.
alone.dream: {Left}. Two good wolf skins. Maybe three.
alone.tiff: {W} talks before {whe} looks.
bond.loved: ...{Goods}. This is not easy to find. You looked for it. For me. | Hm. My mother had one like this.
bond.liked: Good. I can use this tomorrow. | {Goods}. That was well chosen.
bond.neutral: All right. Thank you.
bond.disliked: {Item}. It makes noise. Or it is pretty. Both are bad in a forest.
bond.hated: That animal belongs with its mother. Take it back.
bond.food: {Item}. Cooked over wood, not over coal. There is a difference.
bond.hobby: On free days I am {dream}. Yes. The same as on work days.
bond.promise: I will see it in your tracks if you go.
bond.level_up: Two people may walk behind me. You are one of them now.
bond.rare: {Goods}. I hid it in a tree for three winters. Take it.
how.well: a: How was the forest, Rowan? / b: You ate onions this morning. / a: ...How do you know? / b: So did the wolves. ~laugh || a: I went for a walk! Did you see me? / b: You walked in a circle. Three times. / a: I was... looking at the trees. / b: The same three. ~laugh
how.tired: a: When did you sleep, Rowan? / b: On Tuesday. ~dots
how.low: a: Is something wrong out there? / b: It is too quiet. / a: I like quiet. / b: Not this one. ~dots
conquest.yes: Yes. I have been watching how you play. | Sit. Do not talk while you think. I can hear it.
conquest.won: You looked at your right hand before every move. | I saw it coming. You did not.
conquest.lost: Good trap. Show me again.
conquest.t_setup: You hide here. You run there. They follow. Always. | Never put everybody where they can see them.
self.tavern_self: Four doors. No, three. One is a window. | Too warm. Too loud. ...The meat is good.
self.home_self: Sharpen. Oil. Sleep. | The wind has turned.
self.meal_self: I know which hill this one came from.
self.social_self: He stands like a goose. | They forget I am here. Good.
self.stroll_self: A fox. An hour ago. Small. | Somebody walked here with a stick. Aldous.
self.greet_morning: {1}. You slept badly. | Morning, {1}. Rain by noon.
self.greet_day: {1}. | You dropped something, {1}. Back there.
self.greet_dusk: Go inside, {1}. Now is their hour.
self.greet_night: {1}. Walk in the middle of the road.
self.player: New tracks in the north. Big ones. | You are breathing too loud. | Better. I almost did not hear you.
self.answer: {1}. I saw you before. | Hm. Good day, {1}.
self.work: Clean cut. Good. | You ran well. Thank you. | Arrow number nineteen. Still straight. | Fat for the lamp, hide for the winter. | The tracks stop here. Why?
""",
"aldous": """
# 64. Clever, strange, polite, curious about everything; forgets why he came. Not afraid of the dark season: he wants to know how it works. His daughter died one day too early.
talk.greet: Ah! Do not step on... never mind. It was only acid. Good day! | Oh, a visitor! Tell me, is my face green? No? Then it did not work. | Welcome, welcome! Do you have a tongue? I mean: would you taste something?
talk.greet_friend: My dear friend! Come and look, it is boiling the wrong way round! | You are alive! I do not say it because I doubted it. I like to write it down. | Good, good, you are here! Hold this. Do not drop it. Do not smell it.
talk.greet_cold: Yes, yes? I am counting drops. Seventy-one... Now I have to start again. | If it is a cough, wait three days. If it is a bite, do not.
talk.greet_hostile: I have a bottle here that makes people very sleepy. Please go home.
talk.greet_night: Is it night already? It was Monday a moment ago! | I cannot sleep. The mushrooms glow at this hour. Would you?
talk.greet_wet: You are dripping! Wonderful! Stand over this bowl, please.
talk.greet_ready: Is that... {item}? Do not move! Do not breathe on it! | {Item}! Oh, you wonderful person!
talk.else: And then? And then? | Ask! Questions are the only thing that is free here.
talk.later: Of course, of course. I will forget it, so please tell me again. | Later! I write it on my hand. ...There is a lot on my hand.
talk.remind: What was it... {goods}! Yes! {Left} more, I believe. | It is on my hand: {goods}. {Left} still to come.
talk.gift: For my work? No? For ME? How interesting.
talk.about_done: You have read the whole book, my friend. Even the sad page. | Is there more? Let me think... I like pears.
talk.about_cold: I mix things. Sometimes they stay in the bottle. | I am more interested in you! Do you sleep on the left side?
talk.news_none: Nothing exploded. It was a slow week. | I am always the last to hear. I have cotton in my ears because of the bangs.
talk.bye: Go well! If your hands turn blue, come back! | Goodbye! Wait. Was I going, or were you? | Bring me something strange!
talk.bye_cold: Yes, goodbye. Seventy-two...
hunter.stranger: I am Aldous. I make medicine. And smoke, mostly smoke. | Poison and medicine are separated only by knowledge. And by a good label. I must buy labels.
hunter.liked: Do you know that slime does not die in salt? It gets angry! I was so happy. | Is it true that a rootling bleeds green? Does it smell? What of? | I found an old book. Half of it was eaten by mice. Now I must ask the mice.
hunter.loved: You bring me strange things, and you never laugh. Do you know how rare that is? | You are the best thing that ever walked into my shop. And once a bear did! | If you are ever sick, come to me first. Not in the morning. Not after soup. FIRST.
hunter.disliked: You broke a bottle last time. I am not angry. The bottle was angry. Look at the floor.
hunter.slew: {Goods}! Did you look inside? Nobody ever looks inside!
hunter.boss: You met {goods}! Tell me everything! How many teeth? Did it have warm ears?
hunter.fell: You did not wake up for an hour! I looked into your eyes with a candle. Very healthy eyes. Do not do it again.
hunter.kind: {Item} is in my best jar. I talk to it.
hunter.struck: You hit an old man. I will have a blue spot. ...Interesting. I must draw it.
hunter.hungry: When did I eat? What day is it? Then it was yesterday. Or I ate the candle.
hunter.poor: I spent it on glass. Then I dropped the glass.
hunter.tired: I have been awake two nights. The colours are getting louder.
hunter.low: It is her birthday today. She would be thirty. She liked frogs.
hunter.idle: No herbs, no work! I started to mix salt with sugar. Do not tell Bart.
hunter.dream: {Dream}! Only {left} coins more! Think of what I could find out!
hunter.friend: {W} listens to me to the end. Nobody listens to me to the end!
hunter.rival: {W} called my work "soup". SOUP!
hunter.plan: I am going out tonight! To the tavern, with {w}! What does one say in a tavern?
hunter.wish: I need {goods}, for something very important. I have forgotten what. {Pay} coins!
hunter.thanks: Wonderful! {Pay} coins! And do not touch your face before you wash your hands.
hunter.present: Take {goods}. It is quite safe. I ate one, and look at me!
hunter.approach: Hunter! Quick question! Open your mouth! | One moment! Stand still. ...No, it was only a fly.
hunter.night: The best hour! The dark is not the end of the light. It is the other half of the page.
season.spring: Everything is growing! Half of it is poison! What a beautiful time! | I make it again this week. The spring medicine. ...Just to be sure.
season.summer: In the heat everything boils by itself. I save so much wood! | I dried my herbs in the sun. I also dried my hat.
season.autumn: Mushrooms! Mushrooms everywhere! Do NOT ask Bart which ones. Ask me. | The leaves turn red because they are tired. Or shy. I am working on it.
season.winter: Three people with a cough, and Hob with a "broken nose". It was an icicle. | My ink is frozen. I write with beetroot. It looks like murder.
season.long_dusk: They are all afraid. I understand that. But look at it! A night that thinks! | The purple mist climbs UP the glass. Up! I must know why. | I am not brave. I am curious. From the outside it looks the same.
alone.hungry: Is this bread or a sponge? ...Bread. I think.
alone.poor: Coins, coins... I have eleven buttons.
alone.tired: One more test. My eyes can sleep, I will look with the other one.
alone.dream: {Left} coins! Hm. Can one make coins? Many have tried. It smells bad.
alone.tiff: I was quite right about {w}. ...Was it about {w}?
bond.loved: {Goods}! Oh! Oh, I have only read about it! Sit down! No, not there, that one bites! | For me? {Goods}? I think I am going to cry. How interesting. Where is a small bottle?
bond.liked: Ah, very good! That goes into the green pot! | {Goods}! Fresh, too! Thank you, thank you!
bond.neutral: Hm! What does it do? Nothing? Then I will find out what it does not do.
bond.disliked: {Item}. Yes. Well. It is certainly {item}.
bond.hated: No, no! {Item} is the most boring thing in the world!
bond.food: {Item}. From the marsh. Very bitter. Very good. Do you want some? Nobody ever wants some.
bond.fear: Do you want to know what I fear? It is {dream}. Nine days. She had eight.
bond.hobby: I like {dream}. My tongue has been blue, black and once, a little, on fire.
bond.promise: I will write it down! "The hunter promised." With the date! What is the date?
bond.level_up: Here is a spoon. All my friends have a spoon here. You are the first.
bond.rare: {Goods}. I have only this one. Knowledge is to be shared. Also, it hums at night.
how.well: a: What is in that bottle, Aldous? / b: Either a cure for fever, or soup. / a: How will you know? / b: You will tell me! ~laugh || a: Your sleeve is on fire! / b: Which colour? / a: Green! / b: GREEN! Wonderful! ~heart
how.tired: a: Sleep, Aldous! You are putting soup in your ink. / b: That explains the taste. ~laugh
how.low: a: You are quiet today, Aldous. / b: I found one of her drawings. In the back of a book. / a: ...What was it? / b: A frog. A very good frog. ~heart
conquest.yes: Oh yes! May I try something that nobody has tried? | A game! I will write everything down!
conquest.won: It worked! Quick, what did I do? | So THAT is what the green one does!
conquest.lost: I lost! Good! Now I know one more thing that does not work.
conquest.t_setup: You beside you... what happens? Let us see! | This is not wise. That is why I do it.
self.tavern_self: So many people! Such interesting coughs! | This beer is alive. Good for it.
self.home_self: Where did I put the other shoe? In the pot. Why? | Good night, jar. Good night, other jar.
self.meal_self: Salt... onion... Is this a leaf or my note?
self.social_self: What was I going to say? | He has a new wart. Lovely.
self.stroll_self: Moss on the west side! No, the east. No... | Was I going out or home?
self.greet_morning: Good evening, {1}! ...Morning? Morning! | {1}! Show me your tongue!
self.greet_day: Ah, {1}! Or is it... yes, {1}! | {1}, does your ear still ring?
self.greet_dusk: {1}! The light is so purple today!
self.greet_night: {1}! Look at the moss! It glows!
self.player: Did it have scales? Bring me one! | Do not wash that! What is it? | Hunter! Is the mist sweet or sour?
self.answer: {1}! Yes! What? | Ah, {1}, I just had a thought. It is gone.
self.work: Three drops. Four. Was that five? | Do not boil. Do not boil. DO NOT... it boiled. | Hm! That is a new smell. | If I am right, this turns blue. ...Red. Also good. | Page ninety. Eaten by mice. Of course.
""",
"bart": """
# 41. Round, warm, loud, generous; talks to everybody and knows every rumour. Gives his breads names. His brother drank himself to death; so nobody is alone in his tavern.
talk.greet: Come in, come in! You look like somebody without soup! | Good day, good day! Sit! Eat! Then tell me everything! | Ah! Smell that? That is Gerald. He is a rye bread.
talk.greet_friend: THERE is my favourite face! And it is too thin! Sit! | My friend! I made something new. It is brown. You will love it! | You! I told everybody you would come today. Now they owe me a coin!
talk.greet_cold: Hm. You can have soup. But I will not smile when I bring it.
talk.greet_hostile: Nobody goes hungry in my house. But you eat outside.
talk.greet_night: The door is open. It is always open. What happened? | You cannot sleep? Warm milk. Sit. Do not argue.
talk.greet_wet: Look at you! You make a lake on my floor! Go to the fire, go, go!
talk.greet_ready: My nose never lies! You have {item}! | Wait! Do I smell {item}?
talk.else: What else, what else? I have time. The stew needs an hour. | More! I love it when people talk!
talk.later: Of course! But not on an empty stomach! | Later is good! After the pie is better!
talk.remind: {Goods}, my friend! {Left} more, and the pot is happy! | Only {left} more! I have the pan ready!
talk.gift: For me? Oh! Wait, I must dry my hands. And my eyes.
talk.about_done: You know everything! Even about the water in the beer! | Now it is your turn. Tell ME a story. Sit.
talk.about_cold: I cook. You eat. We can start there. | Finish a plate in my house, and then we talk.
talk.news_none: No news! None! It is terrible! I may have to start some. | So quiet! Even Jocelin had nothing to tell me!
talk.bye: You cannot slay a beast on an empty stomach! Take some bread! | Come back hungry! | Go well, go well! Your chair waits for you!
talk.bye_cold: Mind the step.
hunter.stranger: I am Bart! This is my tavern. If you are sad, hungry, cold or happy: come in. Those are all the doors. | New face! What do you like? No, do not tell me. ...Mushrooms. I am never wrong.
hunter.liked: You know what I heard? No? Good, sit down, it is long. | They sing about you in here. The song is bad. I love it. | A good meal solves most problems. For the others there is a second meal.
hunter.loved: When you come through that door, I put more meat in the pot. Everybody is glad you are my friend! | You are the best thing that ever came out of the dark. | I named a bread after you. It is hard outside, and soft in the middle.
hunter.disliked: You left half your plate. HALF. I showed it to people.
hunter.slew: {Goods}! Tonight everybody drinks to you! One drink! ...Two!
hunter.boss: YOU KILLED {goods}! I dropped a pot when I heard! A full one! It was worth it!
hunter.fell: They told me you fell. I made soup. I did not know what else to do, so I made more soup. There is a LOT of soup.
hunter.kind: Remember {item}? I cooked it with butter. I closed the door, and I ate it alone. Forgive me.
hunter.struck: You hit ME? I gave you bread! Gerald was in that bread!
hunter.hungry: The cook has not eaten! I gave it all away again. I always do that.
hunter.poor: Everybody pays "tomorrow". What a rich man I will be tomorrow!
hunter.tired: I have been on my feet since the first egg.
hunter.low: The chair by the door was empty last night. It was my brother's day. ...Eat something, please.
hunter.idle: No flour! I look at the oven, the oven looks at me.
hunter.dream: {Dream}! {Left} more coins! Can you see it? I can see it! I can SMELL it!
hunter.friend: {W}? A heart like butter! {Whe} takes two bowls and says it is one.
hunter.rival: {W} said my stew needed SALT. Salt! In front of people!
hunter.plan: Big night tonight! {W} is coming! I put out the good cups!
hunter.sale: I sold {goods} to {w}. {Pay} coins. {Whe} asked for less. I gave more bread. That is how I bargain.
hunter.wish: I need {goods}! {Pay} coins, and you may lick the spoon!
hunter.thanks: OH! Look at them! {Pay} coins! Come here! No, the apron is clean, nearly!
hunter.given: You bring food to the cook? You are the funniest hunter in the world. I love it.
hunter.present: You are not going out there without {goods}! I will stand in this door, and I am wide!
hunter.approach: Hunter! Hunter! Wait! You will never believe this! | Stop! When did you last eat? Do not lie to me!
hunter.night: Come in. There is always one light and one chair.
season.spring: Wild garlic! Everything tastes of wild garlic! So do I! | Fresh eggs, young leeks! After winter it is like a feast!
season.summer: Too hot to cook! I cook anyway! I am a hot man! | Cold soup! I tried it! Three people cried. It was not a good cry.
season.autumn: Pies! Pies until the snow! This is what I was born for! | The harvest is in, and everybody is thirsty. My best weeks!
season.winter: Thin soup is still soup, if you laugh over it. | I count the barrels. Then I put a little more water in. Shh.
season.long_dusk: People come in and do not take off their coats. So I sing louder. | As long as there is soup, it is not the end of the world.
alone.hungry: Taste it. Just a little. ...Where did it go?
alone.poor: Four coins. And they ate for forty. Ha!
alone.tired: Feet, you are good feet. Two more hours.
alone.dream: {Left} coins! Eat more, people! Eat more!
alone.tiff: I will send {w} a pie. Nobody can be angry with a pie.
bond.loved: {Goods}! OH! Do you know what this makes? Do you know? Sit! Nobody leaves! | My friend... {goods}. That is my mother's kitchen, right there. Excuse me. Onions.
bond.liked: {Goods}! In the pot with it! | Yes! YES! Tonight this is somebody's best dinner!
bond.neutral: Thank you! I can put... hm. I can put flowers in it!
bond.disliked: {Item}. Well. I cooked a boot once. We will see.
bond.hated: Not in my kitchen! Out! {Item} touches NOTHING in here!
bond.food: {Item}! With crackling skin! Listen to it! Crack! Oh, I have to sit down.
bond.hobby: I like {dream}. This one is Margaret. She did not rise. We do not talk about it.
bond.promise: Good! I put the pan on the fire now! No hurry! But it is hot!
bond.level_up: From today you do not knock. You hear me? Family does not knock.
bond.rare: The best I have! {Goods}! I hid it from Hob for a week!
how.well: a: What is new, Bart? / b: Everything! Sit! First: the goat... / a: I have only a minute! / b: Then I will talk fast! ~laugh || a: Something smells wonderful! / b: That is Harold. / a: Who is Harold? / b: Lunch. ~laugh
how.tired: a: You were up late again, Bart. / b: They sang until midnight. / a: Who did? / b: Me. ~laugh
how.low: a: You are not talking, Bart. Are you sick? / b: I put out the chair last night. Nobody came. / a: I will come tonight. / b: ...Two bowls or three? ~heart
conquest.yes: Yes! But I have flour on my hands! So will your soldiers! | Sit! I bring something to eat. You cannot fight a war hungry!
conquest.won: I won! Free soup for everybody! ...No. Yes! Yes, all right!
conquest.lost: You beat me! Beautiful! Have some pie!
conquest.t_setup: You are the cheese, and you are the bread. Stay together! | Everybody has eaten? Good. Now fight.
self.tavern_self: Who has an empty cup? Nobody! Not in here! | More bread, table two! | And do you know what SHE said?
self.home_self: Good night, oven. You were wonderful today. | Tomorrow: pie. Or soup. Pie soup?
self.meal_self: Mmm. More pepper. No. Perfect.
self.social_self: Is everybody warm? Good! | Look at them laugh. That is my wages.
self.stroll_self: Is that mint? By the wall? Hello, mint!
self.greet_morning: Good MORNING, {1}! Bread is ready! | {1}! You left without breakfast!
self.greet_day: {1}! I heard about the thing! | {1}! Tell me, tell me!
self.greet_dusk: {1}! Hungry? Of course you are!
self.greet_night: Go home, {1}! Take this. For the road.
self.player: There! Our hunter! Clap, everybody! | Did you eat? Do not lie! | I have a new pie! You must try it!
self.answer: {1}! My dear {1}! | Yes, {1}, yes! Come tonight!
self.work: Rise, Edmund, rise! Good boy! | A little salt... a little more... oh dear. | Everybody will want two of these. | Stir, stir, stir, and never stop. | This onion is winning.
""",
"jocelin": """
# 36, a woman. Clever, charming, always dealing, likes strange and rare things. Knows what everything costs. Was rich once and trusted the wrong man. Keeps debts in small writing.
talk.greet: Ah, my best customer! I say that to everybody. With you I mean it. | Good day, dear. That cloak is worth nine coins. I would pay six. | Look, but do not touch. Unless you buy. Then touch all you like.
talk.greet_friend: You! Come behind the table. The good things are never in front. | My dear hunter! What did you bring me? Do not say "nothing". It hurts. | For you, the smile is free today.
talk.greet_cold: Buying? Selling? Standing? The last one is free, but not for long.
talk.greet_hostile: I have a price for everything. For you it is double. | Not even your coins, dear. Not today.
talk.greet_night: We are closed. ...How much money do you have? Then we are open. | At this hour people sell the most interesting things.
talk.greet_wet: Wet customers pay the same as dry ones. Not on the silk, please!
talk.greet_ready: Is that {item}? Do not look at it like that, the price goes up! | {Item}. You found it. I could kiss you. I would charge for it.
talk.else: And what else? There is always something else. | Go on. My time is worth two coins an hour. This one is a gift.
talk.later: Think about it. The price thinks too. | Later, then. I may have sold it by then. I may not. That is the fun.
talk.remind: {Goods}. {Left} are still missing. I wrote it down, dear. I write everything down. | {Left} more, and we have a deal.
talk.gift: A gift? For me? What do you want? ...Nothing? How strange. How lovely.
talk.about_done: You know all my secrets. If you sell one, I want half. | There is nothing more. Not for free.
talk.about_cold: My story costs a cup of wine and a little trust. You have brought neither. | I buy, I sell. In between I smile.
talk.news_none: Nothing. And I would sell it to you if there was. | A slow day. Even the rumours are cheap.
talk.bye: Everything has a price. Finding it is the interesting part. | Come back soon! Bring your purse! | Take care, dear. I hate to lose a good customer.
talk.bye_cold: Goodbye. The door is free of charge.
hunter.stranger: Jocelin. I sell what you need, and I buy what you do not. It is a beautiful life. | Let me look at you. Good boots, empty purse, honest face. We will change the purse.
hunter.liked: A wolf skin is worth six coins here and thirty in the city. The road between them is my job. | Do you know what sells best? Things with a story. So tell me how you killed it. Slowly. | You did not ask for a lower price. Never do that! Ask! It is good for you!
hunter.loved: I let you see the real price. Three people in the world have seen it. | I had a friend once who took all my gold. You bring me mushrooms and ask for nothing. I do not understand you at all. I like it. | If I ever leave, I will ask you to come. I would even pay for your horse.
hunter.disliked: You tried to sell me a wet hat as "sea silk". I still laugh. But not with you.
hunter.slew: {Goods}? And you left the teeth there? Dear! The TEETH!
hunter.boss: You killed {goods}! Every shop on the road will want a piece. I want the first one.
hunter.fell: I heard you fell. I was worried. ...Do not look at me like that. You owe me nothing. That is why I noticed.
hunter.kind: I had {item} in my hand to sell it. Then I put it back on my own shelf. What have you done to me?
hunter.struck: You hit me! I have put it in the book. With a number. It is a big number.
hunter.hungry: I sold my own lunch. It was a very good price.
hunter.poor: My purse is empty. Please do not say it loudly. It is bad for the shop.
hunter.tired: I smiled at forty people today. My face hurts.
hunter.low: A letter came. From nobody I wanted. ...Would you like to buy a letter?
hunter.idle: No cart, no goods, no fun. I sold Hob his own hat this morning, just to feel better.
hunter.dream: {Dream}. {Left} more coins. I had it once. This time nobody else gets a key.
hunter.friend: {W} cannot lie. It is terrible for business. I like {whim} very much.
hunter.rival: {W} thinks I am greedy. I am! But that was not the question!
hunter.plan: Tonight I take {w} to the tavern. {Whe} pays. {Whe} does not know it yet.
hunter.sale: I bought {goods} from {w} for {pay} coins. Tomorrow it is worth double. I love tomorrow.
hunter.wish: A small deal? {Goods}, for {pay} coins. That is a good price. I should know, it hurts.
hunter.thanks: {Pay} coins, as we said. I never cheat on a promise. Only on cheese.
hunter.given: You keep giving me things for nothing. One day I will find out how you earn money with that.
hunter.present: Here, {goods}. No, it is free. Do not tell anybody! They will ALL want it!
hunter.approach: A word, dear. It may be worth money. | Hunter! Do not walk past a good deal!
hunter.night: The night market is my favourite. No market, only us two. What do you have?
season.spring: The roads are open! New carts, new cloth, new people who do not know me yet! | Seeds sell like bread in spring. In summer nobody wants them. So buy in summer, dear.
season.summer: Long days, long roads, fat purses. I could dance. | A man came today with a "dragon egg". It was a melon. I bought it. I like melons.
season.autumn: Buy your cloak now. In winter it costs double. I am telling you because I like you. | Everybody sells in autumn. I buy. That is the whole secret.
season.winter: No carts for weeks. So I look at what people really need. It is not silk. | In a hard winter I let some lines in my book fade. The ink is very bad. That is all.
season.long_dusk: Nobody buys pretty things in the dark. They buy candles. I bought all the candles in summer. ...I sell them at the old price. Do not tell anybody. | Fear is a bad customer. It never says thank you.
alone.hungry: One pie: four coins. My hunger: five. It is a good deal.
alone.poor: Smile. Nobody buys from a sad face.
alone.tired: One more customer. Then I take off these shoes.
alone.dream: {Left} more coins. I can wait. I have waited before.
alone.sale: {Pay} coins! And {whe} thinks {whe} won. Beautiful.
alone.tiff: I will send {w} a small present. From somebody else.
bond.loved: Oh. {Goods}. Do you know what this is worth? ...I am not going to sell it. Look what you made me say. | {Goods}! There are four in the world! Three, now that I stop counting this one!
bond.liked: Very nice! You have a good eye. I should pay you less. | {Goods}! That will look wonderful in my window!
bond.neutral: How kind! I will find somebody who needs it. Everybody needs something.
bond.disliked: {Item}. Dear. I am a merchant. I can sell anything. ...Not this.
bond.hated: Take that smell away from my silk! Now, please!
bond.food: {Item}. A small one, on a good plate. I had them every day once.
bond.hobby: I like {dream}. The second time is for fun.
bond.promise: A promise! I put it in the book, dear. Under "good".
bond.broken: You promised. I put it in the book. In the other part of the book.
bond.level_up: I crossed something out today. It was your name, on the page where people owe me.
bond.rare: I never sell this. I only show it. ...{Goods}. It is yours. Go, before I count.
how.well: a: How is business, Jocelin? / b: Wonderful. You just walked in. / a: I only came to say hello! / b: Hello costs nothing. That hat, however... ~laugh || a: Did you really sell Hob a stone? / b: A RARE stone. / a: He digs up stones all day! / b: Yes. So he knows a good one. ~laugh
how.rich: a: That is a heavy purse! / b: Shh. It is all buttons. / a: Is it? / b: No. ~laugh
how.low: a: You did not ask for more money today. Are you sick? / b: I thought of somebody. / a: Who? / b: Somebody expensive. ~dots
conquest.yes: Shall we make it interesting? No? A pity. Sit. | With pleasure. I love to watch people think.
conquest.won: I would sell you that move, dear. | You had the better army. I had the better evening.
conquest.lost: Well played. What do you want for that figurine? | Hm! You hid that well. I like you more now.
conquest.t_setup: Let them think this side is weak. | You are expensive, dear. Stay in the back.
self.tavern_self: Whoever talks loudest pays the most. | This wine cost him two coins. He asks five. Good man.
self.home_self: Forty-one, forty-two... and again. | Quiet. Too quiet. I should buy a cat.
self.meal_self: Not bad. I would pay three coins. I will say two.
self.social_self: She likes that ribbon. She does not know it yet. | Everybody here owes me something. I hope they never pay it all.
self.stroll_self: That house needs a carpet. | Somebody dropped a coin! ...A button.
self.greet_morning: Good morning, {1}! New ribbons today! | {1}, you look rich today!
self.greet_day: {1}, dear! I have just the thing for you! | {1}! Sell me that basket!
self.greet_dusk: Closing time, {1}! Last chance!
self.greet_night: Good night, {1}. Hide your purse better.
self.player: Dear hunter! Fresh skins? | For you: a special price. It is higher. It is special. | What is in the bag? Show me!
self.answer: {1}! How is the family purse? | Lovely to see you, {1}. Truly.
self.work: Silk, silk, wool that thinks it is silk... | Nine coins. No: "only nine coins". | Turn it to the light. There. Now it is worth more. | Who bought six bells? And why? | Smile. Here they come.
""",
"ansel": """
# 24. Shy, dreamy, careful with every small thing. Lives in the stories of his figurines. Forgets time when he carves. Lights up when somebody tells him about a monster. Admires Rowan and Godric.
talk.greet: Oh! H-hello. I did not hear you. I was in a castle. In my head, I mean. | Good day. Careful, there are... knights on the floor. | Um. Hello! Do you want to see something small?
talk.greet_friend: You are back! Did you see a new one? How many legs? | Oh good, it is you. I have been talking to a goblin all morning. A wooden one. | Look! I gave the wolf ears today! He can hear us now!
talk.greet_cold: Oh. Um. Yes? | Sorry, I... I am in the middle of a nose.
talk.greet_hostile: Please do not... please just go. You frighten the small ones.
talk.greet_night: Is it dark? When did that happen? It was morning when I started the dragon! | I cannot stop now. He has only one wing.
talk.greet_wet: You are so wet! Um, not near the lime wood, please. It grows.
talk.greet_ready: Is that... {item}? Really? For... oh! | You found {item}! Your hands! Are your hands all right?
talk.else: Um. And? I like it when you talk. | Yes? I can listen and cut. I cut my finger only sometimes.
talk.later: That is all right! I am always here. I forget to go away. | Yes, later. I will be... here, I think.
talk.remind: It was {goods}. Only {left} more. If that is not too much? | {Left} still. But please do not hurry. Hurry makes splinters.
talk.gift: For me? Are you sure? You did not mix me up with somebody?
talk.about_done: I think you know all of me now. It went faster than I thought. | There is one more story. But it is about a wooden duck.
talk.about_cold: Oh, I am not very interesting. But HE is. Look, he has a little sword! | I... make small people. The big ones are difficult.
talk.news_none: Um. The king lost his crown. The wooden king! Sorry. No real news. | I have not been outside since... what day is it?
talk.bye: Even monsters deserve to be remembered. So, please, look at them well for me! | Goodbye! Count its teeth, if you can! | Be careful. I cannot carve you a new arm. Well. I can. But it would be wood.
talk.bye_cold: Um. Goodbye.
hunter.stranger: I am Ansel. I carve... these. That one is a rootling. I never saw a real one. Are the feet right? | You see REAL monsters? With your own eyes? Oh. Oh, I have so many questions.
hunter.liked: Does a slime have a front? I have thought about it for a week. | When I carve a knight, I ask him who he misses. Then the face comes by itself. | I made a very small Bart. He is round. He looks happy. I put a very small pie next to him.
hunter.loved: I made you first in oak. But oak is too serious. Now you are pear wood. It is warmer. | I do not have to look for words with you. They just come. That never happens. | When I am old, people will ask who the hunter was. I will take you out of my pocket and show them.
hunter.disliked: You put a mug on the archer. She... she has a mark now.
hunter.slew: {Goods}! How did they move? Like this? Or more like THIS?
hunter.boss: You saw {goods}! You stood in FRONT of it! Sit, please, sit, I need my knife. Start with the head!
hunter.fell: You were hurt. I could not work. I made a small bed. I do not know why. It is a very good bed.
hunter.kind: {Item} is on the shelf over my bed. I say good morning to it.
hunter.struck: You... why? I did not... I will just go home.
hunter.hungry: Did I eat? There is bread here. It is from... it is also a stone now.
hunter.poor: I sold nothing this week. But I finished the whole left army!
hunter.tired: My eyes see double. It is nice. I have two dragons.
hunter.low: I cut too deep today. He was nearly done. He was smiling. I buried him by the tree.
hunter.idle: There is no wood left. I carved a carrot. It was a good knight. Then somebody ate him.
hunter.dream: I am saving for {dream}. {Left} more. I drew it already. Eleven times.
hunter.friend: {W} is so kind to me. I never know what to do with my hands then.
hunter.rival: {W} laughed at my duck. It was a KING.
hunter.plan: {W} asked me to the tavern tonight. Me! I said yes. Now I am afraid. It is a good afraid.
hunter.wish: Could you... if you see {goods}... I can pay {pay} coins. Is that right? Is that too little?
hunter.thanks: Oh thank you, thank you! {Pay} coins! I will name one after you! May I?
hunter.present: I... have {goods}. You take it. I forget to eat it anyway.
hunter.approach: Um! Hunter! Sorry! Do you have a moment? | Excuse me... it is not important... well, it is, to me.
hunter.night: I like it when it is quiet. You can almost hear them talk. The small ones.
season.spring: The wood is wet and soft. It wants to become something. | I heard a cuckoo. I carved a cuckoo. Now there are two.
season.summer: I worked outside today! A bee sat on my dragon. It was a great battle. | Lime trees in flower! It smells like... like a story before it starts.
season.autumn: Everybody wants to play now. They know the names of my figurines! They call them by NAME! | I collect acorns. They are helmets. Look. Very good helmets.
season.winter: It is the best time. Snow outside, a candle, one small horse. | My fingers are cold. The knights look cold too. I made them scarves. It is a bit silly.
season.long_dusk: I carve the dark things too. When they are small, on my table, they are not so bad. | If we forget them, they win. If we make them of wood, they are ours.
alone.hungry: Food. Yes. After this ear.
alone.poor: Two coins. That is... one small horse.
alone.tired: Only the eyes. Then bed. Only the eyes.
alone.dream: {Left} more coins. Do not count, Ansel. Carve.
alone.tiff: I should have said... And then {whe} would have said... Oh, it is no use.
bond.loved: {Goods}... Oh. There is somebody in there. Can you see him? I can see him! | This is... I do not have words. I will make you something. That is how I talk.
bond.liked: Oh, that is lovely! Thank you! | {Goods}! That could be a shield! Or a boat! Or a very flat dragon!
bond.neutral: Oh! Thank you. That is... that is kind of you.
bond.disliked: {Item}... um. It makes everything black. But thank you.
bond.hated: Oh no. It got on the queen. Please, please take it away.
bond.food: {Item}. I eat it from the outside in. Do you do that? No? Um.
bond.hobby: I am always {dream}. That one is Sir Peter. He is afraid of birds.
bond.promise: Really? I will make a little flag for it! So I remember!
bond.level_up: I put a second stool in my workshop. It is... I mean, if you want to. It is your stool.
bond.rare: This took me a year. {Goods}. Please. I made it to give away. I only did not know to whom.
how.well: a: What are you making, Ansel? / b: A troll. He is sad. / a: Why is he sad? / b: Nobody asked him until now. ~heart || a: There is wood in your hair! / b: Oh! ...That is the horse's leg! I looked for it all day! ~laugh
how.tired: a: Did you sleep at all, Ansel? / b: I closed one eye. / a: And the other? / b: It was carving. ~laugh
how.low: a: What is the matter? / b: I cut off his hand. / a: WHOSE hand? / b: The little bishop's. / a: ...Oh. Oh, good. ~laugh
conquest.yes: With me? Yes! Oh, wait, he goes first, he gets nervous. | Yes, please. I know all of them. That does not help, you will see.
conquest.won: Oh! I won? Are you angry? Please do not be angry. | They did so well! Did you see the small one?
conquest.lost: You used them so nicely! I never saw it from that side! | It is all right. I put them to bed now.
conquest.t_setup: You two are brothers. You stand together. | He is afraid of horses. He goes to the left.
self.tavern_self: It is loud. I will look at the table. It is a nice table. | He has a good nose. I will remember that nose.
self.home_self: Good night, everybody. Good night, dragon. No fire tonight. | Just one more ear...
self.meal_self: Is this the bread or the... it is the bread.
self.social_self: I could say something now. ...Now. ...Now it is too late. | They are all so big.
self.stroll_self: That branch is a deer. Look. It has always been a deer. | What a good stick!
self.greet_morning: Oh! Good m-morning, {1}! | {1}! Is it morning?
self.greet_day: H-hello, {1}! | {1}, hold still! ...Thank you. That was your chin.
self.greet_dusk: Good evening, {1}. Um. Yes.
self.greet_night: Good night, {1}. Mind the... never mind.
self.player: Did it have horns? Please say horns! | You are back! Whole! | I put your face on a knight. I hope that is all right.
self.answer: Oh! Yes! Hello, {1}! | You too, {1}! I mean, good day!
self.work: Easy... easy... there is your nose. | Who are you? Tell me. I have time. | Ow! It is all right. It is only the thumb. | Not a king. You are a baker. I am sorry I did not see it. | Smile. A little less. There.
""",
"tam": """
# 52. Tall, serious, kind. Sure that something old lives in the dark. Lights every lamp himself and looks at each one again before bed. Shut in the dark for two days as a boy.
talk.greet: Good day. The sun goes down in a few hours. I only mention it. | Stand in the light, please. Good. Now I can see it is you. | Hello. Do you carry a torch? A second one?
talk.greet_friend: You are back before dark. Thank you. You do not know what that means to me. | My friend. I left the lamp by the gate on for you. | Good, good. Both arms, both legs. I always count.
talk.greet_cold: Yes. Quickly, please. The lamps do not light themselves. | Hm. Did you close the gate behind you?
talk.greet_hostile: I light the lamps for everybody. Even for you. But I do not have to like it.
talk.greet_night: What are you doing out here? Come to the lamp. Now. | Shh. Stay in the circle of light. It is quiet tonight. Too quiet.
talk.greet_wet: Is your torch wet as well? Take a dry one. Take two.
talk.greet_ready: You have {item}! It shines right through the bag! | {Item}. You went out into the dark for that. For my lamps.
talk.else: Go on. We still have light. | Anything else? Before the evening?
talk.later: Yes. But before sunset, all right? | Later is fine. Late is not.
talk.remind: {Goods}, for the lamps. {Left} more. | {Left} still. Every one of them is a light that does not go out.
talk.gift: For me? Is it... it is nothing from out there, is it? From the dark?
talk.about_done: Now you know why I count the lamps. Please do not laugh about it. You never did. | That was all. I light them, and I hope.
talk.about_cold: I keep the lights on. Ask me something when it is brighter. | You sleep well at night? Then I do my work well. That is all.
talk.news_none: Nothing happened last night. That is the best news there is. | All forty lamps burned until morning. I am happy.
talk.bye: As long as one flame burns, the dark has not won. Take a torch. | Be home before dark. Please. | Go with light, my friend.
talk.bye_cold: Mind the shadows.
hunter.stranger: Tam. I light the lamps. If one goes out, do not go near it. Come and get me. | You go out there at night? On purpose?
hunter.liked: Do you see that lamp? It burned out three times this week. Always the same one. I put salt under it. | Never count the stars in an even number. My mother told me. I do not know why. I do not do it. | I check every lamp two times. The second time is for people I like.
hunter.loved: When you are out at night, I sit up. I do not tell people that. | Two days in the dark, and I was five years old. Then somebody opened the door with a candle. I want to be that candle. | You are the only one who goes in there and comes back out. Maybe you are a kind of lamp too.
hunter.disliked: You put out a candle with your fingers and laughed. I did not sleep that night.
hunter.slew: {Goods}. So something is afraid of US for once. Good.
hunter.boss: {Goods} is dead? You are sure? You looked? Did you look again?
hunter.fell: I stood at the gate with a lantern until they carried you in. I would stand there again. But please do not make me.
hunter.kind: I still have {item}. It is by the window. Things from a friend keep the dark away.
hunter.struck: You hit me and I dropped my lantern. The LANTERN. You must never do that.
hunter.hungry: I gave my animal fat to the lamps. I could have eaten it. The lamps were hungry too.
hunter.poor: Oil costs more than bread. I know which one I buy.
hunter.tired: I walk to every lamp. Then I walk to every lamp again. My feet know the way alone.
hunter.low: The lamp by the graveyard went out last night. There was no wind.
hunter.idle: There is nothing left to burn. Do you understand? Tonight there will be dark places.
hunter.dream: {Dream}. {Left} coins more. I would sleep better then.
hunter.friend: {W} walks home on the bright side of the street. Because I asked. That is a friend.
hunter.rival: {W} says there is nothing in the dark. {Whe} says it with the light on.
hunter.plan: I go to the tavern with {w} tonight. After the lamps. Not before.
hunter.wish: I need {goods} for the lights. {Pay} coins. Before dark would be best.
hunter.thanks: Thank you. {Pay} coins. Tonight a dark corner will be bright, and that was you.
hunter.present: Here. {Goods}. And eat it in the light.
hunter.approach: Hunter. A moment. Here, under the lamp. | Do you have enough light with you? Let me look.
hunter.night: Stay close to the lamps. If you hear your name out there, and it is not one of us: do not answer.
season.spring: The days grow longer. Every day a little more. I write it down. | I can put out the lamps earlier now. I do not do it. But I could.
season.summer: So much light! I almost do not know what to do with myself. | A short night. Only a few hours to be afraid. I mean, to be careful.
season.autumn: The dark comes earlier every day. Has nobody else seen it? | I make candles now. Three hundred. Then I will make more.
season.winter: Long nights. I made a small lamp for every door. | Snow is good. It keeps a little light for the night.
season.long_dusk: It is here. I told them. I did not want to be right. | I go round three times now. If one lamp goes out, ring the bell. Do not look into it. Ring the bell. | One flame is enough to start again. Remember that. One.
alone.hungry: First the lamps. Then the soup.
alone.poor: Oil or bread. ...Oil.
alone.tired: Thirty-eight, thirty-nine... one more. There is always one more.
alone.dream: {Left} more coins. Then even the north corner will be bright.
alone.tiff: I shouted at {w}. I was not angry. I was afraid. It sounds the same.
bond.loved: {Goods}... Oh, look how it shines. Look at it! This one will never go out. | For me? I will put it at the darkest corner we have. And I will say it is from you.
bond.liked: That burns well! Thank you! | {Goods}. That is one more bright night. Thank you.
bond.neutral: Thank you. Does it burn? No? It is still kind.
bond.disliked: {Item}. It is so cold. Things that are cold like that... Well. Thank you.
bond.hated: Take that away! Do you not hear it? It HUMS!
bond.food: {Item}. Warm and simple. I had it every morning after they found me.
bond.fear: You really want to know? {Dream}. I know. I am the lamplighter. That is why.
bond.hobby: I like {dream}. They are lamps too. Only somebody else lights them.
bond.promise: Good. I will light a candle for it.
bond.broken: You said you would come. I left the lamp on all night.
bond.level_up: I gave the lamp at your door the best oil. I will never let that one go out.
bond.rare: {Goods}. I kept it for a very dark day. But you go out there every day.
how.well: a: All quiet last night, Tam? / b: Yes. Forty lamps, forty flames. / a: You counted them? / b: Two times. / a: And? / b: ...I will count again. ~laugh || a: Why is there salt at my door? / b: You are welcome. ~laugh
how.tired: a: Your eyes are red, Tam. / b: Somebody has to be awake. / a: Not every night! / b: It comes every night. ~dots
how.low: a: You are shaking, Tam. / b: It is only cold. / a: It is summer! / b: ...Walk with me to the next lamp? / a: Of course. ~heart
conquest.yes: Yes. By the window, please. I want to see the street. | A game would be good. It is still light.
conquest.won: The light ones won. That is a good sign. | I won? Then tonight will be a quiet night.
conquest.lost: It is only a game. ...Can we put the skeletons away first?
conquest.t_setup: Nobody stands alone. That is how it gets you. | Stay together. Stay in the light.
self.tavern_self: That candle is too low. I will change it. | I sit by the door. In case.
self.home_self: Door closed. Window closed. Candle on. Look under the bed. | Forty. All forty. Good.
self.meal_self: Warm. Good. Is it dark out yet?
self.social_self: Everybody is here. Nobody is out there. Good. | It gets dark in one hour. One hour and a bit.
self.stroll_self: That one flickers. Hm. | Good night, number twelve. Burn well.
self.greet_morning: {1}! We made it through the night! | Good morning, {1}. The sun came back.
self.greet_day: {1}. Is your lamp full? | Good day, {1}. A nice, bright day.
self.greet_dusk: Go inside soon, {1}. | {1}, take this candle. Please.
self.greet_night: {1}! Not that way! It is dark there!
self.player: Back before dark! Good! | Take a torch! Take MY torch! | Did it follow you? Did you look?
self.player_dusk: Come in, come in! It is nearly dark!
self.answer: And a bright day to you, {1}. | {1}. Good. That is one more at home.
self.work: Burn, little one. All night, please. | Thirty-one. Clean. Thirty-two. | Not tonight. You hear me, out there? Not tonight. | A bit more oil for this corner. | Who blew this one out? ...Who?
""",
"wat": """
# 39. Big, loud, happy, afraid of nothing. Loves hard work, a good contest and a good laugh. As a boy he burned down his father's forest; he has planted trees ever since.
talk.greet: Ha! The hunter! Come, feel this arm! Oak! | Good day! You see that tree? Neither do I! I cut it down! | Hello, little one! Everybody is little. Do not be sad!
talk.greet_friend: HA! There you are! Shake my hand! ...Did that hurt? Sorry! | My friend! I beat Hob again! He says he beat me! We are both happy! | Come here! I found a tree as wide as a house! Well, as wide as Bart!
talk.greet_cold: Hm. What do you want? I am talking to this tree.
talk.greet_hostile: The trees and I agree: you should go.
talk.greet_night: Ha! Still awake? Me too! I hear better stories at night! | The forest is singing. Listen. That deep one is the oak.
talk.greet_wet: Good rain! The young trees are drinking! You too, I see!
talk.greet_ready: Ha! You have {item}! I knew it! I told the oak! | Is that {item}? You are as good as a woodpecker!
talk.else: What else? Speak up! | Go on, go on! I like a long talk and a short tree!
talk.later: Good! Work first! | No matter! A tree takes a hundred years! We have time!
talk.remind: {Goods}! {Left} more! You can do it! I could do it with one hand! | Ha! {Left} still! Come on, big strong hunter!
talk.gift: For me? Ha! Is it heavy? I like heavy!
talk.about_done: You know all my rings now. Like a tree! | Ha! That is all of me! And there is a LOT of me!
talk.about_cold: I cut trees. I plant trees. In between I drink. | Lift that log. ...No? Then we talk another day.
talk.news_none: Nothing new! The trees do not talk about people! They have manners! | All quiet! Too quiet! Shall I throw something?
talk.bye: A tree never complains about an honest day's work! Go! | Hit hard! Laugh loud! | Ha! Go and make some noise out there!
talk.bye_cold: Yes. Go. Not over the small trees!
hunter.stranger: Wat! Woodcutter! I once carried a whole oak home. In the rain. Uphill. Both ways! | You are the hunter! How big was your biggest one? Mine was bigger! It was a tree, but still!
hunter.liked: A boar ran at me once. I ran at it. The boar changed its mind! | Say thank you before you cut a tree. Quietly. People laugh. The tree does not. | I bet I can cut faster than you can run! No? Yes? HA!
hunter.loved: I planted one for you. It is this high. In fifty years, children will fall out of it! | You are not afraid, and you are not cruel. A forest likes that. So do I. | When I am seventy I will show you my forest. All of it. Come with a good pair of shoes.
hunter.disliked: You cut a young tree and left it there. A CHILD! I found it.
hunter.slew: {Goods}! HA! How? With an axe? It is always better with an axe!
hunter.boss: You brought down {goods}! That is the biggest tree of them all! Timber!
hunter.fell: You fell down! Ha! ...No. Not "ha". I was worried. Even big trees fall. The good ones stand up again. Trees do not. You do.
hunter.kind: {Item}! I show it to everybody! They are tired of it!
hunter.struck: Ha! You hit me! Do it again, and I will fall over! ...I will not. But do not do it.
hunter.hungry: I could eat a tree! With leaves!
hunter.poor: No coins! But look at that log! Look at it! Who needs coins?
hunter.tired: I sat down on a log. Then the log and I both slept.
hunter.low: I smelled smoke today. It was only the kiln. ...I sat down for a bit. It is all right now.
hunter.idle: No work! I am moving stones from here to there. Tomorrow I will move them back.
hunter.dream: {Dream}! {Left} more coins! I dream about it every night! It has a good smell!
hunter.friend: {W}? HA! The best! We try to push each other into the river every spring!
hunter.rival: {W} said trees are "only wood". Only wood!
hunter.plan: Tonight we drink! {W} and I! I bet {whe} falls asleep first!
hunter.wish: I need {goods}! {Pay} coins! And I will say thank you so loudly that they hear it in the next town!
hunter.thanks: HA! {Pay} coins! Come here! ...Did I break something? No? Good!
hunter.present: Eat this! {Goods}! You are as thin as a birch!
hunter.approach: HUNTER! Over here! | Ha! Stop! I bet you cannot guess what I saw!
hunter.night: The forest is old at night. In the day it is only big. Take your hat off when you go in.
season.spring: Planting time! Two hundred little ones! On my knees all day! Do not tell Godric, he thinks I sleep! | Do you smell the sap? The trees are waking up! Good morning, oak!
season.summer: Hot! Good! I lost a contest with Hob. He says he won. It was about sitting in the river. | No fire in the forest in summer. None. Not one spark. I am not joking now.
season.autumn: Now we cut! For the winter! Everybody! Bring your arms! | Red, gold, brown! Did you ever see a king with a better coat?
season.winter: The trees sleep. Cut softly. Only the dead ones. | I carried wood to every house in town today. Uphill! In snow! Ha!
season.long_dusk: The trees do not make a sound now. They hold their breath. I hold mine with them. | Fearless? Ha! Yes! ...I go into the forest with my hat in my hand these days.
alone.hungry: Quiet, belly! You sound like a boar!
alone.poor: Ha! Empty! As light as a leaf!
alone.tired: Up, Wat! A tree stands all day!
alone.dream: {Left} more coins! That is... many logs!
alone.tiff: {W} is stubborn as a stump. Ha. So am I.
alone.plan: Beer with {w}! Swing faster!
bond.loved: HA! {Goods}! Look at that grain! Look at it! Oh, somebody hold me! | This... ha. This is the good stuff. I have dust in my eyes. Big dust.
bond.liked: Ha! Good! Good and strong! | {Goods}! I will carry it home on one finger!
bond.neutral: Thank you! What is it? No matter! Thank you!
bond.disliked: {Item}! It breaks axes! But you are a good one!
bond.hated: No fire near me. Put {item} away. Please. Put it away.
bond.food: {Item}! It tastes like the forest floor! In a good way!
bond.hobby: Look! I like {dream}. This one has a hole. It is a very light spoon!
bond.fear: Ha! Nothing! ...One thing. {Dream}. Do not tell Hob.
bond.promise: Shake on it! HA! There! Now it is real!
bond.level_up: Come with me to the old part of the forest one day. I take nobody there. I will take you.
bond.rare: The best piece I ever cut! {Goods}! It waited for you, I think!
how.well: a: Is it true you wrestled a bear, Wat? / b: Yes! / a: And who won? / b: We are friends now! ~laugh || a: Is that a tree on your shoulder? / b: Is it? HA! I forgot it! ~laugh
how.tired: a: You look tired, Wat. / b: I am resting my eyes! / a: You are standing up. / b: Like a tree! ~laugh
how.low: a: You are so quiet, Wat. Is something burning? / b: Do not say that. / a: ...Sorry. / b: It is all right. Come, help me plant one. ~heart
conquest.yes: HA! Yes! I bet I win in five minutes! | A fight at a table! I love it! Careful, I broke the last table!
conquest.won: TIMBER! Ha ha! | Down they go! Like birches in the wind!
conquest.lost: Ha! Beaten! By that little one? He is this big! | Good! Good! Again! I will win the next ten!
conquest.t_setup: Big ones in front! And big ones in the back! | Forward! All of you! Forward!
self.tavern_self: And the tree fell THAT way! | HOB! One more! I am winning! | Who wants to arm wrestle? Anybody? Two of you?
self.home_self: Ooh. My back. Nobody heard that. | One more spoon. This one will be a real spoon.
self.meal_self: Is there more? There is always more!
self.social_self: HA! | Tell it again! The part with the goat!
self.stroll_self: You are growing well, little one. | Good evening, grandfather oak.
self.greet_morning: MORNING, {1}! What a day! | Up, {1}, up! The axe is up already!
self.greet_day: HA! {1}! | {1}! Want to lift something?
self.greet_dusk: {1}! Beer? Beer!
self.greet_night: Sleep like a log, {1}! Ha!
self.player: HA! There is the hunter! | Show me that arm! Good! Birch! Soon oak! | Race you to the gate!
self.answer: {1}! Ha! Yes! | Good to see you, {1}! Stand up straight!
self.work: Thank you, old one. Here we go. | Ha! And... ha! And... HA! | Stand back! Stand BACK! | Eighty rings. You saw more winters than all of us. | One down, one to plant.
""",
"hodge": """
# 31. Gentle, soft-spoken, patient. Every animal has a name and is a friend. Was a soldier once and stayed with the cows. Hates cruelty. Osric is his best friend.
talk.greet: Oh, hello. Come slowly, please. Bess does not like boots. | Good day. Shh, the lambs just fell asleep. | Hello there. Hold out your hand. Flat. See? She likes you.
talk.greet_friend: Hello, my friend. Bess heard you first. She moved her ears. | There you are. We were just talking about you, the sheep and I. | Sit on the fence with me. It is the best place in the world.
talk.greet_cold: Yes? Softly, please. | They get nervous when you come. So do I.
talk.greet_hostile: Please go. You frighten them. | I have never shouted at anybody. Do not make me start.
talk.greet_night: Shh. They sleep. I like to hear them breathe. | Is it a wolf? No? Oh. Good. Then sit down.
talk.greet_wet: You are wet as a duck. Come and stand between the cows. It is warm there.
talk.greet_ready: Is that {item}? Look, Bess, look what they brought us! | Oh, {item}. She will be so happy.
talk.else: What else is it? Take your time. | I am listening. So is the goat. Do not tell the goat secrets.
talk.later: That is all right. We are here every day. | Of course. Animals taught me to wait.
talk.remind: It was {goods}. {Left} more, if you can. | {Left} still. But do not go out in bad weather for it.
talk.gift: For me? Or for them? ...I would share it with them anyway.
talk.about_done: That is my whole life. It is mostly cows. | You know me as well as Bess does now.
talk.about_cold: I look after the animals. They look after me. That is all. | Help me carry the water one day. Then we can talk.
talk.news_none: The brown hen laid two eggs. That is big news here. | All is quiet. I like it so.
talk.bye: Look after the animals, and they will look after us. Go well. | Goodbye. Walk round the lambs, please. | Come back safe. Bess worries.
talk.bye_cold: Close the gate, please. Softly.
hunter.stranger: I am Hodge. This is Bess, that is Duke, and the one eating your sleeve is Agnes. I am sorry. | You are the hunter. You must be very brave. Do you also have a soft hand? Show me.
hunter.liked: Duke the pig opened the gate again. He is cleverer than Hob. Do not tell Hob. | A cow has one best friend in the herd. When you take the friend away, she cries. People do not know that. | You brush your horse. I saw it. That tells me who you are.
hunter.loved: The new lamb has a white nose. I gave her your name. I hope that is all right. | I was a soldier once. I was a very bad one. You are a good one, because you do not like it. | When I sit with you, it is like sitting with them. That is the nicest thing I know how to say.
hunter.disliked: You ran after the hens. They did not lay an egg for two days. | You were rough with your horse. I heard it from the horse.
hunter.slew: {Goods}. I know you had to. Was it quick? Please say it was quick.
hunter.boss: {Goods} is gone? The sheep lay down in the open last night. They have not done that for a year. They knew.
hunter.fell: When they carried you by, Bess walked with you along the whole fence. She never does that.
hunter.kind: We still have {item}. Agnes ate a corner of it. She says thank you.
hunter.struck: You hit me. ...If you are angry, come and hold a lamb for a while. It goes away. It really does.
hunter.hungry: There was one bowl left, and the dog looked at me. You know how they look.
hunter.poor: I bought medicine for the old sheep. So now I have no coins, and she has a wet nose. It is a good trade.
hunter.tired: A calf came last night. At three. I held her until she could stand.
hunter.low: Somebody will buy the little pig tomorrow. I know. I know. That is how it is.
hunter.idle: The hay is gone. They look at me. All of them. All day.
hunter.dream: {Dream}. {Left} more coins. Can you hear it already? I can.
hunter.friend: {W} is good to animals. You can always see it in the hands.
hunter.rival: {W} kicked a bucket and frightened the hens. I had to go for a walk.
hunter.plan: I am going to the tavern with {w}. Only for a little. I told Bess when I will be back.
hunter.wish: Could you find {goods} for us? I can pay {pay} coins. It is for a sick one.
hunter.thanks: Oh, thank you. {Pay} coins. And look, she is wagging her tail. That is for you.
hunter.present: Take {goods}. It is from Bess. Well, from me and Bess.
hunter.approach: Hello? Sorry. I do not want to disturb you. | My friend, walk a little with me? I am taking them to the grass.
hunter.night: The dog looks at the trees. He does not bark. He only looks. Please stay inside.
season.spring: Lambs! Nine of them! One has a black ear and thinks he is a bull! | Listen. They are eating the first real grass. It sounds like rain.
season.summer: I sleep out on the grass with them now. The stars, and forty warm backs. | Too hot for the pigs. I made them a pool of mud. Duke is king of it.
season.autumn: I carry hay all day. Osric gave me the best straw he had. He always does. | They grow their thick coats now. It will be a hard winter. They know before we do.
season.winter: I counted them three times tonight. Everybody is inside. Even the cat. | Come into the barn when you are cold. Nobody there asks questions.
season.long_dusk: They stand close together, the small ones in the middle. Nobody told them to. | I sing to them now. All night, if I must. They do not mind that I only know one song.
alone.hungry: First you, then me. Eat, eat.
alone.poor: No coins. But eleven chickens. I am a rich man, really.
alone.tired: Move over a little, Bess. Only for a moment.
alone.dream: {Left} coins. Slowly, slowly, like a cow up a hill.
alone.tiff: I was not kind to {w}. I will bring {whim} some milk.
bond.loved: Oh. Oh, look at you, little one. {Goods}. I will never let anything happen to her. | You... you brought {goods}? For us? I need to sit down in the straw.
bond.liked: Thank you. That will make somebody very happy. Somebody with four legs. | {Goods}! Look, Bess!
bond.neutral: That is kind of you. Thank you.
bond.disliked: {Item}. I... knew somebody who had one of those. On him. Never mind.
bond.hated: Please take it away. They can smell it. They are all shaking.
bond.food: {Item}. I know. I know what is in it. Nobody I knew, they said.
bond.hobby: In the evening I like {dream}. The red one likes the slow songs.
bond.fear: What I fear most is {dream}. I walk with them to the gate. Nobody should go alone.
bond.promise: Thank you. I will tell them. They remember promises.
bond.broken: I told them you would come. They waited at the fence.
bond.level_up: Bess lay down when you came in today. A cow only lies down when she feels safe. I feel the same.
bond.rare: You will be good to {goods}. I know it. That is why it is you.
bond.trait_generous: Milk is there to be given away. The cow does it too.
how.well: a: How are the animals, Hodge? / b: Good. Agnes ate my hat. / a: And you? / b: I have a new hat. She is looking at it. ~laugh || a: Who are you talking to? / b: Duke. / a: Does he answer? / b: Not with his mouth full. He has manners. ~laugh
how.tired: a: There is straw in your hair, Hodge. / b: I slept with the calf. / a: Why? / b: She asked me to. ~heart
how.low: a: Hodge? Were you crying? / b: They took the old ox today. / a: Oh, Hodge. / b: He walked so slowly. I walked slowly too. ~broken
conquest.yes: Yes, let us sit. Can the horses go in front? They like to run. | All right. But nobody gets hurt, yes? They only lie down.
conquest.won: Oh, I won? It was the dogs. Good dogs. | We won. Well done, all of you. Good boys.
conquest.lost: That is all right. Come here, little ones, back into the straw.
conquest.t_setup: You stay with your friend. | Horses first. Slowly. Let them look around.
self.tavern_self: Only one. They wait for me. | Is this... beef? I will have the cabbage.
self.home_self: I can still hear them from here. Good. | Who let the cat in? ...I did.
self.meal_self: Osric grew this. You can taste that he is kind.
self.social_self: They are like sheep. In a good way. | It is nice when everybody stands close together.
self.stroll_self: Hello, sparrow. Hello, other sparrow. | It will be cold tonight. The dog lies in a circle.
self.greet_morning: Good morning, {1}. They slept well. | {1}. There is fresh milk.
self.greet_day: Hello, {1}. Careful, the goat is out. | Good day, {1}. Have you seen a brown hen?
self.greet_dusk: Good evening, {1}. I am bringing them in.
self.greet_night: Shh, {1}. They sleep.
self.player: Hello, friend! Walk, please, do not run! | Bess says hello. | Is your horse well? Give him an apple from me.
self.answer: Oh, hello, {1}. | And a good day to you, {1}. Softly.
self.work: There you are, my beauty. Eat. | Agnes. No. Agnes! ...All right, keep it. | Everybody here? One is missing. ...Duke! | Good girl. Good, good girl. | It is only the wind. I am here.
""",
}


def talks(line: str) -> list:
    out = []
    for one in line.split(" || "):
        rows = []
        for part in one.split(" / "):
            who, words = part.strip().split(": ", 1)
            words, _, mark = words.partition(" ~")
            rows.append([0 if who == "a" else 1, words.strip()] + ([mark.strip()] if mark else []))
        out.append(rows)
    return out


def voices() -> dict:
    out = {}
    for who, text in TEXT.items():
        v = out.setdefault(who, {})
        for line in text.strip().split("\n"):
            if not line or line.startswith("#"):
                continue
            key, words = line.split(": ", 1)
            group, kind = key.split(".")
            v.setdefault(group, {})[kind] = talks(words) if group == "how" else [w.strip() for w in words.split(" | ")]
    return out


# ---------------------------------------------------------------- two and two

# What lies between two of them (TownMinds, "pairs"). `is`: what the one is to the other, and the other to the one, for the menu's page of
# people; `keep`: how good or bad it can ever get (0-100); `does`: what comes of it when they meet: "swap" (goods without coin; `gives` what each
# has to give), "tavern" (they often go together), "tales" (both are the happier for it), "lesson" (the second learns), "quarrel" (words, no harm).
# `talks` when they meet for it, `idle` when they have nothing to give, `deals` when one buys of the other ({goods}, {pay}); `says`: what each
# tells the hunter about it.
PAIRS = [
 {"who": ["osric", "hodge"], "is": ["Best friend", "Best friend"], "keep": [80, 100], "does": "swap",
  "gives": [["barley", "turnip", "carrot", "cabbage", "leek"], ["milk", "cheese", "egg", "butter", "wool"]],
  "talks": """a: Here, {goods}. For the cows. / b: And {back} for you. From Bess. / a: Tell her thank you. / b: She knows. ~heart
b: Your straw is good. They sleep like kings. / a: Then take {goods} as well. / b: Only if you take {back}! / a: We say this every day, Hodge. ~laugh
a: How is the little calf? / b: She stands! She walked behind me to the well. / a: Here, {goods}. For her. / b: And {back}. Do not argue, Osric. ~heart""",
  "idle": """a: Do the pigs need anything? / b: Only you. They like you. / a: They like my turnips. / b: That too. ~laugh
a: Will it be a hard winter? / b: Their coats are thick already. / a: Then I plant more leeks. / b: And I keep more hay for you. ~heart
b: Did you talk to Maud's tree today? / a: Yes. It has three new leaves. / b: Bess ate one. I am so sorry. / a: ...Maud liked cows. ~heart""",
  "says": ["Hodge brings me milk, and I give him barley. No coins. We stopped counting years ago. | Will it snow? Ask Hodge. He asks the cows. They are never wrong.",
           "Osric leaves a bag of turnips at my gate every week. He says it fell off his cart. | Osric talks to his plants, and I talk to my cows. We understand each other very well."]},
 {"who": ["hob", "wat"], "is": ["Drinking friend and rival", "Drinking friend and rival"], "keep": [78, 100], "does": "tavern",
  "talks": """a: I carried ten bags today! / b: Eleven logs! / a: I forgot two bags. Twelve! / b: HA! The loser pays the beer! ~laugh
a: Race you to the well! / b: You started already! / a: My legs are shorter! That is fair! / b: HA! Come back here! ~laugh
b: I can hold my breath longer than you! / a: Mmmmf. / b: ...HA! You laughed! / a: So did you! ~laugh
a: Tavern tonight? / b: Do trees have leaves? / a: Not in winter. / b: Tavern tonight, Hob! ~laugh
b: Who told Bart that I snore? / a: Everybody hears it, Wat. / b: From where? / a: From the mine! ~laugh""",
  "says": ["Wat says he won. He did not win. We both fell down. He only fell down LATER. | Nobody can lift more than Wat. Do NOT tell him I said that.",
           "Hob is this small, and he carries stones all day! The strongest small man in the world! Do not tell him! | It is two hundred and six wins to two hundred and five. He says for him. HA!"]},
 {"who": ["godric", "hob"], "is": ["Sells him his ore", "Buys his ore, and shouts"], "keep": [62, 96], "does": "quarrel",
  "deals": """b: {Goods}, fresh from the hole! / a: Half of it is mud. / b: That is free mud! / a: {Pay} coins. Wash it next time! ~anger
b: Look how it shines, Godric! / a: That is water. / b: SHINY water! / a: {Pay} coins. Put it there. ~dots
a: This is bad, Hob. / b: You said that last week, too. / a: Last week it was also bad. / b: And you made forty knives of it! ~laugh""",
  "talks": """a: Your stone broke my hammer. / b: Good stone! / a: It was a good HAMMER, Hob. ~anger
a: Come here. Eat something. / b: Are you being nice to me? / a: No. You dig badly when you are hungry. ~dots
b: This ore is the best in the kingdom! / a: You found it behind the pigs. / b: The best pigs in the kingdom! ~laugh
a: You go down there alone again? / b: I sing! / a: Then sing louder. I want to hear it up here. ~heart""",
  "says": ["Hob brings me mud and calls it iron. ...I would not buy from anybody else. | I shout at Hob because he goes down there alone. Somebody has to shout.",
           "Godric says my ore is bad. Every week! And every week he buys all of it! | When the old mine fell, Godric dug for two days with his hands. He never talks about it. So I do."]},
 {"who": ["perrin", "rowan"], "is": ["Quiet friend", "Quiet friend"], "keep": [76, 100], "does": "tales",
  "talks": """a: ...Rowan. / b: Perrin. / a: ... / b: ...That was nice. ~heart
a: There are deer by the north water. / b: I know. A mother and two young ones. / a: I row quietly there now. / b: I know that too. ~heart
b: The wind will turn tonight. / a: The fish said so. / b: The crows said so. / a: Then it is true. ~dots
a: Something big drank from the lake. / b: Four toes or five? / a: I stayed in the boat. / b: Good. That was clever. ~dots""",
  "says": ["Rowan tells me about the forest. I tell her about the water. Five words each. It is enough for a week. | She sat with me for a whole day once. At the end she said: good fish. It was a good day.",
           "Perrin sees what the water does. I see what the ground does. Together we miss very little. | Perrin says there is something in the lake. I believe him. He never says more than he saw."]},
 {"who": ["rowan", "aldous"], "is": ["Writes down what she sees", "Tells him about the monsters"], "keep": [64, 94], "does": "tales",
  "talks": """a: I brought you a claw. / b: From the left foot? The LEFT? / a: ...Yes. / b: You wonderful, frightening woman! ~heart
b: Does a wolf sleep on its left side? / a: On its belly. / b: Every wolf? / a: I did not wake them to ask. ~laugh
b: I need slime while it is warm! / a: Then come with me and ask for it. / b: ...Cold slime is also interesting. ~sweat
a: The rootlings walk at new moon. / b: Always? / a: Nine moons. I counted. / b: Write it down! No, I write it down! ~heart""",
  "says": ["Aldous wants a hair from every monster. I bring them. He cries a little every time. | His book about monsters is good. I tell him what they do. He tells me why.",
           "Rowan brought me a whole wolf's jaw, wrapped in a leaf, like a cake! What a wonderful young woman! | Rowan looks, and I write. With her eyes and my ink we will know everything! In two hundred years or so!"]},
 {"who": ["bart", "jocelin"], "is": ["Sells her food, fights for every coin", "Trades with him, fights for every coin"], "keep": [64, 92], "does": "quarrel",
  "deals": """a: {Pay} coins for {goods}? You rob me! / b: Me? I am your friend. Robbers cost more. / a: With a bowl of soup? / b: With bread? Then yes. ~laugh
b: {Goods}, {pay} coins. Because it is you. / a: You say that to everybody! / b: Yes. But I look at you when I say it. ~laugh
a: One coin less! / b: One coin more! / a: ...{Pay}, as always? / b: {Pay}, as always, dear. ~coin""",
  "talks": """b: What did you hear in the tavern? / a: That costs you one onion. / b: Half an onion. / a: Deal! So, the goat... ~laugh
a: There was too little pepper in the bag! / b: There is too much water in your beer. / a: ...The pepper was fine. / b: So was the beer, dear. ~laugh
b: Butter is up two coins. / a: Butter is up NOTHING! / b: One coin. / a: Sit down, eat, and say it again slowly. ~laugh""",
  "says": ["I fight with Jocelin about the price of onions every week. If she said yes at once, I would send for Aldous! | She says she only comes for business. She ate three bowls. That is not business!",
           "Bart bargains with soup. It is very unfair. It is very good soup. | I could get more for my pepper in the city. But nobody in the city keeps a seat for me."]},
 {"who": ["ansel", "rowan"], "is": ["The bravest person he knows", "Likes his questions"], "keep": [66, 96], "does": "tales",
  "talks": """a: Um. Rowan? The big one. Did it have eyelashes? / b: No. / a: Oh. / b: But it blinked. ~heart
a: Tell me again how it looked at you! / b: The way you look at wood. / a: Oh. OH. That is so good. ~heart
a: I made this wolf. Is the back right? / b: The left leg is shorter. He was hurt once. / a: You looked at his LEG? / b: I look at everything. ~dots
b: You walked behind me today. / a: Only to the gate! / b: You stepped on every stick. / a: ...Every one? ~sweat""",
  "says": ["Rowan told me about the big one. She used eleven words. I did not sleep all night. | I want to be brave like Rowan. I practise. Yesterday I said hello to a goose.",
           "Ansel asks good questions. Nobody else asks me what their eyes were like. | He made me a wolf. I know that wolf. I never told him about that one."]},
 {"who": ["tam", "aldous"], "is": ["Will not believe him about the dark", "Is afraid of what he wants to know"], "keep": [38, 60], "does": "quarrel",
  "talks": """a: It is old, Aldous, and it is hungry. / b: It is fog, Tam! Purple fog! / a: Then why will the dog not go near it? / b: ...I must ask the dog. ~dots
b: I will put some of the dark into a bottle! / a: You will NOT open it in this town. / b: Only a little! / a: ALDOUS! ~anger
b: Did you put salt at my door? / a: Yes. / b: It ate my experiment! / a: Good. Then it works. ~laugh
a: I hope it never comes back. / b: I hope I am awake when it does! / a: You frighten me more than the dark. ~sweat""",
  "says": ["Aldous says the dark is only weather. He says it in a room with nine candles. | I shout at Aldous because I like him. He would walk into the dark with a spoon and a smile.",
           "Tam thinks that the dark has teeth. I asked him: how many? He did not laugh. | Do you know what is terrible? Some nights Tam's salt works. I cannot say why. I hate that. I LOVE that!"]},
 {"who": ["godric", "ansel"], "is": ["Learns from him", "Teaches him"], "keep": [66, 98], "does": "lesson",
  "talks": """b: Um. Is this edge good, sir? / a: No. / b: Oh. / a: Better than last week. Give me your knife. ~heart
a: Do not push the blade. Let it fall. / b: Like this? / a: ...Hm. Who showed you that? / b: You did. Yesterday. ~heart
b: I made you. Very small. With a hammer. / a: My arms are not so thick. / b: They are, sir. / a: ...I will keep it. So nobody sees it. ~heart
a: How long did you work on that ear? / b: Two days. / a: Good. That is how long an ear takes. ~dots""",
  "says": ["The boy with the wood has good hands. Do not tell him yet. He would drop something. | I gave Ansel my first knife. It was in the way. That is the only reason.",
           "Godric looked at my dragon for a long time. Then he said: hm. A GOOD hm! | He is not angry. That is only his face. When he is really angry, he is very quiet."]},
]

import town_voices_2
TEXT.update(town_voices_2.TEXT)
PAIRS += town_voices_2.PAIRS


def pairs() -> list:
    out = []
    for p in PAIRS:
        q = dict(p)
        for k in ("talks", "idle", "deals"):
            if k in q:
                q[k] = [talks(l)[0] for l in q[k].split("\n")]
        q["says"] = [[w.strip() for w in s.split(" | ")] for s in q["says"]]
        out.append(q)
    return out
