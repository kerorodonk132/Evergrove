class_name Story
## The demo's story, kept in one place so it's easy to edit.
## A page is [speaker, text, button]. The button is optional ("Next").

## The opening scene: the Ashen Banner walks through Tansybrook on its way to
## the Nether Tower. Main plays these around the Banner walking in, Wren's
## spell knocking you down, and the Banner leaving.
const PROLOGUE_ARRIVE := [
	["Garrick", "Out of the way, farmhand. The Ashen Banner is passing through.", "The what?"],
	["Marshal Corvin", "The Ashen Banner. We climb the Nether Tower, floor by floor, and nobody has ever climbed it higher.\n\nAnd you're standing in our road.", "Then walk around me."],
]
const PROLOGUE_KNOCKED := [
	["Wren", "...That was barely a spark. Is this what Tansybrook calls an adventurer?", "Ugh..."],
	["Ilse", "Wren, that's enough. They're a beginner. Everyone starts somewhere."],
	["Marshal Corvin", "Then let them start. If you want a rematch, climb the tower.\n\nWe'll be waiting further up.", "I'll be there."],
]
const PROLOGUE_MIRA := [
	["Elder Mira", "Are you hurt? That was the Ashen Banner, the strongest party in the realm. They've gone into the Nether Tower.\n\nVex only lets people into the tower once they've proven themselves. Start small: Guild Master Lio will help you choose a job. Then come and see me.", "Okay"],
]

## Before each Ashen Banner fight, the first time you reach that floor.
const BANNER_BEFORE := {
	10: [
		["Garrick", "Well, well. The farmhand from Tansybrook! Corvin said you might turn up.\n\nYou want floor 11? Get through the three of us first."],
		["Ilse", "Don't worry. If you fall, I'll patch you up afterwards. After we win, of course.", "Fight!"],
	],
	20: [
		["Vey", "So you're the one Garrick keeps grumbling about. I'm Vey.\n\nBlink and you'll miss me. Most people do.", "Fight!"],
	],
	30: [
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
	40: [["Wren", "Fine. You've earned a little respect. A very little."]],
}

## The end of the demo: beating the Banner on floor 50.
const FINALE := [
	["Marshal Corvin", "Fifty floors.\n\nWhen I knocked you down in Tansybrook, I didn't think you'd reach floor five.", "Surprised?"],
	["Marshal Corvin", "Pleasantly. Above here, the tower stops playing fair: the monsters grow meaner every floor, and so will we.\n\nI'll be waiting at the very top, floor 200. Don't keep me waiting.", "See you there."],
]


## Right after Corvin leaves floor 50: a hooded figure strikes you down.
const HOODED := [
	["???", "Fifty floors... The tower has been watching you, little climber.", "Who's there?"],
	["???", "The tower keeps what it takes. Let's see if it wants to keep you.", "..."],
]

## You wake in Tansybrook: what rebirth means from now on (no numbers).
const MARKED := [
	["Marked by the tower", "You wake in the middle of Tansybrook with everything you carried. Someone struck you down on floor 50, but the tower would not let you die.\n\nFrom now on, if you fall above floor 50, you'll be reborn: you wake here again at level 1. You keep your gear, your cards and card fragments, and a little of your strength from every life. Your gold, items and job levels stay behind.\n\nAbove floor 50 the tower grows harder with every floor. Each life, you'll climb a little further.", "I understand"],
]


## After a rebirth: where the new life starts and where your ghost waits.
static func reborn_text(life: int, fell_on: int, start: int) -> String:
	return "Life %d begins. You fell on floor %d, and the tower brought you back.\n\nYou're level 1 again, with your gear, your cards and fragments, and a little more strength than last time. Your gold, items and job levels stayed behind.\n\nYour climb starts again from floor %d. Your past self is waiting on floor %d." % [life, fell_on, start, fell_on]


## Elder Mira, once the King Mochi quest is done. Follows your climb.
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
