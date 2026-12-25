class_name Story
## The demo's story, kept in one place so it's easy to edit.
## A page is [speaker, text, button]. The button is optional ("Next").
## "%s" in a page is your name (Game.hero()), filled in by named().

## The night you wake on the tower road with no memory (Main._cold_open).
## The first words, on a black screen:
const COLD_OPEN_VOICE := "...Again."
## Mira finds you; the second page asks your name.
const COLD_OPEN_MIRA := [
	["Elder Mira", "Easy now. You're safe. I found you lying on the tower road, cold as stone.\n\nWhat's your name?", "I... don't know."],
]
const NAME_ASK := "Then choose one. A name is a good place to start."
const COLD_OPEN_NAMED := [
	["Elder Mira", "%s. That's a good name.\n\nCome on, %s. Let's get you somewhere warm.", "Okay"],
]
const SEASON_LATER := "One season later..."

## The opening scene: the Ashen Banner walks through Tansybrook on its way to
## the Nether Tower. Main plays these around the Banner walking in, Garrick
## kicking over Pim's cart, Wren's spell knocking you down (and the tower's
## light flickering around you), and the Banner leaving.
const PROLOGUE_ARRIVE := [
	["Garrick", "Out of the way, merchant. The Ashen Banner is passing through.", "Hey!"],
]
const PROLOGUE_CART := [
	["Pim the Merchant", "My potions! A whole week of brewing...", "Pick that up."],
	["Marshal Corvin", "The Ashen Banner climbs the Nether Tower, farmhand. Nobody has ever climbed it higher.\n\nWe don't stop for carts. Or for farmhands.", "You do today."],
]
const PROLOGUE_KNOCKED := [
	["Wren", "...That should have knocked them out cold. Something caught my spell.", "Ugh..."],
	["Ilse", "Corvin. That light. It's the tower's."],
	["Marshal Corvin", "...Have we met before, farmhand?", "I don't remember."],
	["Marshal Corvin", "The tower knows you. It only does that with climbers it has met before.", "I've never been inside."],
	["Marshal Corvin", "Then climb, and find out why it remembers you.", "I'll be there."],
]
const PROLOGUE_MIRA := [
	["Elder Mira", "%s! Are you hurt? Pim is fine, thanks to you. That was the Ashen Banner, the strongest party in the realm.", "That light..."],
	["Elder Mira", "I saw it too. The same light was on you the night I found you on the tower road.\n\nThey say whoever reaches the top of the Nether Tower may ask it for one wish. Anything at all.", "Even who I am?"],
	["Elder Mira", "Even that. But Vex only lets people into the tower once they've proven themselves. Start small: Guild Master Lio will help you choose a job. Then come and see me.", "Okay"],
]

## Before each Ashen Banner fight, the first time you reach that floor.
const BANNER_BEFORE := {
	10: [
		["Garrick", "Well, well. The farmhand from Tansybrook! Corvin said you might turn up.\n\nYou want floor 11? Get through the three of us first."],
		["Ilse", "Don't worry. If you fall, I'll patch you up afterwards. After we win, of course.", "Fight!"],
	],
	20: [
		["Garrick", "Funny. I could swear we've done this before.", "Done what?"],
		["Vey", "So you're the one Garrick keeps grumbling about. I'm Vey.\n\nBlink and you'll miss me. Most people do.", "Fight!"],
	],
	30: [
		["Dorran", "Before we start. You've seen him too, haven't you? The hooded one. He's been on every floor we've climbed.\n\nI don't like things I can't hold a line against."],
		["Dorran", "I am Dorran. I hold the line for the Banner, and nobody gets past the line.\n\nShow me how hard you can push.", "Fight!"],
	],
	40: [
		["Wren", "Still in your old gear? Gaspar forges better pieces once you've cleared this floor. If you clear it.\n\nCan you feel it? The tower is changing. Past this floor, the monsters learn new tricks. So do we.", "Fight!"],
	],
	50: [
		["Garrick", "Floor 50. I'll admit it: I lost a bet over you."],
		["Ilse", "We've learned skill remodels since you last saw us. Watch out for Wren's Meteor and my Sanctuary."],
		["Dorran", "No holding back this time. Banner, take your places!", "Fight!"],
	],
}

## After you beat the Banner on a floor for the first time.
const BANNER_AFTER := {
	10: [["Ilse", "...You've improved. A lot. Corvin will want to hear about this."]],
	20: [["Vey", "Fast. Not fast enough to catch Corvin, though. Nobody is."]],
	30: [["Dorran", "The line broke. That hasn't happened in a long time.\n\nClimb on. You've earned it."]],
	40: [
		["Wren", "Fine. You've earned a little respect. A very little."],
		["Ilse", "Be careful up there. The tower keeps more than it gives back."],
	],
}

## The end of the demo: beating the Banner on floor 50.
const FINALE := [
	["Marshal Corvin", "Fifty floors.\n\nWhen Wren knocked you down in Tansybrook, I didn't think you'd reach floor five.", "Surprised?"],
	["Marshal Corvin", "Pleasantly. Above here, the tower stops playing fair: the monsters grow meaner every floor, and so will we.\n\nI'll be waiting at the very top, floor 200. Don't keep me waiting.", "See you there."],
]


## Right after Corvin leaves floor 50: a hooded figure strikes you down.
const HOODED := [
	["???", "Fifty floors... The tower has been watching you, little climber.", "Who's there?"],
	["???", "You want to know who you are? Ask the tower what it keeps.", "What it keeps?"],
	["???", "The tower keeps what it takes. Let's see if it wants to keep you.\n\nGoodnight, %s. I chose that name too.", "..."],
]

## You wake in Tansybrook: what rebirth means from now on (no numbers).
const MARKED := [
	["Marked by the tower", "You wake in the middle of Tansybrook with everything you carried. Someone struck you down on floor 50, but the tower would not let you die: the strike left its mark on you.\n\nFrom now on, if you fall above floor 50, you'll be reborn: you wake here again at level 1. You keep your gear, your cards and card fragments, and a little of your strength from every life. Your gold, items and job levels stay behind.\n\nAbove floor 50 the tower grows harder with every floor. Each life, you'll climb a little further.", "I understand"],
]


## After a rebirth: where the new life starts and where your ghost waits.
static func reborn_text(life: int, fell_on: int, start: int) -> String:
	return "Life %d begins. You fell on floor %d, and the tower brought you back.\n\nYou're level 1 again, with your gear, your cards and fragments, and a little more strength than last time. The tower kept your gold, your items and what you'd learned: your job levels. Who you are is still yours... for now.\n\nYour climb starts again from floor %d. Your past self is waiting on floor %d." % [life, fell_on, start, fell_on]


## The hooded figure's journal: a torn page drops each time your total
## floors climbed (every floor cleared, in every life) passes another
## PAGE_EVERY. The writer is you, many lives from now; the pages never say
## so until the last one.
const PAGE_EVERY := 100
const PAGES := [
	"They tell you the tower keeps what it takes. Nobody tells you it keeps count.\n\nI fell on floor 97 and woke in the middle of Tansybrook, with my sword, my cards and empty pockets. Elder Mira didn't recognise the look on my face. I didn't either.\n\nI still don't remember anything from before the night she found me on the tower road.\n\nI'm writing this down because I think I'll need to remember it. Something tells me I'll be doing this again.",
	"I met myself today, on floor 97.\n\nHe fought the way I did a life ago: too greedy with potions, always chasing the healer. I knew every move before he made it. It still took me two tries. When he fell, he looked relieved.\n\nI'm starting to think the tower keeps us so we can practise on ourselves.",
	"Ilse stopped me on floor 60, before the fight. \"You again,\" she said. Not \"the farmhand\". Not \"Corvin said you'd come\". You again.\n\nI've never met her on floor 60. Not in this life, anyway.\n\nI asked Garrick how long they've been climbing. He laughed and said, \"Since before your grandmother was born, farmhand.\" I don't think he was joking.",
	"Corvin let me sit by his fire tonight. He doesn't sleep. I don't think he can.\n\nHe told me the tower once offered him a deal: stay at the top and never fall again. He took it, and he hasn't left floor 200 since. \"It will offer you something too,\" he said. \"When it does, ask what it keeps.\"\n\nI didn't tell him I'd heard those words before. From a hooded stranger, on floor 50, the day I first died.",
	"The tower grew a floor last night. I counted them on the way up: two hundred and one. Nobody in town noticed. Nobody ever does.\n\nEvery life the tower keeps, it builds a little higher. My ghosts aren't wandering. They're bricks.\n\nI've been reborn forty times now. I'm stronger than Corvin, stronger than anyone. And I still can't reach the top, because the top keeps moving.",
	"I can't remember Mira's face.\n\nI remember the square, Brann dozing by the fountain, Garrick knocking me flat on my first morning while Wren laughed. But Mira is only a voice now. Every life, the tower keeps a little more of me than I keep of it. Strength comes back. Faces don't.\n\nIf anyone finds these pages: write your names down somewhere. All of them.",
	"I've made a decision.\n\nI can't reach the top. Every time I climb higher, I remember less of why I started. But someone with my strength and none of my mistakes could.\n\nSo I'll find a climber who reminds me of who I was. I'll wait for them on floor 50, and I'll do to them what was done to me.",
	"Today I struck down a farmhand on floor 50.\n\nThey had just beaten the Ashen Banner, with Brann at their side, the way I used to. Corvin said goodbye to them the way he once said goodbye to me. When they saw my hood, they asked who I was. I told them what I was told: the tower keeps what it takes.\n\nThey'll hate me. Good. Hate climbs.",
	"My hands are going pale, like the ghosts.\n\nI think the tower wants me for a floor of its own. When the last of me is gone, there'll be one more floor above 200, and something with my face waiting on it.\n\nI'm not afraid of that. I'm afraid of being a floor you can't beat. So climb. Get stronger than I ever was. And when you find me, don't hold back.",
	"If you've found all ten of these pages, you've died as many times as I needed you to.\n\nYou've guessed by now. The farmhand on floor 50 was me, many lives ago. The hand that struck you down was yours, many lives from now. The tower loops, and it remembers. I'm what you become if you climb only for the climb.\n\nDon't become me. Keep your names. Keep your reasons. I'm waiting past floor 200, where the floors stop counting. Come and end it.",
]


## Elder Mira, once the King Mochi quest is done. Follows your climb.
## The hooded figure in the tower before floor 50 (Main._hooded_scene), the
## first time you reach each floor. A line is [speaker, text].
const TRAIL := {
	10: [["???", "At last... you came."]],
	15: [["???", "Not yet. Not by these."]],
	40: [["???", "You don't know who you are."], ["???", "I do."]],
}
## Little things the tower takes as your lives add up: you start to forget.
## Life -> [who you're talking to (an NPC id), pages]; once each.
const SLIPS := {
	2: ["elder", [
		["Elder Mira", "Welcome back. How are you feeling?", "Fine, Elder Mira."],
		["Elder Mira", "\"Elder\" again? You'd started calling me just Mira.\n\nNever mind. The tower takes things, they say. Little things first.", "..."],
	]],
	10: ["merchant", [
		["Pim the Merchant", "Look, the old cart's still rolling! Thanks to you.", "To me?"],
		["Pim the Merchant", "Don't you remember? You helped me fix it, the day the Banner knocked it over.", "...No."],
	]],
	25: ["elder", [
		["Elder Mira", "Welcome back, %s.", "...Who?"],
		["Elder Mira", "%s. Your name, dear. You chose it yourself, the night I found you on the tower road.", "...Of course."],
	]],
}


## The memory slip due when you talk to [param who]: [life, pages], or [].
static func slip_for(who: String) -> Array:
	var life := Game.rebirths + 1
	for k in SLIPS:
		var at := int(k)
		var slip: Array = SLIPS[k]
		if str(slip[0]) == who and life >= at and not Game.story.has("slip_%d" % at):
			return [at, slip[1]]
	return []


## Floor 40's last line: the habit he has noticed most (see Journal.scores).
const HABITS := {
	"rolls": "You still roll away when you're scared.",
	"potions": "Always reaching for a potion. You haven't changed.",
	"far": "Always keeping your distance. Still afraid to get close.",
	"close": "Always rushing in. You never learned to wait.",
	"area": "You still love hitting a crowd.",
	"element": "Always the same element, little climber.",
}
const HABIT_NONE := "You fight the way I did."
## Shown when you skip one of his scenes.
const SKIP_HINT := "Tap to skip"


## [param text] with your name in place of each "%s".
static func named(text: String) -> String:
	return text.replace("%s", Game.hero())


## Floor 40: the line about your habit (no numbers).
static func habit_line() -> String:
	var sc := Journal.scores()
	var best := ""
	var top := 0.0
	for k in sc:
		var v := float(sc[k])
		if HABITS.has(str(k)) and v > top:
			top = v
			best = str(k)
	return str(HABITS[best]) if best != "" else HABIT_NONE


static func mira_line() -> String:
	var best := Game.tower_best
	if Game.finale_seen:
		return "Marshal Corvin himself is waiting at the top of the tower... and you'll be ready for him.\n\nRest a while, hero. Tansybrook is proud of you."
	if best >= 30:
		return "Floor %d! When you started out, I worried about you. Now the whole town follows your climb." % best
	if best >= 10:
		return "Word travels fast: you beat the Ashen Banner! Ilse came down for supplies yesterday and couldn't stop talking about you."
	return "Our hero! The Ashen Banner is waiting on floor 10 of the tower. Gaspar refines gear and forges new pieces as you climb, and Pim always has potions: take plenty."


## Pim's greeting.
static func pim_line() -> String:
	if Game.tower_best >= 10:
		return "The Ashen Banner buys their potions from me too, you know. Don't tell them I give you the better ones."
	if Game.boss_kills > 0:
		return "The King Mochi slayer, in my shop! Stock up before the tower."
	return "Potions, swords and the cutest hat in town!"


## Nether Keeper Vex, before you've beaten the King Mochi.
static func vex_locked() -> String:
	return "Beyond this gate stands the Nether Tower, where monsters grow stronger with every floor. The Ashen Banner went up this morning, laughing.\n\nThe gate opens only for those who have beaten the King Mochi. Come back when you have."
