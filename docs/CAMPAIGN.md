# Campaign: Defend Taiwan

The campaign tells the story of the first two weeks of a war that starts tomorrow, from the desk of Taiwan's air-defense commander. It has six short missions, each about 10 to 18 turns. Every mission adds a few new tools, threats or decisions, so a new player learns the game one system at a time. By the last mission, the whole game is in play.

It sits beside **Skirmish**, the open sandbox in the fictional Lantern Strait (see [WORLD.md](WORLD.md)). Skirmish is unchanged.

![The mission list](screenshots/campaign.png)

## What it is, and what it is not
- **Fiction grounded in open sources, not a forecast.** The missions follow the shape that public analysis describes: gray-zone pressure, a coast guard "quarantine", attacks on energy and cables, missile strikes, then a crossing. The order, timing and outcome are invented for play. Nothing here predicts what would happen or recommends what anyone should do.
- **Real names, invented people.** Taiwan, the PRC and PLA, the United States and Japan appear by name, along with real cities and real weapon types: Patriot, F-16V, Harpoon, H-6K, J-16, J-20, KJ-500, WZ-7, Z-10, Type 075. Every character is invented. No real leader appears, and no real military base or facility is named as a target. The infrastructure sites are generic: "West Coast LNG Power Station", "North-east Cable Landing".
- **Strategic level only.** Forces appear as roles and capabilities: a radar sees far, a Patriot shot spends a scarce interceptor, a ballistic missile goes for sites the enemy knows. There are no real attack sequences, target lists, vulnerabilities or deployment advice.
- **No simple good and evil.** Intercepted PLA radio is full of people with families and doubts. Taiwan's officials argue among themselves, and allies weigh their own interests. Taiwan's choices matter: how to answer a boarding, whether to accept a pause, what to tell the public after a deepfake.
- **Labeled reality notes.** Each debrief ends with *In the real world*: two or three short notes marked **Fact**, **Assessment** or **Contested**, each with its source and, where public, a link.

## The learning curve

| # | Mission | When and where | What you learn | New tools | New threats |
|---|---|---|---|---|---|
| 1 | **Live Fire** | Day 0 · 04:40, northern Taiwan | An exercise turns live. Place guns and radar; your defenses fire on their own. Altitude matters: guns kill low drones and barely reach high ones. | 35 mm AA Guns, Air-Defense Radar | ASN-301 attack drones, WZ-7 recon drones |
| 2 | **Quarantine** | Day 2 · 06:10, ports and the air defense zone | The coast guard starts boarding ships while J-16s probe. Train and fly F-16V squadrons. Make your first decisions; Public Resolve and Allied Support appear. | Air Base, F-16V Fighters | J-16 fighters, KJ-500 early warning |
| 3 | **Cut Off** | Day 4 · 21:15, the power grid | Cables go dark and tankers are turned away. Every Patriot shot spends an interceptor, and decoys are built to waste them. Keep the LNG power station running. | Patriot Battery, interceptor stock, Order Interceptors | H-6K bombers and cruise missiles, J-6 decoy drones, J-16D jammers |
| 4 | **Missile Night** | Day 6 · 02:05, air bases and Patriot sites | Ballistic missiles go for every site the enemy knows. Relocate launchers, harden what cannot move, and keep an air base flying. | Civil Defense Shelters, Decoy Site, EW Jammer, relocation | DF-15/16-class ballistic missiles, J-20 stealth fighters |
| 5 | **The Crossing** | Day 10 · 05:30, the western beaches | Two amphibious groups sail for the beaches near Taichung and Tainan. Find them with recon flights and sink them before they land. | Harpoon Battery, air strikes, Uncrewed Strike Boats, Recon Flight | Amphibious groups, Z-10 helicopters |
| 6 | **Hold the Island** | Day 13 · 23:00, all of Taiwan | Everything at once: raids, salvos, the blockade and a second wave of landings. Help is coming if you hold. | Laser Counter-Drone, Tuo Chiang corvettes, allied convoys | All of the above |

Each mission is shaped for teaching:
- **Only what you have learned.** The CONSTRUCT panel offers only that mission's structures, and the top bar shows only the resources it has introduced. Research, cyber operations and the Intel Archive belong to Skirmish; the campaign hands out its upgrades as the story goes.
- **Briefing first.** The briefing gives the situation, explains each new tool and threat in a line, and lists the objectives and bonus goals. <kbd>F1</kbd>, or *Mission Briefing* in the pause menu, opens it again.
- **Scripted moments.** Hints explain a mechanic on the turn it first matters. Radio calls from the duty officer, a pilot, a grid dispatcher, a fishing captain or a community radio host carry the story. Situations ask for a decision, and every option lists its consequences.
- **Stars.** Winning earns one star, and each bonus goal one more, up to three. The intel panel tracks the bonus goals during play. A star stays earned: bonus goals met in different winning runs all count, the mission card's tooltip shows which are left, and the card keeps your best score.
- **Decisions that cost something.** Where a mission holds the escalation ladder on one rung, an option's escalation change can't move it, so it changes the size of the next two raids instead (2% per point), and the decision panel says so. When a mission's gas is down to its last day, the grid operator asks how to ration it rather than letting the lights go out silently.
- **Unlocking.** Mission 1 is open; each later mission unlocks when the one before it is complete.
- **Tuned with a bot.** Each mission has a fixed map seed and difficulty. `tests/run_tests.gd -- --missions --seeds=8` plays every mission with the test bot and reports win rates, lengths, stars and why it lost. The current numbers (8 seeds each, the first being the seed the mission ships with; stars are averaged over all games, a loss counting as none):

| Mission | Full bot wins | Full bot stars | Novice bot wins | Novice bot stars | Average length |
|---|---|---|---|---|---|
| 1 Live Fire | 100% | 2.9 | 100% | 2.9 | 11 turns |
| 2 Quarantine | 100% | 2.2 | 88% | 1.8 | 13 turns |
| 3 Cut Off | 100% | 2.9 | 75% | 1.0 | 15 turns |
| 4 Missile Night | 100% | 3.0 | 50% | 1.5 | 14 turns |
| 5 The Crossing | 100% | 2.4 | 0% | 0 | 13 turns |
| 6 Hold the Island | 100% | 2.5 | 0% | 0 | 17 turns |

The full bot uses every tool it is given. The novice bot builds every other turn and never flies or strikes, so its win rate falls mission by mission as the campaign asks more of the player. Missions 5 and 6 are won by sinking the landing groups, so the novice bot cannot win them: playing passively will not hold the beaches, which is the point of those missions.

![A mission briefing](screenshots/briefing.png)

## The map
The campaign is fought on a hand-built map of Taiwan, rasterized from longitude and latitude onto 22 × 31 hexes (about 19 km across a hex, so it is stylized, not to scale).
- **Taiwan:** Taipei (the capital), Keelung, Taoyuan, Hsinchu (the science park, the chip fabs), Yilan, Taichung, Hualien, Chiayi, Tainan, Taitung and Kaohsiung, with the Central Range down the middle.
- **Islands:** Penghu with Magong, and labels for Kinmen, Matsu, Green Island and Orchid Island.
- **The mainland:** Fujian's coast lies to the west, with Fuzhou, Pingtan, Quanzhou and Xiamen labeled. It is foreign ground: you cannot build, fly or scout there.
- **The median line** is drawn as a dashed line. Raids, missiles and landing groups come from the west, out of the strait.

![The Crossing: amphibious groups in the Taiwan Strait](screenshots/crossing.png)

## Names in the campaign
The rules are the same as in Skirmish; the campaign uses real-world names.

| Skirmish | Campaign |
|---|---|
| Flak Battery | 35 mm AA Guns |
| Radar Station | Air-Defense Radar |
| Harbor | Naval Port |
| Airbase | Air Base |
| Longbow SAM Site | Patriot Battery |
| Shelter Network | Civil Defense Shelters |
| Missile Battery | Harpoon Battery |
| Lumen Laser | Laser Counter-Drone |
| Cicada EW Station | EW Jammer |
| Kestrel Interceptors | F-16V Fighters |
| Lantern-class Corvette | Tuo Chiang Corvette |
| Swiftlet Drone Boats | Uncrewed Strike Boats |
| Magpie ISR Drone | WZ-7 Recon Drone |
| Paper Lantern | J-6 Decoy Drone |
| Kitefang Loitering Munition | ASN-301 Attack Drone |
| Shrike Strike Fighter | J-16 Fighter |
| Static EW Jet | J-16D Jammer |
| Skylark AEW&C | KJ-500 AEW&C |
| Monsoon Missile Bomber | H-6K Bomber |
| Needle Cruise Missile | Cruise Missile |
| Inkwash Stealth Fighter | J-20 Stealth Fighter |
| Mantis Attack Helicopter | Z-10 Attack Helicopter |
| Landing group | Amphibious group (Type 075 / 071 and requisitioned ferries) |
| Hesperian Commitment | Allied Support |

![A debrief with its reality notes](screenshots/debrief.png)

## Sources
The briefings and reality notes draw on the research collected in [RESEARCH.md](RESEARCH.md) and [research/](research/). The main sources:
- US Department of Defense, *Military and Security Developments Involving the PRC* (2024, 2025)
- US-China Economic and Security Review Commission, 2025 Annual Report, chapter 11 (Taiwan)
- CSIS, *The First Battle of the Next War* (2023) and its blockade war games (2025); CSIS Futures Lab on missile and drone salvos (2025); CSIS on Taiwan's energy security (2026)
- US Naval War College China Maritime Studies Institute, China Maritime Reports 21 (2022) and 35 (2024)
- Taiwan Security Monitor (George Mason University), Global Taiwan Institute, The Maritime Executive, Taipei Times, The Defense Post, Asia Times
- The Taiwan Relations Act (1979)

Where analysts disagree, as on whether requisitioned civilian ferries could make up for the PLA's shortage of amphibious ships, the note is labeled **Contested** and both sides are cited.

## Adding or changing a mission
Missions are data in `Scripts/core/Missions.gd`; the rules that run them are in `Scripts/core/MissionRules.gd`.
- **Identity:** `num`, `title`, `date`, `place`, `summary`, `speaker` (one of `Missions.PEOPLE`), `briefing`, and `new` (the tools and threats introduced, shown in the briefing and on the mission card).
- **Setup:** `map` (`"taiwan"`), `seed`, `difficulty`, `overrides` (supplies, waves, raid budget, interceptors, landings, salvos), `income_mult`, `first_wave`, `interval`, `start` (prebuilt structures), `known` (sites the enemy already knows), `focus` (where the camera starts), `landing_targets`, `landing_speed`, `energy` (days of gas at the start), `interceptor_regen` (interceptors delivered each turn, plus one while Hsinchu stands), `ally` (allied support; 55 or more brings a convoy after each repelled raid), `aew_center` (where the early-warning plane orbits, 4 to 7 hexes out), `foundry_value` (how much the enemy wants Hsinchu). Positions are `[column, row]` on the Taiwan map.
- **What is allowed:** `build`, `units`, `techs` (granted, not researched), `ops`, `enemies` (an allowlist; `"ballistic"` enables salvos), `enemy_weights`, `escalation` (the rung range), `pressure`, `systems` (for example `{"energy": false}`), `hide_stats`.
- **Goals:** `goals` must all be met to win; `bonus` goals earn stars. Types: `survive`, `kills`, `protect`, `sink_landings`, `objective`, `lost_max`, `interceptors_min`, `no_city_lost`, `no_city_hits`, `no_blackout`, `bm_intercepts`.
- **Events** fire on a given turn: `beat` (a radio call), `hint`, `news`, `comms` (degraded communications), `give` (supplies or interceptors), `pressure`, `landings`, `situation` (with an optional `city` for situations about one city). Mission hints show even when tutorial hints are off in Settings, since they are the mission's instructions.
- **Debrief:** `debrief_win`, `debrief_loss`, and `reality` notes, each with `label`, `text`, `source` and `url`.

`tests/run_tests.gd` checks every mission for consistency (numbering, speakers, sourced notes, allowed content, reachable goals) and plays each one with the bot. `tests/input_playtest.gd` drives the campaign screens with real mouse and keyboard input.
