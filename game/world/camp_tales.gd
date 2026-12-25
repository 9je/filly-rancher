extends RefCounted
## WHAT IS TOLD AT THE CRUSADERS' FIRE (world/crusader_camp.gd). Eight tales, each 30 to 50 s: one of them begins, asks, and you
## say what comes next with one of three cards, twice. What is on the card comes up as a shadow on their tent.
## "Who's got my rusty horseshoe?" and the horse with no head are the show's ("Sleepless in Ponyville"; docs/SHOW_MOMENTS.md
## section 11). Three are about this valley. Nopony there knows that, and nopony says it.
##
##   from   [[who, words]...]        who: 0 Apple Bloom, 1 Sweetie Belle, 2 Scootaloo (whoever is there says it for one who is not)
##   ask    two of {q: [who, words], cards: [[picture, words, [[who, words]...], how]...]}
##   how    ""  "laugh"  "hush" (nopony says anything for a bit)  "twig" (something is out there, and then into the tent)
##          "eek" (into the tent)  "owl" (it answers, and into the tent)  "bonk"  "duck" (it squeaks)
##          "hum" (that house, from here)  "train"  "alone" (only Scootaloo goes)  "gray"
##   left   what lies about the next day, once: by your door

const CELLS: Array[String] = ["olden", "shoe", "teeth", "hat", "you", "owl", "wears", "headless", "jar", "knee", "huh", "ear", "asks", "bump", "house", "note",
	"kettle", "sleep", "chair", "crowd", "cupcake", "pony", "spa", "hill", "prize", "smile", "dots", "train", "tophat", "soup", "coach", "round", "pie", "claw",
	"fork", "mouse", "bed", "behind", "duck", "writes", "bread", "cake", "kite", "book", "stick", "rarity", "applejack", "broom",
	"applebloom", "sweetiebelle", "scootaloo", "bow"]

const TALES: Array[Dictionary] = [
	{"id": "olden", "pic": "olden", "left": "shoe",
		"from": [[2, "The Olden Pony walks the woods every night."], [2, "She lost something. She wants it BACK."]],
		"ask": [
			{"q": [1, "What did she lose?"], "cards": [
				["shoe", "Her horseshoe", [[2, "WHO'S got my rusty HORSESHOE?"]], ""],
				["teeth", "Her teeth", [[2, "WHO'TH got my TEETH?"], [0, "Then she can only gum ya."]], "laugh"],
				["hat", "Her hat", [[1, "Her ears must be freezing."]], ""]]},
			{"q": [0, "So who's got it?"], "cards": [
				["you", "YOU do!", [], "eek"],
				["owl", "Ask the owl", [[1, "Owl? Who's got it?"]], "owl"],
				["wears", "She's wearing it", [[0, "She had it on?"], [2, "Four hooves. You'd never check."]], "laugh"]]}]},
	{"id": "headless", "pic": "headless", "left": "poster",
		"from": [[2, "There's a horse out there. With no HEAD."], [0, "Then where's its brain?"]],
		"ask": [
			{"q": [2, "Uh. Its brain is..."], "cards": [
				["jar", "In a jar", [[1, "Can the jar see us?"]], ""],
				["knee", "In its knee", [[0, "So don't trip it."]], "laugh"],
				["huh", "Never had one", [[2, "Then it can't be mad at us!"]], ""]]},
			{"q": [1, "How does it know where it's going?"], "cards": [
				["ear", "It listens", [[1, "...Shh."]], "twig"],
				["asks", "It asks ponies", [[0, "With WHAT?"]], "eek"],
				["bump", "It doesn't", [], "bonk"]]}]},
	{"id": "hum", "pic": "house", "left": "hum",
		"from": [[1, "There's a house, and it hums."], [1, "All night. Always the same tune."]],
		"ask": [
			{"q": [0, "Why's it humming?"], "cards": [
				["smile", "It's happy", [[2, "Houses can't be happy."], [1, "This one smiles."]], ""],
				["kettle", "It's the kettle", [[0, "That's a BIG kettle."]], "laugh"],
				["ear", "So you don't hear", [[2, "Don't hear what?"]], "hush"]]},
			{"q": [2, "Who lives there?"], "cards": [
				["chair", "Nopony", [[1, "Then who's humming?"]], "hum"],
				["crowd", "Everypony", [[0, "They sure are quiet."]], "hum"],
				["cupcake", "Somepony nice", [[1, "She gave me a cupcake."]], "hum"]]}]},
	{"id": "duck", "pic": "duck", "left": "duck",
		"from": [[2, "There's a duck. You look at it, it's a duck."], [2, "But when you DON'T look..."]],
		"ask": [
			{"q": [1, "What does it do?"], "cards": [
				["duck", "It gets closer", [[0, "How close?"], [2, "Closer than THAT."]], ""],
				["writes", "It takes notes", [[1, "About ME?"]], ""],
				["bump", "It gets bigger", [[0, "How big's it now?"], [2, "Don't look."]], ""]]},
			{"q": [0, "What's it want?"], "cards": [
				["bread", "Bread", [[1, "We ate the bread."], [2, "We ate the BREAD."]], "duck"],
				["you", "You", [], "duck"],
				["dots", "Nothing", [[0, "That's worse."]], "duck"]]}]},
	{"id": "gray", "pic": "pony", "left": "flower",
		"from": [[1, "There was a pony, and she was every color."], [1, "Even her hooves."]],
		"ask": [
			{"q": [0, "And then?"], "cards": [
				["prize", "She won a prize", [[2, "Lucky!"]], ""],
				["spa", "She had a spa day", [[1, "It was free."]], ""],
				["hill", "She went up the hill", [[0, "What for?"], [1, "They asked so nicely."]], ""]]},
			{"q": [2, "What'd she say when she got home?"], "cards": [
				["smile", "\"I'm fine.\"", [[1, "Every day. \"I'm fine.\""]], "gray"],
				["dots", "Nothing", [[0, "Maybe she was tired."]], "gray"],
				["asks", "\"Do I know you?\"", [[2, "I don't like this one."]], "gray"]]}]},
	{"id": "pie", "pic": "pie", "left": "pie",
		"from": [[0, "Somepony baked a pie. Come mornin', it was GONE."], [0, "They never found the crumbs."]],
		"ask": [
			{"q": [1, "What took it?"], "cards": [
				["claw", "Something with claws", [[2, "It scratched \"THANKS\" in the table."]], ""],
				["fork", "Something with a fork", [[1, "So it has MANNERS."]], "laugh"],
				["mouse", "A hundred mice", [[1, "A hundred tiny napkins."]], "laugh"]]},
			{"q": [2, "Where is it now?"], "cards": [
				["bed", "Under your bed", [[0, "I sleep under there!"]], "eek"],
				["behind", "Behind you", [], "eek"],
				["sleep", "Having a nap", [[0, "After a whole pie? I'd hope so."]], "laugh"]]}]},
	{"id": "train", "pic": "train", "left": "ticket",
		"from": [[0, "There's a train. Comes every night."], [0, "It's always full."]],
		"ask": [
			{"q": [2, "Full of what?"], "cards": [
				["crowd", "Ponies", [[1, "Where are they all going?"], [0, "Didn't say."]], ""],
				["tophat", "Hats", [[2, "Somepony's got a LOT of heads."]], "laugh"],
				["soup", "Soup", [[1, "Hot soup? In a TRAIN?"], [0, "It sloshes."]], "laugh"]]},
			{"q": [1, "And when it goes home?"], "cards": [
				["coach", "It's empty", [[2, "So where do they get off?"]], "train"],
				["crowd", "Still full", [[1, "Then nopony got off."]], "train"],
				["round", "It never goes home", [[0, "How many trains IS that?"]], "train"]]}]},
	{"id": "nice", "pic": "applejack", "left": "cupcake",
		"from": [[1, "Once there was a very nice pony, and she had a very nice day."], [2, "This better get scary."]],
		"ask": [
			{"q": [0, "And then?"], "cards": [
				["cake", "She had cake", [[1, "It was good cake."]], ""],
				["kite", "She flew a kite", [[1, "It went up."]], ""],
				["sleep", "She had a nap", [[1, "It was a good nap."]], ""]]},
			{"q": [2, "And THEN?"], "cards": [
				["cake", "More cake", [[2, "...And nothing happened?"], [1, "Nothing ever did."]], "alone"],
				["book", "The end", [[2, "...Nothing's wrong with ANYPONY?"], [1, "Nope."]], "alone"],
				["smile", "She smiled", [[2, "At WHAT?"], [1, "Just smiled."]], "alone"]]}]},
]
## In this order, one after another, whatever night it is: the show's first.
const FIRST := 0


static func of(id: String) -> Dictionary:
	for t in TALES:
		if t.id == id:
			return t
	return {}


static func cell(pic: String) -> int:
	return CELLS.find(pic)
