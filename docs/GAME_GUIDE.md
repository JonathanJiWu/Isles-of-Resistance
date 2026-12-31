# Game guide

The [README](../README.md) keeps things short. This guide has the details: how to play step by step, every control, the difficulty levels, and how each part of the game works.

- [How to play](#how-to-play)
- [Difficulty](#difficulty)
- [Controls](#controls)
- [Campaign: Defend Taiwan](#campaign-defend-taiwan)
- [Skirmish](#skirmish)
- [Everything in the game](#everything-in-the-game)

## How to play
New to the game? Start with the **Campaign**: it introduces the steps below one mission at a time. They describe a skirmish, where everything is available from the start (in the campaign, structures and weapons use their real-world names).

1. **Build.** Pick a structure in the **CONSTRUCT** panel (or press <kbd>1</kbd>–<kbd>0</kbd> and <kbd>-</kbd>) and click a hex. Hover a button to see its stats, and hold <kbd>Shift</kbd> to place several.
2. **Mind the altitude, and the price.** Flak shreds *low* flyers (loitering munitions, helicopters, cruise missiles) but barely scratches *high* aircraft. SAM Sites are the opposite, but every shot spends an interceptor, and decoys are built to make you waste them. Lasers burn drones, decoys and cruise missiles at any height, and EW Stations jam drones; both work at short range. Radar coverage adds accuracy to every weapon firing into it.
3. **Research** (<kbd>R</kbd>). Guided Missiles (SAM Sites) is a strong first pick.
4. **Read the intel.** Red dashed lines show where spotted aircraft are heading. The HQ Intelligence panel tells you how the enemy is adapting.
5. **Fly interceptors.** Airbases train squadrons. Move them next to an enemy and attack, or leave them idle to patrol. Idle squadrons engage anything that comes within 2 hexes.
6. **Strike back.** Fly a Recon Flight over the eastern sea, then hit spotted carriers, and later landing groups, from an Airbase (range 10) or a Missile Battery (range 12).
7. **Keep the island running.** Watch the interceptor stock and the escalation chip at the top, and the forecast, objectives, gas and comms in the intel panel. Move SAM sites and launchers the enemy has spotted (a moved site sits out the next raid; a missile battery fires once a turn, so fire first, then move), protect the power station and cable landing, and rebuild them if they fall.
8. **Decide.** Answer directives and situations when they arrive. Check the ticker, the intercepts and the Intel Archive (<kbd>I</kbd>), and use Cyber Ops (<kbd>O</kbd>) when you have the research points.
9. Press <kbd>Space</kbd> or <kbd>Enter</kbd> to end your turn.

**Win** by surviving every wave (and seeing off any landing fleet at sea) or by sinking every carrier. **Lose** if your Capital falls.

## Difficulty
Skirmish has four levels. Campaign missions have fixed, hand-tuned difficulty.

| Level | Waves | Carriers | Starting supplies | Notes |
|---|---|---|---|---|
| Recruit | 8 | 2 | 150 | Light raids. Recommended for your first skirmish. Score x0.75. |
| Regular | 10 | 2 | 130 | A fair fight once you know your flak from your SAMs. |
| Veteran | 10 | 2 | 100 | Heavier waves that punish one-dimensional defenses. Score x1.25. |
| Commander | 12 | 3 | 100 | The enemy commits everything, and two landing fleets sail at Assault. Score x1.5. |

Every wave is larger than the last, and new weapons arrive with the escalation ladder (decoys and loitering munitions at Quarantine, jammers and cruise missiles at Blockade, ballistic salvos at Strikes, landing groups at Assault), Decoys and loitering munitions build up over the first three waves and stealth fighters from the fifth; each later rung's weapons arrive in force. Escalation climbs more slowly on Recruit, and the interceptor stockpile starts smaller on each harder level. The levels were tuned with simulated games so each one is a similar step up from the previous one ([DEVELOPING.md](DEVELOPING.md#tests) shows how to print the numbers).

## Controls
| Action | Input |
|---|---|
| Select / build / order | Left click |
| Keep building | <kbd>Shift</kbd> + click |
| Cancel | Right click or <kbd>Esc</kbd> |
| Pan | <kbd>W</kbd><kbd>A</kbd><kbd>S</kbd><kbd>D</kbd>, arrow keys, right/middle drag, two-finger drag on a touchpad, or the screen edges (turn on in Settings) |
| Zoom | Mouse wheel, <kbd>Q</kbd>/<kbd>E</kbd>, pinch on a touchpad |
| Quick build | <kbd>1</kbd>–<kbd>0</kbd>, <kbd>-</kbd> |
| Research tree (Skirmish) | <kbd>R</kbd> |
| Intel Archive (Skirmish) | <kbd>I</kbd> |
| Cyber Ops (Skirmish) | <kbd>O</kbd> |
| How to Play (Skirmish) / mission briefing (Campaign) | <kbd>F1</kbd> |
| Defense coverage overlay | <kbd>V</kbd> |
| Next ready unit | <kbd>Tab</kbd> |
| Center on Capital | <kbd>H</kbd> |
| Toggle grid | <kbd>G</kbd> |
| End turn / skip animations / continue a radio call | <kbd>Space</kbd> or <kbd>Enter</kbd> (if a hint or raid alert is showing, the first press closes it) |
| Prologue and epilogue: next page / back / skip | <kbd>→</kbd>, <kbd>Space</kbd> or <kbd>Enter</kbd> / <kbd>←</kbd> / <kbd>Esc</kbd> |
| Reload your own art (see the [art guide](ART_GUIDE.md)) | <kbd>F6</kbd> |
| Fullscreen | <kbd>F11</kbd> or <kbd>Alt</kbd> + <kbd>Enter</kbd> |
| Use the title screen and dialogs from the keyboard | <kbd>Tab</kbd> or an arrow key to start, then <kbd>Tab</kbd> / arrows to move, <kbd>Enter</kbd> or <kbd>Space</kbd> to press, <kbd>Esc</kbd> to close. A dialog that opens by itself waits for <kbd>Tab</kbd> or an arrow key, so pressing <kbd>Space</kbd> to skip a raid never chooses anything in it. |
| Menu | <kbd>Esc</kbd> |

### By touch
*From the next version on; 1.5.0 needs a mouse.*

The whole game can be played with fingers alone, on a Windows tablet or a 2-in-1 laptop. Touch controls turn on the first time you touch the screen and stay on until you close the game: the keys grow, four map keys appear, and the game says "tap" instead of naming keys. **Settings → Touch controls** can keep them on, or turn them off so that a finger acts as a mouse.

![The game with touch controls: an order bar at the top of the map, larger keys, and map keys at its right edge](screenshots/touch.png)

| Action | Touch |
|---|---|
| Select | Tap |
| Build / move / attack / strike / recon / relocate | Tap the hex to aim: the map shows the reach, and the **order bar** at the top says what the order would do, or why it can't be given. Tap the same hex again, or press the bar's blue key, to do it |
| Keep building | **Keep building** on the order bar |
| Cancel | **Cancel** on the order bar |
| Pan | Drag with one finger; a flick glides on until you touch the map again |
| Zoom | Spread or pinch two fingers, or the **+** and **−** map keys |
| Center on Capital | The gold map key |
| Next ready unit | The blue map key |
| See what is on a hex | Hold a finger on it, and slide to look around |
| See what a key does | Hold a finger on it. The readings along the top explain themselves at a tap |
| Scroll a list or a text | Drag it |
| Decide later | **Decide later**, under a directive's options |
| Set the map seed | Tap the number for a number pad |

A mouse on the same PC keeps working as usual, with orders in one click. The hex grid and fullscreen are in **Settings**.

## Campaign: Defend Taiwan
The campaign is fought on a hand-built map of Taiwan, with the strait and the Fujian coast to the west. It runs from the first drone incursions over the north coast, through a coast guard "quarantine", the cutting of cables and gas, and a night of ballistic missiles, to an amphibious crossing and the fight to hold the island.

| # | Mission | You learn |
|---|---|---|
| 1 | Live Fire | 35 mm guns and radar against drones; altitude |
| 2 | Quarantine | F-16V squadrons against J-16s; your first decisions, public resolve and allied support |
| 3 | Cut Off | Patriot batteries and the interceptor stockpile; protecting the LNG power station; decoys and cruise missiles |
| 4 | Missile Night | Ballistic missiles go for every site the enemy knows: relocate launchers, build shelters and decoys, jam |
| 5 | The Crossing | Recon flights, Harpoon batteries, air strikes and strike boats against amphibious groups |
| 6 | Hold the Island | Everything at once, plus lasers, corvettes and allied convoys |

The war also happens to people who never see the map. A prologue follows six of them, all invented, through the hour before the first mission: a deckhand off Keelung, a night clerk, a radio host, a breakfast-shop owner in Tainan whose mother lives in Fujian, a caregiver and the eighty-eight-year-old she looks after, and a high school student. The first time a city is hit, someone who lives there calls in (at most twice a mission). Every debrief includes a note from home, and winning the last mission opens an epilogue forty days on.

Each mission opens with a briefing (the situation, the new tools, the objectives), teaches with hints and radio calls as it goes, and ends with a debrief that awards up to three stars: one for the win and one for each bonus goal, which the intel panel tracks during play. A star stays earned once a winning run has met its goal, and pointing at a mission card's stars shows which goals are left. The debrief closes with short notes on the real world, each labeled **Fact**, **Assessment** or **Contested** and sourced. The campaign is fiction grounded in open-source analysis, not a forecast. It stays at the level of roles and capabilities, names no real leaders and targets no real bases. Design, sources and boundaries are in **[docs/CAMPAIGN.md](CAMPAIGN.md)**.

## Skirmish
The Celestine Commonwealth is climbing an escalation ladder, from gray-zone pressure through quarantine, blockade and missile strikes to an amphibious assault. Its raids mix reconnaissance drones, decoy swarms, loitering munitions, fighters, jammers, early-warning planes, missile bombers, cruise and ballistic missiles and stealth fighters. Build air defenses, protect the gas and the cables, ration your interceptors, run reconnaissance, research new weapons, and decide when to strike back at the carriers and landing fleets. Keep your Capital standing until every wave is repelled, or sink the whole fleet to end the war early. Between waves, the war's politics, and its emergencies, come to your desk.

### Setting
*A neon-lit, near-future ocean. The old order is buffering.*

The **Republic of Tessera** is a crowded, argumentative island democracy that makes nearly every advanced chip on Earth at Fab 18 in **Silica Point**. Across the Lantern Strait, the rising **Celestine Commonwealth** has climbed out of a century of humiliation and calls the islands a lost province awaiting "Recompletion". Its Steering Council has just declared a *Peace Enforcement Quarantine*. Far to the west, the **Hesperian Federation** has kept the peace, and its own pre-eminence, for eighty years under an *Ambiguity Doctrine*. It keeps Task Force Palisade "visible but not present", and it would quite like that chip factory relocated somewhere with its postal codes.

Everyone else is navigating the weather:
- the **Littoral Compact**, which trades with one side, drills with the other and insures everybody;
- **TLW**, whose CEO preaches the *Glass Shield* (nobody bombs the factory the whole world depends on);
- **Harmony Grid**, offering "Free 7G for the Island Province";
- **Halberd Dynamics**, selling lasers with a subscription firing key;
- the **Null Collective**, who leak everyone's secrets equally, in lowercase;
- and **Auntie Sol**, whose pirate radio show speaks for everyone nobody asked.

The setting draws on contemporary themes (contested sovereignty, maritime chokepoints, semiconductor supply chains, export controls, deterrence, cyber and information war) without retelling real events. No faction is simply good or evil. Commonwealth pilots are people with families, Hesperian officials have their own agenda, and Tesserans argue loudly with each other. The full world bible, covering factions, characters, history, hardware and tone rules, is in **[docs/WORLD.md](WORLD.md)**.

## Everything in the game
- **A campaign that teaches.** Six missions on a map of Taiwan, each introducing a few tools, threats or decisions. The interface shows only what you have learned, and each mission has a briefing, scripted hints and radio calls, a debrief with stars, and sourced real-world notes. A prologue, calls from cities as they are hit, a note from home in each debrief and an epilogue follow the civilians living through it. See [the campaign](#campaign-defend-taiwan).
- **Turn-based strategy.** You and the AI alternate turns. On your turn you build, research, fly your squadrons and launch operations. In the enemy phase, aircraft fly toward their targets while your defenses fire automatically.
- **Hex-based map with meaningful terrain.** Every skirmish generates a new archipelago from a seed; the campaign uses a hand-built map of Taiwan.
  - Hills give weapons +1 range.
  - Forests camouflage structures.
  - Mountains host long-range radar and force low-flying aircraft to detour.
  - Harbors must touch the coast.
  - Corvettes and drone boats sail the open water.
- **Fog of war.** You only see what your structures and units can see. Extend it with Radar Stations, Lantern-class corvettes, once-per-turn Recon Flights, and recon research (Improved Radar, Coastwatchers, Phased Array, Satellite Uplink). Phased Array is also what reveals stealth fighters.
- **Resource management.** Supplies come from your Capital, Cities and Harbors, and research points from your Capital, Labs and the Silica Point foundry. Spend them across construction, units, repairs, research and counterattacks. Losing a city cuts your income.
- **Adaptive enemy AI.** The enemy has its own fog of war: it only knows what its aircraft have seen, plus any defense that fired at them.
  - It routes around known air defenses and remembers where it took losses.
  - It plans by warhead: a bomber's two cruise missiles count as two attacks, so a raid spreads over several targets instead of piling onto one.
  - It shifts its approach vector between waves.
  - It re-balances each wave against your favorite weapons: decoy swarms and low munitions against SAM networks, standoff missile bombers over flak belts, anti-radiation drones against radars, fighter escorts once interceptors appear.
  - Every wave comes with an HQ Intelligence report describing how the enemy is adapting.
- **An escalation ladder.** Gray Zone, Quarantine, Blockade, Strikes, Assault. Raids and your own boldest choices push pressure up; restraint and diplomacy bring it down. Each rung changes what the enemy sends and what it will hit: decoys and loitering munitions, then jammers, cruise missiles and attacks on power and ports, then ballistic salvos against known bases, and finally landing groups racing for the beaches on a clock.
- **Sustainment and uncertainty.** A national interceptor stockpile that every SAM shot draws down; an LNG reserve that drains under blockade, with rolling blackouts that darken lasers and jammers; a cable landing whose loss degrades intelligence; raid forecasts with a confidence level that widens or sharpens what you know; and shoot-and-scoot launchers that vanish from the enemy's target lists when they move: the next ballistic missile meant for one craters the empty site, and decoy sites draw missiles of their own.
- **Situations.** Thirteen dynamic dilemmas (a tanker stopped for "inspection", an anchor dragged across the cables, an enemy pilot pulled from the sea, an evacuation under fire, a typhoon, a pause offer) with explicit trade-offs in supplies, gas, morale, alliances, intelligence and escalation. Some set timed objectives.
- **Weather and seasons.** Every map has a theater and a season with its own weather: fog shortens vision, rain and haze degrade lasers, storms ground aircraft on both sides.
- **A story that plays.** A skirmish runs in four acts: *Quarantine*, *The Glass Shield*, *The Long Night* and *Terms*.
  - **Directives.** Eight political dilemmas from admirals, ministers, CEOs, hackers and back channels. Each option has explicit consequences, such as supplies, research, enemy wave strength and what the enemy knows, and each shapes the ending.
  - **Public Resolve** changes your income. **Hesperian Commitment** brings arms shipments after each repelled wave.
  - **The Glass Shield** keeps Silica Point off enemy target lists until some decision cracks it.
  - **Cyber Ops** spend research on hacks such as *Null Pointer*, *Rubber Duck*, *Merge Conflict* and *Rollback*.
  - **A live news ticker** shows Commonwealth state media, Hesperian cable news, Lumen public radio, pirate radio and advertisers telling the same war differently.
  - **Intercepted pilot chatter** plays during battles, and the **Intel Archive** collects dossiers and contradictory documents.
  - **Epilogues** depend on how the war ended and what you traded to end it.
- **Research system.** An 18-technology tree unlocks Longbow SAM Sites, Shelter Networks, Decoy Sites, Lantern-class corvettes, Missile Batteries, Lumen Lasers, Cicada EW Stations, hit-to-kill interceptors and drone boats, plus many upgrades.
- **Counterattacks.** Find the carriers hiding in the eastern sea, then hit them with Air Strikes from Airbases or Cruise Missiles from Missile Batteries. Every carrier sunk shrinks future waves. Landing groups can be hit the same way, and by drone boats from your harbors.
- **Pieces you can read from across the room.** Every site is a laminated counter: its colour says military (cobalt), civil (bone), the capital (gold) or the foundry (magenta), its glyph says what it does, and its numbers band gives its strength and its reach or yield. Your units are cobalt discs and hostile aircraft and ships red diamonds, their glyphs turned to their heading. Health shows as pips, a site's state as a small amber chit, and a destroyed site flips to its grey back. A printed player aid on the console explains the pieces and marks.
- **A relief board of the strait.** The islands are printed in muted inks on a layered board: shelves and soundings in the sea, raised hills and mountains, and forests, villages, towns, roads, bridges, lighthouses, wind farms and fish farms as map symbols, with the hex grid and its numbers. Civilian shipping thins out as the blockade tightens. Weather (rain, storms, fog banks, haze) is laid over the board as printed acetate, and the fog of war as smoked glass.
- **Field Training.** A one-minute interactive tutorial at the start of your first skirmish covers the situation, the camera, building, coverage and the objective. It can be skipped, and replayed from the main menu or Settings.
- **Battles in projected light.** Flak bursts, SAM engagements with their reticles, laser beams, dogfights, falling bombs, explosions and screen shake play out over the board during the enemy phase: your shots and trails in the spectrum of a silicon wafer, the enemy's in red, and a white circled cross where an aircraft came down. Skip them at any time with <kbd>Space</kbd>, speed them up, or turn them off in Settings. The camera follows the action when it happens off-screen, a banner sums up each raid (aircraft downed, hits taken, sites lost), and screen shake can be set to Off, Gentle or Full. **Reduce flashing** in Settings leaves out the explosion flashes and lightning, and hits tint gently instead of flashing bright.
- **The Command Table look.** A serious board war game on a command table: the relief board, laminated pieces with one glyph for each kind of thing, the fighting as projected light, a console of machined metal modules, keycaps and lamps, printed documents, and a title screen with a silicon wafer setting over the strait. Night missions dim the lamp over the table and light the console. You can add pictures: photographs of your sites, recognition drawings of the aircraft and ships, portraits and mission pictures (see the [art guide](ART_GUIDE.md)).
- **Grounded in research.** Forces, escalation and pressures are modeled on open-source analysis of the Taiwan Strait at the level of roles and capabilities: by name in the campaign, fictionalized in Skirmish. See [docs/RESEARCH.md](RESEARCH.md) and the force audit in [docs/ROSTER_AUDIT.md](ROSTER_AUDIT.md).
- **Polish.** The wafer title screen, four skirmish difficulty levels with an even ramp, autosave and Continue, a Hall of Fame, tutorial hints, an in-game How to Play guide, and settings for audio, animation speed, camera follow, screen shake, flashing and display.
- **Music and sound.** Three procedurally composed music cues (title theme, a calm planning track and a driving battle track that crossfades in during the enemy phase) plus synthesized sound effects. The music is rendered on background threads on first launch and cached.
- **No external assets.** Everything on screen is drawn in code and every sound is synthesized. The only bundled assets are the fonts, all under the SIL Open Font License: [Barlow and Barlow Condensed](https://fonts.google.com/specimen/Barlow), [Chakra Petch](https://fonts.google.com/specimen/Chakra+Petch) and [Noto Sans Symbols 2](https://fonts.google.com/noto/specimen/Noto+Sans+Symbols+2).
