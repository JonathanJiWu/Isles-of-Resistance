class_name Missions
extends RefCounted
## The story campaign: the defense of Taiwan over the first two weeks of a war that starts
## "tomorrow". Six short missions on the Taiwan map, each introducing a few new tools so the
## learning curve stays gentle.
##
## The campaign mirrors open-source analysis at the strategic and capability level (see
## docs/RESEARCH.md and docs/CAMPAIGN.md). Countries, cities and weapon types are real; every
## character is invented, no real leader appears, and no real military base or facility is named.
## It is fiction, not a forecast.

const ORDER := ["live_fire", "quarantine", "cut_off", "missile_night", "crossing", "hold"]

const FACTIONS := {
	"roc": {"name": "Taiwan (Republic of China)", "short": "Taiwan", "color": Palette.COBALT, "emblem": "plum"},
	"prc": {"name": "People's Republic of China", "short": "PRC", "color": Palette.SIGNAL_RED, "emblem": "star"},
	"us": {"name": "United States", "short": "US", "color": Palette.STEEL_SILVER, "emblem": "compass"},
	"japan": {"name": "Japan", "short": "Japan", "color": Palette.FACTION_PINK, "emblem": "sun"},
	"civil": {"name": "Civil society", "short": "Civilians", "color": Palette.MEDAL_GOLD, "emblem": "lantern"},
}

## How each real-world note is labeled, and the colour of its label in the debrief.
const REALITY_COLORS := {"Fact": Palette.GOOD, "Assessment": Palette.TEAL, "Contested": Palette.MEDAL_GOLD, "Speculative": Palette.NEON_PINK}

## Everyone here is invented.
const PEOPLE := {
	"duty": {"name": "Col. Chou Ya-ting", "title": "Air Defense Operations Center", "faction": "roc"},
	"cgcmdr": {"name": "Capt. Huang Kuo-an", "title": "Coast Guard Administration", "faction": "roc"},
	"pilot": {"name": "Lt. Col. Peng Chia-hao", "title": "F-16V squadron leader", "faction": "roc"},
	"nsc": {"name": "Kuo Chien-ming", "title": "Deputy Secretary-General, National Security Council", "faction": "roc"},
	"mayor": {"name": "Tsao Li-hua", "title": "Deputy Mayor of Tainan", "faction": "roc"},
	"grid": {"name": "Liang Wen-hui", "title": "Grid dispatcher, national control center", "faction": "civil"},
	"radio": {"name": "Su A-chu", "title": "Overnight host, community radio", "faction": "civil"},
	"fisher": {"name": "Lin Bao-chu", "title": "Fishing boat captain, Penghu", "faction": "civil"},
	"engineer": {"name": "Ko Jia-wen", "title": "Process engineer, Hsinchu", "faction": "civil"},
	# The people at home: the prologue, the city voices, the debriefs and the epilogue follow them.
	"clerk": {"name": "Hsu Pei-chen", "title": "Night clerk, convenience store, Keelung", "faction": "civil"},
	"deckhand": {"name": "Agus Setiawan", "title": "Deckhand on a Keelung night boat, from Indonesia", "faction": "civil"},
	"shopkeeper": {"name": "Zheng Yanling", "title": "Breakfast shop owner, Tainan; born in Fujian", "faction": "civil"},
	"caregiver": {"name": "Siti Rahmawati", "title": "Live-in caregiver, Yilan; from Indonesia", "faction": "civil"},
	"student": {"name": "Ho Hsin-yi", "title": "High school student, Taoyuan", "faction": "civil"},
	"liaison": {"name": "Maj. Dana Whitfield", "title": "US liaison officer", "faction": "us"},
	"jsdf": {"name": "Cmdr. Sato Haruki", "title": "Japan Self-Defense Forces liaison", "faction": "japan"},
	"plapilot": {"name": "\"Falcon Two\"", "title": "J-16 pilot (intercepted)", "faction": "prc"},
}

## Escalation-ladder messages in the campaign (index = rung).
const LADDER := [
	{"up": "", "down": "Beijing says the operation has achieved its aims and the exercise zones are lifted. Nobody here believes it is over.", "speaker": "nsc"},
	{"up": "", "down": "The closure has eased back into a \"quarantine\". Tankers are moving again, under Coast Guard escort.", "speaker": "cgcmdr"},
	{"up": "Blockade. The cutters have stopped pretending this is customs work, and the navy is turning ships away. Every other turn costs a day of gas.", "down": "The missile strikes have stopped for now. The blockade has not.", "speaker": "duty"},
	{"up": "Strikes. The Rocket Force is in it now: ballistic missiles will open every raid, aimed at runways, radars and launchers they know about. Disperse, harden, repair.", "down": "The salvos have stopped. Somebody in Beijing decided the price was too high. Do not count on it lasting.", "speaker": "duty"},
	{"up": "Assault. Amphibious groups are at sea. If one reaches its beach, the city behind it falls. Find them and sink them.", "down": "", "speaker": "duty"},
]

## One-off campaign beats that replace the sandbox ones.
const BEATS := {
	"landings_sunk": {"speaker": "duty", "text": "Every amphibious group is on the bottom of the strait or heading home. The crossing has failed. Across the water, someone is writing a very difficult report."},
	"landing_ashore": {"speaker": "radio", "text": "They're ashore near {city}. The army says it will push them back into the sea. I'm going to read you the list of shelters with space tonight, and then the names."},
	"first_city_lost": {"speaker": "radio", "text": "We lost a city tonight. I'm not going to read the names yet. I'm going to read the list of shelters that still have room. Then the names."},
	"first_shipment": {"speaker": "liaison", "text": "A resupply convoy made it through: munitions, spares and fuel, transshipped through Japan and escorted the last stretch. Don't ask how many we started with."},
}

const SITUATIONS := {
	"inspection": {
		"speaker": "cgcmdr", "title": "Customs Work", "esc": [1, 2],
		"text": "Two China Coast Guard cutters have stopped the LNG carrier [i]Pacific Camellia[/i] fourteen miles off Kaohsiung and want to inspect her papers under Beijing's new \"quarantine regulations\". Their captain is very polite. The tanker's master is asking what we want her to do.",
		"options": [
			{"label": "Escort her in", "effects": {"escalation": 6, "supplies": 15, "ally": 2, "resolve": 3},
				"note": "Our cutters shadow theirs all the way to the terminal. Nobody fires. Everybody films."},
			{"label": "Protest through third parties", "effects": {"supplies": -10, "ally": 3, "resolve": -2},
				"note": "The protest reaches Beijing by way of two capitals. The tanker waits at anchor for two days."},
			{"label": "Comply under protest", "effects": {"supplies": 10, "resolve": -5, "escalation": -5},
				"note": "The inspection takes nine hours. The precedent takes less."},
		],
	},
	"cable_cut": {
		"speaker": "cgcmdr", "title": "Anchor Drag", "esc": [1, 4],
		"text": "A freighter with a flag of convenience and its transponder off spent the evening dragging its anchor across both cables at the north-east landing station. It is now heading back across the strait at nine knots. Until the cables are repaired, our data runs over microwave relays and a thin satellite link.",
		"options": [
			{"label": "Board the freighter", "effects": {"escalation": 5, "resolve": 4, "comms_set": 2},
				"note": "The Coast Guard catches it inside 24 miles. The crew blames the weather. Beijing calls it piracy."},
			{"label": "Send the repair ship", "effects": {"supplies": -20, "comms_set": 1},
				"note": "Taiwan has very few cable-repair ships. This one is now among the most important ships in the country."},
			{"label": "Lease more satellite capacity", "effects": {"supplies": -15, "ally": 2, "comms_set": 0},
				"note": "A partner's satellites carry the government's traffic within the hour. The bill and the dependence come later."},
		],
	},
	"downed_pilot": {
		"speaker": "fisher", "title": "The Pilot in the Water", "esc": [1, 4],
		"text": "My crew pulled a PLA pilot out of the water after his J-16 went down. He's twenty-three, hurt and frightened, and he keeps asking whether his mother will see this on the news. What do we do with him?",
		"options": [
			{"label": "Treat him; return him through the Red Cross", "effects": {"escalation": -6, "resolve": -2, "ally": 3},
				"note": "The Red Cross collects a letter for his mother. It is the only good news on either side of the strait tonight."},
			{"label": "Put him on television", "effects": {"resolve": 6, "escalation": 6, "ally": -3},
				"note": "Beijing calls it a hostage video. Everyone else calls it ratings."},
			{"label": "Trade him for detained Taiwanese", "effects": {"escalation": -3, "resolve": 4},
				"note": "Six Taiwanese held in Fujian come home. It takes four days and one phone call nobody admits to."},
		],
	},
	"evacuation": {
		"speaker": "mayor", "title": "The Last Buses", "esc": [2, 4], "requires_city": "coastal",
		"text": "Buses and trains can move {city}'s elderly and hospital patients inland, but loading takes two turns. If a raid hits the district while they are leaving, it happens on live television.",
		"options": [
			{"label": "Run the evacuation", "effects": {"supplies": -15, "objective": "evacuate"},
				"note": "Keep {city} standing and unhit for two turns."},
			{"label": "Shelter in place", "effects": {"resolve": -4},
				"note": "The shelters are full of people who wanted buses."},
		],
	},
	"blackout": {
		"speaker": "grid", "title": "Load Shedding", "esc": [2, 4],
		"text": "The gas is almost gone. We can shed load district by district on a published schedule, burn the coal and oil reserves harder, or ask Japan to escort a tanker through the closure zone.",
		"options": [
			{"label": "Planned rolling blackouts", "effects": {"brownout": 2, "energy": 3, "resolve": -3},
				"note": "Hospitals, water and defense keep power. Everyone else gets a schedule."},
			{"label": "Burn the coal and oil reserves", "effects": {"energy": 3, "supplies": -20},
				"note": "The air over the west coast turns brown. The lights stay on."},
			{"label": "Ask Japan for an escorted tanker", "effects": {"energy": 5, "escalation": 4, "ally": 2},
				"note": "A tanker arrives under escort. Beijing calls it interference in China's internal affairs."},
		],
	},
	"deepfake": {
		"speaker": "radio", "title": "The Deepfake", "esc": [1, 4],
		"text": "A video of the President announcing a surrender is on every platform. It is fake, but it is very good, and half the island watched it before breakfast.",
		"options": [
			{"label": "Live address from the Presidential Office", "effects": {"resolve": 4, "escalation": 2},
				"note": "The President speaks live, holding up today's newspaper."},
			{"label": "Take it down and trace it", "effects": {"supplies": -10, "resolve": 2, "confidence": 2},
				"note": "The video is traced to accounts created last week. Tracing them sharpens our picture of the operation behind it."},
			{"label": "Ignore it", "effects": {"resolve": -5},
				"note": "Most people figure it out by lunch. Some never do."},
		],
	},
	"pause": {
		"speaker": "nsc", "title": "A Pause", "esc": [2, 4],
		"text": "Through intermediaries, Beijing offers a 48-hour \"humanitarian pause\" so foreign nationals can leave. Our analysts think it is also time for the launchers to reload.",
		"options": [
			{"label": "Accept", "effects": {"delay_wave": 1, "escalation": -8, "resolve": -3},
				"note": "Foreign nationals leave on the last flights. So do some of ours."},
			{"label": "Accept, and repair everything", "effects": {"delay_wave": 1, "heal": 10, "escalation": -4, "ally": -2},
				"note": "Crews work through both nights. Our partners notice we said yes."},
			{"label": "Refuse without a ceasefire", "effects": {"resolve": 3, "escalation": 3},
				"note": "We say no pause without a ceasefire. They expected that."},
		],
	},
}

## Intercepted enemy chatter (all invented). Same triggers as Lore.INTERCEPTS.
const INTERCEPTS := {
	"launch": [
		["Eastern Theater controller", "All flights proceed to assigned sectors. Keep the channel clean."],
		["J-16 flight lead", "Taking off into the weather. Briefing says resistance will be light. Briefing said that yesterday too."],
		["Drone control", "Swarm away. Forty minutes to the coast."],
	],
	"loss": [
		["J-16 flight lead", "Number two is down. Chute in the water. Mark it for the search boats. Mark it."],
		["Drone control", "Lost another one over the coast. Their guns are tighter than the model said."],
		["Eastern Theater controller", "They moved the launchers again. Update the target list."],
	],
	"heavy_loss": [
		["Eastern Theater controller", "Losses within expected parameters. Expected parameters are being revised."],
		["J-16 flight lead", "Half the flight. Half. Somebody from headquarters should fly this route."],
	],
	"hit": [
		["J-16 flight lead", "Weapons away. The target looked like a radar on an apartment roof. I hope it was mostly radar."],
		["Rocket Force battery", "Impact confirmed. Damage assessment pending. It is always pending."],
	],
	"stealth": [
		["J-20 flight", "Quiet approach. Their radars are switching off one by one. They know we're here."],
	],
	"salvo": [
		["Rocket Force battery", "Salvo away. Seven minutes to impact. Reload in forty."],
		["Rocket Force battery", "Their interceptor stock is finite. So is ours. Nobody wants to find out whose is smaller."],
	],
	"landing": [
		["Amphibious group", "Sea state five. Half the troops are seasick and the beach is still twelve hours away."],
		["Amphibious group", "The ferries can't keep formation in this swell. Request the escorts slow down."],
	],
	"decoy": [
		["Drone control", "Decoys away. Each one costs less than the missile they'll waste on it. That's the whole point."],
	],
	"jammed": [
		["Drone control", "Lost the link on six birds near the coast. Their jammers are better than our notes said."],
	],
	"stand_down": [
		["Eastern Theater controller", "All flights hold at base. Political instructions. Do not ask."],
	],
	"generic": [
		["J-16 pilot", "My cousin works at a Taiwanese-owned factory in Xiamen. He asked me not to hit anything in Taichung."],
		["Coast Guard cutter", "Fishing boat, you are in Chinese waters. Fishing boat... It's just a fishing boat. Let it go."],
		["Eastern Theater controller", "Reminder: this is a law-enforcement operation. Use the approved terminology."],
		["Drone control", "Weather over the strait is getting worse. The monsoon doesn't read our orders either."],
	],
}

## Lines on the raid alert, from our side (spoken by WAVE_SPEAKER, the duty officer).
const WAVE_SPEAKER := "Col. Chou"
const WAVE_LINES := [
	"Radar has them over the strait. Guns, stay ready.",
	"They are probing for the gaps. Do not give them any.",
	"Every site they know about is a target. Move what you can.",
	"Same time as last night. They are tired too.",
	"Big raid. Save the Patriots for what matters.",
]

## Ticker lines between headlines (outlets are generic, not real organizations).
const NEWS := [
	"CIVIL DEFENSE · Shelters marked green on the government app are open around the clock",
	"MARKETS · Insurers suspend war-risk cover for the Taiwan Strait; chip stocks fall worldwide",
	"STATE MEDIA (BEIJING) · Spokesperson: the operation targets \"separatists\", not \"compatriots\"",
	"US NEWS · Pentagon declines to say where the carrier group is heading",
	"PUBLIC RADIO · Volunteer drivers needed to move dialysis patients inland",
	"JAPAN · Okinawa opens evacuation centers on its westernmost islands",
	"TAIPEI · Blood donation lines wrap around the block outside city hospitals",
	"FUJIAN · Fishing fleets ordered back to port \"for safety reasons\"",
	"SCHOOLS · Classes suspended island-wide; school gyms open as night shelters",
	"KEELUNG · Convenience stores limit bottled water to six bottles per customer",
	"HEALTH · Pharmacies may refill long-term prescriptions without a doctor's visit",
	"RAIL · Trains inland run free for anyone leaving the coast",
	"HOTLINES · Help lines open in Indonesian, Vietnamese, Tagalog and Thai for migrant workers",
	"FAMILIES · Calls across the strait jam as families on both sides try to get through",
]

## The war's first hour, seen by the people it wakes up: shown once before Mission 1's briefing,
## and again from the mission list. Each page is a time, a place and, optionally, a person.
const PROLOGUE := {
	"kicker": "Prologue", "title": "Before Dawn", "date": "Day 0 · 03:51 to 04:40", "art": "prologue",
	"pages": [
		{"time": "03:51", "place": "Off the north coast", "who": "deckhand",
			"text": "The night boats out of Keelung fish under rows of lamps so bright the water turns green around them. Agus Setiawan has worked them for four seasons and no longer hears the generators. He hears the other sound because it comes from above: a flat buzz, like a scooter that never gets closer or farther away, passing over the boat from the west. Then another. The captain comes out of the wheelhouse, listens, and switches off the lamps. In the dark, Agus counts nine. He doesn't know who the number is for, so he sends it to his wife in Indramayu, who will read it when she wakes."},
		{"time": "03:58", "place": "Keelung", "who": "clerk",
			"text": "Every phone in the store goes off at once: the taxi driver's, the delivery rider's, the one in Hsu Pei-chen's apron. She grabs the counter and waits for the floor to move, because in Taiwan that sound has always meant an earthquake. The floor doesn't move. The message says AIR RAID and tells her to take shelter. Outside, the sirens start, the long ones from the drill everyone complains about every summer. The taxi driver asks if this is a drill. Nobody knows. Her manager texts: [i]stay open if you can.[/i] She can. At 04:05 the first customer buys six bottles of water, a lighter and a box of instant noodles, and apologizes for not having exact change."},
		{"time": "04:02", "place": "Taipei", "who": "radio",
			"text": "The alert comes through the studio's emergency feed while Su A-chu is halfway through an old Taiwanese ballad a taxi driver asked for at three. She fades it out in the middle of a verse, which she has never done to a request. She reads the alert twice, slowly, the way you read something to a parent who doesn't hear well anymore. Then she says what she would say to her sister: \"Fill the bathtub. Charge your phone. Put your shoes by the door. If you don't know where your shelter is, look for the yellow sign at the door of the nearest big building. I'll wait.\" Every line on the call board lights up at once, and she has two hands."},
		{"time": "04:11", "place": "Tainan", "who": "shopkeeper",
			"text": "Zheng Yanling has the dough under a damp cloth and the griddle heating when her mother calls from Fuqing. In the south nothing has happened yet, except on everyone's phone. Her mother has been watching the other news. It's an exercise, her mother says; the television says nobody will be hurt. The army trucks have been going past the house toward the coast all night, and on Tuesday her brother's ferry was requisitioned, for the exercise. Come home, her mother says. Bring the boy. Yanling has lived in Tainan for seventeen years, and the boy is asleep upstairs with his school uniform laid out. She tells her mother the dough is already rising. It isn't an answer, and her mother knows it."},
		{"time": "04:24", "place": "Yilan", "who": "caregiver",
			"text": "Mrs. Tseng is eighty-eight, and she knows what the sirens mean before Siti Rahmawati turns on the light. The last time she heard sirens like these she was six, the planes were American, and the war belonged to somebody else. She remembers what you take: shoes first, because of the glass. Her ID card. Rice. Siti came from Central Java four years ago to look after her, and she is the only one in the household who went to last year's drill at the community center, so she knows which door leads down. They take the stairs one at a time, Mrs. Tseng holding the rail and the rice, Siti holding Mrs. Tseng. Halfway down, Mrs. Tseng remembers her teeth. Siti goes back up for them."},
		{"time": "04:33", "place": "Taoyuan", "who": "student",
			"text": "The class group chat has 212 unread messages. Ho Hsin-yi scrolls through them on the hallway floor: a video of a burning city that someone says is from another war, years ago; a rumor that school is canceled; a rumor that the President has left; a cat sticker; a lot of people being scared in ways that are mostly jokes. Her brother is lacing his boots by the door. He finished his year of service in the spring, and his reserve unit's message came at 04:20. Their mother is filling the bathtub, the way the leaflet says to, and she doesn't turn around while he says goodbye. Hsin-yi sends a cat sticker too. In the bathroom the water keeps running."},
		{"time": "04:40", "place": "Air Defense Operations Center", "who": "duty",
			"text": "The order to engage came ten minutes ago. On the wall-sized map in the operations center, the drones are red marks crossing the strait toward the north coast, and the cities under them are names in white. Col. Chou Ya-ting hands you the north coast.",
			"note": "Everyone in this prologue is invented. The cities on your map are not."},
	],
}

## The same people forty days on, after the last mission is won.
const EPILOGUE := {
	"kicker": "Epilogue", "title": "Forty Days", "date": "Day 41", "art": "epilogue",
	"pages": [
		{"time": "03:51", "place": "Off the north coast", "who": "deckhand",
			"text": "The night boats go back out on the fortieth night. One after another the lamps come on along the coast, green water under each of them. Agus counts them, the way he counted engines the first night, and stops at forty-one because there are nets to haul. His wife has stopped asking when he is coming home. Tonight she asks what they caught."},
		{"time": "06:00", "place": "Keelung", "who": "clerk",
			"text": "The tape is still on the store windows in big crosses. The day clerk asks if they should take it down now. Pei-chen says to leave it for a while. The water is back on the shelves with no limit, and nobody buys six bottles anymore, except one old man who still does, every morning. Pei-chen has stopped asking him why."},
		{"time": "05:00", "place": "Tainan", "who": "shopkeeper",
			"text": "The Red Cross letter came last week from a camp near Taichung, in her brother's handwriting. He is fed. He is not hurt. He asks whether the shop still makes the scallion pancakes their father liked, and how tall the boy is now. Yanling keeps it by the griddle, and every morning before she opens she reads it to her mother over the phone, twice, slowly."},
		{"time": "04:00", "place": "Taipei", "who": "radio",
			"text": "Every night at four, before the requests, Su A-chu reads names. Not all of them; there are too many. The ones families send in, each with where the person was from and what they did for a living. Last week a listener sent a name from Fujian, a ferry hand, and asked whether that was allowed. She read it. Tonight, after the names, a taxi driver calls in for the first time since the war began and asks whether she remembers his song. She plays it from the verse where she stopped."},
		{"time": "08:30", "place": "Yilan", "who": "caregiver",
			"text": "The township votes today, on the date set before the war, in the school gym that was a shelter. Mrs. Tseng insists on walking. Siti carries the folding stool and the oxygen and waits beside the booth, because that part Mrs. Tseng does alone. The last time a war came to the island, nobody here was asked anything. This time there is a ballot, and she has told the whole breakfast table what she means to do with it."},
		{"time": "18:20", "place": "Taoyuan", "who": "student",
			"text": "Her brother came home on Tuesday with a sunburn and a cough, and slept for nineteen hours. Hsin-yi kept opening his door to check on him. Their mother has left the water in the bathtub all week, and nobody has asked her to drain it."},
		{"time": "04:40", "place": "All of Taiwan", "who": "",
			"text": "Nothing happens. Across the island, people sleep through it."},
	],
}

## Who speaks when a city takes its first hit in a mission (a radio card, at most
## CITY_VOICE_LIMIT per mission, and none for a city destroyed by that hit).
const CITY_VOICE_LIMIT := 2
const CITY_VOICES := {
	"Taipei": {"speaker": "radio", "text": "A listener in Taipei says the metro platforms are full of families sleeping on flattened boxes, and the station staff are handing out water. Nobody is pushing. She asked me to tell you that nobody is pushing."},
	"Keelung": {"speaker": "clerk", "text": "Windows are out all along my street. Nobody in the store was hurt. I've run out of tape, but I have brooms, and people keep borrowing them and bringing them back."},
	"Taoyuan": {"speaker": "student", "text": "Our building shook and the lights went out. Mom made us sit in the hallway because it has no windows. My brother isn't here, so I'm supposed to be the calm one, which is stupid, because I'm not."},
	"Hsinchu": {"speaker": "engineer", "text": "Hsinchu was hit. The fabs are on generators, and if the shaking reaches the tools we lose every wafer on the line, so right now three hundred people are standing very still and waiting."},
	"Yilan": {"speaker": "caregiver", "text": "Mrs. Tseng slept through the raid and is furious that nobody woke her. She says she is eighty-eight and has earned the right to be frightened properly."},
	"Taichung": {"speaker": "radio", "text": "A cram school in Taichung has taken in forty families whose block lost its windows. A teacher there says the children are doing their homework because she told them to, and that she has never had a quieter class."},
	"Hualien": {"speaker": "radio", "text": "In Hualien the temple hall is open and the aunties are cooking for whoever comes. They ask me to say: bring your own bowl, and nothing else. They have enough."},
	"Magong": {"speaker": "fisher", "text": "Magong harbor took a hit. Three boats are gone. Mine isn't one of them, and I'm ashamed of how glad I am."},
	"Chiayi": {"speaker": "radio", "text": "A bakery in Chiayi has no power, so it's giving yesterday's bread away on the sidewalk. Someone brought a radio for the line, so if you're in that line: hello. Keep your place."},
	"Tainan": {"speaker": "shopkeeper", "text": "The raid broke the shop's front window. I swept up and I'm serving through the gap. Soy milk is half a cup each until the beans come in. Nobody has complained, which is how I know people are frightened."},
	"Taitung": {"speaker": "radio", "text": "A nurse in Taitung writes that her hospital moved every patient to the ground floor in twenty minutes, by hand, because the elevators were out. She would like it noted that it was twenty minutes."},
	"Kaohsiung": {"speaker": "radio", "text": "A dock worker in Kaohsiung called in. The cranes have stopped, and he says it's the first time in thirty years he's heard gulls over the container yard. He'd rather not have."},
}

## The missions. Positions are [column, row] on TaiwanMap. "enemies" also gates "ballistic"
## salvos. Goal types: survive, kills, protect, sink_landings, objective; bonus adds lost_max,
## interceptors_min, no_city_lost, no_city_hits, no_blackout, bm_intercepts. "home" is the
## debrief's note from home: a speaker, a goal ("when") and the texts for a win that met it
## ("spared"), a win that did not ("hit") and a "loss"; {city} is the first city hit.
const MISSIONS := {
	"live_fire": {
		"num": 1, "title": "Live Fire", "date": "Day 0 · 04:40", "place": "Northern Taiwan",
		"summary": "An exercise turns live: drones cross into Taiwan's airspace over the north coast. Build air defenses and shoot them down.",
		"speaker": "duty",
		"briefing": "At 07:00 yesterday Beijing announced \"Strait Sentinel\", a joint exercise in seven zones around Taiwan, three of them inside our 24-mile contiguous zone. Overnight it stopped looking like an exercise. Since 03:50, drones have been crossing the median line toward the north coast, and some have entered our territorial airspace.\n\nAt 04:30 the Ministry of National Defense authorized air-defense units to engage drones inside the 12-mile limit. That is our job this morning. Put 35 mm guns where the drones are heading, keep the radar alive, and don't let the island watch us look helpless on the first day.",
		"new": [
			{"icon": "flak", "mode": "structure", "text": "Cheap, fast-firing and deadly against anything flying low. Barely reaches high flyers."},
			{"icon": "radar", "mode": "structure", "text": "Sees far and makes every gun firing into its coverage more accurate. Attack drones hunt it."},
			{"icon": "kitefang", "mode": "aircraft", "text": "Fly low and dive at radars and guns. Shoot them down before they arrive."},
			{"icon": "drone", "mode": "aircraft", "text": "Flies high to map your defenses. Radar sees it; guns struggle to reach it."},
		],
		"map": "taiwan", "seed": 1101, "difficulty": "regular",
		"overrides": {"supplies": 110, "waves": 3, "base": 5.0, "growth": 2.5, "interceptors": 0, "landings": 0, "salvo": 0, "esc_rate": 0},
		"income_mult": 0.4, "first_wave": 2, "interval": 2,
		"build": ["flak", "radar"], "units": [], "techs": [], "ops": [],
		"enemies": ["kitefang", "drone"], "enemy_weights": {"kitefang": 2.0, "drone": 1.0},
		"escalation": [0, 0], "pressure": 10, "systems": {"energy": false}, "hide_stats": ["resolve", "ally"],
		"focus": [16, 9],
		"goals": [
			{"type": "survive", "text": "Hold until the drone waves end"},
			{"type": "kills", "kinds": ["kitefang", "drone"], "count": 3, "text": "Shoot down 3 drones"},
		],
		"bonus": [
			{"type": "lost_max", "count": 0, "text": "Lose no installation"},
			{"type": "kills", "kinds": ["drone"], "count": 1, "text": "Bring down a WZ-7"},
		],
		"events": [
			{"turn": 1, "hint": "Choose [b]35 mm AA Guns[/b] in CONSTRUCT{ (or press [b]1[/b]) and click|, then tap} a hex near the radar just south of Taipei{|, and tap it again to build}. Guns on hills reach one hex farther. Then press [b]END TURN[/b]."},
			{"turn": 2, "beat": {"speaker": "duty", "text": "Radar has the first drones over the strait. The red dashed lines show where each one is heading. Our guns fire on their own when the drones come in range: you only decide where the guns stand."}},
			{"turn": 3, "hint": "The [b]WZ-7[/b] flies high: guns barely scratch it, and it is only watching. The low [b]attack drones[/b] are the danger. {Hover|Hold a finger on} any aircraft to see its altitude and target."},
			{"turn": 4, "beat": {"speaker": "radio", "text": "This is Su A-chu, and if you're awake at this hour you heard the sirens. They were not a drill. Stay off the roads in the north, check on your neighbors, and keep this station on."}},
			{"turn": 5, "news": "BREAKING · Taiwan's air defenses fire on drones over the north coast for the first time"},
		],
		"debrief_win": "Drones down, radar standing, and not one of them reached a city. By breakfast Beijing's spokesman called the shoot-downs a \"dangerous provocation\" and announced that Strait Sentinel would be \"extended indefinitely\". The Coast Guard reports cutters gathering off Keelung and Kaohsiung.",
		"debrief_loss": "The drones got through and the pictures are everywhere. Try again: place guns between the strait and the radar, and use the hills.",
		"home": {"speaker": "clerk", "when": {"type": "no_city_hits"},
			"spared": "By seven the store has sold all its water, every battery and most of the instant noodles. A man buys the last umbrella, though it isn't raining. The trains aren't running, so the day clerk can't get in, and Pei-chen stays until ten, then until noon. Nothing in Keelung was hit. People keep saying so at the counter, the way they would talk about the weather.",
			"hit": "By seven the store has sold all its water and every battery. When the radio reads out the streets hit in {city}, the people at the counter stop talking until it's over. A woman buys a roll of packing tape and asks Pei-chen how you are supposed to tape a window. Neither of them knows. They look it up together on Pei-chen's phone.",
			"loss": "For the first time since it opened, the store closes, at six in the morning. Pei-chen walks home along the harbor with the till receipts in her bag, because nobody has told her what else to do with them."},
		"reality": [
			{"label": "Fact", "text": "PLA aircraft crossings of the strait's median line rose from 22 in 2020 to 1,472 in 2024, more than 60% of PLA air activity around Taiwan that year.", "source": "USCC 2025 Annual Report, ch. 11; US DoD China Military Power Report 2025", "url": "https://www.uscc.gov/sites/default/files/2025-11/Chapter_11--Taiwan.pdf"},
			{"label": "Fact", "text": "The drills keep growing. Joint Sword-2024B brought a record 153 aircraft; Justice Mission 2025 was announced at about 07:30 on the morning it began.", "source": "Taiwan Security Monitor, \"Creeping Closer\" (2026)", "url": "https://tsm.schar.gmu.edu/creeping-closer-timeline-and-analysis-of-the-justice-mission-2025-joint-exercise/"},
			{"label": "Assessment", "text": "Guns, electronic warfare and interceptor drones can handle most cheap drones, which saves scarce missiles for fast threats.", "source": "CSIS Futures Lab (2025), via docs/research/air-missile-defense-drones.md", "url": "https://www.csis.org/analysis/breaking-down-russian-missile-salvos-what-drives-neutralization"},
		],
	},
	"quarantine": {
		"num": 2, "title": "Quarantine", "date": "Day 2 · 06:10", "place": "Taiwan's ports and air defense zone",
		"summary": "The China Coast Guard starts \"inspecting\" ships bound for Taiwan while J-16s test the air defense zone. Scramble F-16Vs and decide how to answer the cutters.",
		"speaker": "cgcmdr",
		"briefing": "Beijing has declared a \"law-enforcement quarantine\": China Coast Guard cutters will board and inspect ships bound for Taiwan's ports, starting with energy cargo. They insist it is customs work, not a blockade, and they are counting on that difference to keep everyone else out of it.\n\nMeanwhile J-16 fighters and a KJ-500 early-warning plane are flying patterns along our air defense zone to see how fast we answer. You have an air base near Taichung and F-16V squadrons to train. Some events will need your decision before you end the turn, and every choice will be filmed by both sides.",
		"new": [
			{"icon": "airbase", "mode": "structure", "text": "Trains F-16V squadrons (two per base). Select it to train one."},
			{"icon": "interceptor", "mode": "unit", "text": "Move next to an enemy and attack, or leave on patrol: idle squadrons engage anything within 2 hexes."},
			{"icon": "fighter", "mode": "aircraft", "text": "Multirole fighter that hunts your fighters and escorts the raid."},
			{"icon": "aew", "mode": "aircraft", "text": "Early-warning radar plane that directs the raid from a distance. Every enemy attack is sharper while it flies."},
		],
		"map": "taiwan", "seed": 1202, "difficulty": "regular",
		"overrides": {"supplies": 150, "waves": 4, "base": 8.0, "growth": 3.0, "interceptors": 0, "landings": 0, "salvo": 0, "esc_rate": 0},
		"income_mult": 0.45, "first_wave": 2, "interval": 2,
		"build": ["flak", "radar", "airbase", "harbor"], "units": ["interceptor"], "techs": [], "ops": [],
		"enemies": ["fighter", "drone", "kitefang", "aew"], "enemy_weights": {"fighter": 2.0, "drone": 0.8, "kitefang": 1.0},
		"escalation": [1, 1], "pressure": 35, "systems": {"energy": false}, "ally": 52,
		"start": [{"kind": "airbase", "at": [12, 15]}],
		"focus": [13, 13], "aew_center": [12, 15],
		"goals": [
			{"type": "survive", "text": "Hold until the probing raids end"},
			{"type": "kills", "kinds": ["fighter"], "count": 2, "text": "Shoot down 2 J-16s"},
		],
		"bonus": [
			{"type": "kills", "kinds": ["aew"], "count": 1, "text": "Bring down a KJ-500"},
			{"type": "no_city_hits", "text": "No city takes a hit"},
		],
		"events": [
			{"turn": 1, "hint": "{Click|Tap} the [b]Air Base[/b] near Taichung and press [b]Train F-16V[/b]. Next turn, {click the squadron to move it (highlighted hexes) or attack a ringed enemy; [b]Tab[/b] selects the next ready squadron.|tap the squadron, then a highlighted hex to move it or a ringed enemy to attack, and tap that again to confirm.}"},
			{"turn": 2, "situation": "inspection"},
			{"turn": 3, "beat": {"speaker": "pilot", "text": "Viper flight up. They're testing how fast we come out and how close we let them get. Today the answer is: fast, and not very."}},
			{"turn": 4, "beat": {"speaker": "shopkeeper", "text": "The soybeans for the shop are on a ship anchored off Kaohsiung, waiting for someone else's inspection. We're making the soy milk with what's left, a little thinner every morning. Nobody has said anything yet."}},
			{"turn": 5, "hint": "The [b]KJ-500[/b] circling off the coast directs the raid: every enemy attack is sharper while it flies. It never fights back, but J-16s escort it. Send two F-16Vs together; squadrons must stay within 6 hexes of an air base."},
			{"turn": 5, "situation": "deepfake"},
			{"turn": 6, "news": "STATE MEDIA (BEIJING) · Coast Guard reports \"orderly inspections\" of vessels bound for Taiwan"},
		],
		"debrief_win": "The J-16s went home short and the KJ-500 kept its distance. The quarantine is still in place, and the cutters are filming everything. At 19:00 the government announced that LNG carriers would sail in Coast Guard convoys. Nobody slept much.",
		"debrief_loss": "The raids hurt more than they should have. Try again: train fighters early and keep them on patrol near the coast; guns cover the low threats.",
		"home": {"speaker": "deckhand", "when": {"type": "no_city_hits"},
			"spared": "The coast guard keeps the night boats in port until the cutters leave, and nobody says when that will be. Agus sleeps aboard with the rest of the crew, because that is where his things are. His wife sends a video of Taiwanese jets over the sea and asks if he can see them from the harbor. He can't. He tells her he can, and that they look fast.",
			"hit": "The boats stay in port. The crew pass Agus's phone around the mess to watch the news from {city}, with the sound off so the captain can sleep. His wife asks if he is coming home. The airlines have stopped selling tickets, so for now the question answers itself, and part of him is relieved not to have to choose.",
			"loss": "The port is closed, and the television in the crew room shows the raids on a loop. Agus's wife has stopped asking when he will come home and started asking how."},
		"reality": [
			{"label": "Fact", "text": "After a fatal incident near Kinmen in February 2024, China announced regular coast guard \"law enforcement\" patrols there; on 19 February its officers boarded a Taiwanese tourist boat.", "source": "The Maritime Executive (2024)", "url": "https://maritime-executive.com/article/china-coast-guard-boards-taiwanese-tourist-boat"},
			{"label": "Fact", "text": "Joint Sword-2024A first integrated the China Coast Guard into a drill around Taiwan; Strait Thunder-2025A featured coast guard \"law enforcement patrols\".", "source": "US DoD China Military Power Report 2025; Taipei Times (Apr 2025)", "url": "https://www.taipeitimes.com/News/taiwan/archives/2025/04/02/2003834496"},
			{"label": "Assessment", "text": "A \"quarantine\" run by the coast guard is designed to stay below the threshold of war, forcing hard choices on Taiwan and its partners without a shot fired.", "source": "docs/research/strategy-escalation-logistics.md", "url": ""},
		],
	},
	"cut_off": {
		"num": 3, "title": "Cut Off", "date": "Day 4 · 21:15", "place": "The power grid",
		"summary": "Undersea cables go dark and tankers are turned away. Defend the power station with Patriot batteries, and spend your interceptors carefully.",
		"speaker": "grid",
		"briefing": "At 18:40 both cables at the north-east landing station went dark. A freighter with its transponder off spent the evening dragging its anchor over them. Our data now runs over microwave relays and a thin satellite link, so expect a blurrier picture of the raids.\n\nAt 20:00 Beijing declared the quarantine a \"closure\" of the sea and air around Taiwan. The LNG carriers are turning back. We have about eight days of gas, and the West Coast LNG Power Station is now a target: H-6K bombers will fire cruise missiles at it from beyond your guns. Patriot batteries can stop them, but every interceptor you fire is one we may not get back.",
		"new": [
			{"icon": "sam", "mode": "structure", "text": "Long range, deadly against high aircraft and missiles. Every shot spends one interceptor."},
			{"icon": "stock", "mode": "glyph", "text": "Interceptor stock, at the top. One more arrives each turn while Hsinchu's fabs stand; Order Interceptors buys an emergency batch."},
			{"icon": "power", "mode": "structure", "text": "Badly damaged, or out of gas, and rolling blackouts cut income and switch off lasers and jammers. Repair it, and don't let it fall: losing it ends the mission."},
			{"icon": "decoy", "mode": "aircraft", "text": "Old jets turned into drones to make you waste interceptors. Let the guns have them."},
			{"icon": "bomber", "mode": "aircraft", "text": "Fires two cruise missiles from 4 hexes away, then turns for home. Kill it before it gets there."},
			{"icon": "jammer", "mode": "aircraft", "text": "Electronic-warfare jet: your weapons lose their radar bonus and some accuracy near it. Shoot it down first."},
		],
		"map": "taiwan", "seed": 1303, "difficulty": "regular",
		"overrides": {"supplies": 170, "waves": 5, "base": 10.0, "growth": 3.5, "interceptors": 18, "landings": 0, "salvo": 0, "esc_rate": 0},
		"income_mult": 0.45, "first_wave": 2, "interval": 2, "energy": 8, "interceptor_regen": 0,
		"build": ["flak", "radar", "airbase", "harbor", "sam"], "units": ["interceptor"], "techs": ["guided_missiles"], "ops": ["procure"],
		"enemies": ["bomber", "missile", "decoy", "fighter", "drone", "jammer"],
		"enemy_weights": {"bomber": 2.0, "decoy": 2.5, "fighter": 1.0, "drone": 0.5, "jammer": 0.6, "missile": 0.6},
		"escalation": [2, 2], "pressure": 50, "systems": {}, "ally": 53,
		"start": [{"kind": "airbase", "at": [12, 15]}, {"kind": "sam", "at": [12, 16]}],
		"focus": [12, 15],
		"goals": [
			{"type": "survive", "text": "Hold until the raids end"},
			{"type": "protect", "kind": "power", "text": "Keep the LNG power station standing"},
		],
		"bonus": [
			{"type": "interceptors_min", "count": 12, "text": "Finish with 12 or more interceptors"},
			{"type": "no_blackout", "text": "No rolling blackouts at the end"},
		],
		"events": [
			{"turn": 1, "comms": 4, "news": "BREAKING · Both undersea cables at the north-east landing station are down; telecoms switch to backups"},
			{"turn": 1, "hint": "The [b]Patriot battery[/b] next to the power station spends one [b]interceptor[/b] per shot (stock at the top). Guns are cheap: put [b]35 mm AA Guns[/b] beside it for the decoys. The LNG reserve and grid status are in the intel panel."},
			{"turn": 2, "situation": "cable_cut"},
			{"turn": 3, "beat": {"speaker": "grid", "text": "Gas reserve is dropping a day every other turn. If the power station takes a bad hit or the gas runs out, I start cutting districts. Lasers and jammers go first, hospitals last."}},
			{"turn": 4, "hint": "J-6 [b]decoys[/b] look like bombers on radar and pull Patriot fire. When the stock runs low, [b]Order Interceptors[/b] (OPERATIONS) buys three more, once a turn."},
			{"turn": 5, "beat": {"speaker": "caregiver", "text": "I look after Mrs. Tseng in Yilan. Her oxygen machine plugs into the wall. If the district goes dark, the battery lasts four hours, the clinic has a generator, and I have a scooter. I'm calling so whoever decides which districts go dark knows there are machines like hers on every street."}},
			{"turn": 6, "beat": {"speaker": "liaison", "text": "Washington is working on resupply. Under a closure that means convoys, escorts and a lot of politics. Make what you have last."}},
		],
		"debrief_win": "The power station stood. The lights flickered in Taichung and stayed on in Taipei. On the north-east coast, the repair ship worked through the night under Coast Guard escort. Across the strait, the Rocket Force was moving launchers to the coast.",
		"debrief_loss": "The grid went down and the island went dark. Try again: Patriots near the power station for the bombers and missiles, guns for the decoys, and repair crews on the station.",
		"home": {"speaker": "caregiver", "when": {"type": "no_blackout"},
			"spared": "The lights in Yilan flicker twice and stay on. Mrs. Tseng's oxygen machine hums all night, and she complains that it's too loud, which Siti takes as a good sign. At midnight Siti's mother calls from Java for the third time. With the cables cut, the video keeps freezing on her mother's face in the middle of a word. Siti tells her about the lights.",
			"hit": "Their district goes dark at 23:10, on the published schedule, which is something. Siti takes the oxygen battery to the clinic on her scooter, charges it in a line of other batteries and other caregivers, and rides back through the rain with it inside her jacket. Mrs. Tseng is awake when she gets in. Neither of them mentions how long it took.",
			"loss": "The whole east coast is dark. Siti charges the battery at the fire station, where the line goes around the building, and everyone in it is holding something that has to stay on."},
		"reality": [
			{"label": "Fact", "text": "In February 2023 both Taiwan-Matsu cables were cut within six days by Chinese vessels. In January 2025 the freighter Shunxin-39 was suspected of damaging a cable near Keelung, and in February 2025 the Hong Tai 58 severed a Taiwan-Penghu cable; its captain was convicted.", "source": "Global Taiwan Brief (2025); docs/research/naval-undersea-information.md", "url": "https://globaltaiwan.org/?p=31085"},
			{"label": "Fact", "text": "Taiwan produces only about 4% of its own energy. Gas made 48% of its electricity in 2025, and LNG reserves cover about 12 days.", "source": "CSIS, \"The Iran Conflict Illuminates Taiwan's Unique Energy Security Challenge\" (2026)", "url": "https://www.csis.org/analysis/iran-conflict-illuminates-taiwans-unique-energy-security-challenge"},
			{"label": "Assessment", "text": "A Patriot interceptor costs over $3 million, against tens of thousands for an attack drone. Taiwan bought 102 PAC-3 MSE interceptors; the first arrived in January 2026.", "source": "CSIS estimate; The Defense Post (Feb 2026)", "url": "https://thedefensepost.com/2026/02/12/taiwan-pac3-expansion/"},
		],
	},
	"missile_night": {
		"num": 4, "title": "Missile Night", "date": "Day 6 · 02:05", "place": "Air bases and Patriot sites",
		"summary": "The Rocket Force opens fire. Ballistic missiles go for every site the enemy knows. Move your launchers, harden what can't move, and keep an air base flying.",
		"speaker": "duty",
		"briefing": "At 01:52 early-warning satellites saw launches from the Fujian coast. Short-range ballistic missiles reach us in about seven minutes, and the first salvos are aimed at the runways, radars and Patriot sites the PLA has already found. We expected this: in war games, most aircraft are lost on the ground, not in the air.\n\nYour PAC-3 interceptors can stop ballistic missiles, at two interceptors a try. You can also move a launcher the enemy has found: it costs supplies and sits out the next raid, but the missiles will land where it used to be. J-20s and anti-radiation drones hunt anything with its radar on. Keep at least one air base in the fight until dawn.",
		"new": [
			{"icon": "alert", "mode": "glyph", "text": "DF-15 and DF-16 ballistic missiles open every raid against sites the enemy knows. Only PAC-3 can stop them, at two interceptors a try."},
			{"icon": "sam", "mode": "structure", "text": "Shoot and scoot: select a spotted Patriot battery and press Relocate. The enemy loses track of it, but it holds fire for one raid."},
			{"icon": "bunker", "mode": "structure", "text": "Shelters: neighboring sites and cities take 35% less damage."},
			{"icon": "decoy", "mode": "structure", "text": "An inflatable fake that draws missiles away from the real thing."},
			{"icon": "ewar", "mode": "structure", "text": "Jams drones and loitering munitions within 2 hexes. Mobile."},
			{"icon": "stealth", "mode": "aircraft", "text": "Stealth fighter that hunts radars and SAM sites."},
		],
		"map": "taiwan", "seed": 1404, "difficulty": "regular",
		"overrides": {"supplies": 190, "waves": 5, "base": 11.0, "growth": 3.5, "interceptors": 28, "landings": 0, "salvo": 2, "esc_rate": 0},
		"income_mult": 0.5, "first_wave": 1, "interval": 2, "energy": 7,
		"build": ["flak", "radar", "airbase", "sam", "bunker", "decoy", "ewar"], "units": ["interceptor"],
		"techs": ["guided_missiles", "hit_to_kill", "hardened_shelters", "deception", "electronic_warfare", "phased_array"], "ops": ["procure"],
		"enemies": ["ballistic", "bomber", "missile", "decoy", "kitefang", "stealth", "fighter", "jammer", "drone"],
		"enemy_weights": {"bomber": 1.5, "kitefang": 1.6, "stealth": 1.0, "decoy": 1.5, "fighter": 1.0, "missile": 0.8, "jammer": 0.5},
		"escalation": [3, 3], "pressure": 70, "systems": {}, "ally": 53,
		"start": [{"kind": "airbase", "at": [12, 15]}, {"kind": "sam", "at": [12, 16]}, {"kind": "sam", "at": [15, 10]}],
		"known": ["airbase", "sam", "radar"],
		"focus": [13, 13],
		"goals": [
			{"type": "survive", "text": "Hold until dawn"},
			{"type": "protect", "kind": "airbase", "text": "Keep at least one air base"},
		],
		"bonus": [
			{"type": "bm_intercepts", "count": 2, "text": "Stop 2 ballistic missiles"},
			{"type": "lost_max", "count": 3, "text": "Lose 3 installations or fewer"},
		],
		"events": [
			{"turn": 1, "hint": "The enemy already knows your air base and both Patriot batteries ([i]spotted by enemy[/i] in their panel). A battery you [b]Relocate[/b] drops off their list and the missile meant for it hits the empty site, but it can't fire during the next raid: move one and keep the other covering the air base. Build [b]Shelters[/b] next to what cannot move; a [b]Decoy Site[/b] draws a missile of its own."},
			{"turn": 2, "beat": {"speaker": "radio", "text": "If you're hearing booms in Taichung and Chiayi: those are missiles, and some of them are being stopped. Go to the nearest shelter, take water and your medication, and keep this station on."}},
			{"turn": 3, "hint": "[b]J-20s[/b] and [b]anti-radiation drones[/b] home in on radars, Patriots and jammers. Guns and shelters around your emitters keep them alive."},
			{"turn": 4, "situation": "downed_pilot"},
			{"turn": 5, "beat": {"speaker": "student", "text": "My brother's unit fixes runways. At midnight he sent a photo of a hole in the ground with a shovel standing in it and one word: mine. Mom laughed for the first time all week. Then she put the phone face down on the table, and it's still face down."}},
			{"turn": 6, "news": "CIVIL DEFENSE · Air-raid alerts in eleven cities overnight; damage reported at several military sites"},
		],
		"debrief_win": "Dawn, and the air base is still flying. The PLA spent hundreds of missiles on runways that were repaired by noon and on launchers that weren't there anymore. On the coast of Fujian, loading cranes are working around the clock.",
		"debrief_loss": "The air bases are cratered and the Patriots are gone. Try again: relocate spotted batteries on quiet turns, build shelters next to the air base, and keep PAC-3 shots for the ballistic missiles.",
		"home": {"speaker": "student", "when": {"type": "lost_max", "count": 3},
			"spared": "At 06:10 her brother sends one word: ok. Their mother reads it, puts the phone down, then picks it up and reads it again. The school is a school again in the mornings and a shelter at night, and Hsin-yi spends the whole of math class looking at the photo of the shovel.",
			"hit": "Her brother hasn't read the family chat since 01:58. Their mother calls a hotline that is always busy, then cleans the whole apartment, including the parts that were already clean. At 16:40 the count under Hsin-yi's last message goes from two to three. Their mother sits down for the first time all day.",
			"loss": "Her brother hasn't read the family chat since two in the morning. The school doesn't reopen: it's a shelter now, day and night, and Hsin-yi sleeps on a gym mat with her phone in her hand."},
		"reality": [
			{"label": "Assessment", "text": "In CSIS's 24-iteration war game of a Chinese invasion, about 90% of US, Japanese and Taiwanese aircraft losses happened on the ground.", "source": "CSIS, \"The First Battle of the Next War\" (2023)", "url": "https://www.csis.org/analysis/first-battle-next-war-wargaming-chinese-invasion-taiwan"},
			{"label": "Assessment", "text": "The US Defense Department's 2024 report estimated about 900 short-range ballistic missiles in the PLA Rocket Force; its 2025 report lists the systems but gives no new counts.", "source": "US DoD China Military Power Reports 2024-2025, via docs/research/air-missile-defense-drones.md", "url": ""},
			{"label": "Fact", "text": "Taiwan created a Whole-of-Society Defense Resilience Committee in 2024, with a goal of training 400,000 citizens.", "source": "US DoD China Military Power Report 2025", "url": "https://media.defense.gov/2025/Dec/23/2003849070/-1/-1/1/annual-report-to-congress-military-and-security-developments-involving-the-peoples-republic-of-china-2025.pdf"},
		],
	},
	"crossing": {
		"num": 5, "title": "The Crossing", "date": "Day 10 · 05:30", "place": "The western beaches",
		"summary": "Amphibious groups sail from Fujian for the beaches near Taichung and Tainan. Find them and sink them with coastal missiles, air strikes and drone boats before they land.",
		"speaker": "duty",
		"briefing": "Overnight, satellites tracked amphibious ships and requisitioned ferries leaving Fujian harbors. Two amphibious groups are crossing the strait, each built around a Type 075 assault ship and Type 071 landing docks, heading for the beaches on our west coast. At this time of year the northeast monsoon makes the crossing slow and rough, which buys us a few turns.\n\nCoastal radar tracks a landing group once it is within 7 hexes of our sites. Hit it with Harpoon coastal batteries, air strikes from the air base, and uncrewed strike boats from the port; fly a recon flight if you lose it. Z-10 helicopters will launch from the assault ships as they close. If a group reaches its beach, the city behind it falls.",
		"new": [
			{"icon": "missile", "mode": "structure", "text": "Anti-ship missiles out to 12 hexes, 10 supplies a launch. Mobile: move it after firing."},
			{"icon": "airbase", "mode": "structure", "text": "Air strikes: an air base can hit a spotted landing group within 10 hexes."},
			{"icon": "droneboat", "mode": "unit", "text": "Launched from a port; a one-way attack on a landing group next to it."},
			{"icon": "recon", "mode": "glyph", "text": "Recon flight: reveals an area up to 12 hexes from Taipei or an air base, once a turn."},
			{"icon": "gunship", "mode": "aircraft", "text": "Z-10 attack helicopters launch from the assault ships near the beaches."},
		],
		"map": "taiwan", "seed": 1505, "difficulty": "regular",
		"overrides": {"supplies": 220, "waves": 4, "base": 9.0, "growth": 3.0, "interceptors": 26, "landings": 2, "landing_hp": 100, "salvo": 1, "esc_rate": 0},
		"landing_targets": ["Taichung", "Tainan"], "landing_speed": 1,
		"income_mult": 0.5, "first_wave": 2, "interval": 2, "energy": 14,
		"build": ["flak", "radar", "airbase", "harbor", "sam", "missile", "bunker", "decoy", "ewar"], "units": ["interceptor", "droneboat"],
		"techs": ["guided_missiles", "hit_to_kill", "cruise_missiles", "uncrewed_systems", "naval_aa", "hardened_shelters", "deception", "electronic_warfare"],
		"ops": ["procure", "recon"],
		"enemies": ["ballistic", "gunship", "fighter", "bomber", "missile", "decoy", "drone", "jammer"],
		"enemy_weights": {"fighter": 1.5, "bomber": 1.2, "decoy": 1.2, "drone": 0.8, "jammer": 0.5, "missile": 0.6},
		"escalation": [4, 4], "pressure": 88, "systems": {},
		"start": [{"kind": "airbase", "at": [12, 15]}, {"kind": "missile", "at": [12, 13]}, {"kind": "harbor", "at": [11, 17]}, {"kind": "sam", "at": [12, 16]}],
		"focus": [11, 18],
		"goals": [
			{"type": "sink_landings", "count": 2, "text": "Sink both amphibious groups before they land"},
			{"type": "survive", "text": "Hold until the covering raids end"},
		],
		"bonus": [
			{"type": "no_city_lost", "text": "Lose no city"},
			{"type": "objective", "kind": "evacuate", "text": "Complete the evacuation"},
		],
		"events": [
			{"turn": 1, "landings": true, "news": "ENERGY · An escorted LNG convoy reached Taichung overnight: the gas reserve is back to two weeks"},
			{"turn": 1, "hint": "Two [b]amphibious groups[/b] are crossing (see the objectives and their dashed routes). When one is in range, select a [b]Harpoon Battery[/b] and press [b]Fire Harpoons[/b], or an [b]Air Base[/b] and press [b]Air Strike[/b]. A [b]Naval Port[/b] launches uncrewed strike boats."},
			{"turn": 2, "situation": "evacuation", "city": "Tainan"},
			{"turn": 3, "beat": {"speaker": "fisher", "text": "We came in early with the catch still in the nets. From the boat you could see them on the horizon: grey ships, and ferries I used to take to Xiamen for my cousin's wedding."}},
			{"turn": 5, "news": "BREAKING · Amphibious ships sighted in the strait; coastal residents urged to move inland"},
		],
		"debrief_win": "Both amphibious groups are sunk or turning back, and the beaches are empty. Thousands of PLA soldiers did not come home: a cost that will be felt in every province. Taiwan's losses are being counted too. The war is not over, but the crossing failed.",
		"debrief_loss": "A landing group reached the beach. Try again: watch the dashed routes, strike as soon as a group is tracked, and use drone boats when one closes on the coast.",
		"home": {"speaker": "shopkeeper", "when": {"type": "no_city_hits"},
			"spared": "By afternoon the beaches south of the city are empty, and the shop opens at two, which has never happened before. At midnight Yanling's mother calls and says nothing for a long time, and then asks whether Yanling has eaten. They talk about the rain in two places. Neither of them mentions the ferries.",
			"hit": "Yanling listens to the list of streets hit in {city} with the griddle switched off, though none of them are hers. At midnight her mother calls and says nothing for a long time, and then asks whether Yanling has eaten. They talk about the rain in two places. Neither of them mentions the ferries.",
			"loss": "The shop is shut. Yanling and the boy are on a bus inland with one bag each. The lines across the strait are down, so her mother can't call, and Yanling holds the phone the whole way anyway."},
		"reality": [
			{"label": "Fact", "text": "China's dedicated amphibious fleet includes four Type 075 assault ships and eight Type 071 landing docks. A December 2024 estimate held that it could land about one division in a first lift.", "source": "Asia Times (Nov 2026), citing the China Maritime Studies Institute", "url": "https://asiatimes.com/2026/11/chinas-amphibious-surge-confronts-a-taiwan-invasions-hard-math/"},
			{"label": "Contested", "text": "Whether civilian ferries can make up the difference is disputed: one Naval War College study argues militia-crewed shipping \"could prove good enough\"; another judges it probably unable to through 2030.", "source": "CMSI China Maritime Reports 21 (2022) and 35 (2024)", "url": "https://digital-commons.usnwc.edu/cmsi-maritime-reports/35/"},
			{"label": "Assessment", "text": "In CSIS's war games, mobile shore-based anti-ship missiles and submarines sank much of the landing fleet, and the invasion failed in most iterations, at great cost to every side.", "source": "CSIS, \"The First Battle of the Next War\" (2023)", "url": "https://www.csis.org/analysis/first-battle-next-war-wargaming-chinese-invasion-taiwan"},
		],
	},
	"hold": {
		"num": 6, "title": "Hold the Island", "date": "Day 13 · 23:00", "place": "All of Taiwan",
		"summary": "The second wave of the invasion: raids, missiles, the blockade and new landing groups, all at once. Help is on its way, if you hold.",
		"speaker": "duty",
		"briefing": "Two weeks in. The first landings failed, but Beijing has not stopped. More amphibious groups are loading, the missile salvos come every night, and the gas will run out within the week. Washington has moved ships east of Taiwan without saying what they will do, which is the policy. Tokyo has gone further than anyone expected.\n\nThis is what the last two weeks were for. Ration the interceptors, keep the grid alive, move what can move, and sink every landing group. Every turn we hold makes help more likely.",
		"new": [
			{"icon": "laser", "mode": "structure", "text": "Almost free per shot against drones and missiles; short range, weak in rain, dark in blackouts."},
			{"icon": "frigate", "mode": "unit", "text": "Fast patrol ships with air defense, from a port."},
			{"icon": "ally", "mode": "glyph", "text": "Allied support: at 55+, every raid you repel brings a resupply convoy."},
		],
		"map": "taiwan", "seed": 1606, "difficulty": "regular",
		"overrides": {"supplies": 250, "waves": 6, "base": 11.0, "growth": 3.5, "interceptors": 30, "landings": 2, "landing_hp": 120, "salvo": 2, "esc_rate": 3},
		"landing_targets": ["Taoyuan", "Chiayi"], "landing_speed": 1,
		"income_mult": 0.55, "first_wave": 2, "interval": 2, "energy": 6,
		"build": ["flak", "radar", "harbor", "airbase", "sam", "bunker", "decoy", "missile", "laser", "ewar"],
		"units": ["interceptor", "frigate", "droneboat"],
		"techs": ["guided_missiles", "hit_to_kill", "cruise_missiles", "uncrewed_systems", "naval_aa", "hardened_shelters", "deception", "electronic_warfare", "directed_energy", "phased_array", "improved_radar", "rapid_flak"],
		"ops": ["procure", "recon"],
		"enemies": ["ballistic", "gunship", "fighter", "bomber", "missile", "decoy", "kitefang", "drone", "jammer", "aew", "stealth"],
		"escalation": [3, 4], "pressure": 76, "systems": {},
		"start": [{"kind": "airbase", "at": [12, 15]}, {"kind": "sam", "at": [12, 16]}, {"kind": "sam", "at": [15, 10]}, {"kind": "missile", "at": [12, 13]}, {"kind": "harbor", "at": [11, 17]}],
		"ally": 60, "foundry_value": 7.0,
		"focus": [13, 14],
		"goals": [
			{"type": "survive", "text": "Hold until the last raid ends"},
			{"type": "sink_landings", "count": 2, "text": "Sink the new amphibious groups before they land"},
		],
		"bonus": [
			{"type": "no_city_lost", "text": "Lose no city"},
			{"type": "protect", "name": "Hsinchu", "text": "Keep Hsinchu's fabs standing"},
		],
		"events": [
			{"turn": 1, "hint": "Everything at once. Order of business: keep the [b]power station[/b] and [b]air base[/b] alive, relocate spotted launchers on quiet turns, and save PAC-3 shots for ballistic missiles. The amphibious groups sail on turn 5."},
			{"turn": 2, "beat": {"speaker": "liaison", "text": "First convoy is through, transshipped via Japan and escorted the last leg. Munitions and spares. Washington still won't say what comes next, which is the point."}, "give": {"supplies": 40, "interceptors": 6}},
			{"turn": 3, "situation": "pause"},
			{"turn": 5, "landings": true},
			{"turn": 6, "beat": {"speaker": "jsdf", "text": "Our ships are holding a corridor north-east of Yonaguni. My government calls it protecting Japanese territory. Everyone understands what it also means."}, "pressure": 3},
			{"turn": 8, "beat": {"speaker": "engineer", "text": "We kept two fabs running on generators all week. Half the world's phones and every guided missile on both sides need what we make. I don't know if that protects us or makes us the prize."}},
		],
		"debrief_win": "The second crossing failed. By the end of the month the strikes thin out, ships come back to Keelung and Kaohsiung, and diplomats in three capitals start drafting words that let everyone claim something. Nobody won. Taiwan is still here, its people still choosing their own government, and paying for it.",
		"debrief_loss": "Taipei could not hold. Try again: protect the power station and air base first, keep interceptors for what matters, and strike the landing groups the moment they are tracked.",
		"home": {"speaker": "radio", "when": {"type": "no_city_lost"},
			"spared": "At six Su A-chu reads the list of shelters opening their doors, the trains that are running and the pharmacies that have insulin. Then she reads the weather forecast, for the first time since the war began: rain in the north, clearing by noon.",
			"hit": "At six Su A-chu reads the list of shelters that still have room. Then she reads names, the ones families have sent in, slowly, each with the place the person lived. It takes until eight. She plays no music in between, and nobody calls to ask her to.",
			"loss": "At 03:12 Su A-chu's station goes silent in the middle of a sentence. For a while there is only dead air. Then a different voice on the same frequency begins to read a statement."},
		"reality": [
			{"label": "Fact", "text": "The Taiwan Relations Act (1979) commits the US to provide Taiwan with defense articles but does not say the US would defend it: the policy of \"strategic ambiguity\".", "source": "Taiwan Relations Act; docs/research/strategy-escalation-logistics.md", "url": "https://www.congress.gov/bill/96th-congress/house-bill/2479"},
			{"label": "Assessment", "text": "CSIS found US use of bases in Japan a necessary condition for defeating an invasion, and called Japan critical in nearly all blockade scenarios.", "source": "CSIS war games (2023, 2025)", "url": "https://www.csis.org/analysis/lights-out-wargaming-chinese-blockade-taiwan"},
			{"label": "Assessment", "text": "In most of CSIS's iterations the invasion failed, but the US, Japan and Taiwan lost dozens of ships, hundreds of aircraft and thousands of service members, and Taiwan's economy was devastated.", "source": "CSIS, \"The First Battle of the Next War\" (2023)", "url": "https://www.csis.org/analysis/first-battle-next-war-wargaming-chinese-invasion-taiwan"},
		],
	},
}


## The settings a GameState runs a mission with (a copy of the mission's data plus its id).
static func config(id: String) -> Dictionary:
	var m: Dictionary = MISSIONS.get(id, {}).duplicate(true)
	if m.is_empty():
		return {}
	m["id"] = id
	return m


static func next_after(id: String) -> String:
	var i := ORDER.find(id)
	return ORDER[i + 1] if i >= 0 and i + 1 < ORDER.size() else ""
