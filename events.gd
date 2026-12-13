extends RefCounted
## Map events (DESIGN.md "Map events", approved by Dave Dec 9). Once per
## floor one of the three match stops offers a "?" card; picking it skips that
## match (and its upgrade pick) for an event: a short screen of choices that
## always includes Walk away. No event repeats in a loop. The card says only
## "?"; the event screen says what each choice does, since it's a deal.

const COLOR := Color(0.3, 1.0, 0.8)
const EVENT_STOPS := [0, 1, 3]     # match stops (Opponents.STOPS) that can hold the "?"

const WORKSHOP_COST := 3
const WAGER_BETS := [3, 6]         # plus "everything"
const SLOT_COST := 3
const SLOT_START := 0.75           # Slot Machine: the first pull wins this often…
const SLOT_STEP := 0.10            # …and each pull after is this much less likely (Dave's note)
const SLOT_MIN := 0.05
const BLOOD_PACT_SHRINK := 0.1     # your paddle shorter per pact
const REPAIR_COST := 12
const REMATCH_COINS := 3
const CABINET_TIME := 20.0         # seconds of the Arcade Cabinet rally
const CABINET_POINTS := 50         # base score per return (× the multiplier)
const RIVAL_COLOR := Color(1.0, 0.85, 0.3)
const RIVAL_LEGENDARY_WIN := 3     # the Rival's third defeat pays a Legendary pick

const ALL := {
	"training": {name = "Training Room", text = "An empty court and a rack of gear. Take one."},
	"back_alley": {name = "Back-alley Deal", text = "Hand over one of your upgrades and get something rarer back. No refunds."},
	"scrapyard": {name = "Scrapyard", text = "They'll buy one of your upgrades for what the shop charges."},
	"workshop": {name = "Workshop", text = "A bench, some tools: +1 stack to an upgrade you hold, for %d coins." % WORKSHOP_COST},
	"wager": {name = "Wager", text = "Bet coins on your next match: win it without conceding and you get double back. Otherwise it's gone."},
	"slots": {name = "Slot Machine", text = "%d coins a pull. Sometimes it pays out an upgrade." % SLOT_COST},
	"blood_pact": {name = "Blood Pact", text = "Take a Legendary upgrade now. Your paddle stays 10% shorter for the rest of the game."},
	"rematch": {name = "Rematch", text = "A boss you've beaten wants another go. Win for a Rare-or-better pick and %d coins. Lose and the game is over." % REMATCH_COINS},
	"mystery": {name = "Mystery Opponent", text = "Someone tough is waiting behind the door. Win for double coins and a Rare-or-better pick. Lose and the game is over."},
	"rival": {name = "The Rival", text = "Your rival is back, stronger every time, and pays more every time. Lose and the game is over."},
	"repair": {name = "Repair Bay", text = "They can get your Second Wind working again, for %d coins." % REPAIR_COST},
	"cabinet": {name = "Arcade Cabinet", text = "A rally of up to %d seconds against a wall. Every return scores; a miss ends it. No risk." % int(CABINET_TIME)},
}


## Slot Machine: the chance the next pull pays, after `pulls` pulls.
static func slot_chance(pulls: int) -> float:
	return maxf(SLOT_START - SLOT_STEP * pulls, SLOT_MIN)
