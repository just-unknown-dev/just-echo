/// Sample transcripts used ONLY by the preview analyzer, until the real
/// on-device speech engine is added. They read like natural, unscripted
/// speech: a few fillers, the occasional restart, and a repeated word here
/// and there, so every detector has something realistic to work with.
library;

/// Free-speech passages for Guided Voice Journaling previews.
const List<String> previewJournalPassages = [
  // 1. A weekend hike
  "So last weekend I finally went on that hike I've been talking about for, "
      "um, months now. My friend Priya picked me up really early, like six in "
      "the morning, which honestly was the hardest part of the whole day. We "
      "drove up to the, I mean, we drove to the trailhead near the lake and it "
      "was just completely quiet. You know that kind of quiet where you can "
      "hear your own footsteps? The first hour was easy, but then the trail got "
      "really steep and I was, uh, definitely regretting skipping the gym. But "
      "when we got to the top, the view was just incredible. You could see the "
      "whole valley and the the clouds were sitting below us. We sat there for "
      "maybe twenty minutes eating sandwiches and not really saying anything. I "
      "think that's what I needed. Just a break from screens and emails and, "
      "um, everything. On the way down we talked about doing it once a month. "
      "I don't know if we'll stick to it, but I really want to. It reminded me "
      "that I feel so much better when I spend time outside.",

  // 2. Presentation nerves
  "Um, today I want to talk about the presentation I gave on Tuesday. I was "
      "really nervous going in, like, more nervous than I expected to be. I'd "
      "practiced it maybe five times, but when I stood up my mind just went, "
      "uh, completely blank for a second. I looked at my first slide and "
      "thought, okay, just read the title. And that actually helped. Once I got "
      "the first sentence out, the rest started to flow. The part about the "
      "budget went fine, but then someone asked a question I hadn't prepared "
      "for and I kind of, I started to, sorry, I started rambling a bit. I "
      "could feel myself talking faster and faster. Looking back, I think I "
      "should have just paused and said, that's a great question, let me think "
      "about it. My manager said afterward that it went well, which was nice "
      "to hear. But I know I can do better. Next time I want to practice the "
      "questions part, not just the slides. And maybe, you know, slow down a "
      "little and breathe.",

  // 3. Grandmother's soup
  "So I've been trying to cook more at home, and this week I made my "
      "grandmother's lentil soup for the first time. She used to make it every "
      "Sunday when I was a kid, and the whole house would smell like, um, cumin "
      "and garlic and something sweet I could never figure out. I called my mom "
      "to get the recipe, and of course there's no real recipe, it's just, you "
      "know, a handful of this and a bit of that. So I kind of guessed. The "
      "first batch was way too salty. Like, really salty. I added more water "
      "and more lentils and it ended up being enough soup for about a week. But "
      "the second time I made it, it was, uh, it was actually really close. I "
      "took a picture and sent it to my mom, and she said it looked just like "
      "the real thing. There's something really comforting about making food "
      "that someone you love used to make. It makes me feel connected to her, "
      "even though she's not here anymore. I think I'll make it every Sunday "
      "too.",

  // 4. Thanking a friend
  "I want to talk about my friend Sam, because I don't think I ever properly "
      "thanked him. A couple of years ago I was going through a really rough "
      "patch. I'd just lost my job and I was, um, honestly not doing great. And "
      "Sam just kept showing up. He didn't make a big deal about it. He'd text "
      "me like, hey, want to grab coffee, or he'd invite me to play basketball "
      "on Saturdays. He never asked too many questions, he just made sure I "
      "wasn't alone. At the time I didn't really realize how much it mattered. "
      "I think I was too, uh, too stuck in my own head. But looking back, those "
      "Saturdays were kind of the thing that kept me going. When I finally got "
      "my new job, he was the first person I told, and he was more excited than "
      "I was. So, Sam, if you ever hear this, thank you. Seriously. You're a "
      "really good friend and I'm lucky to have you.",

  // 5. Working from home
  "So, the question is whether people should work from home or go into the "
      "office. And I think, um, I think the honest answer is it depends on the "
      "person. For me, working from home has been great for focus. I can get "
      "through my to-do list without someone stopping by my desk every ten "
      "minutes. But I've also noticed that I, like, I miss the random "
      "conversations. Some of my best ideas came from just chatting with "
      "someone in the kitchen. You can't really schedule that. So I think a "
      "hybrid setup makes the most sense. Maybe two or three days in the office "
      "for working together and the rest at home for deep work. The tricky part "
      "is making sure everyone's in on the same days, otherwise you go into the "
      "office and you're just on video calls anyway, which is, uh, kind of "
      "pointless. I also think managers need to trust people more. If the work "
      "is getting done, it shouldn't matter where it's happening. That's my "
      "take, anyway.",

  // 6. Learning guitar
  "One thing I really want to do in the next few months is learn to play the "
      "guitar. I've had one sitting in the corner of my room for, um, almost "
      "two years now, and every time I look at it I feel a little guilty. I "
      "think the problem is I always try to learn too much at once. I watch a "
      "video, I try a song, it sounds terrible, and I give up. So this time I "
      "want to, I mean, my plan is to start really small. Like, ten minutes a "
      "day, just chords. No songs for the first couple of weeks. I've read that "
      "showing up every day matters more than how long you practice, so I'm "
      "going to, uh, put it right next to my desk so I actually see it. My goal "
      "is to play one full song by the end of the year. Something simple, maybe "
      "a campfire song. I'd love to be the person who can just pick up a guitar "
      "at a party and play something. That would be, you know, pretty cool.",

  // 7. Lost in Lisbon
  "Okay, so this is a story about the time I got completely lost in Lisbon. "
      "It was my first solo trip and my phone died on the second day. I was "
      "trying to find this little restaurant someone had recommended, and the "
      "streets there are all hills and tiny alleys that, like, loop back on "
      "themselves. After about an hour I realized I had walked past the the "
      "same church three times. I was tired and hungry and kind of embarrassed. "
      "So I finally just walked into a bakery and tried to ask for directions "
      "in my terrible Portuguese. The woman behind the counter laughed, um, not "
      "in a mean way, and she drew me a map on a napkin. Then she gave me a "
      "pastry for free and told me to sit down first. I ended up staying there "
      "for, uh, almost an hour, just watching people come in and out. I never "
      "found the restaurant. But honestly, that bakery is my favorite memory "
      "from the whole trip.",

  // 8. Changing my mind about running
  "Something I changed my mind about this year is, um, running. I always "
      "said I hated running. Like, I would tell people that all the time. It "
      "felt boring and it hurt and I just didn't see the point. But a friend of "
      "mine convinced me to try one of those beginner programs where you, you "
      "alternate walking and running. And the first week was honestly awful. I "
      "was out of breath after one minute. But I kept going, mostly because I "
      "didn't want to let her down. And somewhere around week four, something "
      "changed. I started to look forward to it. Not the running itself, "
      "exactly, but the, uh, the feeling afterward. My head felt clearer. I "
      "slept better. Now I run three times a week, which, if you'd told me that "
      "a year ago, I would have laughed at you. I think the lesson for me is "
      "that I sometimes decide I don't like something before I've really given "
      "it a chance. I want to be, you know, more open to that.",

  // 9. Explaining my job
  "So when people ask what I do, I usually say I work in data, and then I "
      "watch their eyes glaze over. So let me try to explain it better. "
      "Basically, companies collect a lot of information, like, what people "
      "buy, when they visit the website, what they click on. My job is to take "
      "all of that and, um, turn it into answers. Like, why did sales drop in "
      "March? Or which customers are about to leave? It's kind of like being a "
      "detective, except the clues are spreadsheets. The part I love most is "
      "when I find something surprising. Last month I noticed that, uh, "
      "customers who used a certain feature were twice as likely to stay. "
      "Nobody had seen it before. And now the team is building the whole "
      "onboarding around it. So, yeah, it's not as boring as it sounds. I mean, "
      "sometimes it is. But the good days are really good, and I like knowing "
      "that the answers I find actually change what we build.",

  // 10. Coffee on the balcony
  "A simple pleasure I enjoyed today was, um, my morning coffee on the "
      "balcony. It sounds so small, but it was the first sunny morning in about "
      "a week, and I actually took the time to sit outside instead of drinking "
      "it while answering emails. The air was cold but the sun was warm, and "
      "there was this bird on the railing that kept, like, hopping closer to "
      "see if I had any food. I didn't. Sorry, bird. I just sat there for maybe "
      "fifteen minutes and didn't look at my phone at all. And I noticed I felt "
      "calmer for the rest of the day. Even when my, uh, my nine o'clock "
      "meeting ran over, I didn't get as stressed as I usually do. I think I "
      "want to make that a habit. Just fifteen minutes, outside, no phone. It's "
      "such an easy thing to skip, but it really, you know, it really makes a "
      "difference.",

  // 11. An ideal weekend
  "My ideal weekend five years from now would start with, um, waking up "
      "without an alarm. That's the dream, right? I'd like to be living "
      "somewhere closer to nature, maybe a small town near the mountains. "
      "Saturday morning I'd go to the farmers market and buy way too many "
      "vegetables, and then, uh, spend the afternoon cooking something "
      "complicated with friends. In the evening we'd have this long dinner "
      "outside that goes on for hours. Sunday would be slower. Maybe a hike, "
      "maybe reading in a hammock. I think what I'm really describing is, like, "
      "having more time and less rushing. Right now my weekends are kind of a "
      "blur of errands and catching up on sleep. I don't think I need to wait "
      "five years for all of it, though. I could start with the farmers market "
      "this Saturday. And maybe the, I mean, maybe one long dinner a month with "
      "the people I love. Small steps.",

  // 12. The underrated skill of listening
  "I think one of the most underrated skills is, um, listening. Like, really "
      "listening, not just waiting for your turn to talk. I noticed it recently "
      "in a meeting where I was so busy planning what I was going to say that I "
      "completely missed the point someone else was making. And then I said "
      "basically the same thing they'd just said. It was, uh, a little "
      "embarrassing. The best people I've worked with all have this in common. "
      "They ask a question and then they actually wait for the answer. They "
      "don't interrupt. They repeat back what you said so you know they got it. "
      "It makes you feel, you know, respected. I'm trying to practice it now. "
      "When someone's talking, I try to put my phone away and just focus on "
      "them. It's harder than it sounds. My mind wanders a lot. But I think "
      "it's one of those skills that makes everything else easier, at work and "
      "at home.",
];

/// ELI5 explanation templates. `{topic}` is replaced with the topic title.
/// Each contains a few fillers, one restart, and one or two jargon words from
/// `jargonAlternatives` for the jargon detector to find.
const List<String> previewEli5Templates = [
  // 1. The kitchen
  "Okay, so {topic}. Um, the easiest way to think about it is like a big "
      "kitchen. Imagine you're cooking dinner for your whole family. You've got "
      "ingredients, you've got a recipe, and you've got a bunch of steps you "
      "follow in order. {topic} works kind of the same way. There are, uh, "
      "pieces that go in, something happens to them in the middle, and then you "
      "get a result at the end. Now, the people who work on this would probably "
      "talk about the infrastructure behind it, but really that just means the "
      "kitchen itself, the stove and the pots and the counters. So, the main "
      "thing to, I mean, the main thing to remember is it's just a set of steps "
      "that turns one thing into another. And like any recipe, if you skip a "
      "step, you know, it doesn't turn out right.",

  // 2. The block tower
  "So, {topic}. Let me try to explain it like you're five. You know how, um, "
      "when you build a tower with blocks, the bottom blocks have to be strong "
      "so the top doesn't fall over? {topic} is a bit like that. There's a "
      "foundation, and then everything else sits on top of it. Grown-ups "
      "sometimes call that the framework, which is a fancy word for, uh, the "
      "bottom blocks. If the bottom is wobbly, the whole thing gets wobbly. If "
      "it's strong, you can build really, really high. And the cool part is, "
      "once the bottom is set up, lots of people can add their own blocks on "
      "top. So it's, like, it's, sorry, it's a team tower. Everyone helps make "
      "it taller, one block at a time. That's really all it is.",

  // 3. The lemonade stand
  "Alright, {topic}. Um, imagine you have a lemonade stand. You want to sell "
      "as many cups as possible, right? So you start paying attention. Which "
      "days are busy? Which cups do people like? Is it, uh, better to sell big "
      "cups or small cups? {topic} is basically that, but much bigger. People "
      "look at what's happening, and then they try to optimize things, which "
      "just means making them a little bit better each time. And they keep "
      "doing it over and over. So the first week your lemonade stand is okay, "
      "and then the next week it's, I mean, it's a little better, and after a "
      "whole summer it's the best lemonade stand on the street. That's the "
      "idea. Watch, learn, change one small thing, and, you know, try again.",

  // 4. The organized backpack
  "Okay, so how would I explain {topic} to a little kid? Um, I'd say, you "
      "know how you have a, like, a backpack for school? And in the backpack "
      "there are pockets for different things. Your lunch goes in one pocket, "
      "your books in another, your pencils in a tiny one. {topic} is kind of "
      "like a really organized backpack. Everything has its place so you can "
      "find it fast. People who work with it talk about the architecture, "
      "which, uh, just means how the pockets are arranged. If the pockets are a "
      "mess, you spend all day digging around. If they're neat, you grab what "
      "you need right away. So, the whole point is, sorry, the whole point is "
      "being able to find things quickly. That's it, really.",

  // 5. The busy road
  "So, {topic}. Um, picture a busy road with lots of cars. Every car is "
      "carrying a little message from one house to another house. Now, the road "
      "can only fit so many cars at once, right? Grown-ups call that bandwidth, "
      "which just means how wide the road is. If too many cars try to go at the "
      "same time, uh, you get a traffic jam and everything slows down. {topic} "
      "is all about getting those little messages where they need to go "
      "without getting stuck. Sometimes that means building a, I mean, building "
      "a wider road. Sometimes it means sending the cars at different times. "
      "And sometimes it means making the messages smaller so more of them fit. "
      "It's, like, traffic control for information.",

  // 6. The birthday party
  "Okay, let me try {topic}. Um, think about a group of friends planning a "
      "birthday party. One friend brings snacks, one brings games, one "
      "decorates. Nobody does everything, but together it, uh, it turns into a "
      "great party. {topic} works kind of like that. Lots of different parts "
      "each do one job, and they all connect. People in suits might call that "
      "an ecosystem, but it really just means a bunch of pieces that help each "
      "other. If one friend forgets the snacks, the party still happens, but "
      "it's, you know, not as good. So the trick is making sure everyone knows "
      "their job and talks to each other. That's what makes {topic} work. It's, "
      "I mean, it's really just good teamwork.",

  // 7. The jigsaw puzzle
  "Alright, so {topic}. Um, let's say you have a really big jigsaw puzzle, "
      "like a thousand pieces. You wouldn't try to do it all at once, right? "
      "You'd start with the edges, then maybe sort the pieces by color. {topic} "
      "is a lot like that. You take something huge and confusing and you, uh, "
      "break it into small steps. Some people would call those steps an "
      "algorithm, which is a fancy word for, like, a recipe for solving a "
      "problem. First do this, then do that. And because you follow the same "
      "steps every time, you, sorry, you always end up with the finished "
      "picture. It might take a while, but you know you'll get there. That's "
      "basically the whole idea.",

  // 8. The class list
  "So, how do I explain {topic} simply? Um, okay. You know how a teacher "
      "keeps track of who's in class each day? She has a list, and every "
      "morning she checks everyone off. {topic} is kind of like that list, but "
      "for, uh, something much bigger. It keeps track of what's happening so "
      "nobody gets lost or forgotten. Now, experts might say they leverage the "
      "metrics, which just means using the list to make good decisions. Like, "
      "if the teacher notices someone is missing a lot, she can check in with "
      "them. So the list isn't just a list, it's a, I mean, it's a way to help "
      "people. And that's really why {topic} matters. It helps you notice "
      "things, you know, before they turn into problems.",
];
