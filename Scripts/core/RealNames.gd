class_name RealNames
extends RefCounted
## Real-world names for the story campaign. Skirmish keeps the game's fictional names; a game
## running a campaign mission sets Defs.real and every name lookup goes through these tables.
## Systems are described at the level of roles and capabilities only.

const STRUCTURES := {
	"capital": {"name": "Capital", "desc": "Taipei: seat of government and the island's largest city. If it falls, the war is lost."},
	"city": {"name": "City", "desc": "A city of hundreds of thousands. Adds supplies each turn while it stands; losing it shakes public resolve."},
	"power": {"name": "LNG Power Station", "desc": "Gas-fired turbines and the terminal that feeds them. Badly damaged, or out of gas, and the grid browns out: lasers and jammers go dark, radars lose range, income falls."},
	"cable": {"name": "Cable Landing Station", "desc": "Where undersea data cables come ashore. If it is lost, traffic falls back to thin backups and your intelligence gets worse."},
	"flak": {"name": "35 mm AA Guns", "desc": "Twin 35 mm anti-aircraft guns with fire-control radar. Cheap and quick, deadly against low drones, helicopters and cruise missiles; barely reach high jets."},
	"radar": {"name": "Air-Defense Radar", "desc": "Long-range air surveillance radar. Sees far and makes every weapon firing into its coverage more accurate. An emitter: anti-radiation drones and stealth fighters hunt it."},
	"harbor": {"name": "Naval Port", "desc": "A naval and commercial port. Adds supplies each turn and launches corvettes and uncrewed strike boats."},
	"lab": {"name": "Defense Lab", "desc": "Engineers who keep systems working and adapt them to the threat. Produces research points."},
	"airbase": {"name": "Air Base", "desc": "Runways, hardened shelters and fuel. Trains F-16V squadrons and launches air strikes on ships within 10 hexes. A cratered runway grounds its fighters until repaired."},
	"sam": {"name": "Patriot Battery", "desc": "Long-range surface-to-air missiles (Patriot and Sky Bow). Devastating against high aircraft and missiles; every shot spends one interceptor from the national stock. Mobile: relocate it to make the enemy lose track."},
	"bunker": {"name": "Civil Defense Shelters", "desc": "Hardened shelters, metro stations and basements. Neighboring sites and cities take 35% less damage."},
	"decoy": {"name": "Decoy Site", "desc": "Inflatable and radar-reflective fakes. Enemy planners mistake it for a high-value target."},
	"missile": {"name": "Harpoon Battery", "desc": "Truck-mounted anti-ship missiles (Harpoon and Hsiung Feng). Strike spotted landing groups within 12 hexes, 10 supplies a launch. Mobile: move after firing."},
	"laser": {"name": "Laser Counter-Drone", "desc": "A high-energy laser for drones and missiles: almost free per shot, short-ranged, weaker against big aircraft, degraded by rain, fog and haze, and dark in a blackout."},
	"ewar": {"name": "EW Jammer", "desc": "Electronic warfare truck. Drones, decoys and loitering munitions within 2 hexes may lose their links every step, and missiles aimed nearby lose accuracy. An emitter. Mobile."},
}

const UNITS := {
	"interceptor": {"name": "F-16V Fighters", "desc": "A squadron of upgraded F-16s. Move up to 5 hexes and attack an adjacent aircraft; squadrons that hold fire patrol and engage the first enemy within 2 hexes. Must stay within 6 hexes of an air base."},
	"frigate": {"name": "Tuo Chiang Corvette", "desc": "Fast, stealthy catamaran corvette with air-defense missiles and guns."},
	"droneboat": {"name": "Uncrewed Strike Boats", "desc": "A flotilla of explosive uncrewed surface vessels. One-way attack on an adjacent landing group; the flotilla is spent."},
}

const ENEMIES := {
	"drone": {"name": "WZ-7 Recon Drone", "desc": "High-altitude, long-endurance reconnaissance drone. Maps your defenses for later raids."},
	"decoy": {"name": "J-6 Decoy Drone", "desc": "An old J-6 fighter converted into an expendable drone. On radar it looks like a bomber; its job is to make you spend interceptors."},
	"kitefang": {"name": "ASN-301 Attack Drone", "desc": "Low-flying anti-radiation loitering munition. Homes on radars, SAM fire control and jammers."},
	"fighter": {"name": "J-16 Fighter", "desc": "Multirole fighter. Hunts your fighters and ships, escorts the raid and strafes light targets."},
	"jammer": {"name": "J-16D Jammer", "desc": "Electronic-warfare jet escorting the raid. Your weapons lose their radar bonus and 20% accuracy (interceptors 10%) against aircraft within 2 hexes of it."},
	"aew": {"name": "KJ-500 AEW&C", "desc": "Airborne early-warning radar plane. Orbits beyond your missiles, reveals your sites and makes every enemy attack on them 10% more accurate while it flies."},
	"bomber": {"name": "H-6K Bomber", "desc": "Old, slow standoff bomber. Never overflies your guns: it launches two cruise missiles from 4 hexes out and turns for home."},
	"missile": {"name": "Cruise Missile", "desc": "Land-attack cruise missile (KD-20 or CJ-10 class), launched by bombers and ground batteries. Fast, low and fragile; detonates on impact."},
	"stealth": {"name": "J-20 Stealth Fighter", "desc": "Low-observable fighter that goes after radars and SAM sites. Invisible unless phased-array radar covers it or it flies next to your forces."},
	"gunship": {"name": "Z-10 Attack Helicopter", "desc": "Flies from the amphibious assault ships once they near the beaches. Short-ranged and low; hunts air defenses on the coast."},
}

const TECHS := {
	"improved_radar": {"name": "Radar Upgrades", "desc": "Air-defense radars gain +2 vision range."},
	"rapid_flak": {"name": "Faster Guns", "desc": "35 mm guns and the capital's defenses fire one extra shot each enemy phase."},
	"guided_missiles": {"name": "Patriot Batteries", "desc": "Long-range Patriot and Sky Bow SAM batteries."},
	"logistics": {"name": "Logistics", "desc": "+20% supply income; repairs cost half, and a third repair crew joins."},
	"hardened_shelters": {"name": "Civil Defense", "desc": "Civil Defense Shelters; the capital and cities gain +25% max HP."},
	"coastwatchers": {"name": "Coastal Watch", "desc": "+1 vision for all structures and units; the approach vector of every raid is reported."},
	"phased_array": {"name": "Phased-Array Radar", "desc": "Radar coverage detects stealth fighters; radar accuracy bonus rises to +25%."},
	"proximity_fuzes": {"name": "Programmable Ammunition", "desc": "Guns (and corvettes) deal full damage to high-altitude aircraft."},
	"naval_aa": {"name": "Naval Air Defense", "desc": "Ports can commission Tuo Chiang corvettes."},
	"jet_interceptors": {"name": "F-16V Upgrades", "desc": "Fighters gain +2 move, +25% damage and +10 HP."},
	"deception": {"name": "Deception", "desc": "Decoy sites that draw strikes away from real targets."},
	"satellite_uplink": {"name": "Satellite Imagery", "desc": "Commercial and allied imagery: landing groups always in view, and sharper forecasts."},
	"directed_energy": {"name": "Laser Counter-Drone", "desc": "Laser point defense against drones and missiles."},
	"cruise_missiles": {"name": "Harpoon Coastal Defense", "desc": "Harpoon coastal batteries for strikes on landing groups."},
	"electronic_warfare": {"name": "Electronic Warfare", "desc": "EW jammers against drones and loitering munitions."},
	"hit_to_kill": {"name": "PAC-3 Interceptors", "desc": "Patriots can try to stop ballistic missiles (2 interceptors a try); +10% against cruise missiles."},
	"uncrewed_systems": {"name": "Uncrewed Strike Boats", "desc": "Ports launch uncrewed strike boats against landing groups."},
	"precision_strikes": {"name": "Precision Strikes", "desc": "Air strikes and coastal missiles deal +50% damage."},
}

const LANDING := {"name": "Amphibious Group", "desc": "A Type 075 assault ship, Type 071 landing docks and escorts, with requisitioned ferries behind them."}
const CARRIER := {"name": "Aircraft Carrier", "desc": "A PLA Navy carrier group."}
const LANDING_NAMES := ["Amphibious Group North", "Amphibious Group South", "Amphibious Group Center", "Amphibious Group Reserve"]

## Words that differ between the fictional world and the campaign: [fiction, real].
const TERMS := {
	"enemy": ["the Commonwealth", "the PLA"],
	"enemy_adj": ["Commonwealth", "PLA"],
	"island": ["Tessera", "Taiwan"],
	"marines": ["Commonwealth marines", "PLA marines"],
	"sam": ["Longbow", "Patriot"],
	"sams": ["Longbow batteries", "Patriot batteries"],
	"factory": ["the Halberd line in Saltmere", "the missile production line"],
	"jamming": ["Cicada jamming", "EW jamming"],
	"shipment": ["Hesperian arms shipment", "Allied resupply convoy"],
	"council": ["the Steering Council", "Beijing"],
	"ally": ["Hesperian Commitment", "Allied Support"],
}
