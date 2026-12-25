extends RefCounted
## What the townsfolk say, to you and to each other. It keeps up with how clean he is.

const EARLY := [
	"You're the one who's going to wash him? All of him?",
	"The last one who tried got stomped. In his sleep! Mind the feet.",
	"He held up our bridge once, you know. With one hand.",
	"I used to nap in the shade of his thumb.",
	"That moss gives me the shivers. It wasn't here in my mother's day.",
	"Start small, love. That's how I do the laundry.",
	"Shhh. No, he won't hear you. It just feels rude to shout.",
	"Bodkin has scrapers, if your fingers are getting sore.",
]
const SOME := [
	"There's stone under there! I'd forgotten the colour of him.",
	"My roof is warm again of a morning. The light bounces off him.",
	"You've moss in your hair. No, other side. There.",
	"I heard him breathe last night. Slow, like the sea.",
	"The wizard hums when he thinks nobody's listening. He's hopeful.",
	"We've started a list of who gets to shake his hand first.",
	"Whole mornings I just stand here and look at him.",
]
const LATE := [
	"Nearly there. I can hardly look. I can't stop looking!",
	"I've baked something for when he wakes. It's a very large pie.",
	"Do you think he'll remember us?",
	"You've done more in days than we dared in years.",
	"I ironed my good clothes. Just in case.",
	"The birds are back on his shoulders. That's a good sign.",
]
const AWAKE := [
	"He waved at me! At ME!",
	"Thank you. I mean it. Thank you.",
	"He's put the bridge back already.",
	"You'll have your own song by winter. I'm working on it.",
]
const RAIDED := [
	"Are they gone? Really gone?",
	"They took a hen! What does a gargoyle want with a hen?",
	"My roof! Well. It wanted mending anyway.",
	"He'd have swatted them like flies, in the old days.",
]
const SAVED := [
	"You chased them off! With WATER!",
	"Did you see it tumble? Ha! I nearly fell over myself.",
	"Have some cake. No, have more cake.",
	"Nobody has stood up to them since he fell asleep.",
]
const NIGHT := [
	"Late to be scrubbing, isn't it?",
	"Mind how you go. It's dark up there.",
	"I'm off to bed. So should you be.",
]
const CHILD := [
	"Is it true you climbed on his NOSE?",
	"Can I hold the brush? Please? Please?",
	"When he wakes up I'm going to ask him to lift me.",
	"I'm not scared of him. You're not either. Right?",
	"Do giants have giant dreams?",
	"You're it! ...Oh. You're working.",
]
const HERO_CHILD := ["He let me sit on his finger!", "You're the best at cleaning in the WORLD."]
const OWN := {                        # by who they are
	"farmer": ["Moss like that would ruin a field in a week.", "My hoe's for turnips. Your job wants something bigger."],
	"basket_lady": ["Apple? No? Suit yourself, they're good ones.", "I'd bring him apples, but he'd need the orchard."],
	"traveller": ["I've walked nine valleys. Only this one has a him.", "Everyone up the road asks if he's awake yet."],
	"old_man": ["I was a boy when he last laughed. Knocked my hat off.", "Slow and steady. That's how I do the stairs."],
	"shawl_lady": ["That yellow in the stone? I've matched my shawl to it.", "I'd know those hands anywhere."],
	"cap_man": ["Tidy work. Very tidy. I approve.", "I've been counting. You've missed a bit. Joking!"],
	"old_lady": ["Are you eating enough up there?", "Wear a scarf when you climb, dear. It's windy on him."],
	"vest_man": ["Need a hand? ...I mean, I'm terribly busy.", "One of these days I'll climb up too. One of these days."],
	"blonde_lady": ["I sing to him on Sundays. I think he likes it.", "He looks peaceful, doesn't he?"],
	"blacksmith": ["That scraper's holding its edge? Good steel, that.", "Harder it sticks, wider the brush. That's my advice."],
	"scarf_lady": ["I dreamt he stood up and stretched. The whole sky moved.", "Green suits me. It doesn't suit him."],
	"headscarf_lady": ["We leave a lantern out for him. Silly, isn't it?", "My gran said he hums when he's happy."],
}
## Between two who have stopped: one says the first, the other answers.
const TALKS := [
	["Did you see? You can see his elbow!", "I didn't know he had elbows."],
	["Bodkin smiled at me today.", "No! What did you do?"],
	["Is that rain?", "It's moss. It's coming off by the barrow."],
	["Would you clean him?", "I can't even do my windows."],
	["How big is his ear, do you think?", "Bigger than your house. Quieter, too."],
	["The wizard walked into my washing again.", "He says it was destiny."],
	["What'll you say when he wakes?", "Good morning, I expect."],
	["They say it was a curse.", "Well, it wasn't gardening."],
	["My cat's afraid of Bodkin's cat.", "Everyone's afraid of Bodkin's cat."],
	["He snored last night. My cups walked off the shelf.", "Mine too! I found one in the garden."],
]
const GLAD := ["Look at that!", "Hooray!", "He's coming back to us!", "Oh, well done!"]
const AWED := ["He's moving!", "Oh my...", "Stand back!", "Look! LOOK!"]

static var _last := {}                # what was said lately, so nobody repeats it

static func pick(from: Array) -> String:
	var fresh := from.filter(func(line: String) -> bool: return not _last.has(line))
	if fresh.is_empty():
		for line: String in from:
			_last.erase(line)
		fresh = from
	var line: String = fresh[randi() % fresh.size()]
	_last[line] = true
	return line

static func hello(who: String, child: bool, game: Node) -> String:
	if child:
		return pick(HERO_CHILD if game.awake else CHILD)
	if game.awake:
		return pick(AWAKE)
	if game.raid.count > 0 and game.raid.since < 60.0:
		return pick(SAVED if game.raid.sent > 0 else RAIDED)
	if game.day.night > 0.5:
		return pick(NIGHT)
	if OWN.has(who) and randf() < 0.45:
		return pick(OWN[who])
	var clean: int = game.parts_clean()
	return pick(EARLY if clean < 2 else SOME if clean < 6 else LATE)
