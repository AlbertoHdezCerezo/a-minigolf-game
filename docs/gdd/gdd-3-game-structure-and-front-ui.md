---
id: GDD-3
title: "Prototype III: Game Structure and Front UI"
subtitle: "GDD Document 3 – A Minigolf Game"
description: "Third iteration of “A Minigolf Game”: levels with rules, courses, game modes, and the front UI that leads to them."
author: Alberto Hernández Cerezo
date: December 2026
version: "0.1 (draft)"
source: docs/gdd/gdd-3-game-structure-and-front-ui.md
---

# Prototype III: Game Structure and Front UI

## 0 · About this document

This is the game design document for Prototype III of A Minigolf Game. It says what the prototype adds and changes, so the person or code agent who builds it can work from it and from GDD 2.

- **It holds additions only.** GDD 2 describes the whole game up to Prototype II. This document adds to it and names what it changes; everything else stays as GDD 2 says.
- **Requirements have IDs.** New areas have new prefixes (`RULE`, `CRS`, `MODE`, `FRONT`, `SAVE`). Levels go on from GDD 2's numbering at `LVL-06`, and architecture items at `ARC-25`. Tickets and pull requests cite IDs; code does not.
- **Every item carries a mark.** *New*: Prototype III adds it. *Changed*: built before, and Prototype III changes it. *Later*: agreed, and built in a later milestone.
- **Changes.** A change to the game is made here first, then in the code.

## 1 · Goal and scope

### 1.1 · Goal

Until now the game opens straight into one hole. Prototype III gives the game its structure: what completes a level, how levels follow each other, which ways there are to play, and the screens that lead the player from opening the game to the first shot.

People play this game for a few minutes at a time. Two principles follow, and every screen is judged by them:

1. **As little time in the UI as possible.** A returning player is one tap away from the next shot.
2. **Learn by seeing.** A screen says what it is for without a manual.

The result is a working mock: plain screens built from the UI library, with the whole structure behind them, so the look can be raised later without touching the structure.

### 1.2 · In scope

- **Game rules and constraints.** What completes a level, and the limits it is played under.
- **Levels.** A hole wrapped with a name, a biome, an environment and a level game mode.
- **Courses.** Levels in a tree, with the conditions to move from one to the next.
- **The course loop.** The loop that plays a course, level by level, inside the main loop.
- **Game modes.** Journey and Single Hole.
- **Front UI.** The landing page, and the pages of Journey and Single Hole on one shared layout.
- **Progress.** Where a journey stands, which holes were played, and their scores.

### 1.3 · Later

- **Tournament.** Its UI is designed during this prototype and built in the next one. The front UI shows it as a page that says it is coming.
- **The scorecard of a course and the result between two levels** (CRS-05, FRONT-05). For now levels are played one after another.
- **The level and course editor**, and the simpler tournament builder that writes the same course files.
- **Playing a tournament across devices**, settings and about pages.
- **Weather per level**, once weather is in the game.
- **The final look of the front UI.** The direction is picked from the design exploration; this prototype builds the plain version first.

## 2 · Game requirements

### 2.1 · Game flow

#### FLOW-01 · Start on launch · *Changed*

The game opens on the landing page (FRONT-01). It no longer opens straight into a hole.

#### FLOW-02 · End of a level · *Changed*

A level ends when it is completed or failed (RULE-05). The game no longer closes or restarts the hole by itself: the course the level is part of decides what comes next (CRS-03).

#### FLOW-06 · Leaving a level · *New*

The player can leave a level at any time and go back to the page they came from. The level's shots and time are dropped; the course's progress up to that level is kept (SAVE-01).

#### FLOW-07 · From one level to the next · *New*

When a level ends and another follows, the game moves from one hole to the next with a short, smooth animation, never a cut. It asks nothing of the player, and the next hole can be played as soon as it is in place. A level played again after failing puts the ball back on the tee, as a reset does. On a device set to reduce motion the change is a short fade. The animation is picked from a design exploration.

#### FLOW-08 · Into a level from its picture · *New*

Wherever a screen shows the picture of a level (FRONT-07), the level opens from it: the picture leaves its place, grows to fill the screen and becomes the level, with no jump between the two. Leaving the level goes back into the same picture. It is one transition, the same for every screen that shows such a picture. On a device set to reduce motion it is a short fade. How it moves is picked from a design exploration.

### 2.2 · Rules and constraints

#### RULE-01 · Game rules · *New*

A game rule is one condition a level must meet to be completed. A rule is either satisfied or not, and nothing else. A level is completed at the moment all its rules are satisfied.

#### RULE-02 · Hole out · *New*

The first rule: the ball is holed (BALL-05). More rules are added when a level needs them.

#### RULE-03 · Game constraints · *New*

A game constraint is a limit a level is played under. It applies itself to the level: the level has options for the limits it knows, and a constraint sets the ones it is about. The level enforces its own options.

#### RULE-04 · The first constraints · *New*

- **Shot limit.** The level fails when the ball comes to rest outside the cup after the last shot allowed.
- **Time limit.** The level fails when the time of the hole (FLOW-05) passes the limit.

A reset (FLOW-03, FLOW-04) puts shots and time back to zero, so it also starts the limits again.

#### RULE-05 · Completed or failed · *New*

A level ends in one of two ways: completed, when every rule is satisfied, or failed, when a limit is passed first. Either way the level gives its result: the shots, the time, and whether it was completed.

#### RULE-06 · Level game mode · *New*

A level game mode is a title, a description, a set of rules and a set of constraints. It is what a level is told to be played as: "Hole out", "Hole out in five shots".

#### RULE-07 · Limits while playing · *New*

- **Known from the start.** The limits of a level come in with the level itself, as part of the animation that brings it (FLOW-07, FLOW-08). The player knows them before the first shot, without a tap and without waiting. A level played again does not introduce them again.
- **Felt while playing.** The player can tell how close a limit is, and the last shot or the last seconds never come as a surprise.
- **Quiet.** The screen stays as minimal and clean as in a level without limits, which looks as it always did.

How the limits are shown is picked from a design exploration.

### 2.3 · Levels

GDD 2 used "level" and "hole" for the same thing. From here on they are two: a hole is the tiles, a level is a hole made playable.

#### LVL-06 · What a level is · *Changed (LVL-01)*

A level is a hole (LVL-01) with a name, a level game mode (RULE-06), and optionally a biome that replaces the hole's own and an environment (LVL-08). The same hole can be in many levels.

#### LVL-07 · A level is a file · *New*

A level is a readable file that names its hole, kept the same way hole files are (CMD-01). The game ships its own; later the player's are kept beside them.

#### LVL-08 · The environment of a level · *New*

A level can say what the air and the light are like while it is played: where the sun stands, and where the wind blows from and how hard. Each is a part of its own, and a part the level leaves out is the game's usual one. Weather is the next part to come (1.3), and a new part never changes the levels that already exist.

### 2.4 · Courses

#### CRS-01 · A course is a tree of course levels · *New*

A course is a set of levels and the order they are played in. It is a tree: each course level names the level it plays, the course level it comes from, and the condition to move to it. The first course level comes from none.

#### CRS-02 · Transition conditions · *New*

A transition condition is asked about the result of the course level just played (RULE-05), and nothing else.

- **The first conditions.** Failed; completed in at most so many shots; completed in at most so much time.
- **Several at once.** A course level can have several conditions, and all of them must hold. One with none follows a completed level, never a failed one.
- **Which one is next.** Of the course levels that come from the one just played, the first whose conditions hold is played next, in the order the course lists them. One with no conditions therefore goes after those that ask for a completed level.

#### CRS-03 · The end and the retry · *New*

- **End.** When a level is completed and no course level follows, because none comes from it or because no conditions hold, the course is finished.
- **Retry.** When a level is failed and no course level takes the failure, the same level is played again.

#### CRS-04 · A course is a file · *New*

A course is a readable file with a name, kept the same way level files are. The Journey is one; a tournament will be another.

#### CRS-05 · Scorecard · *Later*

Playing a course keeps a scorecard: for each course level played, in order, each player's result.

### 2.5 · Game modes

#### MODE-01 · What a game mode is · *New*

A game mode is a way to play: a title, a description, which course it plays and with whom, and what it keeps afterwards.

#### MODE-02 · Journey · *New*

The game's own course, played from its first level to its end. One journey is in progress at a time. It can be left after any level and continued later from the level it reached; a level left half-way starts again from its tee. A new journey can be started at any time, in place of the one in progress, after the player confirms.

#### MODE-03 · Single Hole · *New*

The player picks one level and plays it. When it ends, they are back on the list.

#### MODE-04 · Unlocking · *New*

A level can be marked as locked. A locked one shows on the Single Hole list without its name and preview, and cannot be played until it has been completed in the Journey.

#### MODE-05 · Tournament · *Later*

Several players, on one device or each on their own, play the same course, and the best score wins. The landing page lists it; its page says it is coming.

### 2.6 · Front UI

#### FRONT-01 · Landing page · *New*

The title of the game and the game modes. A returning player with a journey in progress can continue it from here with one tap.

#### FRONT-02 · Mode pages share a layout · *New*

Each game mode has a page: its title, a way back to the landing page, a short description, then the mode's own content.

#### FRONT-03 · Journey page · *New*

Two actions: continue, with the name of the level reached and when it was last played, and new journey. With no journey in progress there is only one: start.

#### FRONT-04 · Single Hole page · *New*

The list of levels: each with its name, a preview, and its latest score if it was played. Played, not yet played and locked ones are told apart at a glance.

#### FRONT-05 · Between two levels · *Later*

When a level of a course ends, a short result shows: completed or failed, the shots and the time, and one action to go on (next, retry, or back when the course is finished). It never needs more than one tap.

#### FRONT-06 · Built from the UI library · *New*

Every front screen is built from the UI components and drawn with the UI theme (GDD 2 UI theme and components). The mock adds no look of its own.

#### FRONT-07 · Pictures of levels · *New*

Every level has a picture: the hole as the player first sees it, in the level's biome and light. The game draws it from the hole itself, so it is never out of date. Screens that offer a level show it, whole or in part.

### 2.7 · Progress

#### SAVE-01 · Journey progress · *New*

The game keeps the journey in progress: the course level reached and when it was last played. It is saved each time a level ends, so closing the game loses at most the level being played.

#### SAVE-02 · Records · *New*

For each level the game keeps whether it was played, its latest result and its best one (fewest shots, then shortest time), from any game mode.

#### SAVE-03 · Saved on the device · *New*

Progress and records are files on the device. A file that is missing or cannot be read is treated as no progress, with a reason in the log, and never stops the game.

## 3 · Art direction

The look of the front UI is picked from the design exploration (canvas linked from the milestone). This document is updated with the pick before the ticket that builds the final look is written. Until then FRONT-06 holds: plain screens from the UI library.

## 4 · Implementation

Sketches of public interfaces. Each ticket's How refines its own.

#### ARC-25 · A loop can hold loops · *Changed (ARC-17)*

GDD 2 said "no nesting". The course loop needs it: it is one loop of the main loop, and it plays level loops inside itself. A `GameLoop` can now be the child of a `Loop`, which passes its focus down: the inner loop being played has the focus only while the outer loop has it.

```gdscript
class_name GameLoop
## Whether the loop being played may take input: a loop that holds this sets it from its own focus.
var has_focus: bool = true
## A loop ended with an outcome that leads nowhere.
signal finished(outcome: StringName, data: Dictionary)
```

#### ARC-26 · Rules, constraints and level options · *New*

```gdscript
class_name GameRule extends RefCounted            # HoleOutRule
func is_satisfied(state: LevelGameState) -> bool

class_name GameConstraint extends RefCounted      # ShotLimit, TimeLimit
func apply(to: LevelGameOptions) -> void

class_name LevelGameOptions extends RefCounted    # what a level can be limited by
var shot_limit: int = 0          # 0: no limit
var time_limit: float = 0.0      # seconds; 0: no limit

class_name LevelGameMode extends RefCounted
var title: String
var description: String
var rules: Array[GameRule]
var constraints: Array[GameConstraint]
```

`LevelGameLoop` is started with a level game mode. It applies the constraints to its options, asks the rules each time its state changes, and ends with `COMPLETED` or `FAILED` and a `LevelResult` (in place of `HOLED`). Rules and constraints are written in files by kind and values: `{ "kind": "shot_limit", "shots": 5 }`.

```gdscript
class_name LevelResult extends RefCounted
var shots: int
var seconds: float
var is_completed: bool
```

#### ARC-27 · Level · *New*

```gdscript
class_name Level extends RefCounted
static var store := LevelStore.new()        # a FileStore, as HoleData's
var id: StringName
var name: String
var hole: StringName                        # the id of the hole file it plays
var mode: LevelGameMode
var biome: StringName                       # empty: the hole's own
var environment: LevelEnvironmentConfig     # sun, wind, later weather; null: the usual one
var is_locked: bool                         # until completed in the Journey
```

`LevelEnvironmentConfig` exists already, with one small config for each part, and `LevelEnvironment` applies each part to the scene. A level brings its own config, so a new part, such as weather, is a new config in it and a node that applies it: neither the level nor its file format is written again. In the file each part is an optional section under `environment`, with its settings by name, as in a biome file.

#### ARC-28 · Course · *New*

```gdscript
class_name CourseLevel extends RefCounted
var id: StringName
var level: StringName               # the id of the level it plays
var comes_from: StringName          # empty for the first
var conditions: Array[CourseLevelTransitionCondition]     # all must hold; none: completed
func follows(result: LevelResult) -> bool

class_name CourseLevelTransitionCondition extends RefCounted
func holds_for(result: LevelResult) -> bool
# FailedTransitionCondition, ShotsAtMostTransitionCondition, TimeAtMostTransitionCondition

class_name Course extends RefCounted
static var store := CourseStore.new()
var name: String
func first() -> CourseLevel
func next_after(course_level: CourseLevel, result: LevelResult) -> CourseLevel   # itself: retry; null: the end
func path_to(course_level: CourseLevel) -> Array[CourseLevel]
func levels_after(course_level: CourseLevel) -> Array[CourseLevel]
```

A course file is refused whole when it is not one tree: no first level, more than one, or a level that comes from one the course does not have. It is also refused when a course level can never be reached, because one with no conditions is listed before it and takes every completed level. Conditions are written by kind and values, as rules are: `{ "kind": "shots_at_most", "shots": 3 }`.

#### ARC-29 · Course loop · *New*

```gdscript
class_name CourseLoop extends Loop
## Plays a course level by level. Started with a course, and the course level to start at.
const FINISHED: StringName = &"finished"
const LEFT: StringName = &"left"            # the player left the level (FLOW-06)
signal level_ended(course_level: CourseLevel, result: LevelResult)
```

Inside, a `GameLoop` plays the level loop (ARC-25). When a level ends, the course loop asks the course what follows and starts it. The scorecard and the result between two levels fit in the same place later.

#### ARC-30 · Game modes and the main loop · *New*

A game mode is the code that knows which course to hand to the course loop and what to keep when a level ends. `Game` holds the loops and how one leads to the next:

```gdscript
add_loop(LANDING, LANDING_LOOP)
add_loop(JOURNEY_PAGE, JOURNEY_PAGE_LOOP)
add_loop(SINGLE_HOLE_PAGE, SINGLE_HOLE_PAGE_LOOP)
add_loop(JOURNEY_COURSE, COURSE_LOOP)
add_loop(SINGLE_HOLE_COURSE, COURSE_LOOP)
add_transition(LANDING, &"journey", JOURNEY_PAGE)
add_transition(JOURNEY_PAGE, &"play", JOURNEY_COURSE)
add_transition(JOURNEY_COURSE, CourseLoop.FINISHED, JOURNEY_PAGE)
```

#### ARC-31 · Front loops · *New*

The landing page and each mode page are loops. A mode page is one shared scene, `GameModePage`, with a place for the mode's own content. Each has a `LoopController`, and its UI is a `UiRoot`.

#### ARC-32 · Progress stores · *New*

`JourneyProgress` and `Records` are data with a store each, in `user://`, on the storage library.

#### ARC-33 · A hole is called a hole · *Changed*

In code `Level` and `LevelData` are the hole today, and `Course` is its baked model. They are renamed, so that `Level` and `Course` mean what the glossary says:

| Today | Becomes | What it is |
|---|---|---|
| `LevelData`, and its store, format, layer and tile | `HoleData`, `HoleStore`, `HoleFormat`, `HoleLayer`, `HoleTile` | the tiles, saved in a file |
| `Course`, `TileCourseBaker` | `HoleBuild`, `TileHoleBuilder` | the model baked from them |
| `Level` | `Hole` | the scene in play: the model, the ball, the camera |

`LevelGameLoop`, its HUD and its state play a level and keep their names. The level editor edits holes; it is renamed when an editor for levels is built.

#### ARC-34 · Transitions between loops · *New*

A `GameLoop` can be given a transition for one way from a loop to another. It lets the old loop leave, swaps the loops, lets the new one arrive, and only then gives it the focus. One hole is in the tree at a time, because the sun, the wind and the biome's colours are global to the shaders.

```gdscript
class_name LoopTransition extends Node
func leave(loop: Loop) -> void      # awaited
func arrive(loop: Loop) -> void     # awaited
```

The change between two levels (FLOW-07) and the way in from a picture (FLOW-08) are each one transition. A page that opens a level ends with the level and the picture that was pressed; the transition does the rest.

## A · Glossary

Added to GDD 2's glossary, or changed in it.

| Term | Meaning |
|---|---|
| **Hole** | One layout from tee to cup, as the level editor saves it. |
| **Level** | A hole made playable: with a name, a level game mode, a biome and an environment (LVL-06). *Changed: it was another word for the hole.* |
| **Environment** | What the air and the light are like in a level: its sun, its wind, later its weather (LVL-08). |
| **Game rule** | One condition a level must meet to be completed. Satisfied or not (RULE-01). |
| **Game constraint** | One limit a level is played under, such as a shot limit (RULE-03). |
| **Level game mode** | A title, a description, rules and constraints: what a level is played as (RULE-06). |
| **Result** | How a level ended: shots, time, completed or failed (RULE-05). |
| **Course** | Levels in a tree, with the conditions to move from one to the next (CRS-01). *Changed: it was "a set of holes played in order".* |
| **Course level** | One place in a course: a level, where it comes from and on what conditions. |
| **Transition condition** | What the result of a course level must be for another one to follow it (CRS-02). |
| **Course loop** | The loop that plays a course, level by level. |
| **Scorecard** | The results of a course being played, by level and by player (CRS-05). |
| **Game mode** | A way to play: Journey, Single Hole, Tournament (MODE-01). |
| **Journey** | The game's own course, played from its first level to its end (MODE-02). |
| **Landing page** | The first screen: the title and the game modes (FRONT-01). |
| **Mode page** | The page of one game mode (FRONT-02). |
| **Level picture** | The hole of a level as the player first sees it, shown where the level is offered (FRONT-07). |
| **Transition** | The short animation from one loop to the next (ARC-34). |
| **Record** | What the game keeps about a level: played, latest and best result (SAVE-02). |
