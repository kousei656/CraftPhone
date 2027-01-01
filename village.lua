-- TURTLE VILLAGE: a mayor, a guard and two gossips
-- Same file on all 4 turtles. First run: village mayor
--   (or: village guard / village gossip1 / village gossip2)
-- Each turtle remembers its role, so after that just: village
-- Its home is wherever it stands when you start it.
-- In chat: "turtles refuel", "turtles stay", "turtles walk"

-- SETTINGS ---------------------------------------------------
local PROTOCOL = "mydc"        -- must be the same on every computer
local HOSTNAME = "main"
local CHAT_RANGE = 24          -- how many blocks away players see them talk
local PARTY_MINUTES = 3        -- they chat with each other this long...
local BREAK_MINUTES = { 6, 8 } -- ...then the AI rests this long (from, to)
local MUTTER_MINUTES = { 4, 9 }-- wait between single gossip lines
local POST_MINUTES = 60        -- about how often a gossip posts on Crafted
local WALK_MINUTES = { 3, 6 }  -- wait between visits to another turtle
local ROAM = true              -- stroll around instead of waiting at home
local ROAM_SECONDS = { 20, 60 }-- rest between strolls (from, to)
local ROAM_BLOCKS = 10         -- how far from home they stroll
local CHEST = { x = -17, y = 40, z = -255 }       -- the recharge chest
local CHEST_FRONT = { x = -17, y = 40, z = -256 } -- free block in front of it
local FUEL_LOW = 200           -- go and refuel below this
local FUEL_FULL = 2000         -- fill up to about this
local USE_AI = true            -- ask the brain computer for answers to players
local AI_TALKS = 0.85          -- how many of the turtles' own chats use the AI (0 to 1)
local GUARD_BLOCKS = 7         -- the guard notices players this close to him
local PASSWORD = "carrot"      -- strangers who say this may pass
local FOLLOW_SECONDS = 45      -- keep talking to a player this long without hearing a name
local GOSSIP_ABOUT_PLAYERS = true -- silly rumors about players who talk to them
local NAMES = { mayor = "Mossworth", guard = "Sarge", gossip1 = "Whispa", gossip2 = "Nosy" }
---------------------------------------------------------------

local ORDER = { "mayor", "guard", "gossip1", "gossip2" }
local COLOUR = { mayor = "&6", guard = "&9", gossip1 = "&d", gossip2 = "&a" }

-- SCRIPT: change or add lines here ----------------------------
-- {player} becomes the name of someone who has talked to the turtles.
-- Lines with {player} are skipped if they don't know anybody yet.

local GOSSIP = {
  "Psst. Don't look now, but the mayor's hat has a smaller hat under it.",
  "I'm not saying the villagers are up to something. I'm saying they go 'hmm' for a REASON.",
  "You didn't hear this from me. You didn't hear it at all. Who are you?",
  "Somebody bought forty-one buckets this week. Nobody needs forty-one buckets.",
  "The guard says he 'patrols' at night. I say he naps standing up.",
  "I know what's under the town square. Ask me again when the mayor isn't looking.",
  "That cow by the fence? Third time this week. Same cow. Different eyes.",
  "Word is the wandering trader isn't wandering. He's FLEEING.",
  "The orb hums a different note when nobody's around. I checked.",
  "I've got a guy who knows a guy who has dirt. Actual dirt. Good price.",
  "They told me the spare chest was empty. Empty chests don't need two locks.",
  "Funny how the lights flicker every time someone says 'budget'.",
  "I never repeat gossip. So listen carefully the first time.",
  "Someone's been leaving carrots at the guard's post. WHO is feeding the guard?",
  "The data center knows what you did. It's just being polite.",
  "I saw a creeper walk past the gate and nod at the guard. NOD.",
  "Three beds in the mayor's house. One mayor. You do the math.",
  "Don't trust the third floorboard. That's all I can say.",
  "A little bat told me something. Then it flew into a wall. But still.",
  "My lawyer says I can't talk about the pumpkin incident. So anyway, the pumpkin.",
  "Every Tuesday, somebody rearranges the flower pots. It's not Tuesday people. It's a signal.",
  "I'm not nosy. I just happen to stand near every important conversation.",
  "There's a door here that wasn't here yesterday. I'm choosing not to open it.",
  "The baker has no oven. THE BAKER HAS NO OVEN.",
  "If anyone asks, we were talking about the weather. Nice weather. Suspiciously nice.",
  "I heard the well goes deeper than they claim. A coin fell in. It hasn't landed.",
  "The mayor won the election with 100 percent of the vote. There are four of us. I voted for a melon.",
  "You smell that? That's a cover-up. Or soup. Could be soup.",
  "Keep walking. Act natural. No, more natural than THAT.",
  "Somebody in this village owns an unregistered llama.",
  "I have a list. You're not on it. Yet.",
  "They say the moon has phases. I say the moon has moods, and she's mad at the guard.",
  "Ask yourself this: who benefits from free bread?",
  "I once saw the mayor pay for cobblestone. PAY. For COBBLESTONE.",
  "The iron golem gave me a flower. I know a bribe when I see one.",
  "There's a chicken around here who has seen everything. She won't talk. I respect it.",
  "I traded a secret for a potato once. Best potato I ever had. Terrible secret.",
  "That wasn't thunder. That's what they WANT you to call it.",
  "{player} walked past the same tree twice. Nobody likes a tree that much.",
  "I saw {player} stare into a chest for a full minute. Like it owed them money.",
  "Between us? {player} talks to turtles. I know. Weird.",
  "{player} jumped three times for no reason. That's code. It has to be code.",
  "Rumor has it {player} once lost a staring contest with an enderman.",
  "{player} says they 'just like fishing'. Sure. And I just like standing here.",
  "I'm not saying {player} is three foxes in armor. I'm saying nobody has checked.",
  "They say {player} names every chicken. And that the chickens remember.",
}

local MUTTER = {
  mayor = {
    "Fine day for a village. My village. Did I mention I'm the mayor?",
    "I hereby declare this spot excellent for standing.",
    "Remember, citizens: every complaint is welcome in the lava box.",
    "Progress! Prosperity! Please stop asking about the buckets.",
    "My door is always open. I can't reach the handle.",
  },
  guard = {
    "All clear. Except for that bush. I'm watching you, bush.",
    "Nobody gets past me. Unless they walk around.",
    "Perimeter secure. Knees tired. I don't have knees.",
    "I was NOT asleep. I was guarding with my eyes closed.",
    "Halt! Oh. It was the wind. MOVE ALONG, WIND.",
  },
}

-- m = mayor, g = guard, a = gossip1, b = gossip2
local TALKS = {
  { "a:Did you see the mayor's new hat?", "b:New? That's his old hat turned around.", "m:It is a CEREMONIAL hat.", "a:Ceremonial. Sure. What ceremony?", "m:The wearing of the hat.", "b:...He's hiding something under it." },
  { "g:Who left the gate open last night?", "a:Not me.", "b:Not me.", "g:I didn't say which gate.", "a:...", "b:We should go.", "g:You can't go. You're turtles. You're parked." },
  { "m:Citizens! The budget is balanced!", "b:Balanced on what?", "m:On a fence post, mostly.", "a:And the forty-one buckets?", "m:No further questions." },
  { "b:Whispa. WHISPA. The cow's back.", "a:The same cow?", "b:Same cow. New bell.", "a:They're upgrading her.", "g:It's just a cow.", "b:That's what the cow wants you to think." },
  { "g:I found a secret tunnel.", "m:No you didn't.", "g:I did, it's right under your-", "m:No. You. Didn't.", "a:Oh, I am posting this SO fast." },
  { "a:They say the orb is watching us.", "b:The orb spins. It's watching EVERYONE. In turns.", "g:It's a decoration.", "a:Then why does it hum when I lie?", "g:It always hums.", "a:And I'm always lying. Think about it." },
  { "m:Guard, report!", "g:Two bats, one suspicious bush, and those two.", "b:We're not suspicious, we're informed.", "g:You sold me a map to my own post.", "b:And did you find it? You're welcome." },
  { "b:I heard someone's running against the mayor.", "m:WHO?", "a:The melon.", "m:The melon has no experience!", "b:The melon has no scandals.", "m:...What does the melon want?" },
  { "g:Password?", "a:We live here.", "g:That's not the password.", "b:Is it 'password'?", "g:...I need to change the password." },
  { "a:What's in the locked chest?", "m:Paperwork.", "b:It mooed.", "m:Loud paperwork." },
  { "m:I'm told someone has been spreading rumors.", "a:Shocking.", "b:Awful. Who told you?", "m:You did. This morning.", "b:Then it's from a reliable source." },
  { "g:It's quiet tonight.", "b:Too quiet.", "g:No, just the normal amount.", "a:That's how it starts, Sarge.", "g:How WHAT starts?", "a:Exactly." },
  { "b:I'd like to report a crime.", "g:Finally! What happened?", "b:The mayor's speech. Yesterday. All of it.", "m:I heard that.", "b:So did everyone. That's the crime." },
  { "a:Mayor, any comment on the pumpkin incident?", "m:There was no pumpkin.", "g:There was a LOT of pumpkin.", "m:Sarge!", "b:I need a bigger notebook." },
  { "m:Let us vote! All in favor of a statue of me?", "g:Is this about the bread again?", "a:What bread?", "m:The motion passes!" },
  { "b:Psst. What do we have on {player}?", "a:Nothing. Totally clean.", "b:NOTHING? That's the most suspicious thing I ever heard.", "g:Leave the visitors alone.", "a:See? Now Sarge is covering for them." },
  { "a:{player} came by today.", "m:Splendid! A tourist!", "b:Or a spy.", "m:Did they buy anything?", "b:No.", "m:...Definitely a spy." },
  { "g:Has anyone seen {player}?", "a:Who's asking?", "g:Me. I'm asking. I just asked.", "b:We want a lawyer.", "g:I just wanted to say hi!" },
}

local POSTS = {
  gossip = {
    "Not naming names, but SOMEONE in this village just bought more buckets.",
    "Good morning to everyone except whoever moved the flower pots.",
    "BREAKING: the mayor has a tunnel. More at 7. Or whenever he stops staring at me.",
    "Unpopular opinion: the melon would be a better mayor.",
    "Like this post if you also heard the well make that noise.",
    "The guard has been 'investigating' the same bush for two days. Is it love?",
    "I know something you don't know. Three likes and I'll tell you. (I won't.)",
    "Day 12 of asking what is in the locked chest. It mooed again.",
    "Seen at midnight: one lantern, two shadows, zero explanations.",
    "Just found out who feeds the guard. Taking this one to my shell.",
    "If you lost a llama, no you didn't. Check your messages.",
    "The orb blinked. Orbs don't blink.",
    "Someone asked me to keep a secret today. Anyway, here's a photo of it. (photo removed by the mayor)",
    "My sources say the wandering trader has a SECOND pair of llamas.",
    "Shoutout to the chicken who saw everything. Stay strong, queen.",
    "I'm not starting drama. I'm just standing near it with a notebook.",
    "Why does the mayor whisper to the cobblestone? What does it whisper BACK?",
    "The bread is free. Nothing is free. Wake up, people.",
    "New rumor dropped. Come to the square. Bring coal.",
    "Poll: is the guard asleep right now? Like for yes. Comment for definitely.",
    "Someone replaced my secret with a slightly worse secret.",
    "I've been told to delete my last post. So here's a new one about the same thing.",
    "Lost: one alibi. If found, please return before sunset.",
    "They fixed the third floorboard. They KNOW I know.",
  },
  mayor = {
    "Proud to announce the village is still here. Great work, everyone.",
    "The rumors about the tunnel are false. Please do not look at the ground.",
    "Office hours today: yes.",
    "I have been re-elected. There was no election. Thank you for your trust.",
    "Town meeting tonight in the square. Agenda: me.",
    "To be clear, the buckets were for WATER.",
    "Visit our village! Four turtles, one orb, very few incidents.",
  },
  guard = {
    "Daily report: 0 crimes. 14 rumors. 1 bush.",
    "Reminder: the gate closes at sunset. I will not be bribed. (Carrots don't count.)",
    "To whoever is leaving carrots: thank you. Also, halt.",
    "Lost my whistle. Please ignore all whistles until further notice.",
    "I arrested the wind today. It got away.",
    "Safety tip: if it hisses, leave.",
    "I am NOT asleep. Stop posting polls.",
  },
}

local COMMENTS = {
  gossip = {
    "Interesting. Very interesting.", "That's not what I heard.", "Saving this for later.",
    "And who ELSE knows about this?", "Screenshot taken.", "Bold of you to post this.",
    "The chicken was right about you.", "Delete this. No wait, leave it up.",
    "My sources say otherwise.", "Tell me more. In person. Bring coal.",
    "So we're just saying it out loud now?", "I have questions. And a notebook.",
  },
  mayor = {
    "The mayor approves this message.", "Splendid! Vote for me.",
    "This makes our village proud.", "No comment. Well, this one.",
  },
  guard = {
    "I've got my eye on this.", "All in order here. Move along.",
    "Is this legal? I'll check.", "Noted in my report.",
  },
}

-- Answers: if the player's message has one of the words, use one of the lines
local REPLIES = {
  gossip = {
    { { "hi", "hello", "hey", "hallo", "yo" }, { "Shh! Not so loud. ...Hi, {me}.", "Oh, it's {me}. We were JUST not talking about you.", "Hey {me}. You didn't see me here." } },
    { { "bye", "goodbye", "cya", "later" }, { "Leaving so soon? Interesting...", "Bye {me}! We'll start talking about you in three, two...", "Go on. I'll be here. Watching. Lovingly." } },
    { { "secret", "secrets", "rumor", "rumors", "gossip", "tell", "news", "tea" }, "GOSSIP" },
    { { "mayor", "mossworth" }, { "The mayor? Three beds, {me}. THREE.", "He once cut a ribbon and kept both halves.", "Ask him about the buckets and watch his hat." } },
    { { "guard", "sarge" }, { "Sarge? Sweet guy. Asleep since Thursday.", "He arrested a bush. The bush made bail.", "He's in love with the wind. It's complicated." } },
    { { "orb", "data", "server", "computer" }, { "The orb knows. The orb ALWAYS knows.", "That computer room hums at night. So do I. We're not related." } },
    { { "lie", "lies", "lying", "liar", "true" }, { "I have never lied. That was my first one.", "It's not lying if you raise one eyebrow. I don't have eyebrows." } },
    { { "who", "what", "why", "how", "where" }, { "Good question. Dangerous question.", "I could tell you, {me}, but then the chicken would know.", "Who sent you?", "That information costs one potato." } },
    { { "thanks", "thank", "ty" }, { "Don't thank me. We never spoke.", "You owe me one, {me}. I write these down." } },
    { {}, { "Mm-hm. And you'd swear to that, {me}?", "Say that again, but slower. I'm taking notes.", "Wow. Can I quote you on that?", "That's exactly what a guilty person would say.", "Interesting choice of words, {me}." } },
  },
  mayor = {
    { { "hi", "hello", "hey", "hallo", "yo" }, { "Welcome to our village, {me}!", "Ah, {me}! My favorite voter.", "Greetings, {me}. Please admire the square." } },
    { { "bye", "goodbye", "cya", "later" }, { "Farewell, {me}! Tell others about us. The good parts.", "Safe travels, {me}!" } },
    { { "tunnel", "bucket", "buckets", "hat", "pumpkin", "beds", "chest" }, { "Who told you about that? ...I mean, about what?", "No further questions, {me}.", "Oh look, a bird! *turns around*" } },
    { { "gossip", "rumor", "rumors", "whispa", "nosy" }, { "Lies! Mostly. Which one?", "Don't listen to those two. They think a cow is a spy." } },
    { { "vote", "election", "melon" }, { "I'm ahead in the polls. The melon is close behind.", "A vote for me is a vote for me!" } },
    { { "thanks", "thank", "ty" }, { "You're welcome! Remember this at the next election.", "Anything for a citizen, {me}." } },
    { { "help", "who", "what", "where", "how", "why" }, { "An excellent question! Next question.", "I'll form a committee about that, {me}.", "Ask Sarge. He has a clipboard. I think it's empty." } },
    { {}, { "Wise words, {me}. I'll take credit for them.", "I agree completely. What did you say?", "The village thanks you for your input.", "Wonderful. I'll put it in the suggestion lava." } },
  },
  guard = {
    { { "hi", "hello", "hey", "hallo", "yo" }, "GREET" },
    { { "bye", "goodbye", "cya", "later" }, { "Stay safe out there, {me}.", "Leaving the perimeter. Noted." } },
    { { "password" }, { "I can't tell you the password. It's 'carrot'. WAIT.", "Nice try, {me}." } },
    { { "carrot", "carrots" }, { "Carrots? Where? I mean... that would be bribery.", "I accept no bribes. Leave them by the bush." } },
    { { "creeper", "zombie", "skeleton", "mob", "mobs", "monster" }, { "WHERE? Stand behind me, {me}! Actually, stand in front.", "I'm trained for this. I read half a book about it." } },
    { { "gossip", "whispa", "nosy", "rumor" }, { "Those two? Fourteen reports. Today.", "Don't tell them anything, {me}. They have a notebook." } },
    { { "asleep", "sleep", "sleeping", "nap" }, { "I was NOT asleep.", "Guards don't sleep. We blink slowly." } },
    { { "thanks", "thank", "ty" }, { "Just doing my duty, {me}.", "That's why I wear the invisible badge." } },
    { {}, { "I'll be adding that to my report, {me}.", "Is that a threat or a greeting?", "Hmm. Suspicious, but legal.", "Carry on, {me}. Slowly." } },
  },
}
local GREET_STRANGER = { "HALT! Who goes there? {me}? Never heard of you.", "State your business, {me}. I'm watching your hands.", "A stranger! Keep your pockets where I can see them." }
local GREET_FRIEND = { "Oh, it's you, {me}. Go on in.", "{me}! All quiet today. Except the gossips.", "Evening, {me}. Or morning. I've been here a while." }
local INTERRUPT = { "Don't tell them that!", "Wait, you KNOW about that?", "Allegedly. ALLEGEDLY.", "I heard it was worse.", "Shh, the bush is listening.", "That's not even the best part.", "Who else is hearing this?" }
local LEAVE_ME = { "Fine, {me}. You're off the list. ...One of the lists.", "Okay, {me}. No more rumors about you. That's boring, but okay." }
local GO_REFUEL = {
  gossip = { "Snack time. Nobody say anything interesting while I'm gone.", "Off to the chest. Save me the good rumors.", "I'm going to 'refuel'. Wink. No, really, I'm hungry." },
  mayor = { "The mayor requires charcoal. Official business.", "Make way! Hungry mayor coming through!", "I shall now dine at the public chest." },
  guard = { "Leaving my post for charcoal. Nobody commit crimes.", "Refueling. Back in one minute. I'm counting.", "Permission to snack? Permission granted." },
}
local ALREADY_FULL = {
  gossip = { "I'm full. Of charcoal AND secrets." }, mayor = { "No thank you, I've had plenty." }, guard = { "Fuel is fine. Staying alert." },
}
local CHEST_EMPTY = {
  gossip = { "The chest has no fuel. I'm not saying the mayor ate it. I'm just looking at him.", "No charcoal left. Somebody's been snacking. I WILL find out who." },
  mayor = { "The chest has no fuel! I blame the previous mayor. Who was also me.", "Citizens, we need charcoal. Budget: zero." },
  guard = { "We've been robbed! Or we need more charcoal. Probably robbed.", "Chest has no fuel. This goes in the report." },
}
local EXCUSE_ME = {
  gossip = { "Excuse me, secrets coming through.", "You're standing on my shortcut." },
  mayor = { "Make way for the mayor, please!", "Pardon me, citizen." },
  guard = { "Clear the path!", "Step aside, please." },
}
local VISIT = {
  gossip = { "Psst. You alone?", "I came as fast as I could. Which is not very.", "Okay, don't panic, but I heard something.", "Act normal. Pretend we're talking about bricks.", "I was never here. How are you?" },
  mayor = { "Just checking on my favorite citizen!", "Can I count on your vote?", "Lovely corner you have here. I may tax it.", "Shaking hands, kissing babies. Do you have either?" },
  guard = { "Routine inspection. Turn out your pockets.", "Everything quiet here?", "Checkpoint. Password?", "I heard a noise. Was it you?" },
}
local VISITED = {
  gossip = { "Were you followed?", "Whatever it is, I already told everyone.", "Closer. No, not THAT close.", "I didn't do it. What was it?" },
  mayor = { "Ah, a visitor! Do you have an appointment?", "Splendid to see you. Don't look in the chest.", "I'm very busy. Please, stay all day." },
  guard = { "Halt! Oh, it's you.", "State your business. Slowly.", "I was awake the whole time." },
}
local GUARD_FRIEND = { "Welcome back, {me}. Everything is quiet.", "{me}! Go right in. The bush behaved today.", "At ease, {me}. I was awake the whole time.", "Good to see you, {me}. No carrots yet?", "Boss {me} on site! Everybody look busy!" }
local GUARD_HALT = { "HALT, {me}! This is a restricted basement.", "Stop right there, {me}! Turtles only.", "Freeze, {me}! State your business.", "Not one more step, {me}!" }
local GUARD_BLOCK = { "Password, {me}? Think orange. Think crunchy.", "Nobody gets past me, {me}. What's the password?", "I'm standing here on purpose, {me}. Password?", "You shall not... just tell me the password, {me}." }
local GUARD_WARN = { "Still waiting, {me}. I have all day. I'm a turtle.", "This goes in my report, {me}. Page fourteen.", "I'm watching you, {me}. Both of my eyes are.", "Last warning, {me}! The one before was also last." }
local GUARD_PASS = { "Correct. You may pass, {me}. Touch nothing orange.", "That's it! Go ahead, {me}. Who told you?", "Password accepted, {me}. I need to change it again." }
local GUARD_LEFT = { "And stay out, {me}! ...Or come back with carrots.", "{me} has left. The perimeter is safe.", "Good choice, {me}." }
-- Mystery: {thief} did it, {a} and {b} are innocent. Two traces point to the thief.
local MYSTERY = {
  stolen = { "the golden bucket", "the mayor's second hat", "the last pumpkin pie", "the village bell", "my secret tunnel map", "the melon's campaign speech" },
  crumbs = { "carrot crumbs", "cookie crumbs", "potato peels", "pumpkin seeds", "cake crumbs" },
  paint = { "red paint", "blue paint", "purple paint", "yellow paint", "green paint" },
  start = "NEW CASE! Somebody stole {stolen}! Detective {me}, question Sarge, Whispa and Nosy. Ask me for a clue, then tell me who you accuse!",
  scene = { "At the scene we found {crumbs} and {paint}. The thief left BOTH. Ask the others what they know.", "Remember, detective: the thief had {crumbs} AND {paint}. Somebody innocent may only have one of them." },
  eater = { "{crumbs}? Fine, yes, I snack on that. But there is no paint on me. Look!", "I saw {thief} next to the bucket of {paint} that evening. Just saying.", "I was snacking at home. Ask anybody. Well, nobody saw me. But still." },
  painter = { "Yes, there's {paint} on me. I painted the fence! I don't even like snacks.", "{thief} was munching something that night. Sounded a lot like {crumbs}.", "I was at the fence until sunset. The paint was still wet." },
  thief = { "Me? No crumbs, no paint, no idea what you mean. Nice weather.", "If you ask me, {eater} looks guilty. Very guilty. Look at that face.", "I was asleep. Deeply asleep. I even remember being asleep." },
  right = "{thief}! You found the thief, {me}, and {stolen} is back. Case closed!",
  wrong = "{name}? No, {me}, that's not it. {left}",
  over = "The thief got away! It was {thief} all along. Better luck next time, detectives.",
  post = "Case closed! Detective {me} found out that {thief} stole {stolen}. Three cheers!",
}
local DELIVER = { "One order for {me}: {what}! No refunds, no questions.", "Delivery for {me}! {what}. I didn't look inside. I looked a little.", "Here, {me}: {what}. Tips are paid in secrets." }
local DELIVER_FAIL = { "I can't reach you, {me}. Your {what} is in the pickup chest.", "Too many walls, {me}. I left your {what} in the pickup chest." }
-- END OF SCRIPT -------------------------------------------------

math.randomseed(os.epoch("utc") + os.getComputerID() * 7919)

-- Role ----------------------------------------------------------
local ROLE_FILE, MEMORY_FILE = "/village_role", "/village_memory"

local function readFile(path)
  if not fs.exists(path) then return nil end
  local f = fs.open(path, "r")
  local text = f.readAll()
  f.close()
  return text
end

local function writeFile(path, text)
  local f = fs.open(path, "w")
  f.write(text)
  f.close()
end

local argument = ...
if argument == "home" then -- forget an unfinished walk, live here from now on
  if fs.exists("/village_away") then fs.delete("/village_away") end
  argument = nil
end
local role = argument or readFile(ROLE_FILE)
if not NAMES[role or ""] then
  print("Which one is this turtle?")
  print("Type: village mayor")
  print("  or: village guard")
  print("  or: village gossip1")
  print("  or: village gossip2")
  return
end
writeFile(ROLE_FILE, role)
local kind = role:match("gossip") or role
local myName = NAMES[role]
if not os.getComputerLabel() then os.setComputerLabel(myName) end

local function log(text) print(os.date("%H:%M") .. " " .. text) end

-- Hardware --------------------------------------------------------
local chatBox = peripheral.find("chatBox") or peripheral.find("chat_box")
if not chatBox then error("No chat box on this turtle", 0) end

if not peripheral.find("modem") then
  -- Put on a modem from the inventory, on the side without the chat box
  for slot = 1, 16 do
    local item = turtle.getItemDetail(slot)
    if item and item.name:find("modem") then
      turtle.select(slot)
      local left = tostring(peripheral.getType("left"))
      if left:lower():find("chat") then turtle.equipRight() else turtle.equipLeft() end
      break
    end
  end
end
peripheral.find("modem", rednet.open)
local connected = rednet.isOpen()
if not connected then
  print("No modem: this turtle only talks to players.")
  print("Put an ender modem in its inventory and")
  print("restart to join the others and Crafted.")
end

-- Memory ------------------------------------------------------------
local memory = textutils.unserialize(readFile(MEMORY_FILE) or "") or {}
memory.players = memory.players or {}  -- name = how often they talked to a turtle
memory.quiet = memory.quiet or {}      -- players who don't want rumors
local function saveMemory() writeFile(MEMORY_FILE, textutils.serialize(memory)) end

local function somePlayer()
  if not GOSSIP_ABOUT_PLAYERS then return nil end
  local names = {}
  for name in pairs(memory.players) do
    if not memory.quiet[name] then names[#names + 1] = name end
  end
  return names[1] and names[math.random(#names)]
end

-- Picking lines without repeating until all were used ------------------
local bags = {}
local function pick(list, player)
  local bag = bags[list]
  for _ = 1, 2 do
    if not bag or #bag == 0 then
      bag = {}
      for i = 1, #list do bag[i] = i end
      for i = #bag, 2, -1 do
        local j = math.random(i)
        bag[i], bag[j] = bag[j], bag[i]
      end
      bags[list] = bag
    end
    for i = #bag, 1, -1 do
      local text = list[bag[i]]
      if player or not text:find("{player}", 1, true) then
        table.remove(bag, i)
        return (text:gsub("{player}", player or ""))
      end
    end
    bag = nil
  end
end

-- The two gossips each get their own half, so they don't say the same things
local function myShare(list)
  if kind ~= "gossip" then return list end
  local half = {}
  for i = role == "gossip1" and 1 or 2, #list, 2 do half[#half + 1] = list[i] end
  return half
end
local mutters = myShare(kind == "gossip" and GOSSIP or MUTTER[kind])
local posts = myShare(POSTS[kind])

-- Speaking ----------------------------------------------------------------
local queue = {}
local walking, wiggling = false, false
local lastHeard = -100 -- when anyone in the village last said something

local function say(text, wait)
  if text then queue[#queue + 1] = { text = text, at = os.clock() + (wait or 0) } end
end

local newStyle = false
local function send(text)
  -- Newer versions of the mod take a table, older ones a list of values
  if not newStyle then
    local ok, sent = pcall(chatBox.sendMessage, text, myName, "[]", COLOUR[role], CHAT_RANGE)
    if ok then return sent end
    newStyle = true
  end
  local ok, sent = pcall(chatBox.sendMessage, text,
    { prefix = myName, brackets = "[]", bracketColor = COLOUR[role], range = CHAT_RANGE })
  return ok and sent
end

local function speaker()
  while true do
    local nextLine = queue[1]
    if nextLine and os.clock() >= nextLine.at then
      table.remove(queue, 1)
      if not send(nextLine.text) then
        sleep(1.5)
        send(nextLine.text)
      end
      lastHeard = os.clock()
      log(nextLine.text)
      -- A little wiggle while talking
      if not walking then
        wiggling = true
        turtle.turnLeft()
        turtle.turnRight()
        wiggling = false
      end
      sleep(1.2)
    else
      sleep(0.2)
    end
  end
end

local function minutes(range) return (range[1] + math.random() * (range[2] - range[1])) * 60 end

local orders = {}   -- things to do on the next walk
local function order(name) -- "refuel", "stay" or "walk"
  if name == "refuel" then
    orders.refuel, orders.asked = true, true
  else
    memory.stay = name == "stay"
    saveMemory()
    log(memory.stay and "Staying at home" or "Walking around again")
  end
end

-- Talking with players ---------------------------------------------------------
local talkedAt = -100    -- when a player last talked to me
local playerTime = -100  -- when a player last talked to any turtle
local lastTalk = {} -- player = when they last talked to me

local function answer(player, words)
  local fallback
  for _, entry in ipairs(REPLIES[kind]) do
    local keywords, lines = entry[1], entry[2]
    if #keywords == 0 then fallback = lines end
    for _, word in ipairs(keywords) do
      -- Ignore my own name and job, or they'd always count as the topic
      if words[word] and word ~= myName:lower() and (word ~= kind or kind == "gossip") then return lines, word end
    end
  end
  return fallback, nil
end

-- Real things that happened, to gossip about
local happened, extraPosts = {}, {}
local function note(text)
  for _, old in ipairs(happened) do if old == text then return end end
  happened[#happened + 1] = text
  while #happened > 6 do table.remove(happened, 1) end
end

-- The murder mystery (well, the theft mystery) ------------------------------
local case -- { thief, eater, painter, stolen, crumbs, paint, ends }
local broadcast -- defined further down
local SUSPECTS = { "guard", "gossip1", "gossip2" }
local said = {}

local function fill(text, me, more)
  local values = { me = me, stolen = MYSTERY.stolen[case.stolen], crumbs = MYSTERY.crumbs[case.crumbs], paint = MYSTERY.paint[case.paint],
    thief = NAMES[case.thief], eater = NAMES[case.eater], painter = NAMES[case.painter] }
  text = text:gsub("{(%a+)}", function(k) return more and more[k] or values[k] end)
  return (text:gsub("^%l", string.upper))
end

local function setCase(c) -- only takes known values, so nobody can sneak in text
  if type(c) ~= "table" then return end
  local count = 0
  for _, s in ipairs(SUSPECTS) do if c.thief == s or c.eater == s or c.painter == s then count = count + 1 end end
  if count ~= 3 or not (MYSTERY.stolen[c.stolen] and MYSTERY.crumbs[c.crumbs] and MYSTERY.paint[c.paint]) then return end
  case = { thief = c.thief, eater = c.eater, painter = c.painter, stolen = c.stolen, crumbs = c.crumbs, paint = c.paint,
    ends = os.clock() + 2400, wrong = 0 }
  said = {}
end

local ASKING = { "clue", "clues", "saw", "see", "seen", "know", "knew", "night", "evening", "alibi", "thief", "stole", "stolen", "steal",
  "mystery", "crime", "crumbs", "paint", "where", "who", "what", "guilty", "happened", "case", "hint", "evidence" }

-- Gives back true if the message belonged to the mystery
local function mystery(player, words, target)
  if case and os.clock() > case.ends then case = nil end
  local startWord = words.start or words.new or words.begin or words.play or words.another
  if (words.mystery or words.murder) and (startWord or target == "mayor") then
    if kind == "mayor" then
      if case then
        say(fill("We still have an open case, {me}! {stolen} is missing. Ask me for a clue.", player), 0.8)
      else
        local s = { "guard", "gossip1", "gossip2" }
        for i = 3, 2, -1 do local j = math.random(i) s[i], s[j] = s[j], s[i] end
        local c = { thief = s[1], eater = s[2], painter = s[3], stolen = math.random(#MYSTERY.stolen),
          crumbs = math.random(#MYSTERY.crumbs), paint = math.random(#MYSTERY.paint) }
        setCase(c)
        broadcast({ case = c })
        say(fill(MYSTERY.start, player), 0.8)
      end
    end
    return true
  end
  -- "i accuse nosy", or told to the mayor: "nosy did it", "sarge is the thief"
  local accuses = words.accuse or words.accused or words.accusing or words.arrest
  if not accuses and target == "mayor" and not (words.who or words.what or words.did and words.you) then
    local name = words.guard
    for _, s in ipairs(SUSPECTS) do name = name or words[NAMES[s]:lower()] end
    accuses = name and (words.thief or words.murderer or words.killer or words.culprit or words.guilty or words.did and words.it)
  end
  if not case then
    if not accuses then return false end
    if kind == "mayor" then say("There is no open case, " .. player .. "! Say: mayor start a mystery", 0.8) end
    return true
  end
  if accuses then
    if kind ~= "mayor" then return true end
    local name
    for _, s in ipairs(SUSPECTS) do if words[NAMES[s]:lower()] then name = s end end
    if words.guard then name = name or "guard" end
    if not name then
      say("Who do you accuse? Sarge, Whispa or Nosy?", 0.8)
    elseif name == case.thief then
      say(fill(MYSTERY.right, player), 0.8)
      extraPosts[#extraPosts + 1] = fill(MYSTERY.post, player)
      case = nil
      broadcast({ caseClosed = true })
    else
      case.wrong = case.wrong + 1
      if case.wrong >= 2 then
        say(fill(MYSTERY.over, player), 0.8)
        case = nil
        broadcast({ caseClosed = true })
      else
        say(fill(MYSTERY.wrong, player, { name = NAMES[name], left = "You have one more try!" }), 0.8)
      end
    end
    return true
  end
  if target ~= role then return false end
  local asks = false
  for _, word in ipairs(ASKING) do asks = asks or words[word] end
  if not asks then return false end
  local lines = role == case.thief and MYSTERY.thief or role == case.eater and MYSTERY.eater
    or role == case.painter and MYSTERY.painter or MYSTERY.scene
  said[player] = (said[player] or 0) % #lines + 1
  say(fill(lines[said[player]], player), 0.8)
  return true
end

-- Guard duty: who is near, and may they be here?
local seen = {} -- player = { near, friend, passed, told, ... }
local function checkPassword(player, words)
  local s = seen[player]
  if not (s and s.near and not s.friend and not s.passed and words[PASSWORD:lower()]) then return false end
  s.passed = os.clock() + 1800
  s.chase = nil
  say((pick(GUARD_PASS):gsub("{me}", player)), 0.8)
  return true
end

local questions = {} -- for the AI
local function onChat(player, message)
  if type(player) ~= "string" or type(message) ~= "string" then return end
  local plain = message:lower():gsub("'", ""):gsub("[^%w_]+", " ")
  plain = plain:gsub("^ ", "")
  local words = {}
  for word in plain:gmatch("%S+") do words[word] = true end

  -- Who is being talked to?
  local target
  for word in plain:gmatch("%S+") do -- whoever is named first
    for _, r in ipairs(ORDER) do
      if word == NAMES[r]:lower() then target = r end
    end
    if word == "mayor" or word == "guard" then target = target or word
    elseif word == "gossip" or word == "gossips" then target = target or (#message % 2 == 0 and "gossip1" or "gossip2") end
    if target then break end
  end

  if words.turtles or target == role then
    for _, name in ipairs({ "refuel", "stay", "walk" }) do
      if words[name] then return order(name) end
    end
  end

  if plain:find("dont gossip") or plain:find("stop gossip") or plain:find("no gossip") then
    if target or lastTalk[player] then
      memory.quiet[player] = true
      saveMemory()
      if kind == "gossip" and (target == role or (not target and lastTalk[player]) or target == "mayor" and role == "gossip1") then
        say((pick(LEAVE_ME):gsub("{me}", player)), 1)
      end
      return
    end
  end

  if kind == "guard" and checkPassword(player, words) then return end
  -- While a case is open, "what did you see?" also works without the name
  local asked = target or (case and os.clock() - (lastTalk[player] or -100) < FOLLOW_SECONDS and role) or nil
  if mystery(player, words, asked) then
    if asked == role then lastTalk[player], talkedAt = os.clock(), os.clock() elseif target then lastTalk[player] = nil end
    playerTime = os.clock()
    return
  end

  local visits = memory.players[player] or 0
  if target then
    memory.players[player] = visits + 1
    saveMemory()
  end

  local lines, word = answer(player, words)
  local following = not target and (word or USE_AI)
    and os.clock() - (lastTalk[player] or -100) < (USE_AI and FOLLOW_SECONDS or 20)
  if target then playerTime = os.clock() end
  if target == role or following then
    log(player .. ": " .. message)
    talkedAt = os.clock()
    playerTime = os.clock()
    -- "bye" ends the conversation
    lastTalk[player] = not (words.bye or words.goodbye or words.cya) and os.clock() or nil
    if lines == "GOSSIP" then lines = mutters
    elseif lines == "GREET" then lines = visits >= 3 and GREET_FRIEND or GREET_STRANGER end
    local about = somePlayer()
    if about == player then about = nil end
    local scripted = pick(lines, about):gsub("{me}", player)
    if USE_AI and #questions < 3 then
      questions[#questions + 1] = { player = player, message = message:gsub("^%$", ""), scripted = scripted }
    else
      say(scripted, 0.8)
    end
  elseif target then
    lastTalk[player] = nil -- they're talking to someone else now
    if kind == "gossip" and target:find("gossip") and math.random() < 0.35 then
      say(pick(INTERRUPT), 4)
    end
  end
end

-- A message can arrive twice: heard by this turtle and passed on by the brain
local lastMessage, lastMessageTime = nil, -100
local function hear(player, message)
  local both = tostring(player) .. "\n" .. tostring(message)
  if both == lastMessage and os.clock() - lastMessageTime < 4 then return end
  lastMessage, lastMessageTime = both, os.clock()
  local ok, err = pcall(onChat, player, message)
  if not ok then log("Error: " .. tostring(err)) end
end

local function listenToPlayers()
  while true do
    local _, player, message, third = os.pullEvent("chat")
    -- Newer versions of the mod put the player's long ID first
    if type(player) == "string" and #player == 36 and player:find("^%x+%-%x+%-%x+%-%x+%-%x+$") then
      player, message = message, third
    end
    hear(player, message)
  end
end

-- Normal (grey) turtles can't always hear chat, so the brain passes it on
local function listenToBrain()
  while true do
    local _, msg = rednet.receive(PROTOCOL .. "_chat")
    if type(msg) == "table" then hear(msg.player, msg.message) end
  end
end

-- Real answers from the AI, or the scripted line if it doesn't work ------------------
local function callBrain(brain, msg, seconds)
  local channel = PROTOCOL .. "_brain"
  local rid = math.random(1, 1000000000)
  msg.rid = rid
  rednet.send(brain, msg, channel)
  local deadline = os.clock() + seconds
  while true do
    local left = deadline - os.clock()
    if left <= 0 then return nil, "the brain did not reply" end
    local id, answer = rednet.receive(channel, left)
    if id == brain and type(answer) == "table" and answer.rid == rid then return answer end
  end
end

local function askBrain(brain, msg, seconds)
  local answer, problem = callBrain(brain, msg, seconds)
  if not answer then return nil, problem end
  if type(answer.reply) ~= "string" then return nil, tostring(answer.err) end
  local text = answer.reply:gsub("[^\32-\126]", ""):sub(1, 200)
  return text ~= "" and text or nil
end

local function findBrain()
  return USE_AI and rednet.isOpen() and rednet.lookup(PROTOCOL .. "_brain", "brain") or nil
end

local function thinking()
  local brain, nextLook = nil, 0
  while true do
    local question = table.remove(questions, 1)
    if question then
      if not brain and rednet.isOpen() and os.clock() >= nextLook then
        brain = findBrain()
        nextLook = os.clock() + 10
        if not brain then log("AI: no brain computer found") end
      end
      local answer, problem
      if brain then
        log("AI: asking brain #" .. brain)
        answer, problem = askBrain(brain, { ask = role, player = question.player,
          message = question.message:sub(1, 200) }, 30)
        if not answer then
          log("AI: " .. tostring(problem or "empty answer"))
          brain = nil
        end
      end
      say(answer or question.scripted)
    else
      sleep(0.2)
    end
  end
end

-- Talking with each other ----------------------------------------------------------
local CHANNEL = PROTOCOL .. "_village"
local LETTER = { m = "mayor", g = "guard", a = "gossip1", b = "gossip2" }
local alive = {}

local function isAlive(r)
  return r == role or (alive[r] and os.clock() - alive[r] < 15)
end

local function leader()
  for _, r in ipairs(ORDER) do
    if isAlive(r) then return r end
  end
end

-- Only one turtle walks at a time. The leader decides whose turn it is.
local home, spot, homes = nil, nil, {} -- spot = where it stands right now
local walker, walkerSeen, granted = nil, 0, false
local nextParty = 0 -- when the next round of conversations starts

local function wayIsFree(r)
  if walking then return r == role end
  return not walker or walker == r or os.clock() - walkerSeen > 15
end

function broadcast(msg)
  msg.role = role
  if connected then rednet.broadcast(msg, CHANNEL) end
end

-- Only line numbers are sent, so nobody can make the turtles say their own text
local function playLine(talk, number, player)
  local line = TALKS[talk] and TALKS[talk][number]
  if not line then return end
  lastHeard = os.clock()
  local who, text = line:match("^(%a):(.*)$")
  if LETTER[who] ~= role then return end
  if text:find("{player}", 1, true) then
    if not (player and memory.players[player]) or memory.quiet[player] then player = "that visitor" end
    text = text:gsub("{player}", player)
  end
  say(text)
end

-- Lines of a chat written by the AI: every turtle gets its own from the brain
local aiLines = {}
local function playAILine(talk, number, who)
  lastHeard = os.clock()
  if who == role then aiLines[#aiLines + 1] = { talk = talk, line = number } end
end

local function fetchLines()
  local brain
  while true do
    local wanted = table.remove(aiLines, 1)
    if wanted then
      brain = brain or findBrain()
      local text = brain and askBrain(brain, { talk = wanted.talk, line = wanted.line }, 4)
      if text then say(text) else brain = nil end
    else
      sleep(0.2)
    end
  end
end

local function listenToVillage()
  if not connected then while true do sleep(3600) end end
  while true do
    local id, msg = rednet.receive(CHANNEL)
    if type(msg) == "table" and msg.order == "refuel" then
      order("refuel") -- the button on the phone
    elseif type(msg) == "table" and type(msg.deliver) == "table" then
      local d = msg.deliver
      local function good(p) return type(p) == "table" and tonumber(p.x) and tonumber(p.y) and tonumber(p.z) end
      if good(d.chest) and good(d.front) and good(d.to) and type(d.player) == "string" and type(d.what) == "string" then
        -- The first of these that is awake goes
        for _, r in ipairs({ "gossip2", "gossip1", "mayor" }) do
          if isAlive(r) then
            if r == role then orders.deliver = d end
            break
          end
        end
      end
    elseif type(msg) == "table" and NAMES[msg.role] then
      if msg.role == role and msg.here then
        log("Turtle " .. id .. " is also " .. role .. "! Give it another role.")
      end
      alive[msg.role] = os.clock()
      if tonumber(msg.rest) then nextParty = os.clock() + math.min(3600, tonumber(msg.rest)) end
      if msg.ai then playAILine(msg.ai, msg.line, msg.who) end
      if msg.talk then playLine(msg.talk, msg.line, msg.player) end
      local h = msg.home
      if type(h) == "table" and tonumber(h.x) and tonumber(h.y) and tonumber(h.z) then
        homes[msg.role] = h
      end
      if msg.walking then walker, walkerSeen = msg.role, os.clock() end
      if msg.done and walker == msg.role then walker = nil end
      if msg.want and leader() == role and wayIsFree(msg.role) then
        walker, walkerSeen = msg.role, os.clock()
        broadcast({ grant = msg.role })
      end
      if msg.grant == role then granted = true
      elseif NAMES[msg.grant or ""] then walker, walkerSeen = msg.grant, os.clock() end
      if msg.case and msg.role == "mayor" then setCase(msg.case) end
      if msg.caseClosed and msg.role == "mayor" then case = nil end
      if msg.visit == role and not walking then say(pick(VISITED[kind]), 3) end
    end
  end
end

local function heartbeat()
  while true do
    broadcast({ here = true, walking = walking, home = not walking and spot or nil })
    sleep(5)
  end
end

local function possibleTalks(player)
  local list = {}
  for i, talk in ipairs(TALKS) do
    local ok = true
    for _, line in ipairs(talk) do
      if not isAlive(LETTER[line:sub(1, 1)]) then ok = false end
      if line:find("{player}", 1, true) and not player then ok = false end
    end
    if ok then list[#list + 1] = i end
  end
  return list
end

-- A new conversation written by the AI. Gives back false if that didn't work.
local function aiTalk()
  local brain = findBrain()
  if not brain then return false end
  local roles = {}
  for _, r in ipairs(ORDER) do
    if isAlive(r) then roles[#roles + 1] = r end
  end
  if #roles < 2 then return false end
  -- Sometimes only two or three of them talk
  while #roles > 2 and math.random() < 0.4 do table.remove(roles, math.random(#roles)) end
  local answer, problem = callBrain(brain, { roles = roles, events = #happened > 0 and happened or nil }, 35)
  if not answer or type(answer.plan) ~= "table" or #answer.plan == 0 then
    log("AI talk: " .. tostring(problem or answer and answer.err))
    return false
  end
  for number, line in ipairs(answer.plan) do
    if os.clock() - playerTime < 15 then break end -- a player wants to talk
    broadcast({ ai = answer.talk, line = number, who = line.role })
    playAILine(answer.talk, number, line.role)
    sleep(3 + (tonumber(line.length) or 60) * 0.04)
  end
  return true
end

-- The first turtle in ORDER that is awake starts the conversations
local usedTalks = {}
local function conversation()
  if math.random() < AI_TALKS and aiTalk() then return end
  local player = somePlayer()
  local options, fresh = possibleTalks(player), {}
  for _, i in ipairs(options) do
    if not usedTalks[i] then fresh[#fresh + 1] = i end
  end
  if #fresh == 0 then usedTalks, fresh = {}, options end
  if #fresh == 0 then return end
  local talk = fresh[math.random(#fresh)]
  usedTalks[talk] = true
  for number, line in ipairs(TALKS[talk]) do
    broadcast({ talk = talk, line = number, player = player })
    playLine(talk, number, player)
    sleep(2.5 + #line * 0.03)
  end
end

local function conversations()
  sleep(20)
  while true do
    if leader() == role and os.clock() >= nextParty then
      local stop = os.clock() + PARTY_MINUTES * 60
      while os.clock() < stop and leader() == role do
        if os.clock() - playerTime < 40 then
          sleep(3) -- let players finish first
        else
          conversation()
          sleep(6 + math.random() * 8)
        end
      end
      -- Everybody remembers the break, in case another turtle takes over
      local rest = minutes(BREAK_MINUTES)
      nextParty = os.clock() + rest
      broadcast({ rest = rest })
    end
    sleep(2)
  end
end

local function muttering()
  while true do
    sleep(minutes(MUTTER_MINUTES) * (kind == "gossip" and 1 or 2))
    while os.clock() - lastHeard < 12 do sleep(5) end
    say(pick(mutters, somePlayer()))
  end
end

-- Walking ----------------------------------------------------------------------------
-- Directions: 0 north (-z), 1 east (+x), 2 south (+z), 3 west (-x)
local DX, DZ = { [0] = 0, 1, 0, -1 }, { [0] = -1, 0, 1, 0 }
local HOME_FILE, AWAY_FILE = "/village_home", "/village_away"
local margin = 8         -- how far around it may look for a way
local floorSpots = {}    -- places it has already been to
local knownSpot = {}
local pos, facing        -- where am I
local walls = {}         -- blocks it bumped into
local excused = -100
local forgotWalls = -10000

local function key(x, y, z) return x .. "," .. y .. "," .. z end
local function same(a, b) return a.x == b.x and a.y == b.y and a.z == b.z end
local function distance(a, b)
  return math.abs(a.x - b.x) + math.abs(a.y - b.y) + math.abs(a.z - b.z)
end

local function fuel()
  local level = turtle.getFuelLevel()
  return level == "unlimited" and math.huge or level
end

local function remember(p)
  local k = key(p.x, p.y, p.z)
  if home and p.y == home.y and not knownSpot[k] and distance(p, home) <= ROAM_BLOCKS * 1.5 then
    knownSpot[k] = true
    floorSpots[#floorSpots + 1] = p
  end
end

local function locate()
  local x, y, z = gps.locate(2)
  if not x then return nil end
  return { x = math.floor(x + 0.5), y = math.floor(y + 0.5), z = math.floor(z + 0.5) }
end

local function face(direction)
  local turns = (direction - facing) % 4
  if turns == 3 then
    turtle.turnLeft()
  else
    for _ = 1, turns do turtle.turnRight() end
  end
  facing = direction
end

-- Burn coal it already carries
local function eatFromInventory()
  for slot = 1, 16 do
    local item = turtle.getItemDetail(slot)
    if item and item.name:find("coal") then
      turtle.select(slot)
      while fuel() < FUEL_FULL and turtle.refuel(1) do end
    end
  end
end

-- Find out position and direction by taking one step
local function calibrate()
  local start = locate()
  if not start then return false, "No GPS signal" end
  for turned = 0, 3 do
    if turtle.forward() then
      local now = locate()
      pos = now
      if not now then
        turtle.back()
        for _ = 1, turned do turtle.turnLeft() end
        return false, "No GPS signal"
      end
      for d = 0, 3 do
        if start.x + DX[d] == now.x and start.z + DZ[d] == now.z then facing = d end
      end
      if not facing then return false, "GPS numbers look wrong, check gps host" end
      if turtle.back() then pos = start end
      return true, start, (facing - turned) % 4
    end
    turtle.turnRight()
  end
  return false, "No room to move, or no fuel"
end

-- Shortest way that avoids known walls (A* search)
local function findWay(isGoal, target, blocked)
  local low = { x = math.min(pos.x, target.x) - margin, y = math.min(pos.y, target.y),
    z = math.min(pos.z, target.z) - margin }
  local high = { x = math.max(pos.x, target.x) + margin, y = math.max(pos.y, target.y) + 1,
    z = math.max(pos.z, target.z) + margin }
  local floorY = low.y
  local heap, best, from, done = {}, {}, {}, {}

  local function push(node)
    local i = #heap + 1
    heap[i] = node
    while i > 1 do
      local up = math.floor(i / 2)
      if heap[up].f <= heap[i].f then break end
      heap[up], heap[i] = heap[i], heap[up]
      i = up
    end
  end
  local function pop()
    local top, last = heap[1], table.remove(heap)
    if #heap > 0 then
      heap[1] = last
      local i = 1
      while true do
        local small, left = i, i * 2
        if heap[left] and heap[left].f < heap[small].f then small = left end
        if heap[left + 1] and heap[left + 1].f < heap[small].f then small = left + 1 end
        if small == i then break end
        heap[small], heap[i] = heap[i], heap[small]
        i = small
      end
    end
    return top
  end

  best[key(pos.x, pos.y, pos.z)] = 0
  push({ x = pos.x, y = pos.y, z = pos.z, g = 0, f = distance(pos, target) })
  while #heap > 0 do
    local n = pop()
    local k = key(n.x, n.y, n.z)
    if not done[k] then
      done[k] = true
      if isGoal(n) then
        local way = {}
        while from[k] do
          table.insert(way, 1, from[k].move)
          k = from[k].k
        end
        return way
      end
      for move = 0, 5 do -- 4 = up, 5 = down
        local x = n.x + (DX[move] or 0)
        local y = n.y + (move == 4 and 1 or move == 5 and -1 or 0)
        local z = n.z + (DZ[move] or 0)
        local nk = key(x, y, z)
        if x >= low.x and x <= high.x and y >= low.y and y <= high.y
          and z >= low.z and z <= high.z and not walls[nk] and not blocked[nk] then
          -- Flying costs extra, so they stay on the floor if they can
          local g = n.g + (move > 3 and 2 or 1) + (y > floorY and 0.5 or 0)
          if not best[nk] or g < best[nk] then
            best[nk] = g
            from[nk] = { k = k, move = move }
            push({ x = x, y = y, z = z, g = g, f = g + distance({ x = x, y = y, z = z }, target) })
          end
        end
      end
    end
  end
end

local function step(move, blocked)
  local go, detect, inspect = turtle.forward, turtle.detect, turtle.inspect
  if move == 4 then go, detect, inspect = turtle.up, turtle.detectUp, turtle.inspectUp
  elseif move == 5 then go, detect, inspect = turtle.down, turtle.detectDown, turtle.inspectDown
  else face(move) end
  local x = pos.x + (DX[move] or 0)
  local y = pos.y + (move == 4 and 1 or move == 5 and -1 or 0)
  local z = pos.z + (DZ[move] or 0)
  for _ = 1, 6 do
    if go() then
      pos = { x = x, y = y, z = z }
      remember(pos)
      return true
    end
    if fuel() < 1 then return false end
    if detect() then
      local _, block = inspect()
      if type(block) == "table" and tostring(block.name):find("turtle") then
        blocked[key(x, y, z)] = true
      else
        walls[key(x, y, z)] = true
      end
      return true
    end
    -- Not a block, so somebody is standing there
    if os.clock() - excused > 20 then
      excused = os.clock()
      say(pick(EXCUSE_ME[kind]))
    end
    sleep(1)
  end
  blocked[key(x, y, z)] = true
  return true
end

local function walkTo(target, nextTo, most)
  local function isGoal(n)
    if not nextTo then return same(n, target) end
    return n.y == target.y and distance(n, target) == 1
  end
  local retried = false
  local blocked
  local function reset()
    blocked = { [key(CHEST.x, CHEST.y, CHEST.z)] = true }
    for r, h in pairs(homes) do
      if r ~= role and isAlive(r) then blocked[key(h.x, h.y, h.z)] = true end
    end
  end
  reset()
  for _ = 1, most or 200 do
    if isGoal(pos) then return true end
    if fuel() < 1 then return false, "out of fuel" end
    local way = findWay(isGoal, target, blocked)
    if way and way[1] then
      if not step(way[1], blocked) then return false, "out of fuel" end
    elseif not retried and not most and os.clock() - forgotWalls > 1800 then
      -- Maybe something was moved away since: forget the walls and look again
      retried, walls, forgotWalls = true, {}, os.clock()
      reset()
      sleep(3)
    else
      return false, "no way through"
    end
  end
  return false, "got lost"
end

local function waitForTurn()
  granted = false
  for _ = 1, 150 do
    if leader() == role then
      if wayIsFree(role) then
        walker, walkerSeen = role, os.clock()
        broadcast({ grant = role })
        return true
      end
    else
      broadcast({ want = true })
    end
    for _ = 1, 4 do
      sleep(0.5)
      if granted then return true end
    end
  end
  return false
end

-- Wait for a turn, do something, walk home again (or stay out)
local function trip(action, stayOut, urgent)
  if not urgent and not waitForTurn() then return end
  walking = true
  while wiggling do sleep(0.1) end
  broadcast({ here = true, walking = true })
  local ok, err = pcall(action)
  if not ok and err == "Terminated" then error(err, 0) end
  if not ok then log("Walk problem: " .. tostring(err)) end
  if home and pos and facing and not stayOut then
    for try = 1, 3 do
      pos = locate() or pos
      local arrived, why = walkTo(home)
      if arrived then
        face(home.f)
        if fs.exists(AWAY_FILE) then fs.delete(AWAY_FILE) end
        break
      end
      log("Can't get home: " .. why)
      if why == "out of fuel" then say("Help! I'm out of fuel. Can someone give me charcoal?") break end
      if try < 3 then sleep(5) end
    end
  end
  walking = false
  walker = nil
  spot = pos
  broadcast({ done = true, home = spot })
end

local function refuelAtChest()
  local ok, why = walkTo(CHEST_FRONT)
  if not ok then log("Can't reach the chest: " .. why) return nil end
  for d = 0, 3 do
    if pos.x + DX[d] == CHEST.x and pos.z + DZ[d] == CHEST.z then face(d) end
  end
  if not turtle.detect() then log("There is no chest here") return false end
  for slot = 1, 16 do
    if turtle.getItemCount(slot) == 0 then turtle.select(slot) break end
  end
  if turtle.getItemCount() > 0 then log("No empty slot for fuel") return false end
  while fuel() < FUEL_FULL do
    local want = math.max(1, math.min(16, math.ceil((FUEL_FULL - fuel()) / 80)))
    if not turtle.suck(want) then break end
    local before = fuel()
    while fuel() < FUEL_FULL and turtle.refuel(1) do end
    if turtle.getItemCount() > 0 then turtle.drop() end -- leftovers and empty buckets
    if fuel() == before then break end                  -- that wasn't fuel
  end
  if fuel() < FUEL_LOW then
    say(pick(CHEST_EMPTY[kind]))
    return false
  end
  log("Refueled to " .. fuel())
  return true
end

-- Walk to a random spot, mostly places it knows, sometimes somewhere new
local function stroll()
  local target
  for _ = 1, 20 do
    local p
    if #floorSpots > 5 and math.random() < 0.65 then
      p = floorSpots[math.random(#floorSpots)]
    else
      p = { x = home.x + math.random(-ROAM_BLOCKS, ROAM_BLOCKS), y = home.y,
        z = home.z + math.random(-ROAM_BLOCKS, ROAM_BLOCKS) }
    end
    local far = distance(p, pos)
    if far >= 3 and far <= 16 and not walls[key(p.x, p.y, p.z)]
      and distance(p, CHEST_FRONT) > 1 then target = p break end
  end
  if not target then return end
  margin = 3
  local arrived = walkTo(target, false, 40)
  if not arrived and #floorSpots > 0 then
    -- Couldn't get there: go and stand somewhere it knows
    walkTo(floorSpots[math.random(#floorSpots)], false, 60)
  end
  margin = 8
  if math.random() < 0.6 then face(math.random(0, 3)) end
end

local function visitSomeone()
  local options = {}
  for r in pairs(homes) do
    if r ~= role and isAlive(r) then
      options[#options + 1] = r
      -- The gossips mostly visit each other
      if kind == "gossip" and r:find("gossip") then
        options[#options + 1] = r
        options[#options + 1] = r
      end
    end
  end
  for _ = 1, kind == "guard" and 2 or 1 do
    if #options == 0 then return end
    local index = math.random(#options)
    local host = options[index]
    local h = homes[host]
    if distance(pos, h) > 64 then return end
    if walkTo(h, true) then
      for d = 0, 3 do
        if pos.x + DX[d] == h.x and pos.z + DZ[d] == h.z then face(d) end
      end
      say(pick(VISIT[kind]))
      broadcast({ visit = host })
      sleep(8)
    end
    table.remove(options, index)
  end
end

-- Bring something from the pickup chest to a player
local function faceTo(target)
  for d = 0, 3 do
    if pos.x + DX[d] == target.x and pos.z + DZ[d] == target.z then face(d) return turtle.detect() end
  end
end

local function bringOrder(d)
  local function text(list) 
    local me, what = d.player:gsub("[^%w_]", ""), d.what:gsub("[^%w ]", "")
    return (pick(list):gsub("{me}", (me)):gsub("{what}", (what:sub(1, 50))))
  end
  local fine, slots = false, {}
  if walkTo(d.front) and faceTo(d.chest) then
    for slot = 1, 16 do
      if turtle.getItemCount(slot) == 0 and #slots < 5 then
        turtle.select(slot)
        if not turtle.suck(64) then break end
        slots[#slots + 1] = slot
      end
    end
    if #slots > 0 then
      local to = { x = d.to.x, y = d.to.y, z = d.to.z }
      if math.abs(to.y - pos.y) <= 1 then to.y = pos.y end
      fine = distance(pos, to) <= 1 or walkTo(to, true)
      if fine then
        for f = 0, 3 do if pos.x + DX[f] == to.x and pos.z + DZ[f] == to.z then face(f) end end
      else
        walkTo(d.front)
        faceTo(d.chest)
      end
      say(text(fine and DELIVER or DELIVER_FAIL))
      for _, slot in ipairs(slots) do
        turtle.select(slot)
        turtle.drop()
      end
      turtle.select(1)
      if fine then sleep(3) end
    end
  end
  broadcast({ delivered = d.number, fine = fine })
end

-- Stay close while a stranger is here
local function guarding()
  for _, s in pairs(seen) do
    if s.near and not s.friend and not s.passed then return true end
  end
  return false
end

-- The guard walks up to a stranger and stands in the way
local function someoneToStop()
  for name, s in pairs(seen) do
    if s.chase and s.near then return name, s end
  end
end

local function stopStranger(name, s)
  s.chase = nil
  if not s.x then return end
  for _ = 1, 3 do -- they may keep moving
    local target = { x = math.floor(s.x), y = math.floor(s.y), z = math.floor(s.z) }
    if math.abs(target.y - pos.y) > 1 or distance(target, pos) > 20 then break end
    target.y = pos.y
    margin = 4
    if distance(target, pos) > 1 then walkTo(target, true, 25) end
    margin = 8
    for d = 0, 3 do
      if pos.x + DX[d] == target.x and pos.z + DZ[d] == target.z then face(d) end
    end
    sleep(0.5)
    if not s.near or distance({ x = math.floor(s.x), y = pos.y, z = math.floor(s.z) }, pos) <= 2 then break end
  end
  if s.near and not s.passed and s.told == 0 then say((pick(GUARD_BLOCK):gsub("{me}", name))) end
end

local function setUpHome()
  if fuel() < FUEL_LOW then eatFromInventory() end
  if fuel() < 2 then return false, "No fuel. Give me charcoal and I'll start walking" end
  local ok, start, direction = false, "No turn yet", nil
  if not waitForTurn() then return false, start end
  walking = true
  while wiggling do sleep(0.1) end
  ok, start, direction = calibrate()
  walking = false
  walker = nil
  broadcast({ done = true })
  if not ok then return false, start end
  local saved = textutils.unserialize(readFile(HOME_FILE) or "")
  if fs.exists(AWAY_FILE) and type(saved) == "table" then
    home = saved -- it was stopped during a walk, so go back
  else
    home = { x = start.x, y = start.y, z = start.z, f = direction }
    writeFile(HOME_FILE, textutils.serialize(home))
  end
  spot = pos
  remember(home)
  log("Home is " .. key(home.x, home.y, home.z))
  return true
end

local function walks()
  if not connected then while true do sleep(3600) end end
  sleep(18 + math.random() * 5) -- first find out who else is here
  while true do
    local ok, why = setUpHome()
    if ok then break end
    log(why)
    sleep(60)
  end
  if not same(pos, home) then trip(function() end) end
  local nextVisit = os.clock() + minutes(WALK_MINUTES)
  local nextRefuel, nextStroll = 0, 0
  while true do
    sleep(1)
    if fuel() < FUEL_LOW then
      eatFromInventory()
      if fuel() < FUEL_LOW and os.clock() >= nextRefuel then orders.refuel = true end
    end
    if orders.again and os.clock() >= orders.again then orders.refuel = true end
    local stranger, info = someoneToStop()
    if stranger and fuel() > 30 then
      trip(function()
        writeFile(AWAY_FILE, "guard")
        stopStranger(stranger, info)
      end, true, true)
      nextStroll = os.clock() + 20
    elseif orders.deliver and fuel() > 60 then
      local d = orders.deliver
      orders.deliver = nil
      trip(function()
        writeFile(AWAY_FILE, "delivery")
        bringOrder(d)
      end, ROAM)
    elseif orders.refuel then
      orders.again = nil
      local asked = orders.asked
      orders.refuel, orders.asked = nil, nil
      if fuel() >= FUEL_FULL * 0.9 then
        if asked then say(pick(ALREADY_FULL[kind])) end
      elseif distance(pos, CHEST_FRONT) > 64 then
        log("The chest is too far away")
      elseif fuel() < distance(pos, CHEST_FRONT) then
        say("I can't make it to the chest. Can someone give me charcoal?")
        nextRefuel = os.clock() + 600
      else
        local tryAgain = false
        trip(function()
          writeFile(AWAY_FILE, "refuel")
          say(pick(GO_REFUEL[kind]))
          local result = refuelAtChest()
          if result == nil then -- somebody is in the way, try again soon
            tryAgain, nextRefuel = true, os.clock() + 40
          elseif not result then
            nextRefuel = os.clock() + 300
          end
        end)
        orders.refuel, orders.asked = nil, nil -- asked again meanwhile: already done
        orders.again = tryAgain and nextRefuel or nil
      end
    elseif not same(pos, home) and fuel() > 0 and (memory.stay or not ROAM or fuel() < FUEL_LOW) then
      trip(function() sleep(20) end)
    elseif os.clock() >= nextVisit and not guarding() then
      nextVisit = os.clock() + minutes(WALK_MINUTES)
      if not memory.stay and fuel() >= FUEL_LOW and os.clock() - lastHeard > 12 then
        trip(function()
          writeFile(AWAY_FILE, "visit")
          visitSomeone()
        end, ROAM)
      end
    elseif ROAM and not memory.stay and not guarding() and os.clock() >= nextStroll and fuel() >= FUEL_LOW
      and os.clock() - talkedAt > FOLLOW_SECONDS then -- don't walk off during a chat with a player
      trip(function()
        writeFile(AWAY_FILE, "stroll")
        stroll()
      end, true)
      nextStroll = os.clock() + ROAM_SECONDS[1] + math.random() * (ROAM_SECONDS[2] - ROAM_SECONDS[1])
    end
  end
end

-- Crafted ------------------------------------------------------------------------------
local function request(server, msg)
  msg.rid = math.random(1, 1000000000)
  rednet.send(server, msg, PROTOCOL)
  local deadline = os.clock() + 3
  while true do
    local left = deadline - os.clock()
    if left <= 0 then return { ok = false, err = "No answer" } end
    local id, reply = rednet.receive(PROTOCOL, left)
    if id == server and type(reply) == "table" and reply.rid == msg.rid then return reply end
  end
end

local function joinCrafted()
  local server = rednet.lookup(PROTOCOL, HOSTNAME)
  if not server then return nil end
  for try = 1, 5 do
    local name = try == 1 and myName or myName .. try
    local reply = request(server, { cmd = "register", name = name })
    if reply.ok then return server, reply.name end
    if reply.err ~= "Name is taken" then return nil end
    sleep(1)
  end
end

local function guardDuty()
  local lastVisit = {}
  while true do
    local _, msg = rednet.receive(PROTOCOL .. "_players")
    if type(msg) == "table" and type(msg.players) == "table" then
      for _, p in ipairs(msg.players) do -- everybody remembers who came by
        if type(p) == "table" and type(p.name) == "string" and p.name:match("^[%w_]+$") and #p.name <= 20 then
          if GOSSIP_ABOUT_PLAYERS and not memory.quiet[p.name] and os.clock() - (lastVisit[p.name] or -1000) > 900 then
            note(p.name .. " came to visit the village" .. (p.friend and "" or " and Sarge was suspicious"))
          end
          lastVisit[p.name] = os.clock()
        end
      end
    end
    if kind == "guard" and type(msg) == "table" and type(msg.players) == "table" then
      local now, close = os.clock(), {}
      for _, p in ipairs(msg.players) do
        if type(p) == "table" and type(p.name) == "string" and p.name:match("^[%w_]+$") and #p.name <= 20 then
          local away = 0 -- without a position: near the detector counts
          local at = spot
          if at and tonumber(p.x) and tonumber(p.y) and tonumber(p.z) then
            away = math.max(math.abs(p.x - at.x - 0.5), math.abs(p.z - at.z - 0.5), math.abs(p.y - at.y) * 2)
          end
          local s = seen[p.name] or { lastNear = -1000 }
          seen[p.name] = s
          s.friend = p.friend == true
          s.x, s.y, s.z = tonumber(p.x), tonumber(p.y), tonumber(p.z)
          if s.passed and now > s.passed then s.passed = nil end
          -- A bit further to leave than to arrive, so he doesn't flicker
          if away <= GUARD_BLOCKS + (s.near and 3 or 0) then
            close[p.name] = true
            if not s.near then
              s.near = true
              local isNew = now - s.lastNear > 240
              if s.friend then
                if isNew then say((pick(GUARD_FRIEND):gsub("{me}", p.name))) end
              elseif not s.passed then
                say((pick(GUARD_HALT):gsub("{me}", p.name)))
                s.told, s.chase, s.nextWarning = 0, true, now + 15
                playerTime = now -- the others stop chatting
              end
            elseif not s.friend and not s.passed and s.told < 3 and now >= s.nextWarning then
              s.told, s.nextWarning = s.told + 1, now + 25
              s.chase = true
              say((pick(GUARD_WARN):gsub("{me}", p.name)))
            end
            s.lastNear = now
          end
        end
      end
      for name, s in pairs(seen) do
        if s.near and not close[name] and now - s.lastNear > 5 then
          s.near, s.chase = false, nil
          if not s.friend and not s.passed then say((pick(GUARD_LEFT):gsub("{me}", name))) end
        end
      end
    end
  end
end

local function crafted()
  if not connected then while true do sleep(3600) end end
  local turtles = {}
  for _, name in pairs(NAMES) do turtles[name] = true end
  local wait = POST_MINUTES * 60 * (kind == "gossip" and 1 or 2)
  local nextPost = os.clock() + wait * (0.05 + math.random() * 0.4)
  local newest, rev
  while true do
    local server, name = joinCrafted()
    if server then log("On Crafted as " .. name) else sleep(60) end
    while server do
      if #extraPosts > 0 then
        request(server, { cmd = "post", text = table.remove(extraPosts, 1) })
        sleep(1.5)
      end
      if os.clock() >= nextPost then
        local reply = request(server, { cmd = "post", text = pick(posts, somePlayer()) })
        if reply.ok then
          nextPost = os.clock() + wait * (0.7 + math.random() * 0.6)
          log("Posted on Crafted")
        else
          nextPost = os.clock() + 60
        end
      end
      local reply = request(server, { cmd = "feed", rev = rev })
      if not reply.ok then
        server = nil
      elseif not reply.same then
        rev = reply.rev
        local top = reply.posts[1] and reply.posts[1].id or 0
        for _, post in ipairs(reply.posts) do
          if newest and post.id > newest and post.from ~= name then
            local byTurtle = turtles[post.from]
            if not byTurtle and not memory.quiet[post.from] then
              local text = tostring(post.text):gsub("[^\32-\126]", ""):sub(1, 80)
              note(post.from .. " posted " .. (post.pic and "a photo " or "") .. "on Crafted" .. (text ~= "" and ": " .. text or ""))
            end
            if math.random() < (byTurtle and 0.25 or 0.5) then
              sleep(3 + math.random() * 20)
              request(server, { cmd = "like", post = post.id })
            end
            if math.random() < (byTurtle and 0.25 or (kind == "gossip" and 0.6 or 0.25)) then
              sleep(5 + math.random() * 25)
              request(server, { cmd = "comment", post = post.id, text = pick(COMMENTS[kind]) })
            end
          end
        end
        newest = top
      end
      sleep(20)
    end
  end
end

term.clear()
term.setCursorPos(1, 1)
print(myName .. " (" .. role .. ") is awake, AI " .. (USE_AI and "on" or "off") .. ", v10")
parallel.waitForAny(speaker, listenToPlayers, listenToBrain, listenToVillage, heartbeat,
  conversations, muttering, crafted, walks, thinking, fetchLines, guardDuty)
