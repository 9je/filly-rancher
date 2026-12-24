class_name DepotLines
extends RefCounted
## THE LINE UNDER A NAMED PONY AT THE DEPOT (owner, 2026-12-24: every one of them said "one of a kind").
## What the clerk wrote down about her: short, dry, hers alone. 40 letters at most, so it fits her tile.

const LINES := {
	&"aloeblossom": "Sold as a pair. Arrived alone.",
	&"applebloom": "No mark. Has tried everything.",
	&"applejack": "Would not lie on the form.",
	&"berrypunch": "Asked if there is a bar.",
	&"bonbon": "Gave another name first.",
	&"braeburn": "Nine times he said Appleloosa.",
	&"caramel": "Lost his paperwork. Twice.",
	&"carrottop": "Packed her own lunch. Carrots.",
	&"cheerilee": "Corrected the form in red.",
	&"cloudchaser": "Mane does not fit the crate.",
	&"cocopommel": "Apologized to the crate.",
	&"derpyhooves": "Delivered herself. Wrong address.",
	&"drwhooves": "Says he has done this before.",
	&"flitter": "Hovers. Will not sign.",
	&"fluttershy": "Said yes. Meant no.",
	&"kerfuffle": "Hemmed the blanket while waiting.",
	&"lightningdust": "Will not wait in line.",
	&"limestonepie": "Told us to get off her rock.",
	&"lotusblossom": "Sold as a pair. Arrived alone.",
	&"lyra": "Sat like that the whole time.",
	&"mane_allgood": "Somepony will come asking.",
	&"marblepie": "Mm-hmm.",
	&"maudpie": "Brought a rock. It has a name.",
	&"milkyway": "Drank the inkwell. Sorry about that.",
	&"minuette": "Brushed first. Flossed.",
	&"moondancer": "Came for the books. There are none.",
	&"nightlight": "Has a daughter who writes.",
	&"octavia": "One cello. Not negotiable.",
	&"pinkamena": "Do not open the cupcakes.",
	&"pinkiepie": "Threw the clerk a party.",
	&"pokeypierce": "Popped the welcome balloons.",
	&"rainbowdash": "Finished the form in ten seconds.",
	&"rarity": "Rejected the crate. The color.",
	&"redheart": "Checked the clerk's pulse.",
	&"scootaloo": "No parent listed.",
	&"shiningarmor": "Inspected the locks. Frowned.",
	&"soarin": "Traded a wing pin for pie.",
	&"spitfire": "Made the clerk do laps.",
	&"starlightglimmer": "Had notes on our methods.",
	&"sunsetshimmer": "Wrote \"it's complicated\".",
	&"sweetiebelle": "Sang the form. All of it.",
	&"trixie": "Great. Powerful. Fragile.",
	&"twilight": "Filled in the form. And the back.",
	&"vinylscratch": "Did not hear the question.",
}


static func of(kind: StringName) -> String:
	return String(LINES.get(kind, ""))
