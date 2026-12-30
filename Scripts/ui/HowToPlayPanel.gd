class_name HowToPlayPanel
extends Modal
## Rules reference.

const TEXT := """[b][color={pink}]THE SETTING[/color][/b]
The [b]Republic of Tessera[/b] is an island democracy that makes nearly every advanced chip on Earth. Across the Lantern Strait, the rising [b]Celestine Commonwealth[/b] calls it a lost province and has declared a “Peace Enforcement Quarantine.” Far to the west, the [b]Hesperian Federation[/b] keeps its fleet “visible but not present.” You command Tessera's Air Defense Command. The full world bible is in docs/WORLD.md, and the [b]Intel Archive[/b]{ [I]|} collects dossiers and documents as the story unfolds.

[b][color={pink}]THE ESCALATION LADDER[/color][/b]
The war climbs and falls through five rungs: [b]Gray Zone[/b], [b]Quarantine[/b] (the start), [b]Blockade[/b], [b]Strikes[/b] and [b]Assault[/b]. Pressure rises with every raid and with provocative choices; restraint, pauses and de-escalating decisions bring it down. Each rung changes what the Commonwealth sends and what it is willing to hit: decoy swarms and loitering munitions from Quarantine; jammers, cruise missiles and attacks on power and ports at Blockade; [b]ballistic salvos[/b] against known runways, radars and launchers at Strikes; and [b]landing groups[/b] sailing for the beaches at Assault. Sink a landing group before it arrives or the town behind the beach falls. Step back below Assault and the fleets turn around. The alert chip at the top shows the rung and the pressure.

[b][color={pink}]DIRECTIVES & SITUATIONS[/color][/b]
Between waves, ministers, admirals, CEOs, hackers and back channels bring you decisions, and situations blow up on the ground: a cutter stops a tanker, a trawler drags its anchor over the cables, fishermen pull an enemy pilot out of the water. Every option lists its concrete consequences, including how far it moves the escalation ladder. Some create [b]objectives[/b] with a deadline: keep a city unhit while it evacuates, shoot down an early-warning plane before it leaves, stop a landing group. You must decide before ending your turn.

[b][color={pink}]SUSTAINMENT[/color][/b]
[b]Interceptors[/b]: every Longbow shot spends one from the national stockpile, a ballistic-missile intercept spends two, and decoys are built to make you waste them. Halberd delivers more each turn; order an emergency batch from OPERATIONS. Use flak, EW and lasers on cheap threats. [b]Gas[/b]: under blockade the LNG reserve drains; when it runs out, or the power station is badly damaged, [b]rolling blackouts[/b] darken lasers and EW, shorten radar range and cut income. Shipments and some decisions bring gas back; a destroyed power station or cable landing can be rebuilt from its ruins. [b]Comms[/b]: lose the cable landing and your intelligence gets worse.

[b][color={pink}]INTELLIGENCE[/color][/b]
Raid forecasts come with a [b]confidence[/b] level. Radar, the Satellite Uplink, allied sharing and recon flights sharpen it; a cut cable blurs it. At low confidence you get a window of turns, a range of sizes and a sector that may simply be wrong.

[b][color={pink}]RESOLVE & COMMITMENT[/color][/b]
[b]Public Resolve[/b] is Tessera's will to fight: Defiant adds income, Shaken and Breaking cut it. Losing cities hurts it; repelling waves and sinking carriers raise it. [b]Hesperian Commitment[/b] decides whether the Federation sends arms shipments after each repelled wave.

[b][color={pink}]THE FOUNDRY & THE GLASS SHIELD[/color][/b]
[b]Silica Point[/b] hosts TLW's Fab 18 and produces extra supplies and research. While the [b]Glass Shield[/b] holds, Commonwealth planners will not target it, because they need the chips too. Some decisions crack the shield. Then the Foundry becomes their favorite target.

[b][color={pink}]CYBER OPERATIONS[/color][/b]
Spend research points on hacks{ [O]|}: make the enemy forget your sites, scramble their IFF, reveal and weaken the next wave, or roll their logistics back a day.

[b][color={cobalt}]OBJECTIVE[/color][/b]
The Commonwealth's carrier groups are launching wave after wave of aircraft at the archipelago. [b]Protect your Capital[/b]. If it falls, the war is lost. You win by surviving every wave (and seeing off any invasion fleet at sea), or by finding and [b]sinking every enemy carrier[/b].

[b][color={cobalt}]TURNS[/color][/b]
Each turn you collect supplies and research, then build, research, move units and launch operations. Press [b]END TURN[/b]{ (Space or Enter)|}. In the enemy phase, aircraft fly toward their targets and your defenses [b]fire automatically[/b] at anything in range. Battle animations can be skipped with {Space|the same key}; when the raid is over, a banner sums up what was shot down and what was lost.

[b][color={cobalt}]RESOURCES[/color][/b]
[color={gold}]Supplies[/color] come from your Capital (+12), Cities (+5 each) and Harbors (+6). Losing a city cuts your income. [color={teal}]Research[/color] comes from the Capital (+3) and Research Labs (+4). Balance new defenses, research and counterattacks.

[b][color={cobalt}]TERRAIN[/color][/b]
[b]Hills[/b]: weapons gain +1 range, structures +1 vision.  [b]Forest[/b]: camouflage. The enemy only spots structures here from an adjacent hex.  [b]Mountains[/b]: radar only (+2 vision); low-flying aircraft must fly around them.  [b]Coast[/b]: Harbors must touch the sea. Corvettes and drone boats sail any water.

[b][color={cobalt}]ALTITUDE MATTERS[/color][/b]
[b]Flak[/b] shreds [i]low[/i] flyers (loitering munitions, helicopters, cruise missiles) but barely scratches [i]high[/i] aircraft. [b]SAM Sites[/b] are the opposite, and every shot costs an interceptor. [b]Lasers[/b] are short-ranged point defense: full damage on drones, decoys and missiles at any height, weaker against big aircraft, and degraded by rain, fog and haze. [b]EW Stations[/b] make drones, decoys and loitering munitions lose control near them. [b]Radar coverage[/b] adds accuracy to every weapon firing into it; enemy jammers take it away. {Hover|Hold a finger on} a structure in the build menu to see its numbers.

[b][color={cobalt}]SHOOT AND SCOOT[/color][/b]
SAM sites, missile batteries and EW stations are mobile. [b]Relocate[/b] one (10 supplies, up to 2 hexes) and enemy planners lose track of it, but it holds fire during the next raid while it sets up. Ballistic missiles only go for sites the enemy knows about, and the one meant for a site that moved lands on the empty ground it left. [b]Decoy Sites[/b] are built to be found and draw missiles too. A missile battery fires once per turn: fire first, then move, because a battery can't fire on the turn it relocates.

[b][color={cobalt}]WEATHER[/color][/b]
Each map has its own season. Fog shortens everyone's vision; rain, fog and haze degrade lasers; storms ground aircraft on both sides and delay raids.

[b][color={cobalt}]THE ADAPTIVE ENEMY[/color][/b]
The enemy only knows what its aircraft have seen, plus any defense that has fired at them. It routes around known air defenses, remembers where it took losses, picks a new approach vector, and re-balances each wave to counter your favorite weapons. Watch the [color={teal}]HQ Intelligence[/color] reports. Red dashed [b]intent lines[/b] show where spotted aircraft are heading.

[b][color={cobalt}]FOG OF WAR & RECON[/color][/b]
You only see what your structures and units can see. Radar Stations see far, Corvettes patrol the sea, and a [b]Recon Flight[/b] (15 supplies, once per turn) reveals any area within 12 hexes of your Capital or an Airbase. Research Improved Radar, Coastwatchers, Phased Array (detects [b]stealth fighters[/b]) and Satellite Uplink.

[b][color={cobalt}]AIR POWER[/color][/b]
Airbases train [b]Interceptor[/b] squadrons. Move them (within 6 hexes of an Airbase) next to an enemy and attack, or leave them idle: idle squadrons [b]patrol[/b] and engage the first enemy within 2 hexes during the enemy phase. Beware fighter escorts.

[b][color={cobalt}]COUNTERATTACK[/color][/b]
Enemy carriers hide in the eastern deep. Spot one, then hit it with an [b]Air Strike[/b] from an Airbase (range 10) or a [b]Cruise Missile[/b] from a Missile Battery (range 12). Every carrier sunk shrinks future waves; sinking them all wins the war. The same weapons, and Harbor-launched [b]drone boats[/b], hit landing groups. Coastal radars track landing groups within 7 hexes of any of your sites.

[b][color={cobalt}]CONTROLS[/color][/b]
{Left click: select / build / order  ·  Shift+click: keep building  ·  Right click or Esc: cancel  ·  WASD, arrows or right-drag: pan  ·  Mouse wheel or Q/E: zoom  ·  1-0 and -: quick build  ·  R: research  ·  V: coverage overlay  ·  G: hex grid  ·  Tab: next ready unit  ·  H: center on Capital  ·  I: Intel Archive  ·  O: Cyber Ops  ·  Space or Enter: end turn / skip animations / continue a radio call / close a hint  ·  F11 or Alt+Enter: fullscreen  ·  In menus and dialogs: Tab or arrows to move, Enter to press, Esc to close|Tap: select, or aim an order  ·  Tap again: give the order  ·  Drag: move the map  ·  Two fingers: zoom  ·  Hold a finger on the map or on a key: see what is there or what it does  ·  Keep building (on the bar at the top of the map): place several  ·  Cancel (same place): give up an order  ·  Keys at the map's right edge: zoom in, zoom out, the capital, the next unit with orders left  ·  The hex grid and the size of these keys are in Settings}"""


func _init() -> void:
	super(Vector2(820, 0))
	title("HOW TO PLAY")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(780, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_theme_font_size_override("normal_font_size", 15)
	r.add_theme_font_size_override("bold_font_size", 15)
	r.add_theme_font_size_override("italics_font_size", 15)
	r.text = Wording.of(TEXT).format(Palette.tags())
	scroll.add_child(r)
	var done := UITheme.button("Close", 160, 40)
	done.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	done.pressed.connect(func(): Audio.play("click"); close())
	content.add_child(done)
