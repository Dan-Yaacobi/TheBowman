# Sky Archer — Game Design Document

> Working title. Name leaning: **Please Don't Fall**.
> Status: living document. Sections marked **[DRAFT]** need Dan's confirmation. **[OPEN]** means undecided.

## How to use this document

This document describes **what the game is trying to be and why**: the intended experience, the rules every system must respect, and the reasoning behind decisions. It is not a task list (tasks live in GitHub Projects) and not a code reference.

**For agents working on the codebase:**
- Read the Pillars and Design Rules before designing or implementing any feature. If a request conflicts with them, flag it before writing code.
- When the code and this document disagree, ask. Don't silently "fix" either one.
- Items marked **[OPEN]** are undecided. Don't build assumptions about them into code.
- Exported values are first-guess placeholders. Tuning is decided by playtesting, not by this document.

---

## 1. Vision

### Pitch [DRAFT]
A fast bow roguelite on floating sky islands, where every shot is a timing test and every hit, given or taken, could send someone off the edge.

### The experience we want
- **Drawing the bow feels like a decision.** Do I snap a quick shot now, or hold for the perfect release while something closes in?
- **The edge is always present.** You're never just fighting an enemy. You're fighting an enemy *on a small island*. Knocking an enemy off feels great. Getting knocked off feels like your own mistake, not the game's.
- **Moving is a pleasure.** Getting from island to island should feel good even with no enemies around.
- **Each run has a personality.** The bow you found changes how you play, not just how hard you hit.
- **Coming back is rewarded.** A failed run still moves you forward through the hub.

### Reference points
- **Dead Cells:** tempo, gear-driven builds, meta progression that unlocks and strengthens without replacing skill.
- **Celeste:** movement feel; tight, readable, fair.
- **Slay the Spire:** meaningful picks between a small number of strong options.

---

## 2. Design Pillars

Each pillar includes what it means in practice. When two ideas compete, the one that serves more pillars wins.

### 1. The pull is the game
The bow draw is the core verb. Every system should give the player a reason to care *how* they released.
- Every release fires. There's a power floor (~0.4) so no shot ever feels like nothing.
- Partial charges scale meaningfully. The perfect release is the clear skill reward (~1.7× damage, speed, knockback).
- Effects can key off **perfect** or **non-perfect** shots. This is deliberate: gear pairings should reflect how the player actually shoots.

### 2. The edge is the enemy
Falling is the central threat and the central opportunity.
- Enemies try to knock the player off islands. The player knocks enemies away (and, with ground enemies, off).
- Falling costs a heart container for the rest of the run and respawns you on the last safe island. It never ends the run on its own.
- Every combat situation should create tension between *a good position to shoot from* and *a safe position to stand in*.

### 3. Movement is combat
Movement is a first-class system, not travel between fights.
- Snappy ground, committed air, variable jump, fast fall.
- Abilities and upgrades are allowed (encouraged) to live on the movement axis.

### 4. Gear is identity, not numbers
- Every item has a fixed, recognizable ability. Rolled stats sit on top as seasoning.
- Prefer memorable and identity-driven over balanced and forgettable.
- Acquisition is sparse and meaningful. Few items, each one a real event.

### 5. Fast, never administrative
- Dead Cells tempo. Menus are short, choices are quick, the player is back in motion fast.
- No systems that ask the player to manage, sort, or min-max between fights.

---

## 3. Core Loops

### Moment to moment (seconds)
Read threats → reposition → draw → release at the right moment. When something gets too close: sword swing for knockback → back to drawing. Dash to escape or reposition. Constantly aware of the edge.

### Run (one attempt)
Start in the hub → **crossroads** → walk into one of its portals → play that **node** → its exit leads to the next crossroads → … → the biome's wizard boss.
- Slay the Spire's map logic, built out of portals. No full map: choices are tactical, one crossroads at a time (like Hades' doors).
- **3 biomes = 3 acts** (dirt, snow, hell), roughly 5–6 nodes each **[OPEN: exact count]**, a wizard boss at the end of each act (Earth, Frost, Fire).
- After the hell boss: **the Tower**, a hand-built climb (not a biome) up to the final wizard's room. **[OPEN]** whether it also uses crossroads.
- **Killing the final wizard wins the run.** Winning is the finish line: win screen, credits, back to the hub. Nothing unlocks for now.

Full design and reasoning: `docs/Run Structure v2 — Crossroads & Portal Rifts.md`. Summary of the rules below.

#### Player agency over difficulty
The player chooses how hard their run is through the world, not through menus or settings.
1. Every portal's danger and reward type is readable before entering.
2. Difficulty only rises when the player deliberately picks something.
3. Reward scales with risk, and the scale is readable.
4. The safe route exists and is viable: lean, not a trap.
5. Harder means more fighting or more fall risk, not stat modifiers.
6. You choose by walking into a portal. No menus.
7. The biome boss doesn't change. Agency is about *when* you pay.

#### The crossroads
- A small, calm island holding 2–3 portals, rolled from a pool under pacing rules. Not the same room every time.
- **Save point:** the run is saved on entering a crossroads (gate, gear with its rolls, hearts, scrolls, blessing, run stats). Quitting and loading resumes at the last crossroads visited, with the same portals; anything gained or lost since that crossroads is undone. A quit with a saved run doesn't end the run.
- Fiction: the wizard's fracture spreads like cracks in glass; portals cluster where cracks meet. The world spirit stabilizes each convergence with an anchor stone (a piece of itself), which is why it's safe and why the spirit can comment there.
- Crossroads decay as the act goes on (broken islands, cracking sky, a straining anchor). The wizard's tower in the background grows closer each crossroads, showing the distance to the boss.

#### Node types
| Portal | What it is |
|---|---|
| **Combat** | Small hand-made rift layout (a few islands, loops not corridors). An encounter set rolled from a pool spawns in waves from placed spawn markers. The exit stays locked until the fight is cleared. A chest at the end is the main payout. |
| **Elite** | Small arena, almost no exploration. A mini-boss / elite fight; the exit stays locked until it dies. Reward: pick one of two pedestals, **new gear** (higher rarity) or an **enchant orb** (adds one modifier to an equipped item). |
| **Event** | Hand-made events (challenge shrines, Golden Apple, …) with their own existing rules. |
| **Rest** | Cleric (heal), rogue wizard (upgrade one item), or pirate (gamble for an item; the player picks bow, quiver or ring, once). |

- **Encounters:** hand-picked enemy sets (e.g. red apples only; green + pink apples) rolled from early and late pools per biome. Variety = encounter set × island layout. Gap width and island size are the difficulty dial.
- **Scrolls** drop at the end of every combat and elite node. [DRAFT, may change after testing]
- **Enchants** are capped (1–2 extra modifiers per item) and lost when the item is swapped.

#### Pacing and gate rules
- A gate has 2 or 3 portals. Sometimes all are the same type, including **forced combat gates**: the game is about combat.
- Event and rest nodes can't chain forever; each act guarantees enough combat.
- Candidates (to tune): the first crossroads of the first biome is calm; a rest portal appears before the boss; at most one elite per gate; an occasional hidden "?" portal.
- **Telegraphing:** danger = portal color + particle intensity/size (never color alone). Reward type = icon above the portal.

#### The rift meter
- **Rises** when picking dangerous portals, **lowers** at rest portals.
- Raises enemy pressure in combat nodes **and** improves their rewards, so a high meter is a choice, not just punishment.
- **Resets per biome** when the wizard dies.
- Shown in the world first (crossroads decay, sky cracks), HUD pips as backup. Every level must be noticeable.

#### Lookahead
- Always shown: how many nodes remain before the boss (tower in the parallax, plus a pause-menu backup).
- Learned: predictable gate rules let players plan their greed.
- Unlockable: deeper lookahead (e.g. seeing the next crossroads' portals) **[OPEN]**.

#### Healing and economy
- Healing is scarce: cleric, every 3rd scroll (+1 heart container and heal), rare vampire builds. No potions.
- Most reward value comes from the node type; loot inside combat nodes is a bonus. Never make full-clearing every corner mandatory.

### Meta (across runs)
Resources collected during runs are kept, even on death → spent in the hub on buildings, stat upgrades and crafting → future runs start stronger and with more options.
- Meta power is deliberately **smaller than what gear does**. Gear defines the run; meta smooths the floor.

### Crafting
Lets the player start a run with one chosen item, without replacing what the run finds.
1. **Schematics drop in rifts** (combat and elite nodes). Enemies and chests have a small chance (one global base value, optional per-enemy/per-chest override). They're picked up **unidentified** and kept even on death.
2. **The spirit reveals them.** The spirit shows a "!" while schematics are waiting. Talking to it reveals each one into a permanently known recipe. Schematics only ever reveal recipes you don't know yet; once every recipe is known, they stop dropping.
3. **The blacksmith crafts.** A hub building (forge station, no NPC). Its menu lists known recipes. Crafting is mouse-only (Design Rule 9).
- **Cost:** 1 Skyshard + a slot material: bows → essence, quivers → gold, rings → essence. The amount differs slightly per item.
- **One craft per run.** The forge locks after a craft and unlocks when the player dies in a rift and returns to the hub, or loads a saved game. Falling in the hub doesn't unlock it.
- **Crafted items are always Common.** Run loot stays the stronger source of gear.
- The crafted item drops at the forge. Not picked up before leaving = lost. Dying destroys it like any other item.

---

## 4. Design Rules

Hard constraints. Every new feature must respect these unless the rule itself is changed here first.

1. **Every release fires.** No hard gate on the draw.
2. **Falling never ends a run by itself.** It costs a heart container. (Exception: challenge shrines, where a fall is an instant fail of *that challenge only*.)
3. **Every gauge fills through combat interaction** (hits, kills, damage taken, debuffs applied), never through something the player can do alone.
4. **Every item has an ability.** No stat-only items.
5. **Enemies drop essence, not gear.** Equipment comes from chests, NPCs, events, elites and bosses. (Schematics are not gear: they only become a recipe in the hub.)
6. **Events are nodes.** An event is chosen at a crossroads like any other node and plays in its own contained scene. Nothing is optional-but-hidden inside combat nodes beyond small bonus loot.
7. **No refunds, no loadouts.** Meta choices are permanent and always active. The game is about enjoying what you got, not min-maxing.
8. **DoTs (bleed, burn, poison) share one model.** Same tick, damage and duration rules. They differ in flavour and source, not mechanics. Modifiers are unified ("increase DoT damage"), not per element.
9. **Paying for something important is deliberate.** Hub purchases are mouse-click only; the interact key never spends.
10. **Difficulty is chosen in the world.** Danger only rises when the player walks into a portal that visibly said so. No difficulty menus, no hidden scaling.
11. **Combat node exits stay locked until the fight is cleared.** No dodge-loot-leave. (Elites: until the elite dies.)

---

## 5. Definition of Finished

The goal is a game that is **finished enough**: a complete, winnable loop. Anything not on this list is post-finish. Equipment and meta progression are already complete: **no new items**. (The elite enchant orb is a modifier system on existing items, not new items.)

**The game is finished when:**
- **A full run is winnable.** 3 acts of crossroads and nodes (combat, elite, event, rest), a wizard boss per biome, then the Tower climb and the final wizard. Killing him triggers the win.
- **Run structure v2 works:** crossroads with rolled gates, readable portal telegraphs, combat nodes (enough hand-made layouts and encounter sets per biome), elite nodes with reward pedestals and enchant orbs, the rift meter, and crossroads save/resume.
- **The Tower:** a hand-built ascending scene. A jumping challenge with hazards and traps rather than enemies, with a cleric offering healing and an extra heart for a price, ending in the final boss room. No extra reward. Full design **[OPEN]**.
- **Final boss:** the final wizard (see `Content to build.txt`). Ending: right before he dies, he portals out.
- **Full enemy roster per biome** (Section 9): every enemy designed, working and sprited.
- **Story:** delivered in fragments, ending at the final boss. Gaps are fine.

**Not required to be finished:** controller support, new items, challenge mode after winning, online saves, an unlock or reward for winning, more biomes, full answers to the story's open questions.

**Rule for agents:** if a task isn't on the "finished" list and isn't a fix to something on it, ask before building it.

---

## 6. Known Problems [DRAFT]

What the game currently fails at, so new work can aim at it.

- **Rifts are mostly traversal.** Between fights there's little to do or decide. Run structure v2 (§3) is the answer: small fight-first nodes and decisions at every crossroads.
- **Combat has to carry v2.** Most nodes are fights; the structure amplifies good combat but can't fix weak combat. Elites must feel different from combat, not just harder numbers.
- **No in-run engine beyond items.** Runs don't build momentum the way a Dead Cells or StS run does. A choose-3 from chests, events and rift completion is planned, at a set pacing rather than after every fight.
- **Fall danger depends heavily on traversal skill.** Weaker players fall constantly; a strong player almost never does. The edge threat needs to stay relevant for good players without crushing new ones.
- **The game is hard to describe in one sentence.** See Pitch.

---

## 7. Setting and Story

The full backstory lives in the **Story Bible** (`STORY_BIBLE.md`). This section only covers what the story means for design. The story is delivered in fragments across the rifts, never as one telling.

### Premise
You are the last archer, in a world shattered into floating islands by a collision of portals. You're trying to reach the evil wizard in his tower, leader of the Cult of the Wicked, to force him to repair the world. The rupture took part of your memory. Over the game you discover that you once sided with him, and at the end, that he was your childhood best friend.

### Story in the mechanics
Every core mechanic has a fictional reason. New mechanics should fit this table or extend it.

| Mechanic | In the fiction |
|---|---|
| Falling into the void | There is nothing below. The void spits you back into the world and damages you (= lose a heart container, respawn). |
| Dying | You're too weak to resist the void and are sent back to the safe haven (the hub). |
| Items reset on death | You become too weak to hold them. (Low priority to surface.) |
| Bows and quivers | Magical items the wizards made for the archers, later confiscated, now lost across the world. |
| Rings | Magical rings forged by the wizards, lost across the world. |
| Elements | All elemental magic comes from wizards. |
| Rifts and portals | The world has been divided by portals since the rupture. |
| Crossroads | Where the wizard's cracks meet, portals cluster. The spirit anchors each one with a piece of itself, so it's safe. The rift meter is the world reacting to the player's greed. |
| Enemies | Survivors (e.g. birds), mutated creatures (e.g. winged apples), and arrivals from other dimensions. Some are hostile, some helpful. |
| Bosses | Wizards of the cult, one per element. |
| Hub guide | The spirit of the world, released by the rupture. Wants the world repaired; doesn't know your past. |
| Merchant | Sky pirates trading found artifacts for gold. |
| Healer | Surviving clerics. |

### Lore rules
Constraints for anyone adding content (items, enemies, NPCs, text):
1. **All elemental effects trace back to wizards.** An elemental item is a wizard-made artifact.
2. **Equipment is found, never made by enemies.** It's lost artifacts. This matches Design Rule 5 (enemies drop essence, not gear).
3. **Story is revealed in fragments.** No exposition dumps, no long cutscenes.
4. **The player doesn't know their own past.** Text must never reveal the two secrets early: siding with the wizard surfaces through accusers; the friendship only at the end.
5. **The spirit of the world is an essence, not a person.** It doesn't know your past and only learns what you did late in the story.

### Known gaps [OPEN]
Gaps are acceptable. The story doesn't need to explain everything for the game to be finished. Agents should not invent answers to these; leave them unexplained in content.
- Why enemies die from falling and the player doesn't (earlier idea: the world's soul blessing).
- Why meta progression persists across deaths, and what Skyshard is.
- Non-wizard bosses (giant apple, giant bird) alongside "bosses are wizards."
- Wizards in rifts summoning enemies through portals: under consideration.
- Story open questions (the ending, why you survived, the gods) are tracked in the Story Bible.

---

## 8. Events

### Golden Apple [DRAFT]

**Fantasy:** a snitch chase. A rare, skittish golden apple darts around a cluster of islands. It is hard to catch, and catching it pays big.

**Arena:** a contained event scene with several `Island.tscn` instances scattered apart (only `Island.tscn`, not Island2–5). The gaps between them are the risk: chasing it means jumping and dashing across open sky. Falling follows Design Rule 2 (costs a heart).

**The apple:**
- **Look:** a golden apple with an oblivious expression, sparkling gold.
- **Movement:** darts between random points around the islands with sudden direction changes. Every so often it hovers obliviously for a beat, which is the opening to shoot. When hit, it bursts away fast. The chase gets harder as it goes.
- **Harmless:** no touch damage, no attacks. The only threats are the edge and the clock.
- **Health:** 5 hits. Every direct hit (arrow or sword) deals exactly 1 damage, regardless of gear. DoT ticks don't count.
- **Immune** to all debuffs, stun, capture and knockback.
- **Each hit drops some gold.**

**Time limit:** a visible countdown starts when the chase starts. When it runs out, the apple becomes immune, flies off the scene and vanishes. Gold already dropped is kept.

**Kill reward:** a decent pile of gold plus one equipment piece: guaranteed Epic, with a chance to roll Legendary instead. Rewards spawn by the exit portal so gear never lands out over the void.

**Exit:** the exit portal is locked (dimmed) until the chase ends, caught or escaped. [DRAFT]

**Placeholders (tune in playtesting):** time limit, gold per hit, kill gold, Legendary chance, movement speeds, hover duration.

---

## 9. Enemy Rosters

Each biome has the same five roles where possible. Exported values are placeholders.

### Dirt (done)
- **Rock golem:** walks toward you, melee hit with knockback.
- **Bird:** patrols left and right overhead, drops eggs on a timer (not aimed).
- **Shooter apple:** shoots at you.
- **Rammer apple:** rams you. A line shows the charge path: it tracks you, then locks just before the charge.
- **Splitter apple:** rams like the rammer but weaker, splits on death.
- **Venom bloom:** a carnivorous plant rooted on an island (the dirt counterpart of the pine tree and obsidian spire). Asleep and hardened until you come close. Spits a fan of 3 poison stings aimed at you (a head rear-back telegraphs each spit), and bites with strong knockback if you come right up to it. Falls asleep again when you leave. (in progress)

### Snow
- **Frost orb:** mobile aimed shooter, protected by icicle shields that must be broken first. (exists)
- **Hail cloud:** follows you overhead with a slight lag; light hail that slows on hit, plus a telegraphed freeze strike. (exists; behaviour is final, needs new art)
- **Frost golem:** rock golem reskin, melee knockback. (needs art)
- **Pine tree:** rooted on an island. Dormant it looks like a plain pine and is hardened (1 damage per hit, no debuffs). Grows arms when you're near, throws pinecones that lead your movement, and swipes with strong knockback if you come right up to it. Falls asleep again when you leave. (done; needs art)
- **Snowflake swarm:** 4–6 flakes orbiting a shared center; one at a time winds up and rams in a straight line toward you while the rest keep orbiting; each ram shows the same tracking-then-locked line as the apples; shatters after ramming, one-hit kills. (done; needs art)

### Hell
- **Flaming skull (rammer):** a buffed apple ram. Rams 3 times in a row from farther away, faster and with much stronger knockback; each ram shows the same tracking-then-locked line, all the same length. Not interrupted by hits. After the third ram it's dizzy for ~1.5s and open to hits. (done; needs art)
- **Hell bird:** patrols and drops eggs that pass through islands, scorching the top of any island they cross for 3–4s (one patch per island). (done; art fine)
- **Magma golem:** rock golem reskin, melee knockback, cosmetic fire only. (needs art)
- **Obsidian spire (turret):** a jagged black crystal rooted on an island, lava in its cracks. Asleep and hardened until you come close. Glows as it charges (1s), then bursts a ring of 10 shards in every direction; every other burst is turned by half a gap so the safe gaps move. (done; needs art)
- **Imp (grabber):** a single imp with a health bar (150 HP) that rushes you. Up close it winds up (stops and glows; its aim follows you, then locks for the last 0.25s) and lunges. Only the lunge can grab, never while you're dashing, so dashing away dodges it. A grab latches on at your head and drags you toward the nearest island edge. While it holds on you can't walk, dash, jump or slam, but you can still draw and swing; killing it is the way out. It lets go when you fall, and won't grab for 3s after you fall. (done; needs art)

---

## 10. Sections still to write

- Player: controls, movement values, health, sword, dash
- Combat: damage model, knockback, debuffs and DoTs
- Equipment: slots, bows, quivers, rings, rarity, minor abilities, element identities
- Enemies: ground vs. flying, elites
- Bosses and arenas
- World: crossroads variants, combat node layouts, elite arenas (structure is in §3)
- Events: framework, challenge shrine, others (Golden Apple is in section 8)
- Hub and meta progression: buildings, guide NPC, upgrade altar tracks and milestones, quest board (crafting is covered under Core Loops → Crafting)
- Economy: wood, essence, gold, Skyshard; sources and sinks
- Art and audio direction
- Open questions
