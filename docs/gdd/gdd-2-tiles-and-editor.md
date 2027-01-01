---
id: GDD-2
title: "Prototype II: Tiles and Level Editor"
subtitle: "GDD Document 2 – A Minigolf Game"
description: "Second iteration of “A Minigolf Game”: holes built from tiles, a level editor inside the game, and the painted-light look."
author: Alberto Hernández Cerezo
date: December 2026
version: "0.2"
source: docs/gdd/gdd-2-tiles-and-editor.md
---

# Prototype II: Tiles and Level Editor

## 0 · About this document

This is the game design document for Prototype II of A Minigolf Game. It says what the prototype must do, how it should look, and how it is built, so the person or code agent who builds it can work from it alone.

- **It stands alone.** It describes the whole game: what Prototype I built, what Prototype II adds or changes, and how far the code is, as of 1 January 2027. Nobody needs GDD 1 to build from it. GDD 1 stays in the repository as the record of Prototype I.
- **The Markdown file is the source of truth.** Any print or copy of it comes second.
- **Requirements have IDs.** Each one is a prefix and a number, such as `TILE-03`. What Prototype I built keeps the ID it had in GDD 1; new areas have new prefixes (`TILE`, `EDIT`, `CMD`). GDD 3 goes on from the last number of each prefix here.
- **Tickets cite IDs; code does not.** Tickets and pull requests name the IDs they cover. Code, tests and commits describe what they do in plain words, so a change of numbering never touches the code.
- **How it is organised.** Sections 1 and 2 say what the prototype does, section 3 how it looks, section 4 how it is built. The glossary in Appendix A fixes the words we use.
- **Every item carries a mark.** *Kept*: built in Prototype I and unchanged. *Changed*: built, and Prototype II changes it. *New*: Prototype II adds it, and the mark says how far it is: *built*, *in part*, or *to build*. *Later*: part of Prototype II, built last. *Not built*: GDD 1 asked for it and the code does not have it yet. Where the code differs from the text in a detail, a line starting with **As built** says how.
- **Values found by playing.** Where a number is given as a starting point, the final value is found by playing, with the development tools of 2.8.
- **Changes.** A change to the game is made here first, then in the code.

## 1 · Goal and scope

### 1.1 · Goal

Prototype I proved the core mechanic: the shot and the ball, on one hole built by hand. Prototype II proves that we can make holes fast and that they look the way we want.

It has two goals, built side by side:

1. **A hole made of tiles, with the final look.** A hole is put together from a small library of tiles on a grid, baked into one clean model, and drawn with the painted light: colours by the way a face points, a light fixed to the world, and shadows only from the ball and the walls.
2. **A level editor inside the game.** A person, or a code agent, builds a hole from those tiles, checks it, saves it and plays it at once.

### 1.2 · In scope

- **Tiles.** One grid, one size and one height step. A first library of straight course tiles: floor, tee, cup, ramps, walls, a few obstacles and water, each registered by name in a library.
- **Level data.** A level is a file: its tiles by grid position, its walls, its ramps, its ground and its biome.
- **Water.** A tile the ball is lost in, which mirrors the hole.
- **Bake.** The level file becomes the model the game plays: as few meshes and collision shapes as possible, with no seams, hidden faces or overlapping walls.
- **Rendering.** The painted light, the gradient and the fog, the shadows, and biomes with three colours per material.
- **Ball always visible.** The occlusion cutout, which leaves whole the floor the ball can go on to.
- **Level editor.** Desktop only, with mouse and keyboard: the tools, layers, checks, save and load, play-test, undo and the levels window.
- **Biome editor.** Every colour, sky and amount of a biome can be edited, its colours can be kept as palettes, and a biome file changed on disk shows in the game at once.
- **Agents.** A level can be built and checked through text commands and the level file, without the screen.
- **Everything Prototype I built.** The shot, the ball, the camera with its zoom, the HUDs, the feedback and the loops stay as they are. What GDD 1 asked for and the code never got, such as the ball's trail and the development tools, is listed and marked *Not built*.

### 1.3 · Later in Prototype II

Built last, once the rest works:

- **Curved, hill and pipe tiles.** The library starts with straight tiles only.
- **The tool for flexible ramps.** A ramp stretched between any two tiles. The game already builds the ones a level file holds; the tool that places them comes after the editor is right. Fixed ramp tiles cover climbs until then.

### 1.4 · Out of scope

- **Automatic walls.** Walls are set by hand for now; how the editor could add them is explored later. The bake does close corners by itself (TILE-09).
- **Ground styles.** The ground under a tile is solid or absent. Pillars and arches come later.
- **Architecture and decoration tiles.**
- **The editor on phones.**
- **A level menu for players, scoring and progress between holes.** They are Prototype III's (GDD 3).

### 1.5 · How far it is

| Area | State |
|---|---|
| Tiles, level file, bake, water | Built. The game plays a hole made of tiles |
| Painted light, gradient, fog, shadows, biomes, skies | Built |
| Biome files that refresh by themselves | Built |
| Curved, hill and pipe tiles | To build |
| Cutout that keeps the floor ahead of the ball whole | Built |
| Flexible ramp | Built, from the level file. Its tool is written, waiting for review |
| Editor: its screen, tabs, layers, name, biomes and palettes, undo and redo | Built. It opens a level and changes it; its scene is run by hand |
| Editor: drawing tiles, saving levels, levels window | Built, without the walls of a tile |
| Editor: numbered layers, grid switch | Written, waiting for review |
| Editor: the other tools, checks, play-test | To build |
| Landing page, Journey, Single Hole, levels with rules, courses, pause | On `main`, in part; GDD 3 describes them |
| Text commands for agents | To build |

## 2 · Game requirements

### 2.1 · Game flow

The prototype on its own opens straight into a hole and closes when the ball drops into the cup of the last one. The menu of GDD 3 now stands in front of it.

#### FLOW-01 · Start on launch

*Changed.*

The game starts as soon as the application launches, with the ball resting on the tee and ready to be shot. There is no welcome screen, start button or menu. The holes it plays are a short fixed list of level files, one after another; today the list has one, the Tower Stair (ART-02). GDD 3 replaces this with a landing page.

**As built.** The landing page is in the game: it opens on it, over the Tower Stair, and the first pull on the level is already the first shot.

#### FLOW-02 · End on holing out

*Changed.*

The game ends when the ball drops into the cup, and the application closes after a short pause, so the drop can be heard. There are no win messages, animations or summary screens. On the web and on phones, where the game cannot close itself, the hole starts again instead.

**As built.** The pause is one second. Since the menu of GDD 3 is in the game, holing out leads to the next level or back to the menu, and the application does not close.

#### FLOW-03 · Reset at any time

*Kept.*

At any point in the game, whether the ball is resting or rolling, the player can reset the game. The ball goes back to the tee, at rest, ready for a new shot. The player resets with a single dedicated input: the R key, or a two-finger tap on a touch screen.

#### FLOW-04 · A lost ball resets the game

*Changed.*

If the ball goes out of bounds or falls into water (TILE-15), the game resets exactly as in FLOW-03: the ball goes back to the tee, at rest, ready for a new shot.

#### FLOW-05 · Shots and time

*Kept.*

The game counts the shots of the hole and its time, and shows them on the level game HUD (HUD-01).

- **Shots.** A shot counts when the ball is shot. A cancelled pull is no shot.
- **Time.** The time starts with the first shot. It runs while the ball rolls and while it rests, and stops when the ball is holed. It is the game's time, the one the ball moves in: time the game spends in the background does not count, and neither does time the player cannot play, as when the level lies behind the menu.
- **Reset.** A reset, asked for by the player (FLOW-03) or after a fall (FLOW-04), puts the shots and the time back to zero, and the time waits for a first shot again.

### 2.2 · Levels and tiles

A level is one hole. Prototype I built its hole by hand; from now on a hole is put together from tiles on a grid. This section says what a level is, what a tile is, and which tiles exist. Decoration and architecture tiles are not part of it.

#### LVL-01 · One hole per level

*Kept.*

A level is a single hole, from one tee to one cup.

#### LVL-02 · Several heights

*Changed.*

A hole is built on several heights. The ball goes down and up between them on ramps, and can jump down over a gap. Every height in a hole is a whole number of height steps (TILE-02).

#### LVL-03 · Whole hole on one screen

*Kept.*

The whole hole, from tee to cup, fits on screen at once, so the player always sees where the ball is going. The editor shows a phone frame to check it (EDIT-04).

#### LVL-04 · Walls where the designer puts them

*Changed.*

Walls keep the ball on the hole. Each edge of a tile has a wall or not, as the designer chose (TILE-08). An edge without a wall is open: the ball can roll off it, and a ball that falls goes out of bounds (FLOW-04).

#### LVL-05 · Built from tiles

*New, built.*

A hole is made only of tiles from the library (TILE-06), placed on the grid, plus the ground the bake puts under them (TILE-13). It is saved as a level file (ARC-22) and baked into the model the game plays (ARC-23). The hole built by hand in Prototype I, and the baker that made it, are gone: the Tower Stair is now a level file like any other.

#### TILE-01 · One grid

*New, built.*

Every tile sits on one square grid. A cell is 25 cm on each side: six ball widths. A cell is named by its column and row, `x` and `y`, counted on the ground, and by its layer (TILE-02).

#### TILE-02 · Height steps and layers

*New, built.*

Heights go in steps of a quarter tile: 6.25 cm. A layer is one step: layer 0 is the lowest, and a tile on layer 3 has its surface 18.75 cm above a tile on layer 0. A ramp belongs to the layer of its low end. The editor works on one layer at a time (EDIT-05).

#### TILE-03 · Sizes

*New, built.*

| What | Size |
|---|---|
| Ball | 4.2 cm across |
| Tile | 25 cm square: 6 ball widths |
| Height step | 6.25 cm: a quarter tile |
| Border wall | A square section 3.4 cm wide and high: 0.8 ball |
| Lane between two walls on one tile | 18.5 cm: 4.4 ball widths |
| Narrow hall and gate opening | 9.7 cm: 2.3 ball widths |
| Cup | 3.6 cm radius, 6 cm deep |
| Water | 3 cm below the floor of its layer |

#### TILE-04 · What a tile is

*New, built.*

A tile is a piece of playing surface with its own walls and obstacles. It holds nothing else: not the ground under it, and no decoration. The bake puts the ground under the cells it covers (TILE-13).

#### TILE-05 · What a tile says about itself

*New, built.*

Each tile has:

- an **id**, a short name unique in the library, such as `ramp_1` (TILE-06);
- a **name** and a **description**, which are translated texts;
- a **kind**: flat, turn, ramp, obstacle or water;
- a **marker**: none, tee or cup;
- a **size**: how many cells it covers, such as 1 × 1 or 2 × 1;
- a **rise**: how many height steps its far end is above its near end; 0 for a flat tile. A ramp climbs from its west edge to its east edge before it is turned;
- the **sides that can carry a wall**, and its named **wall variants** (TILE-08);
- its **blocks**: the outlines of the wall-high pieces that are part of it, such as the posts of a gate.

#### TILE-06 · The tile library

*New, built.*

All tiles are registered in one library: a list where every tile is found by its id. The level file, the editor's picker, the bake and the agent commands all name tiles by that id and nothing else. An id is never reused for another tile, so old level files keep loading. A tile whose id the library does not know is left out of the hole, and the checks say so (EDIT-16).

#### TILE-07 · Rotation

*New, built.*

A tile can be placed in four directions, a quarter turn apart. Its footprint, its rise and its walls turn with it.

#### TILE-08 · Walls are set edge by edge

*New, built.*

Walls are not tiles. Every edge of a tile that can carry a wall is switched on or off on its own, by hand, and the level stores it. Walls set the width of the course: a fairway three tiles wide is a wall, no wall, a wall. The combinations worth naming are the tile's variants:

| Tiles | Variants |
|---|---|
| Floor, Tee, Cup | Open, One side, Lane, Corner, End, Closed |
| Ramps | Open, Left wall, Right wall, Lane |
| Bank corner | Bank wall: its other two sides can carry walls too |
| Gate | Open, Lane |
| Bumper post | As the floor |
| Funnel, narrow hall | Both sides |
| Water | Open: it carries no walls |

The editor does not add or remove walls by itself, with one exception that the designer asks for: the Area tool walls the outside of the rectangle it places (EDIT-07). Walls that appear on their own on every edge without a neighbour are out of scope (1.4).

#### TILE-09 · Corners are closed

*New, built.*

Where two walls meet, the corner is closed: no gap the ball could see through or catch on, whichever tiles carry the walls. At the inside of a turn the walls of two neighbours meet only at a point; the bake adds a square post there when both walls stand at the same height. Two walls on the two sides of one grid line, each in its own tile, still meet with a jog one wall thick.

#### TILE-10 · Fixed ramps

*New, built.*

A ramp is a tile with a rise. The first ramps are straight:

| Tile | Rise | Length | Slope |
|---|---|---|---|
| Ramp, 1 step | 1 step | 1 tile | 14° |
| Ramp, 2 steps | 2 steps | 1 tile | 27° |
| Ramp, long | 1 step | 2 tiles | 7° |

All straight ramps come from one rule, ramp(length, steps), so more can be added without new shapes.

#### TILE-11 · The first tiles

*New, built.*

Twelve tiles, in five kinds:

| Kind | Tiles (id) |
|---|---|
| Flat | Floor (`floor`); Tee (`tee`); Cup (`cup`) |
| Turns | Bank corner (`bank_corner`): a solid corner with a wall at 45° across it |
| Ramps | Ramp, 1 step (`ramp_1`); Ramp, 2 steps (`ramp_2`); Ramp, long (`ramp_long`) |
| Obstacles | Gate (`gate`); Funnel (`funnel`); Narrow hall (`narrow_hall`); Bumper post (`bumper_post`): 5 cm across, as high as a wall |
| Water | Water (`water`) (TILE-15) |

The floor is plain, the tee is a chalk ring on the floor, and the cup is a plain hole with its flag. A long funnel, two tiles long, was planned and is not built.

#### TILE-12 · Curved, hill and pipe tiles

*Later.*

Built once the straight tiles and the editor work. Round shapes are smooth, never faceted.

| Kind | Tiles |
|---|---|
| Turns | Curve (one tile radius); Curve, wide (2 × 2) |
| Ramps | Ramp, smooth; Ramp, smooth, 2 steps; Ramp, curve in; Ramp, curve out; Kicker; Ramp, turning (2 × 2) |
| Hill kit | Hill side; Hill corner, outer; Hill corner, inner; the same three, low |
| Hills | Bump; Hill (2 tiles); Hill, flat top; Dip; Mound; Mound, large (2 × 2); Mound, flat top; Mound, large, flat top; Volcano (2 × 2); Bowl (2 × 2) |
| Pipes | Half pipe; Half pipe, entry; Quarter pipe |

- **The hill kit is how hills are built.** Side, outer corner and inner corner, with plain floor tiles for the top. Their edges match, so hills and hollows of any footprint can be made, two steps high or one.
- **Four ways to make a shape.** A height profile along the tile (ramps, bumps), a height at every point (mounds, hill corners), a cross-section swept along the tile (pipes), and a quarter ring (curves, the turning ramp).

#### TILE-13 · Ground

*New, built.*

The ground is the blocks under the tiles. Tiles do not carry it: the bake drops a block under every covered cell and draws nothing between two blocks that touch, so there are no faces hidden between two tiles. Each cell of a level has solid ground, the default, or none, for floating tiles and bridges: it then stands on a slab one step thick. The choice is by cell and holds for every layer. The ground goes down to one depth for the whole level, 16 steps (1 m) unless the level says otherwise, where the fog takes it (SCN-06). Pillars and arches are out of scope (1.4).

#### TILE-14 · Flexible ramp

*New, in part.*

A ramp stretched between two groups of tiles at different heights, with any length and rise, and a curve, a slope and a width the designer sets. It runs from one free side of a rectangle of tiles to a free side of another, and the walls open where it joins (EDIT-09).

| Setting | From | To |
|---|---|---|
| Curve: how far it leaves each side straight before it turns | 0, a straight line | 0.9 |
| Slope: how it climbs | 0, evenly | 1, level at both ends |
| Width, in quarter tiles | Half a tile | The longer of the two sides it joins |

It has ground under it and a wall along each edge. It stays on the tiles it joins when the level or a layer moves, and goes away with a layer that is removed. A level has up to 64.

**As built.** The game builds the ramps of a level file, and the ball rolls over the joins. They are written by hand in the file until the tool is merged (EDIT-09). Nothing checks that the sides a ramp joins are free and level.

#### TILE-15 · Water

*New, built.*

A water tile is a cell of water, a little below the floor beside it (3 cm). It carries no walls and has no floor: a ball that falls in is lost (FLOW-04).

- **It mirrors the hole.** The surface shows the hole and the ball upside down, as shapes in one flat colour, bent by small waves.
- **It has a shore.** A light band runs where the water meets anything else, and the colour deepens away from it.
- **It answers a fall.** A ball that falls in makes a splash of rings that lean the way it was going, is seen sinking for a moment, and is heard. A faster fall splashes more.
- **One water per layer.** Water tiles of the same layer that touch are one surface.
- **Its colours are the biome's:** surface, deep, foam and reflection (ART-01).

### 2.3 · Scene design

The scene shows the hole as a small 3D world, seen from a fixed isometric angle that the player can rotate, with lighting and a background in the spirit of Monument Valley.

#### SCN-01 · 3D world

*Kept.*

The hole and the ball exist in a 3D world. Ramps, drops and jumps are real height in the world, not a visual trick, and the ball moves through that space under physics.

#### SCN-02 · Raised isometric camera

*Kept.*

The camera looks down at the hole with no perspective: parallel lines stay parallel and nothing shrinks with distance. Like an isometric view, it faces the hole at 45° between two of its sides, but it sits higher: 45° above the horizon instead of about 35°, so more of each playing surface shows. This gives the Monument Valley look, as defined in 3 · Art direction.

#### SCN-03 · Fixed camera framing the whole hole

*Kept.*

The camera does not move by itself during play. At full zoom-out, the view a hole starts in, it does not follow the ball, and it frames all the playing surfaces of the hole on the portrait screen, as required by LVL-03. Only the player moves it: by turning the view (SCN-04) or zooming it (SCN-08). A zoomed view stays on the ball. The blocks under them may fade out of frame (SCN-06).

#### SCN-04 · Rotating the view

*Kept.*

The player can rotate the view around the hole to see it from another side. The camera turns around the hole's vertical axis, and the hole itself never moves. At full zoom-out, the whole hole stays framed at every angle.

- The player rotates the view with a double press and drag, anywhere on screen: press, let go, press again and drag. A single drag is always a shot, so the two never mix.
- While dragging, the view follows the pointer freely, to any angle, as if the player were turning the hole by hand.
- On release, the view settles on the nearest 90° step with a smooth, eased animation. A quick flick carries on to the next step.

#### SCN-05 · Environment

*Changed.*

The scene has a painted light and a few solid shadows, so the player can read heights, the drop, and the ball in the air. Behind the hole is a background in the style of Monument Valley.

- **Colour by direction.** A face takes its colour from the way it points, not from lamps. The light is fixed to the world: when the view turns, every side of the hole keeps its colour, and the player simply sees another pair of sides.
- **Only the ball and the border walls cast shadows.** The ground does not: a raised deck does not shade the decks below it.
- **Shadows show on floors only,** never on a wall.
- **The sky has a shape.** Its three colours run over the screen in bands, in arcs or in rays, and it can hold a disc, such as a sun or a moon (ART-01).
- **The sun and the wind belong to the level,** whatever its biome. The sun says which sides are lit and where shadows fall; the wind moves the flag.

The exact look is defined in ART-01.

**As built.** In a hole with water the ground casts shadows too: without them, the shadow of a wall on a bank would lie on the water as a band of its own.

#### SCN-06 · Gradient and fog under the hole

*Changed.*

The sides of the ground blend very slightly into one deep colour as they go down, so tall faces never look flat. Below the lowest deck, the blocks fade into the sky behind them, so the hole floats and only its playing surfaces need to fit on screen. Both depend on height in the world, not on distance from the camera, so every deck stays solid and the heights between decks still read.

#### SCN-07 · Ball always visible

*Changed.*

When part of the hole stands between the ball and the camera, a circle around the ball makes that part see-through, with a thin ring marking its edge and a soft glow inside it: an occlusion cutout. The player always sees the ball: at rest, rolling, or while turning the view. Only surfaces in front of the ball are cut; their shadows stay whole. What was cut is filled with the flat colour of its shaded sides, so it reads as solid, and what shows through the opening is a little darker, so a floor under a bridge reads apart from the bridge. The ball keeps its colour.

- **Floor ahead stays whole.** Floor the ball can go on to from where it is, such as a ramp in front of it, is not cut, and neither are its walls, so the player sees where to shoot. Flexible ramps count too, stretch by stretch.
- **What hides the ball is always cut.** So is the floor the ball reaches only through it.
- **Low walls do not open it.** A border wall beside the ball opens the circle only when it covers the middle of the ball.
- **A ball in the cup or in the water is the exception.** The circle closes. It works again when the ball leaves the cup, or is put back on the tee.

#### SCN-08 · Zooming the view

*Kept.*

The player can zoom the view in to look at the ball and what is around it more closely, and back out.

- The player zooms with a pinch of two fingers: spreading them zooms in, closing them zooms out. On desktop and the web, the mouse wheel, a pinch on the trackpad and a scroll on it do the same.
- The zoom centres on the ball, wherever the fingers are. As the view zooms in, it glides from the middle of the hole to the ball; zoomed in, the ball stays in the middle of the screen, also while it rolls.
- The zoom goes from the whole hole, shown as 100%, to a closest view. At 100% the hole is centred again.
- The zoom is eased, never a jump. A pinch can pass either end a little, and the view springs back when the fingers lift.
- A pinch never shoots: a second finger cancels the shot being aimed, and no shot fires when the pinch ends, even if a finger is put down again (SHOT-01). A quick tap of two fingers that do not move is still a reset (FLOW-03).
- Turning the view (SCN-04) keeps the zoom, and turns around the ball. A reset returns to the whole hole.

### 2.4 · Player mechanics

The player shoots the ball like a slingshot: press anywhere, pull back, and let go.

#### SHOT-01 · Pull back and release

*Kept.*

The player presses anywhere on the screen, drags and releases. The ball travels in the opposite direction to the drag. The press does not have to be on the ball: the pull is how far the finger moved from where it went down, and the HUD shows it around the ball.

#### SHOT-02 · Drag thresholds

*Kept.*

Two lengths of the pull control the shot:

- **Inside the cancel distance**, releasing cancels the shot and the ball does not move. This is how the player changes their mind.
- **Past the cancel distance**, releasing shoots. Power grows from zero at the cancel distance to full at the max-power distance.
- **Beyond the max-power distance**, power stays at full.

We find both distances by playing.

#### SHOT-03 · Shoot only at rest

*Kept.*

The player can only shoot when the ball is at rest. A drag that starts while the ball is moving does nothing.

#### SHOT-04 · Cancel circle and drag indicator

*Kept.*

From the moment a drag starts, a faint circle around the ball marks the cancel distance, and a dot shows the pull from the ball's centre, moving as the finger moves, but goes no further from the ball than the max-power distance: pulling further adds no power. Past the circle, a dashed line joins the circle to the dot: its dashes are square and move toward the ball. Inside the circle everything stays faint; past it, it all turns solid. The change blends over a short moment, never at once, and each time the dot crosses the circle, in or out, a small wave starts where it crossed, runs round the circle and dies away. A soft sound plays when the circle shows, a rising one when the dot leaves the circle and a falling one when it comes back in.

#### SHOT-05 · Direction arrow

*Kept.*

Past the cancel distance, an arrow starts on the circle and points where the ball will go. It pops in with a small bounce and shrinks away the same way when the dot goes back inside. Its tip mirrors the dot: as far from the ball as the pointer, on the other side. It stops growing at the max-power distance.

#### SHOT-06 · Power arc

*Kept.*

Past the cancel distance, an arc starts drawing along the circle from the base of the arrow, clockwise seen from above, one way only. Its length shows the power. At max power it closes into a full circle, back at the base of the arrow. Its start is cut flat, flush with the arrow's side, so arrow and arc read as one shape; its growing tip is rounded.

#### SHOT-07 · HUD aligned with the ball

*Kept.*

The circle, arrow, line and dot are flat shapes in a horizontal plane through the ball's centre, centred on the ball. They can have a flat, crisp shadow on the ground where the sun would throw it, so the player can see how they line up with the ball. The shadow is drawn, not cast: it does not bend over a slope or an edge. It is switched off for now, until its look is settled. They are drawn over everything: a wall in front of the ball never hides them.

#### SHOT-08 · Release

*Kept.*

When the player lets go of a shot that is past the cancel distance, the dot dives along its line into the ball, slowly at first and then fast, and the line shortens with it. The ball leaves the moment the dot reaches it, not before, and a pop of particles marks the hit (ART-04). The circle, the arc and the arrow fade where they are meanwhile. The dive is short, so the shot never feels late. During it a new drag does nothing; a reset, or a ball that moved by itself, drops the shot. A shot released inside the cancel circle has no dive and no pop.

#### SHOT-09 · Start gauge

*Kept.*

While aiming, a gauge marks where the finger went down, so the player sees what they are pulling away from and how far full power is. It has a filled circle for the cancel distance, a dotted ring for the max-power distance and a small dot at its centre, white like the rest of the HUD. Unlike the HUD round the ball it is flat to the screen, so its circles are round whatever the view. The pull is measured on the ground, which the camera sees at an angle, so round circles cannot match it in every direction: they are drawn a little smaller than the distances, the size at which a pull up or down the screen crosses them where the shot arms and where power is full. The animations follow the shot, not the circles.

- **Leaving the circle**, its fill fades away and a ripple runs outwards from it.
- **Coming back in**, the fill returns and a ripple runs inwards.
- **At the max-power distance**, the dotted ring turns solid and pulses once.

A drag that starts close to the ball shows no gauge: the HUD round the ball already says it all there. The gauge shows and fades with the rest of the HUD, and can run off the screen when the drag starts near an edge.

![The start gauge in the game: inside the cancel area, past it, and at full power](assets/screens/shot-09-start-gauge.png)

### 2.5 · Ball

The ball should feel as close as possible to a real minigolf ball, in how it moves, how it sounds and how it marks the hole.

#### BALL-01 · Real minigolf ball

*Kept.*

The ball behaves as close as possible to a real minigolf ball: its weight, speed, grip on the surface and response to impacts. Every other BALL requirement is judged against this one.

#### BALL-02 · Rolling and slowing down

*Kept.*

The ball rolls on the surface, turning as it moves, and slows down by friction until it comes to rest. Just before it stops on level ground it slows more gently, so it glides to a halt instead of stopping dead. A soft shot dies quickly; a strong shot carries across the hole.

#### BALL-03 · Bouncing off walls

*Kept.*

When the ball hits a wall, it bounces off at a natural angle and loses some speed. A harder hit bounces back harder.

#### BALL-04 · Ramps, jumps and landing

*Kept.*

On a ramp, the ball slows down going up and speeds up coming down, and rolls back if it lacks the speed to reach the top. Off an edge, it flies under gravity, lands, bounces a little and rolls on.

#### BALL-05 · Dropping into the cup

*Kept.*

A ball that reaches the cup slowly enough drops in. A ball that arrives too fast rolls over or around the rim and keeps going.

#### BALL-06 · Ball sounds

*Kept.*

The ball makes simple sounds close to a real ball:

- the putter's hit when it is shot: a duller one for a soft shot, a brighter one for a hard shot;
- a rolling sound that follows its speed, and dies away as the ball stops;
- a knock when it hits a wall, louder for a harder hit;
- a thud when it lands after a jump;
- a drop when it falls into the cup.

The roll, the knock and the thud depend on what the ball and the surface it touches are made of, so a new kind of surface can bring its own. Today the floor and the walls sound the same, and the cup has its own sounds.

**As built.** A landing on the floor is silent: the floor's thud has no recording yet. Only the drop into the cup has one.

#### BALL-07 · Bounce particles

*Kept.*

When the ball hits a wall hard enough, a few white sparks pop out of the point of contact: water drops, tail towards the hit, that fly out a short way and fade as they keep drifting out. They lie flat on the screen and fan out up, down, left or right, whichever is nearest the way the wall faces on screen. Each drop's way bends a little, so no two bursts look the same. A gentle touch makes none; a harder hit throws more drops, bigger, faster and further. Landings make no sparks.

#### BALL-08 · Trail

*Not built.*

While the ball rolls, it leaves a trail on the floor that shows the path it took. A jump shows as a gap in the trail, because the ball is in the air. The trail stays for the whole game and is not cleared on reset, so it keeps every attempt.

#### BALL-09 · Ready pulse

*Kept.*

When the ball comes fully to rest on the hole, it shows that it is ready to be hit again: it swells and settles back with a small bounce, and an echo of it grows out of the ball and fades, clear at the ball and brightening to white at its edge. It plays once. A ball that is holed, lost or put back on the tee shows none, and the cue ends at once when the ball moves again. Its exact look is defined in ART-03.

#### BALL-10 · Fully stopped before the next shot

*Kept.*

The ball counts as stopped only when it has stayed still for a short moment, not when it merely slows down or pauses at the top of a ramp. Only then can the player shoot again (SHOT-03), and only then does the ready pulse play (BALL-09).

### 2.6 · Level editor

The editor is where holes are made. It runs inside the game, on a computer, and shows the level in the same 3D view the player gets. A person uses it with mouse and keyboard; a code agent uses the same actions as text (2.7). Its screens started from the [editor mockups](https://claude.ai/artifact/8Ja1y4HgbWrJLHcZdwC3Cx); where this section differs, it wins.

**How far it is.** The editor opens on the Tower Stair (ART-02), shown as the game shows it. Its name, its biome and its layers can be changed, with undo and redo, and several levels can be open at once. Tiles can be drawn and erased with the mouse, and levels saved, opened, copied and deleted. The ramp tool, the numbers on the layers and the grid switch wait for review; the other tools, the checks and playing come after them.

#### EDIT-01 · Inside the game, on desktop

*New, in part.*

The editor is part of the game, not a separate program and not a Godot editor plugin. It works with mouse and keyboard and is left out of phone builds. It shows one 3D view of the level, with the game's camera, light and biome.

**As built.** The level shows as in the game, but the view does not turn yet (EDIT-04). The game does not open the editor yet: its scene is run on its own.

#### EDIT-02 · The screen

*New, in part.*

The level fills the screen, and the controls are drawn over its sky with nothing behind them. They switch between light and dark ink by themselves, for contrast with the biome's sky. Only what opens over the level, to browse things or to ask something, stands on a card with colours of its own.

| Where | What |
|---|---|
| Along the top | A tab for each open level, and a button for a new one (EDIT-20) |
| Top left | The level's biome, which opens the biomes panel (EDIT-12) |
| Left | The layers (EDIT-05) |
| Top centre | The level's name, with a pencil to type it anew and a button that opens the levels window (EDIT-18) |
| Top right | Whether the level is saved and in which file, then Undo, Redo, Save and Play |
| Right | The tools column (EDIT-06). The picked tool's options stand to its left |
| Bottom left | Grid switch, phone-frame switch, zoom slider (EDIT-04) |
| Centre | The level, on a grid that fades past its area |

Every control has a tip that names it and gives its key. One browser panel is open at a time: tiles, biomes or palettes. All of them work the same way: a search, filters, starred items, and the picked item's details beside the list.

#### EDIT-03 · Every edit is a command

*New, in part.*

Each change to a level is one command that can be done and undone: placing tiles, setting a wall, moving the level, adding a layer, renaming, changing the biome. The buttons, the undo history and the agent's text commands all go through the same commands, so anything a person can do an agent can do, and the other way round. Each command has a name and a few words that say what it does.

| About | Commands |
|---|---|
| Tiles | place a tile, remove a tile, set a tile's walls |
| Ground | solid or absent under a cell, how deep it goes |
| Layers | add, remove, move |
| Level | rename, change the biome, move the whole level |

**As built.** These commands exist, and the screen runs those of the tiles, the layers, the name and the biome. The other tools will run the rest. The commands for areas and flexible ramps come with their tools. A command that cannot be done, such as removing the last layer, does nothing and does not say why.

#### EDIT-04 · View: zoom, turn, grid and phone frame

*New, in part.*

- **Zoom and turn only.** The view zooms between a smallest and a largest size, and turns as in the game (SCN-04). It does not pan: a level must fit a phone.
- **Grid.** The grid of the active layer can be shown or hidden. It draws the lines between cells, a frame round the area, and a mark on the cell under the pointer: in another colour when the cell is taken, and on top of what stands there.
- **Phone frame.** A frame with the shape of the reference phone (PLAT-07) can be shown over the view. What is inside is what the player will see (LVL-03).

**As built.** The view frames a level when it opens, and the grid lies on the active layer. The cell under the pointer is marked, in another colour and on top of the tile when it is taken. The three controls are on the screen and do nothing yet, the view does not turn, and there is no phone frame.

#### EDIT-05 · Layers

*New, in part.*

A level is a stack of layers, one height step apart (TILE-02), the highest at the top of the list. The active layer is solid, the others faint.

- Each row has a small tile seen from the side, the layer's name, or its height when it has none, a pencil to name it, an eye to show or hide it, a grip to drag it to another place, and a cross that removes it. The last layer cannot be removed.
- A button above the stack adds a layer on top, and one below it adds a layer at the bottom.
- Every tool acts on the active layer only.
- Removing a layer removes its tiles at once, without asking; undo brings them back.

**As built.** Layers can be added, removed, moved and picked. The one being edited stays the same one when others change around it, and through undo. Every layer still shows solid, and the eye and the name do nothing yet. The level file has no place for a layer's name yet (ARC-22), so names would be lost on saving.

#### EDIT-06 · Tools and shortcuts

*New, in part.*

Five tools, one active at a time. Holding Shift turns each into its opposite.

| Tool | Does | With Shift |
|---|---|---|
| Area | Draws a rectangle of floor (EDIT-07) | Erases a rectangle |
| Draw tile | Places or replaces one tile at a time (EDIT-08) | Removes the tile under the pointer |
| Ramp | Joins two groups of tiles with a flexible ramp (EDIT-09) | Removes the ramp under the pointer |
| Move | Slides the whole level (EDIT-10) | Slides in one direction only |
| Ground | Leaves the ground out, or puts it back (EDIT-11) | Puts it back |

| Key | Does |
|---|---|
| 1 to 5 | Picks a tool |
| R | Turns the tile to place a quarter turn |
| T | Opens the tiles |
| Ctrl/Cmd + S | Save |
| Ctrl/Cmd + O | Opens the levels window |
| Ctrl/Cmd + Z | Undo |
| Ctrl/Cmd + Shift + Z, or Ctrl + Y | Redo |
| Ctrl/Cmd + Enter | Play-test |
| Esc | Calls off what is being done, closes what is open, or leaves the play-test |

**As built.** Draw tile works, with Shift, R, T, Esc, Save, Undo and Redo. The options of the other four are built and show in the preview scene only, and the keys that pick a tool or play come with what they do.

#### EDIT-07 · Area tool

*New, to build.*

Drag a rectangle on the active layer. While dragging, a preview shows the tiles; on release they are placed. Two options stand beside the tool: **Draw** or **Erase**, and **Walls**, which puts walls round the outside of the area drawn. Where the new rectangle touches tiles already there, on the same layer, the walls between them are left off on both sides, so two rectangles join into one surface. Erasing, the tiles to remove disappear in the preview.

**As built.** The options show. An earlier version of the tool, not in the game, put the walls round the whole rectangle whatever stood beside it.

#### EDIT-08 · Draw tile tool and tiles panel

*New, in part.*

Click, or drag, to place one tile at a time, replacing what is there. The tiles panel lists the library (TILE-06):

- a search that forgives a wrong letter, and a filter per kind of tile;
- a picture of each tile, drawn as the game draws it, in the colours of the level's biome;
- stars, which keep the tiles used most at hand.

Picking a tile closes the panel. The tile alone then stands beside the tool, turned as it will be placed, with the keys that turn it and erase under it; a press on it opens the panel again. This is also how fixed ramps are placed (TILE-10).

- A fast drag leaves no gap, and a whole drag is one step of undo. Esc in the middle of it puts everything back.
- A tile of two cells replaces all it covers, is erased from either cell, and is laid end to end by a drag.

**As built.** The tool and the panel work. A tile is placed without border walls, also over one that had them. How a person picks the walls of a tile is open: the panel had a list of wall variants and a mode to switch single walls, and both were taken out.

#### EDIT-09 · Ramp tool

*Later.*

Places a flexible ramp (TILE-14) in five moves:

1. Drag over tiles on the active layer. They are tinted, and their free sides show as thick lines.
2. Click one free side.
3. Change layer, drag over the target tiles and hover one of their free sides: the ramp shows as a live preview, with its walls and its ground.
4. Click to connect. The walls open where the ramp joins.
5. Icons float over the ramp for its curve, its slope and its width, each with a slider, and one removes it.

Beside the tool, a few words say what it waits for, and a button starts the ramp over.

**As built.** A first version is written and waits for review. Until it is merged, climbs are made with the fixed ramp tiles and the draw tile tool.

#### EDIT-10 · Move tool

*New, to build.*

Drag to slide the whole level, cell by cell. Tiles that end up outside the phone frame are marked, and their number shows beside the tool. A **Centre** button puts the level in the middle of the frame. The tool moves the whole level, never a part of it.

**As built.** The button and the count show.

#### EDIT-11 · Ground tool

*New, to build.*

Drag over cells to leave their ground out, or to put it back: **No ground** or **Solid** (TILE-13). With the tool active, every cell without ground shows an outline. One slider sets how deep the ground goes for the whole level; a whole drag of it is one change.

**As built.** The options show.

#### EDIT-12 · Biomes panel

*New, in part.*

A button at the top left names the level's biome and opens the biomes panel. Each biome is listed with a picture: a small hole under its sky, in its light and its fog, drawn as the game draws it. Beside the list, the picked biome shows larger, in the shape of a phone. **Use in this level** gives it to the level.

**As built.** The panel works, and giving a biome to the level can be undone.

#### EDIT-13 · Editing biomes and palettes

*New, in part.*

Biomes are made and changed in the biomes panel itself, beside the picture of the picked one, in four parts:

- **Colours.** Every colour of the biome (ART-01), as swatches with one picker.
- **Sky.** Its shape, in bands, arcs or rays, with the numbers of that shape, or a ready design to start from.
- **Disc.** A sun or a moon over the sky: its place, size and softness.
- **Light.** How much walls get darker as they go down, and the fog under the hole.

A change shows at once on the picture and, when the level has that biome, on the level. It is a draft until it is saved: what differs from the saved biome has a dot, looking at another biome loses nothing, and the changes can be given up. A biome with such changes must be saved before a level takes it.

- **New, copy, rename and delete.** A new biome starts from the level's. A biome of the game is never deleted, and neither is the one in use; deleting asks first.
- **A biome is its own file**, so several levels can share it. What a person changes is saved on their computer; saving a biome of the game under its own name puts the person's version in its place.
- **Palettes.** The colours of a biome, and none of its numbers, can be kept under a name and applied to another biome. The palettes panel works as the biomes panel does. It lists the ones a person saved and the colours of the game's biomes; applying one copies its colours, and no link is kept.

It takes over what GDD 1 planned as the Biome Lab (DBG-02).

#### EDIT-14 · Biomes refresh by themselves

*New, built.*

When a biome's file changes on disk, the game shows the new colours at once, without a restart or a click. A code agent can then tune a biome by editing its file while a person watches the result. A file that is not a biome is refused with the reason, and the last good one stays on screen.

**As built.** The file is looked at four times a second. A biome that ships with the game is only watched when the game runs from its project.

#### EDIT-15 · Save

*New, in part.*

Save writes the level file (ARC-22). The file is named after the level; there is no "save as". A level with issues is saved all the same. Next to the Save button the editor says whether the level is saved, and in which file; a tab with unsaved changes has a dot (EDIT-20). The levels that ship with the game are never overwritten by a person's: theirs are saved on their computer.

- Changing one of the game's levels saves a copy of it, which the editor opens from then on. The game goes on playing its own.
- A new name saves a new file, then removes the old one.
- Two levels with the same name get a file each: `windmill.json` and `windmill_2.json`. One with no name is `untitled.json`.
- When a save fails, the reason shows beside the button and the level stays open.

**As built.** Saving works, from the button, the keys and the question of a closing tab. Undoing back to what was saved still says it is not saved. Saving does not check the level yet (EDIT-16).

#### EDIT-16 · Checks

*New, to build.*

A level is checked when it is saved and when it is played. The checks:

| Issue | Means |
|---|---|
| No tee | The level has no tee tile |
| Several tees | More than one |
| No cup | The level has no cup tile |
| Several cups | More than one |
| Cup out of reach | No way over tiles and ramps leads from the tee to the cup, counting a drop down from an open edge |
| Tiles cut off | Some tiles cannot be reached from the tee |
| Unknown tile | A tile the library does not have (TILE-06) |
| Overlap | Two tiles cover the same cell of a layer |

The issues are listed under the Save button. Clicking one marks its tiles in dashed red. The list follows the edits, and goes away when nothing is left. A level without issues is **Ready**; one with issues **Needs work**.

#### EDIT-17 · Play-test

*New, to build.*

Play saves the level, bakes it (ARC-23) and plays it inside the phone frame, with the real game: the same ball, shot and camera. The editor's controls hide. "Back to editing", or Esc, returns to the editor with the same tool and the same view. A level with issues does not start: the issue list shows instead. There is no bake button: playing is baking.

#### EDIT-18 · Levels window

*New, in part.*

Opened by the button beside the level's name, or with Ctrl/Cmd + O: a window over the editor with every level, the game's and the ones saved on this computer.

- A search field.
- One card per level: a picture of it in its own biome, drawn from its file, its name, and when it was last saved or that it comes with the game. The last saved come first. The level on screen has a ring, and one with changes not saved a dot.
- A press on a card opens the level in a tab of its own, or goes to the tab it has (EDIT-20).
- **Duplicate** saves a copy at once, listed first.
- **Delete** asks first and says what is lost; the level's tab goes with it. A level of the game cannot be deleted: deleting a person's version of one brings the game's back.
- The last card makes a new level: an empty grid with one layer.
- Each picture has a badge: green "Ready" or red "Needs work"; hovering it lists the issues (EDIT-16). A count says how many are ready.

**As built.** All but the badges and the count, which wait for the checks.

#### EDIT-19 · Undo and redo

*New, in part.*

Undo and redo cover every change to the level: tiles, walls, ramps, layers, ground, name and biome. One gesture is one step, however many cells it touches. Each open level has a history of its own. Changes to biomes and palettes are not in it: they have their drafts (EDIT-13).

- The last 200 steps can be undone.
- A gesture that changed nothing leaves no step.
- The history knows what the next undo and redo would act on, so their buttons can say it: "Undo: Place tiles".

**As built.** It works, from the buttons and from the keys, which a text being typed keeps for itself. The buttons do not say yet what they would undo. Ramps join it with their tool (EDIT-09).

#### EDIT-20 · Several levels open

*New, in part.*

Each open level has a tab along the top, with its name and a cross. One is shown at a time, and moving between them loses nothing.

- A tab with changes not saved has a dot; a level with no name is called untitled.
- Closing such a level shows it and asks: Save, Discard or Cancel.
- Opening a level that is already open shows its tab.
- The editor is never without a level: closing the last one opens a new one.

**As built.** Tabs, new levels and the question work, and each level has its own undo and its own active layer. The level is saved when Save is chosen, and stays open if it could not be.

### 2.7 · Agents

A code agent must be able to build, change and check a level without the screen. It has two ways in, and both give the same level a person would make in the editor.

#### CMD-01 · A level is a readable file

*New, built.*

A level is one text file that a person or an agent can read and write directly (ARC-22). It holds everything needed to make the level again: nothing about a level lives only in the editor. One tile takes one line, so a change shows as a small diff.

#### CMD-02 · Text commands

*New, to build.*

Every edit of the editor has a text command, one line each, that goes through the same commands and the same undo history (EDIT-03). The first set, to be reviewed while it is built:

```
new "<name>"                         load "<name>"        save
rename "<name>"                      biome <id>
layer add top|bottom                 layer remove <n>     layer move <from> <to>
fill <layer> <x0> <y0> <x1> <y1> [tile]
erase <layer> <x0> <y0> <x1> <y1>
place <layer> <x> <y> <tile> [rot] [walls]
remove <layer> <x> <y>
wall <layer> <x> <y> <side> on|off
ground <layer> <x0> <y0> <x1> <y1> solid|none             ground depth <n>
move <dx> <dy>                       centre
check                                play                 undo      redo
```

`<tile>` is an id of the library (TILE-06), `<rot>` is 0 to 3 quarter turns, `<side>` is `north`, `east`, `south` or `west`, and `<walls>` is a list of sides such as `north,west`. `fill` walls the outside of its rectangle, like the Area tool (EDIT-07). The flexible ramp's commands come with the tool (EDIT-09).

#### CMD-03 · Running commands without the screen

*New, to build.*

The game can be started without a window to run a list of commands from a file or from standard input, and it prints the result of each. An agent can so build a level, check it and save it in one run. Until it exists, an agent writes the level file itself (CMD-01).

#### CMD-04 · Checks as text

*New, to build.*

`check` prints the issues the editor lists (EDIT-16), one per line, each with the cells involved, and nothing when the level is Ready. A wrong command prints what is wrong and changes nothing.

#### CMD-05 · Example

*New, to build.*

A two-deck hole: a tee deck, a ramp down, and a green with the cup.

```
new "First steps"
layer add top
fill 1 0 0 1 1 floor
place 1 0 0 tee 0 north,west
place 0 2 0 ramp_1 2 north
place 0 2 1 ramp_1 2 south
fill 0 3 0 4 1 floor
place 0 4 1 cup 0 east,south
check
save
```

### 2.8 · Development tools

Tools for tuning the game while we build it. None of the tools GDD 1 asked for is built yet, and there is no debug build: every build starts the game itself. They stay here because the values "found by playing" need them. The biomes panel of the level editor takes the Biome Lab's place. Two scenes help while building: a style guide of every UI component, and the preview of the editor's screen.

#### DBG-01 · Config panel

*Not built.*

Every tunable value of the game (ball, shot, camera, HUD, biome, the level's sun and wind) can be changed live while playing, from a panel opened with F1 on desktop or a three-finger tap on the phone. Changes apply at once and can be saved, so the values that make the game feel right are found by playing.

#### DBG-02 · Biome Lab

*Not built.* Replaced by the biomes panel (EDIT-13) and the refresh of biome files (EDIT-14).

#### DBG-03 · Trajectory preview

*Not built.*

While aiming, an animated dashed line can show the path the ball will take: along the floor, off the walls and through the air. It is off by default, and how much of the path it shows can be limited, from a short guide to the full path to where the ball stops. It helps us design holes and judge how easy their solution is to find. It is never part of the game.

It waits: the physics engine cannot run the ball ahead of time (ARC-08), so the path cannot be computed while aiming. One way to build it later is to play the shot out of sight once the aim settles, and draw the path it took.

#### DBG-04 · Keyboard aim

*Not built.*

On desktop, the shot can also be aimed with the keyboard: the direction and the power are set with the arrow keys and shown as numbers, and a key shoots. It gives exact shots that can be repeated, for tuning the ball and judging holes. It is never part of the game.

### 2.9 · Level game HUD

What the player reads while a level is played, apart from the shot HUD of 2.4.

#### HUD-01 · Shots and time on a glass pill

*Kept.*

A small pill in the top left corner of the screen shows the shots taken and the time of the hole (FLOW-05). It is quiet: it blends with the scene and never asks for attention.

- **Content.** A club-and-ball icon with the shots, a thin divider, then a clock icon with the time as minutes and seconds, such as `1:07`. The shots always have room for two digits and the time for `00:00`, so the pill keeps its size at the tenth shot and at the tenth minute.
- **Place.** Inside the safe area, under the Dynamic Island (PLAT-07). It takes no input.
- **Glass.** The pill has no fill: it blurs what is behind it, with a hairline around it.
- **Ink.** White over a dark sky and dark over a light one, so it reads in every biome (ART-01).
- **Numbers.** Set in Jost Light. A digit that changes slides up and fades out, and the new one comes in from below; the digits that stay do not move. On a device set to reduce motion, digits change at once.
- **Waiting.** Until the first shot, the time is faint.
- **Holed.** When the ball is holed, a mark takes the place of the shot icon.

#### HUD-02 · Zoom level

*Kept.*

While the view is zoomed in (SCN-08), the zoom shows as a percentage, such as `150%`, right of the pill and outside it.

- **Its own glass.** A small pill of the same glass as the pill's, as tall as it, with a magnifier icon before the number, in the pill's ink and font and a little fainter. At 100% it fades away, glass and all, so the HUD is only the pill until the player zooms.
- **Numbers.** The number changes at once, with no slide: a pinch changes it faster than a digit can slide, and sliding digits would show numbers the zoom never had. Every digit is as wide as the widest, and the number moves in steps, so it stays steady during a pinch.
- **Less motion.** When the device asks for less motion, the zoom comes and goes at once, without fading.

#### HUD-03 · Gesture guide

*Kept.*

A round help button in the top right corner of the screen opens a small card that shows the gestures of the game: pull back to aim, let go to shoot, double-tap and drag to turn the view, pinch to zoom (SHOT-01, SCN-04, SCN-08). It is there for whoever wants it and never opens by itself.

- **Button.** Of the pill's glass and ink, as tall as the pill and level with it, inside the safe area (PLAT-07). At rest its mark is as quiet as the pill's clock and its rim is the pill's; under the pointer or a finger both are solid. It shows a question mark, which turns into a cross while the card is open. A tap on it opens the card and the next one closes it; it aims no shot and turns no view. It can be pressed on an area no smaller than a fingertip.
- **Card.** Under the button, their right edges together. It blurs what is behind it under a black tint, with a white hairline around it, so it reads the same in every biome. One row for each gesture: a small moving picture of a hand making it, then a short line in white Jost Light. The card is as wide as its longest line.
- **Pictures.** White drawings that loop together every few seconds: the finger goes down, makes the gesture and lifts.
- **The game goes on.** The card takes no input and stops nothing: the hole plays on beside it and under it, so a gesture can be tried while reading about it.
- **Motion.** The card slides in from the right edge of the screen, slowing down as it arrives, and slides back out past it, gathering speed. The button's mark and rim ease to their solid ink under the pointer or a finger, and back. On a device set to reduce motion it comes and goes at once and its pictures stand still.

## 3 · Art direction

### 3.1 · Inspiration and references

Three games set the look and feel of the game. Each one is a reference with an ID that the rest of this document cites.

#### REF-01 · Monument Valley

ustwo games, 2014. The main inspiration: simple, great colour palettes and very minimal shapes and geometry that fit our game's look and feel.

- **Architecture from simple blocks.** Each level is one hand-crafted object, built "like a piece of fine furniture" with hidden joins.
- **A fixed axonometric view.** Levels read like illustrations, and every screen is worth framing.
- **Biomes of small, flat, vibrant palettes.** A few strong colours per place that evoke the environment they stand for.
- **Colour first, light second.** Monument Valley paints its light with authored colour, partly to serve its impossible geometry. We paint ours the same way, for the look rather than the geometry: each face takes an authored tone, and the sun only casts shadows (ART-01).
- **Interaction answered with sound.** Moving parts play musical tones, and every touch gets clear feedback.

Sources: [Creative Bloq](https://creativebloq.com/computer-arts/making-monument-valley-71412213) · [Wallpaper*](https://www.wallpaper.com/tech/monument-valley-at-10-the-story-of-the-most-meticulous-puzzle-game-ever-created) · [GDC: The Art of Monument Valley](https://gdcvault.com/play/1022299/The-Art-of-Monument)

#### REF-02 · Cocoon

Geometric Interactive, 2023, art direction by Erwin Kho. Great visual design, good colour palettes and ambient design.

- **Low-poly, minimal shapes.** Colour is painted into the geometry, not carried by detailed textures.
- **One dominant colour per world.** Orange canyons, a flat green world, an organic purple one. A neutral grey hub makes each colour stand out.
- **Atmosphere from light.** Fog, soft indirect light and bright highlights give the worlds volume and a touchable feel.
- **Soft, synthesised ambience.** Ambient music without loops, and musical cues that confirm the player's progress.

Sources: [SUPERJUMP](https://www.superjumpmagazine.com/the-making-of-cocoons-synth-filled-world/) · [Aalto: Erwin Kho talk](https://gamesnow.aalto.fi/erwin-kho-2024/) · [Game Developer](https://www.gamedeveloper.com/art/why-art-from-the-70s-is-great-inspiration-for-games-like-cocoon)

#### REF-03 · IsoPutt

Night Owl Games, Saskatoon, announced 2020. The game that first inspired this one, for its approach to level design and its modular tile system.

- **Same genre and tone.** The studio calls it "a soothing minimalist 3D golf game", seen in isometric. It appears to be made in Godot.
- **Holes built from modular tiles.** Prototype II builds its holes this way (LVL-05).
- **Ball trails.** The studio wrote a dev blog post about them, directly relevant to BALL-08.

Sources: [IsoPutt](https://nightowl.games/isoputt/) · [Ball Trails in IsoPutt](https://nightowl.games/blog/isoputt/ball-trails-in-isoputt/) · [SaskGameDev 2020](https://saskgamedev.com/year-in-review-2020/)

#### What we take

| Aspect | What we take | From | Decided in |
|---|---|---|---|
| Shapes | Simple blocks and minimal geometry, with colour on the shapes instead of detailed textures. | REF-01, REF-02 | 3.2 |
| Palette | Biomes made of small palettes of flat, vibrant colours that evoke a place, on a neutral base with one strong accent. | REF-01, REF-02 | 3.2 |
| Light | Colour comes first. Light is painted with authored tones; the sun only casts shadows. | REF-01, REF-02 | ART-01 |
| Atmosphere | Soft fog and light for depth, and a background in the same spirit as the hole. | REF-02 | SCN-05, SCN-06, ART-01 |
| Camera | A fixed axonometric view where every screen is worth framing, rotating in 90° steps. | REF-01 | SCN-02 to SCN-04, SCN-08 |
| Feedback and sound | Every interaction answered with sound and clear feedback, over a soft ambience. | REF-01, REF-02 | BALL-06, BALL-09 |
| Trail | The ball's path marked on the hole without cluttering it. | REF-03 | BALL-08 |
| Levels | Holes built from modular tiles on one grid. | REF-03 | LVL-05, 2.2 |

Every design in the game is our own: the references are inspiration only.

### 3.2 · Design guidelines

Concrete look rules, drawn from the references in 3.1.

#### ART-01 · Palette and light

*Changed.*

The light is painted, as in Monument Valley (REF-01), not computed: colour comes from the way a face points. One real sun exists only to cast a few solid shadows. Prototype I painted its light with one colour per surface and three tones; Prototype II gives every material its own three colours.

**Materials.** The world has three materials: the **ground** (the blocks under the tiles), the **floor** (every surface the ball rolls on) and the **border walls**. Each has three authored colours: **top**, **lit side** and **shade side**. The side colours have a hue of their own; they are not darker versions of the top.

**Shading rules.**

- **Faces that point up** take the top colour.
- **Sides.** The light points along the ground, 22.5° off the grid. A side's place between the shade colour and the lit colour is 1 minus the angle between the way it faces and the light, divided by 180°. The four sides of a hole so take four even steps, and no two match: 87.5 %, 62.5 %, 37.5 % and 12.5 % of the way from shade to lit. Round shapes follow the same rule and blend smoothly.
- **Slopes.** A tilted face blends from its side colour to the top colour by how much it points up, cubed, so gentle ramps stay close to the floor colour.
- **Border walls** follow the same rules, but their lit and shade colours are very close to their top, and they have no gradient.
- **Fixed to the world.** Turning the view changes nothing: each side keeps its colour and the shadows stay where they are. Two of the four views show the two lighter or the two darker sides, so the contrast between the pair is lower there; that is accepted.

**Gradient and fog** (SCN-06).

- **Gradient.** Only the ground's sides have one. They blend into one deep colour per biome as they go down: at most 16 % at the bottom, none at the top, eased, and a little less on the lit side. The biome says at which heights it starts and ends; it does not follow the level's own decks.
- **Fog.** Below the lowest deck the blocks fade into the sky colour behind them, over about three tiles. These heights are the biome's too.

**Shadows** (SCN-05). Flat and crisp-edged: a tint that multiplies the colour under it. The sun is the level's, not the biome's: it stands 45° above the horizon, on the side the light comes from, and never moves while playing.

**Sky.** A blend through three colours. Its shape is one of three kinds: straight **bands**, **arcs** round a point off the screen, or **rays** that fan out from one. The blend can lean, repeat, be cut into flat steps, or change hard at a line, and a **disc** can lie over it, crisp like a moon or soft like a glow. Twelve ready designs come with the game.

**Water** (TILE-15). Four colours: the surface, what it turns to away from the shore, the foam of the shore and of splashes, and the one flat colour of everything it reflects.

**What a biome gives.** Three colours for each of the three materials; the four of the water; three sky colours and the disc's; one deep colour; one shadow tint; and single colours for the tee, the cup, the flag and the ball's trail. Code never writes a world colour directly. The ball and the HUD are white and carry their own colour, so a later ball skin needs no biome change; the ball is flat, with no tone, light or shadow on it, and reads apart from the HUD by its shadow on the floor. The flag is the one saturated colour, so the target stands out.

All the numbers above are starting values, found in the render lab and tuned while we build. Five biomes come built in. **Rose terrace** is the reference.

| Rose terrace | Top | Lit side | Shade side |
|---|---|---|---|
| Ground | `#FBD3C9` | `#F59C93` | `#C9708F` |
| Floor | `#9ED9A4` | `#6FBF8F` | `#4E9C8C` |
| Border walls | `#FFF7EE` | `#F3E6E0` | `#E2D2D6` |

Sky edges `#BFE3DC`, sky centre `#E9F4E6`, deep colour `#7A5AA8`, shadow tint `#9A8FD0`, tee `#FFF7EE`, cup `#3E6B66`, flag `#FFC93D`, water `#7CC4E8`, deep water `#4A93D1`, foam `#FFFAF2`, reflection `#4181B8`.

| Ember canyon | Top | Lit side | Shade side |
|---|---|---|---|
| Ground | `#FF9A3D` | `#F2622B` | `#A8322E` |
| Floor | `#FFD27A` | `#F2A24B` | `#C06A3C` |
| Border walls | `#FFE9C2` | `#F7D8A8` | `#E3BD92` |

Sky edges `#2A1A1E`, sky centre `#5A2E2A`, deep colour `#5A1E3C`, shadow tint `#B07090`, tee `#FFE9C2`, cup `#5A1E3C`, flag `#7EE0D0`, water `#35B3AE`, deep water `#1F7C8E`, foam `#FFF1D0`, reflection `#1B6D7D`.

| Moon harbour | Top | Lit side | Shade side |
|---|---|---|---|
| Ground | `#7C9BEA` | `#5568D6` | `#3B3BA0` |
| Floor | `#F2CD8E` | `#D2A677` | `#A6806F` |
| Border walls | `#F8F0E2` | `#E6E0E2` | `#CFCBDA` |

Sky edges `#162136`, sky centre `#24395A`, deep colour `#1B1F6B`, shadow tint `#8080A8`, tee `#F8F0E2`, cup `#3A2F4A`, flag `#FF6B6B`, water `#2FA6B8`, deep water `#1C6A94`, foam `#DDF4F0`, reflection `#195D82`.

| Coral cliff | Top | Lit side | Shade side |
|---|---|---|---|
| Ground | `#F7A07E` | `#EC6F5E` | `#B8477A` |
| Floor | `#86D2B6` | `#62B09F` | `#4E8F90` |
| Border walls | `#FFF3E0` | `#F2E2D0` | `#DFCDC6` |

Sky edges `#F0BE9A`, sky centre `#F8E0C2`, deep colour `#7A3F9C`, shadow tint `#8FA8CC`, tee `#FFF3E0`, cup `#2F5560`, flag `#FFCB3D`, water `#4FB3D9`, deep water `#2F7FBF`, foam `#FFF7EA`, reflection `#2970A8`.

| Garden at dusk | Top | Lit side | Shade side |
|---|---|---|---|
| Ground | `#B9C76A` | `#8E9A66` | `#6F7D61` |
| Floor | `#B9C76A` | `#8E9A66` | `#6F7D61` |
| Border walls | `#F7F0DA` | `#E8DEC4` | `#D2C7B4` |

Sky edges `#3A3647`, sky centre `#42405A`, deep colour `#4A4470`, shadow tint `#6B73A6`, tee `#F7F0DA`, cup `#4E5A45`, flag `#F2542D`, water `#5E9FA6`, deep water `#3B6E8C`, foam `#EAF2DC`, reflection `#34617B`.

**As built.** Colours are mixed in linear light. The trail colours are placeholders, because the trail is not built (BALL-08). A few colours still sit outside the biome: the flag's pole, the cutout's ring, the HUD's shadow and the sparks.

#### ART-02 · The hole: Tower Stair

*Changed.* The hole of Prototype I, built again from tiles in the Rose terrace biome, with water in place of the empty stairwell.

The hole is a square stairwell, five cells by five. The tee is at the top, ten height steps above the lowest deck. The fairway goes down round the middle, climbs back up, and ends with a jump over water onto the green.

1. **Tee.** The highest tile, walled on three sides, in a corner of the square.
2. **First flight.** Two ramps down, a steep one and a gentle one.
3. **Bank corner.** A 45° wall turns the ball into the next flight.
4. **Second flight.** A steep and a gentle ramp down, onto two flat tiles.
5. **Square corner.** A plain corner, to compare with the bank corners.
6. **Third flight.** Two steep ramps, down to the lowest deck, where the ball is fastest.
7. **Bank corner.** A second bank wall, hit at the highest speed.
8. **Climb.** A steep ramp up two steps; a soft shot rolls back down.
9. **Turn-in.** A square corner that turns the ball towards the middle.
10. **Kicker.** A gentle ramp up that launches the ball.
11. **Gap.** One cell of water to fly over.
12. **Green.** One tile with the cup, a step below the kicker's lip, open towards it and walled on the other sides.

It holds what is needed to test the mechanics: ramps down and up, flat stretches, square and 45° corners, a jump onto a lower green, water and the cup.

#### ART-03 · Ready pulse

*Kept.*

The cue that the ball can be hit again (BALL-09). It comes from the ball itself and is white like the ball, with a crisp outer edge and no ring line, glow or blur. The whole cue takes 0.8 s.

- **The pop.** The ball swells to a quarter over its size within the first tenth of a second, dips a little under it and settles: one small bounce. It grows from the ground up, so it never sinks into the floor, and its shadow grows with it.
- **The echo.** As the pop peaks, a copy of the ball's outline leaves it at the swollen ball's size. It is clear at the ball and brightens evenly to white at its outer edge, which starts three quarters solid. It grows fast at first and then slows, to nearly three times the ball's size, and fades evenly to nothing as it grows.
- **Always whole.** The echo is flat to the screen and drawn over whatever stands in front of the ball, like the shot HUD (SHOT-07).

![The ready pulse in the game, from the ball coming to rest to the end of the cue](assets/screens/art-03-ready-pulse.png)

#### ART-04 · Hit pop

*Kept.*

The burst on the ball when the dot hits it (SHOT-08). It is sharp where the wall-hit drops (BALL-07) are round, to show the strength of the hit, and white like the HUD.

- **The particles.** Six flat trapezoids all round the ball, evenly spaced, with the shot's direction running between two of them, so none is in the ball's way. Each points away from the ball: its side towards the ball is about a quarter as wide as its outer side, and all four sides are straight and crisp. Long and short ones alternate.
- **The move.** They pop up just off the ball, stretched thin while they fly out fast, then slow to a drift, shorten and fade. The whole pop takes under half a second.
- **The strength.** A full-power shot gives the biggest pop; the softest shot one a little over half as big and as far.
- **Always whole.** The pop is flat to the screen and drawn over whatever stands in front of the ball, like the shot HUD (SHOT-07).

![The release in the game: the dot dives into the ball, the ball leaves and the pop flies out and fades](assets/screens/art-04-hit-pop.png)

#### ART-05 · Tiles

*New, built.*

- **Plain shapes.** A tile is flat colour on simple geometry, with no texture. Its look comes from ART-01 alone.
- **Round is round.** Hills, curves, pipes and curved walls are smooth, never faceted (TILE-12). The bumper post has 24 flat sides today.
- **One wall everywhere.** Every border wall has the same square section (TILE-03), so walls of different tiles join without a step.
- **Tee and cup.** The tee is a chalk ring on the floor, in the biome's tee colour; the cup is a plain hole in the cup colour, with the flag.
- **Offered and left off for now:** a highlight on wall edges, a contact shadow at the foot of walls, and a dark disc under the ball.

## 4 · Implementation

### 4.1 · Platform and constraints

The game is made for phones and built so it can ship on iOS, Android and the web without changing engines or tools.

#### PLAT-01 · Mobile first

*Kept.*

The game is designed for phones held in one hand. Controls, layout, text size and performance are all decided for a phone first.

#### PLAT-02 · Portrait only

*Kept.*

The game always runs in portrait and never turns to landscape. Prototype I runs on a computer, in a window with the shape of a phone held upright (PLAT-07).

#### PLAT-03 · Godot

*Kept.*

The game is built in Godot 4. We use the latest stable version when we start (4.8, released in December 2026) and stay on it for the whole prototype. Godot is MIT-licensed: there are no royalties, fees or revenue share, even for a commercial game. The only obligation is to include Godot's licence notice, for example in the credits.

#### PLAT-04 · Export targets

*Kept.*

The project is set up to export to iOS, Android and the web. Prototype I is tested in the desktop window and on the web, through itch.io, so it can also be played on a phone's browser (QA-04). Builds for iOS and Android are made locally (QA-05).

**As built.** The export presets are not in the repository yet. The web build has a page shell of its own (`web/`), built with `tools/build-web-shell.sh`.

#### PLAT-05 · GDScript

*Kept.*

All game code is written in GDScript. Godot's C# cannot export to the web yet.

#### PLAT-06 · Compatibility renderer

*Kept.*

The game uses Godot's Compatibility renderer, the one that runs on the web and on older phones. The look of 3 · Art direction needs nothing more.

#### PLAT-07 · Screen sizes

*Kept.*

The reference screen is the current iPhone Pro: 1206 × 2622 pixels, a 19.5:9 portrait shared by iPhone 17, 17 Pro and 18 Pro. The layout adapts to other shapes down to 16:9, and the hole and the HUD stay clear of the Dynamic Island and the home indicator. Prototype I's window is 402 × 874, the iPhone Pro's screen size in points.

#### PLAT-08 · Performance

*Kept.*

The game aims for 60 frames per second on the reference phone (PLAT-07) and on a mid-range phone. Where a device cannot hold 60, the game runs at a steady 30 instead: a stable lower rate feels better than one that keeps jumping between the two. The ball behaves the same at either rate (ARC-01).

**As built.** Only the cap of 60 is set. No platform has the 30 override yet.

#### PLAT-09 · Royalty-free assets

*Kept.*

Every asset (fonts, sounds, textures, models) allows commercial use without royalties, for example under CC0 or the SIL Open Font License. The licence of each asset is recorded in the repository.

#### PLAT-10 · Licence

*Kept.*

The repository is public. The code is under the PolyForm Noncommercial 1.0.0 licence, and the art, audio and documents under CC BY-NC-ND 4.0: others can read the project and play it, but not use it commercially. The owner keeps every right to sell the game. Godot's MIT notice and the licences of third-party assets are included.

#### PLAT-11 · Adjustable UI

*Kept.*

The player can make the UI's text larger or smaller, from 80% to 160% of its designed size, and can ask for less motion; the UI then changes at once instead of animating. Layouts hold at every size. Prototype I has no settings screen: the text is at its designed size, and less motion follows the device's own setting.

#### PLAT-12 · The editor is for desktop

*New, in part.*

The level editor (2.6) needs a mouse and a keyboard and a landscape window. It runs in desktop builds only, and phone and web builds leave it out. What it makes is played in portrait, like the rest of the game.

**As built.** The editor has its wide window. Nothing in the game opens it yet, and no export leaves it out.

### 4.2 · Architecture

How the code is organised: which scenes, nodes, classes and resources make up the game, what each one does, and how they talk to each other. Items ARC-01 to ARC-21 go on from Prototype I; ARC-22 to ARC-24 are what Prototype II adds. Each item gives the detail, with short code sketches that show the shape of a class, not its final code. Where something is still to build, its names are a proposal.

The architecture rests on a few ideas:

- **Small scenes, composed.** Each concept is its own scene with its own folder. A parent places its children and wires their signals: it calls down, and children signal up.
- **Values in configs.** Every value we tune lives in a `*Config` resource. No design value is written in code.
- **Rules without the game.** The shot maths, the hole rules, the level checks and the bake are plain classes that run without the scene tree, so tests can check them directly (QA-02).
- **The engine's physics, tuned.** The ball is a rigid body that Godot's physics engine moves, with the engine's settings sized for a small ball and a little code of ours for rolling resistance and the rest rule (ARC-08).
- **Shared building blocks.** Code that knows nothing about minigolf lives in `utils/`, so later prototypes and other games can reuse it.
- **A game of loops.** Each part of the game is a loop that knows how it starts and how it ends, and one main loop moves between them (ARC-17). The editor is one more loop (ARC-24).
- **Feedback built one way.** What a thing gives back for what happens to it, its sounds and its particles, is a tree of events and channels (ARC-18).
- **One look for every UI.** The game's HUD and the editor are built from the same components, each with a theme of its own (ARC-20, ARC-21).
- **A level is data.** A level is a file. The editor only changes that data, through commands; the bake turns it into the model the game plays, and nothing else knows how a level was made (ARC-22, ARC-23).

#### ARC-01 · Frame rate and physics steps

*Kept.*

- **Physics apart from drawing.** The ball's physics runs at a fixed number of steps per second (60, Godot's default), separate from how often the screen is drawn. The ball moves the same at 30 or 60 frames per second, and the simulation tests (QA-02) fire the same ball the game plays.
- **Smooth movement.** Godot's physics interpolation draws the ball between physics steps, so it moves smoothly when frames and steps don't line up.
- **A fixed cap.** The frame rate is capped at 60, also on 120 Hz screens, to save battery and make every device feel the same. Where a platform cannot hold 60, its cap is set to 30 with a project-setting override for that platform. The rate is never left to swing between the two.
- **A frame budget.** At 60 frames per second each frame has 16.6 ms. The costs to watch on a phone are the sun's shadows, the particles and the number of draw calls. The painted light is a few multiplications per pixel and no extra pass, so it costs next to nothing during play.
- **No waste per frame.** Code that runs every frame or every physics step creates no new arrays, objects or strings, and looks up no nodes: it reuses what it made at start. The one exception is the ball's collision records (ARC-08).
- **Measured, not assumed.** Debug builds show the frame rate, the frame time and the slowest recent frame (ARC-15). Before a prototype is closed, it is profiled on a real phone.

**As built.** The cap of 60 is set; no platform override to 30 exists yet. The performance overlay is not built (ARC-15).

#### ARC-02 · Folders and names

*Changed.*

```
scenes/                 one folder per scene, holding its scripts, shaders and materials
  core/                 the game, in five groups
    game/               starts everything, and joins the menu and play: game, game_cursor
    menu/               everything in front of the level: GDD 3's pages and notebooks
    play/               playing courses and levels: hole, hole_cutout, shot_controller, shot_hud,
                        level_game_loop, level_game_hud, and GDD 3's level, level_game_mode,
                        course, course_loop, journey, progress, pause_loop and more
    world/              what a hole is made of: ball, tee, cup, flag, water, tile_library,
                        hole_data, hole_build, hole_picture, biome, colour_palette,
                        level_environment, camera_rig
    editor/             level_editor, level_editor_grid, level_editor_hud,
                        level_editor_levels_window, level_editor_tabs
  debug/                scenes to look at things while building: ui_style_guide,
                        level_editor_hud_preview, soundscape_preview
utils/                  shared building blocks that know nothing about minigolf
  nodes/                tap_detector, pinch_detector, audibility, rolling_text, rolling_text_cell
  resources/            editable_config, input_config
  shaders/              dashes, glass, hairline
  scripts/              camera_frame_settings, device_screen, device_motion, screen_projection,
                        collision_3d, prism_mesher, picture_fit, clock_text, shader_warm_up
lib/                    libraries: one folder per pattern the game is built on
  loop/                 loop, game_loop, loop_controller (ARC-17)
  drag_input/           drag_input_router, draggable, draggable_3d, drag_data (ARC-11)
  feedback/             core/ and sound/: what things give back (ARC-18)
  contact_sound/        what two materials sound like in contact (ARC-09)
  occlusion/            the cutout: its probe, ring, config, parameters and shaders (ARC-07)
  parameter_animation/  numbers on their way to a target: glide, spring, planned_move
  storage/              data kept as readable files (ARC-22)
  soundscape/           the sounds of a place, for GDD 3
  filters/              filter a list by criteria, with a forgiving search (ARC-21)
  ui/                   themes/, components/ and utils/ (ARC-20, ARC-21)
  paper/                notebooks, sheets and stickers of paper, for GDD 3's front UI
resources/core/         biomes/, skies/, holes/, levels/, tile_libraries/, translations/, ui/,
                        camera/, input/, sound/, GDD 3's courses/, menu/, notebooks/ and
                        soundscapes/, and the configs in play
assets/                 files made outside Godot: audio/, cursors/, fonts/, icons/, images/
addons/                 third-party Godot add-ons: gdUnit4
tests/                  mirrors scenes/, utils/, lib/ and resources/
tools/                  lint.sh, test.sh and the web shell's build scripts
web/  docs/             the web page's shell and the documents, hidden from Godot
```

- **Scenes.** A scene, its root node and its script share one name, and every script of the game lives in the folder of the scene that owns it. A feature without nodes of its own becomes a small scene. Larger scenes keep their parts in subfolders (`ball/sparks/`, `level_editor_hud/tools/`).
- **Groups.** A scene goes in the group that says what it is for, and a group uses only the ones after it: game, menu, play, world. The editor uses only the world, and no other group uses the editor.
- **Configs.** The script of a config goes with the scene it configures (`BallConfig` in `ball/`). Generic configs go in `utils/resources/`.
- **Utils.** Files are sorted by what they extend, with no folder per item; a shared prefix keeps a feature together (`rolling_text*`).
- **Libraries.** A library is a pattern the game is built on, with a folder of its own under `lib/`. It knows nothing about minigolf, like `utils/`, but it shapes how the game's code is written instead of being a part to place in a scene. A library may build on another.
- **One-way dependencies.** Core uses utils and lib; utils and lib never use core or `scenes/`. A library may use utils. Core never refers to `scenes/debug/`.
- **Type names.** `*Config` for values tuned live (extends `EditableConfig`), `*Data` for data that is authored or passed around, `*Controller` for nodes that turn input into actions, `*Format`, `*Store` and `*Library` for data kept in files (ARC-22). Pure logic is named after what it computes (`CameraFrameSettings`).
- **Texts.** Every text a person reads is a key in `resources/core/translations/en.po`, one file per language, never words in a scene or in code. A test checks it.

#### ARC-03 · Configs

*Kept.*

Every tunable value lives in a config: a resource whose exported values can be edited while the game runs. Code that uses a config reads its values each time, or applies them again when the config sends `changed`.

```gdscript
@abstract
class_name EditableConfig
extends Resource
## Base of every *Config: its exported values can be edited live.

## Sets one exported value and says `changed`. Unknown names and wrong types are refused.
func set_value(property: StringName, value: Variant) -> void

## The exported values a panel can show, with their types and ranges.
func get_editable_properties() -> Array[Dictionary]

## The name shown to a person: "ShotHudConfig" shows as "Shot Hud".
func get_display_name() -> String
```

| Config | Holds | Used by |
|---|---|---|
| `BallConfig` | radius, mass, grip, gravity, rolling, bounce, rest rule, colour | `Ball` |
| `BallBounceParticlesConfig` | sparks, shape, fan, timing | `BallBounceParticlesFeedbackChannel` |
| `BallReadyPulseConfig` | length of the cue, size and bounce of the pop, start, reach, opacity and gradient of the echo, colour | `BallReadyPulseFeedbackChannel` |
| `FeedbackSpeeds` | the slowest speed a channel answers and the one where its answer is strongest | `FeedbackChannel` |
| `ContactSound`, `MaterialContactSoundTones` | a recording with its volume, pitch and pace; the tones of a contact and the contact speeds that pick among them | `ContactSoundPlayer`, the sound channels |
| `ShotConfig` | cancel and max-power distances, power curve, maximum speed, dive time | `ShotController`, `ShotHud` |
| `ShotHudConfig` | colour, widths, dashes, arrow, arc, opacities, fades, arming blend, arrow pop, wave, hit pop, start gauge | `ShotHud` and its parts |
| `CameraConfig` | elevation, start angle, turning, settling, flick, margin, view depth, closest zoom, zoom easing and overshoot, the zoom the ball is centred by | `CameraRig` |
| `BiomeConfig` | six small configs: `SkyConfig`, a sky shape, `AmbientConfig`, `DepthConfig`, `PaletteConfig`, `FogConfig` | `Biome` |
| `LevelEnvironmentConfig` | two small configs: `SunConfig` and `WindConfig` | `LevelEnvironment` |
| `InputConfig` | double-press time and distance, touch size, velocity window, tap time and distance, wheel zoom step and pace | `DragInputRouter`, `TapDetector`, `PinchDetector` |
| `LevelGameHudConfig` | the pill's inks and glass, margins, the slide of its digits, the guide | `LevelGameHud` |
| `UiThemeConfig` | the look of a UI, in small configs: scales, text roles, colour schemes, surfaces | the UI (ARC-20) |
| `OcclusionCutoutConfig` | radius, shade, fade time and curve, ring and glow of the cutout | `OcclusionCutout` |
| `LevelEditorGridConfig` | the lines, the frame and the highlight of the editor's grid | `LevelEditorGrid` |

Plain data that is not tuned live has classes of its own: `MaterialContactSounds`, `SoundMaterial`, and the tiles and levels of ARC-22.

World units are real metres. Colours follow ART-01: the biome colours the world; what belongs to the player carries its own colour.

#### ARC-04 · Biome and painted light

*Changed.* The place around the hole, and the light on it (SCN-05, SCN-06, ART-01). A biome is a look: sky, colours, the tone of the shadows, the gradient and the fog. What depends on the hole and not on the place, the sun and the wind, belongs to the level (ARC-10).

```
Biome (Node3D)                       biome.gd
├── Sky (BiomeSky)                   the background: its colours and its shape
│   └── WorldEnvironment             linear tone mapping, no ambient light of its own
├── Ambient (BiomeAmbient)           the tone of the shadows
├── Depth (BiomeDepth)               the ground's gradient into the deep colour
├── Palette (BiomePalette)           ground, floor, wall, tee, cup, flag, trail and water colours
└── Fog (BiomeFog)                   the heights between which the blocks fade into the sky
```

- **One part, one feature.** Each child is a `BiomePart`: it picks its small config from the `BiomeConfig`, applies it, and applies it again when it changes. A biome that leaves a part out hides it. To add a feature, add a part and a config.
- **Colours reach the hole through global shader parameters,** written through `BiomeShaderParameters` (ARC-16). The world shaders read them and never know about the biome. So one biome shows at a time.
- **Skies.** `SkyConfig` holds the colours and a sky shape holds how they run over the screen. Each kind of shape is a class of its own, with only the numbers that kind has. Ready designs are files in `resources/core/skies/`, and a person's own go to `user://skies`.
- **The fog has no colour of its own.** A block in the fog fades into the sky's colour at its own place on the screen, worked out by the same function the sky shader uses (`sky_gradient.gdshaderinc`), so it ends in exactly what is behind it, whatever the sky's shape. It looks like the block turning transparent, without the cost and the sorting of real transparency. A biome without a sky has no fog.

**The painted light.** Every world shader includes `painted_light.gdshaderinc`, which holds the rules of ART-01:

```glsl
vec3 painted(vec3 top, vec3 lit, vec3 shade, vec3 normal) {
	// side_light: 1 where the side faces the sun, 0 where it faces away
	vec3 side = mix(shade, lit, side_light(normal));
	// slopes blend to the top colour by how much they point up, cubed
	return mix(side, top, pow(facing_up(normal), 3.0));
}
```

- **One shader, several materials.** The ground, the floor, the walls, the cup and the tee use the same surface shader with a different `surface` value, which picks the colours. The ground and the floor go through `deepened`, the gradient; it leaves faces that point up alone, and the border walls skip it.
- **The sun adds no light.** In the shader it is reduced to "in the open or not", and a face shows the shadow by how much it points up: all of it on a floor, none on a wall. Border walls show no shadow at all, not even on their tops: a patch there reads as a stain.
- **Shadows are Godot's own.** One directional light casts them, up to 40 m, and 4x multisampling smooths the edges. The ball and the walls cast; the ground does not, except in a hole with water; the tee and the flag cast none. A wall on a raised deck can also shade the deck below it. Walls are low, so it is hard to see; a way to keep a wall's shadow on its own deck has not been tried.
- **The camera's view stays shallow.** Seen through a deep view, the sun's shadows band and fade (ARC-06).

**Biome files.** A biome is a JSON file with a section per part: `palette`, `sky`, `sky_shape`, `ambient`, `depth` and `fog`. A setting left out keeps its default; anything unknown refuses the file.

```json
{
  "version": 1,
  "name": "Rose terrace",
  "palette": { "ground_top_color": "#FBD3C9", "water_color": "#7CC4E8" },
  "sky": { "top_color": "#BFE3DC", "center_color": "#E9F4E6" },
  "sky_shape": { "kind": "bands", "center_height": 0.5 },
  "ambient": { "shadow_tint": "#9A8FD0" },
  "depth": { "strength": 0.16, "color": "#7A5AA8", "top_height": 0.5, "distance": 0.8 },
  "fog": { "strength": 1.0, "top": -0.1, "bottom": -0.85 }
}
```

- **`BiomeLibrary`** lists the biomes of the game (`resources/core/biomes/`) and the person's (`user://biomes`); a saved one takes the place of a shipped one with the same id. A level that names no biome, or one that is not there, gets Rose terrace.
- **`BiomeFileWatcher`** reads the shown file four times a second and hands the biome over when its text changes (EDIT-14).
- **`ColourPalette`** holds a biome's colours by key (`palette/flag_color`) and copies them into another biome. Its files go to `user://palettes` (EDIT-13).

**As built.** The heights of the gradient and of the fog are the biome's. They suit a hole whose lowest deck is at height 0, and do not follow the level.

#### ARC-05 · Hole model, tee, cup, flag and water

*Changed.* The hole the ball plays on. It is baked from the hole's tiles when it opens (ARC-23); the CSG source and its baker are gone.

```
HoleBuild (Node3D)                   hole_build.gd
├── Floor (MeshInstance3D)           the floors, the ground under them and the cup's pocket
│   └── Body (StaticBody3D)          one shape for them all, on the ground layer
├── Walls (MeshInstance3D)
│   └── Body (StaticBody3D)          one shape, on the walls layer
├── Underside (MeshInstance3D)       the bottoms of blocks and walls, for the cutout; no body
├── Tee (tee.tscn)
├── Cup (cup.tscn)                   cup.gd: ball_entered, ball_left
│   ├── Flag (flag.tscn)             waves in the wind: flag.gdshader
│   ├── Sensor (Area3D)              the lower half of the pocket
│   └── Liner (StaticBody3D)         the same half, on the "cup" layer, made of the cup's sound material
└── Water (water.tscn)               one for each layer that holds water
```

```gdscript
class_name HoleBuild
extends Node3D
## A baked hole.

@export var tee: Tee
@export var cup: Cup
## The playing surfaces and their walls, without the blocks below (SCN-03).
@export var playing_bounds: AABB
@export var out_of_bounds_height: float

var waters: Array[Water]
```

- **A fixed interface.** The rest of the game only uses `HoleBuild`, never the nodes inside it.
- **Numbered parts.** Every corner of the ground and wall meshes carries the number of the part it belongs to: the ground of one tile, or its walls, and the same for each stretch of a flexible ramp. The hole stays a few meshes, and the cutout can still tell its tiles apart (ARC-07).
- **Physics layers.** The ground is on 1, the walls on 2, the ball on 3 and the cup on 4. The walls have a physics material of their own, with more bounce (0.3) and less grip (0.1) than the floor (BALL-03).
- **The cup is real geometry.** A slow ball loses its support over the hole and falls in; a fast one crosses it and catches the far rim (BALL-05). `Cup.holds(point)` says whether a point is inside the cup. A sensor in the lower half of the pocket sees the ball: the cup sends `ball_entered` and `ball_left`. A ball that only dips over the rim never reaches the sensor.
- **The cup sounds like a cup.** A thin liner lines the lower half of the pocket and carries the cup's sound material. A ball that has fallen in touches the liner, not the floor, so its knocks and its roll down there sound hollow (BALL-06, ARC-09). A ball that lips out never meets the liner: it sounds as on the floor.
- **The flag shows the wind.** Its shader reads `wind_direction` and `wind_strength`, which the level's wind writes (ARC-10): the cloth points the way the wind blows, hangs in still air, lifts as the wind picks up, and waves more the harder it blows.
- **Water** (TILE-15). `Water` is a surface, a sensor under it that says `ball_fell_in`, and a mirror. The mirror is a second camera that copies the game's and looks at a world of its own, with the hole turned upside down and the ball that sank; the surface paints that picture, bent by its waves, at half the screen's size. The splash, the ball sinking and the sound are its feedback (ARC-18).

**As built.** The mirror draws the hole a second time. What that costs on a phone or on the web has not been measured (PLAT-08).

#### ARC-06 · Camera rig

*Kept.*

The raised isometric camera (SCN-02 to SCN-04, SCN-08, PLAT-07). It frames the whole hole, turns when the player double-presses and drags, settles on the nearest 90° view, and zooms when it is told to.

```
CameraRig (Node3D)                   camera_rig.gd: at the hole's centre, frames it
├── CameraPivot (Node3D)             camera_pivot.gd: tilted 45° down, turns and settles
│   └── Camera3D                     orthographic
└── TurnDrag (Draggable)             answers to a double press, anywhere on screen
```

```gdscript
# camera_pivot.gd
const REST_STEP: float = PI / 2.0  ## the angle between two rest views

## Eases to the nearest rest view; a quick flick carries on to the next one, never further.
func release(screen_velocity_x: float) -> void:
	var first: float = deg_to_rad(config.start_yaw_degrees)
	var here: float = nearest_rest_yaw(rotation.y, first)
	var spin: float = -_screen_to_radians(screen_velocity_x)
	var target: float = nearest_rest_yaw(rotation.y + spin * config.flick_lookahead_time, first)
	_settle_to(clampf(target, here - REST_STEP, here + REST_STEP))

## The rest view closest to `yaw`: `first` plus a whole number of 90° steps.
static func nearest_rest_yaw(yaw: float, first: float) -> float:
	return first + roundf((yaw - first) / REST_STEP) * REST_STEP
```

- **Two jobs, two nodes.** The rig stands at the hole's centre and frames it; the pivot holds both angles, the turn around the vertical axis and the tilt. The pivot turns first and tilts second, so turning never disturbs the tilt.
- **Same zoom at every angle.** `CameraFrameSettings` (in `utils/scripts/`) finds the orthographic size and offset that fit the hole's bounds over a full turn, so the ball and the HUD keep the same size on screen in every view. On phones, the hole is fitted inside the safe area, which `DeviceScreen` (in `utils/scripts/`) reports.
- **Turning.** The view follows the pointer directly while dragging; the drag direction "grabs the hole". On release it eases to the nearest of the four views; a flick goes one view further, never more (SCN-04).
- **Zoom.** `CameraRig.zoom_by(factor)` zooms in or out; `settle_zoom()` brings a zoom that passed an end back to it; `reset_zoom()` eases back to the whole hole, and `zoom_changed(zoom)` says the zoom the view is heading for (SCN-08). Zooming in divides the camera's size, and the pivot leaves the middle of the hole for the rig's `subject`, the ball, which `Hole` gives it. Zoomed in, the pivot glides to the ball on every screen frame, with the easing of the zoom, so the view follows a ball that rolls, never jumps when the ball is put back on the tee, and a turn goes around it. The camera slides back along its own axis by as much as the pivot moved along it, so it sees the same depth of the hole at every zoom.
- **The zoom's maths is plain code.** `CameraZoom` holds the zoom and its target and eases one to the other: `zoom_by`, `settle`, `reset`, `step(delta)`. It eases how many metres the screen shows rather than the zoom itself, so the hole grows at an even pace, and the easing is exponential, the same at any frame rate. Its `centring` says how much the view has left the middle of the hole: nothing at 100%, all of it from `CameraConfig.zoom_centred_at` on, smooth in between; `ease_weight(delta)` is the share of the way an easing covers in a frame, which the rig uses for the pivot too. The closest zoom, the easing time and how far a pinch may pass an end are in `CameraConfig` too.
- **A tight depth.** The camera sees only `CameraConfig.view_depth` metres, centred on the hole: the sun's shadows band when it sees much deeper.
- **Not interpolated.** The rig turns on screen frames, so physics interpolation is off for it: an interpolated camera would project screen points from where it was a tick ago.
- **Projection for the shot.** `ScreenProjection.screen_to_world(camera, point, height)` (in `utils/scripts/`) finds where a screen point lands on a horizontal plane, used to measure the pull (ARC-12); `world_to_screen` goes the other way. Neither needs the rig, only its camera.

**As built.** The view depth is 6 m today. `CameraRig.frame(bounds)` frames any bounds it is given.

#### ARC-07 · Occlusion cutout

*Changed.* It left the ball for the hole, and learnt which parts of the hole stay whole.

Keeps the ball visible when part of the hole stands between it and the camera (SCN-07). The cutout is a library, `lib/occlusion/`, which knows nothing about minigolf, so anything can use it. `HoleCutout`, a part of the hole (ARC-10), joins it with the ball and the tiles.

- **Two nodes, two jobs.** `OcclusionProbe` tells whether its target is hidden from the camera. `OcclusionCutout` opens a circle round that target while its probe says so. Both can be anywhere in the tree, and the target knows nothing about them; the probe works on its own, and each is tested on its own.
- **`OcclusionProbe`** takes its size from its `target`, the mesh that must stay visible. It casts rays each physics step from the camera to the target's centre and rim, against the physics bodies of the hole. The target is hidden when a ray meets something higher than the target's top, so the floor it lies on never counts. A low wall beside the target, on a floor no higher than its top, counts only when it covers the target's centre.
- **`OcclusionCutout`** is a small scene (`occlusion_cutout.tscn`: the node and its ring). When the probe's answer changes, a glide grows or shrinks the circle, over the config's fade time and along its curve. Each frame the cutout follows the target, tells the shaders what to cut and draws the ring. There is one cutout at a time: a second one in the tree is ignored, with a warning. A hidden cutout closes at once. It can be switched off (`is_enabled`): it then closes with its fade and stays closed, whatever its probe says. `start_again()` closes it at once, for a target that was put somewhere else.
- **Parts that stay whole.** A mesh can be made of numbered parts (ARC-05). The cutout is given the numbers of those to keep, `kept_parts`, and the circle does not open in them. A part that joins or leaves them does so over the fade time.
- **`OcclusionCutoutParameters`** is the cutout as the shaders see it: the circle's centre and radius, the height above which surfaces are cut, how whole each part stays, and the tone laid over what shows through. It owns the cutout's global shader parameters and is the only one to write them (ARC-16).
- **`occlusion_cutout.gdshaderinc`** is included by every surface that can hide something. Today that is the hole's surface shader (floor, walls, cup and tee) and the water's. The flag is left whole.
- **Measured on the ground.** A surface is cut where it hides the ground within the radius of the target, and only if it is in front of the target and higher than its top, so the floor, the low kerbs beside the ball and whatever stands behind it stay. The opening is a circle lying on the floor, which the tilted camera shows as an ellipse. A tall block in front loses only the part that covers the ball's surroundings, not everything above the ball.
- **Both sides are drawn.** A surface that can be cut draws its inner side too. The blocks of the hole are hollow, so the inside of an opened block is painted in one flat colour: it looks solid, and the sky behind it does not show.
- **The ring and the glow** are the scene's flat mesh, `OcclusionCutoutRing`, placed round the opening: an intense ring at the edge and a glow just inside it that fades towards the ball, so the eye reads the opening as a window. The mesh is drawn over everything, so the ring is always whole.
- **No dither, one see-through mesh.** The cut is a plain `discard`, which works the same in every renderer and costs little on phones. The ring's mesh is the only see-through thing it adds. The shadow pass skips the cut, so the shadows of the walls stay whole.

```glsl
render_mode cull_disabled;

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 view_ray = occlusion_cutout_view_ray(INV_VIEW_MATRIX, PROJECTION_MATRIX, world);
	if (!IN_SHADOW_PASS && occlusion_cutout(world, view_ray, kept)) {  // kept: 0 cut, 1 whole
		discard;
	}
}
```

While the circle is open, `HoleCutout` finds each frame which parts stay whole:

- **`ReachableTilesFinder`** says which tiles the ball can go on to from the one it is on. The floor beside must be level or lower along the shared edge, so the ball can drop but not climb a step, and no wall or block may close that edge. Water ends the way.
- **`KeptPartsFinder`** follows those tiles from the one under the ball, as far as they show in the circle, and keeps their ground and their walls. A tile whose ground hides the ball is cut and ends the way; walls that hide the ball are cut without their tile.

```gdscript
_cutout.kept_parts = _kept_parts.find(ball, points, top, view_ray, radius)
```

The probe casts five rays, to the centre and to four points of the rim. What shows through the opening, water too, gets a dark tone (`shade_color`, `shade_opacity`, 16%); the ball does not. The bake gives the blocks and the walls an underside, so an opened one is closed on every side (ARC-23).

**As built.** What it costs on a phone has not been measured.

#### ARC-08 · Ball physics

*Kept.*

The ball's physics (BALL-01 to BALL-05, BALL-10). The ball is a `RigidBody3D`: Godot's physics engine, Jolt, moves it and does gravity, collisions, rolling and bounces. `Ball` adds only what makes it a minigolf ball, in `_integrate_forces()`, the engine's hook into each physics step.

```gdscript
func _integrate_forces(ball_physics_state: PhysicsDirectBodyState3D) -> void:
	if is_at_rest:
		if _is_held_by_the_ground(ball_physics_state):  # on ground gentle enough to hold it
			ball_physics_state.linear_velocity = Vector3.ZERO
			ball_physics_state.angular_velocity = Vector3.ZERO
			ball_physics_state.sleeping = true
			return
		if ball_physics_state.linear_velocity.length() <= config.rest_speed:
			return
		_start_moving(ball_physics_state.linear_velocity)  # put where it can't stay: it rolls off
	var ground_normal: Vector3 = _read_collisions(ball_physics_state)  # signals the impacts on the way
	var was_grounded: bool = is_grounded
	is_grounded = ground_normal != Vector3.ZERO
	if was_grounded and not is_grounded:
		left_ground.emit()
	if is_grounded:
		_resist_rolling(ball_physics_state, ground_normal)
	_update_rest(ball_physics_state)
```

- **Engine settings for a small ball.** Jolt's defaults are sized for human-scale things and break a 21 mm ball: it sinks into the floor, cannot spin as fast as it rolls, and does not bounce below 1 m/s. The project settings name Jolt as the engine and set its penetration slop (0.5 mm), speculative contact distance (2 mm), bounce velocity threshold (0.1 m/s) and maximum angular velocity (600 rad/s).
- **Rolling.** The ball's grip on the floor makes it roll, and a shot starts it already rolling. Rolling resistance, a share of gravity's pull into the ground, slows its speed and its spin together, without ever pushing it back.
- **Bounces.** The engine bounces the ball with the ball's own bounce; walls carry more bounce and less grip of their own (ARC-05). A ball that rolls into a wall would keep spinning forwards and lose most of its speed, so it leaves the wall rolling the new way and a bank shot carries (BALL-03).
- **Impacts.** Each step `Ball` reads its contacts as `Collision3D` records (in `utils/scripts/`): where, the surface's normal, the speed into it and what was touched. A surface steeper than the ground angle is a wall, a flatter one is ground. A first touch harder than the smallest impact speed signals `wall_hit` or `landed`; losing the ground signals `left_ground`.
- **Fast and small.** Continuous collision detection is on, so a fast ball never passes through a wall.
- **At rest.** Without leaving a small spot for a short time (BALL-10): the top of a failed climb never counts; a ball held in a dip or against a wall does. On a slope gentle enough for rolling resistance to hold the ball, about 5° at the default values, the ball stays where it stops, as on real felt. The ball is then put to sleep, so the engine stops moving it until the next shot; while at rest it is held still on any slope that gentle. A ball put down where it can't stay, on a steeper slope or in the air, rolls off on its own and comes to rest like a shot ball.
- **Tuned live.** `Ball` applies its `BallConfig` to the body, its shape and its physics material at start and whenever the config changes (DBG-01).
- **Collision records.** A moving ball makes one small record per contact each step, usually one or two. That is the one exception to making nothing per step (ARC-01): a listener can keep a record, and the code that reads contacts stays simple.
- **No looking ahead.** Godot cannot run its physics ahead of time, so the path of a shot cannot be computed before it is played (DBG-03). On one machine the same shot ends within a millimetre of itself; across devices Jolt gives no such promise.
- **Why a rigid body.** A physics step of our own was built first. It worked, but it redid by hand what the engine already does, and every new kind of surface would have meant more of it. The rigid body is far less code of ours, at the cost of the preview and of exact repeats.

**As built.** The engine putting the ball to sleep also counts as coming to rest. The ball reports at most four contacts per step.

#### ARC-09 · Ball

*Kept.*

The golf ball scene (BALL-01 to BALL-10). The root is the body the physics engine moves (ARC-08), and signals what happened; each part of the ball is a child node with its own config.

```
Ball (RigidBody3D)                    ball.gd
├── CollisionShape3D                  the ball's sphere
├── Mesh (MeshInstance3D)             the white sphere, turned by the body as it rolls
├── Feedback (BallFeedback)           what the ball gives back for what happens to it (ARC-18)
│   ├── Roll                          its roll's sound (BALL-06)
│   ├── WallHit                       its knock and its sparks (BALL-06, BALL-07)
│   ├── Landing                       its thud (BALL-06)
│   ├── Shot                          the putter's swing (BALL-06)
│   └── Ready                         the pop and the echo of a ball ready to be hit (BALL-09)
└── ContactSoundSource                what the ball is made of, for its sounds (BALL-06)
```

```gdscript
class_name Ball
extends RigidBody3D
## The golf ball: a rigid body the physics engine moves. Adds rolling resistance, the rest
## rule and the signals for what happened.

signal shot_taken(velocity: Vector3)
signal came_to_rest
signal wall_hit(collision: Collision3D)
signal landed(collision: Collision3D)
signal left_ground

@export var config: BallConfig

var is_at_rest: bool = true

## Puts the ball at `point`, at rest. Used for the tee and for resets (FLOW-01, FLOW-03).
func place_at(point: Vector3) -> void:
	is_at_rest = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_position = point
	sleeping = true
	reset_physics_interpolation()  # no smear from the old position

## Sends the ball off, already rolling. Ignored unless the ball is at rest (SHOT-03).
func shoot(velocity: Vector3) -> void:
	if not is_at_rest:
		return
	is_at_rest = false
	sleeping = false
	linear_velocity = velocity
	angular_velocity = Vector3.UP.cross(velocity) / config.radius
	shot_taken.emit(velocity)
```

- **The parts listen.** `Ball` connects its own signals to its children in `_ready()`: its feedback hears the wall hits, the landings and the shots, and is told every step whether the ball rolls on the ground.
- **Feedback.** `BallFeedback` is one scene that says what happens to the ball and what answers it, built on the feedback library (ARC-18). The ball knows nothing of sounds or sparks: a new answer is one more child of an event in that scene.
- **Trail.** Not built (BALL-08). The plan: a ribbon laid on the floor in chunks, so only the last chunk is rebuilt as it grows, never cleared, coloured by the biome. `left_ground` and `landed` would make its gaps.
- **Particles.** `BallBounceParticlesFeedbackChannel` is a channel of the wall hits. A pool of three bursts of a few quads each; the strength of the hit, which the channel's speeds give, sets how many sparks a burst has and how far they fly. A shader draws each spark flat to the screen and runs its whole animation from its age, which the node counts up while a burst shows: no particle system, so it looks the same on every renderer.
- **Audio.** Sounds come from contacts between materials, built from the parts of the contact sound library, `lib/contact_sound/`, which know nothing of a ball or of feedback:
  - A `ContactSound` is one recording with its volume, pitch and pace. A `MaterialContactSoundTones` holds the tones of one kind of contact, from softest to hardest, and the contact speeds that pick among them. A `MaterialContactSounds` holds the roll, knock and thud of one pair of materials, and a `SoundMaterial` holds its pairs and a default.
  - A `ContactSoundSource`, a child of a physics body, says what the body is made of and how it moves. The ball has one; a floor or wall without one gets the ball's default sounds. A `SoundContact` pairs the moving source with the one it moves against, and tells how fast they move against each other and what that sounds like.
  - A `ContactSoundPlayer` plays one sound at a time as a small state machine: `SILENT`, `FOLLOWING` (a sound moves to the volume and pitch of the contact's strength; one that is no loop plays once each time), `CONTACT_LOST` (it plays on over the few steps the ball hops off the ground after a wall hit, then dies away) and `BURST`. Each sound channel has one, so the roll and a knock sound together.
  - The sound channels of the feedback library only route (ARC-18). A `BurstSoundFeedbackChannel` asks the two that met for their knock or their thud and tells its player to burst it; a `ContinuousSoundFeedbackChannel` follows the pair's roll for as long as it is played. The swing's channel is given its tones, since a putter is no body. The players are not positional: with a far orthographic camera, 3D distance means nothing. The drop into the cup is the ball's thud on the cup's material (ARC-05).
- **Ready pulse.** `BallReadyPulseFeedbackChannel` is the channel of the ball being ready: played, it runs the pulse once; stopped, by a shot or a placing, it ends at once with the ball as it was. It runs the cue of ART-03 from one number, how far through it is: it tells the ball's shader how big to draw the ball for the pop, so the mesh the body rolls is never moved, and sizes and fades a quad whose shader draws the echo flat to the screen, over everything. `BallReadyPulseConfig` says how big the pop and the echo are at any point of the cue, so the shape of the cue is tested without a scene. `Ball.show_ready()` plays it; it stops, and the mesh is put back, when the ball leaves rest or is placed. The ball does not play it by itself: only the level game loop knows whether a ball at rest is ready, holed or lost (ARC-14).

**As built.** The sparks are four small classes under `ball/sparks/`. `BallConfig` has no file: the ball makes its own with the default values.

#### ARC-10 · Hole in play

*Changed.* One hole in play: its model, a biome and an environment, with the ball, the camera, the shot and its HUD (LVL-01, FLOW-04, SCN-05). `Hole` only places and wires its children. It has no rules: what the hole's status is and what happens next belong to the level game loop (ARC-14).

```
Hole (Node3D)                         hole.gd
├── Biome
├── LevelEnvironment                  the level's sun and wind
│   ├── Sun (LevelSun)                where the sun stands, and its shadows
│   │   └── ShadowCaster (DirectionalLight3D)
│   └── Wind (LevelWind)              where the wind blows, and how hard
├── BiomeFileWatcher                  shows the biome's file as it changes (EDIT-14)
├── (HoleBuild)                       baked from the hole when it opens
├── Ball
├── HoleCutout                        keeps the ball visible (SCN-07, ARC-07)
│   ├── OcclusionProbe                tells when the ball is hidden from the camera
│   └── OcclusionCutout               opens the circle round it
├── CameraRig
├── OutOfBounds (Area3D)              a wide sensor below the hole
├── ShotController
└── ShotHud
```

```gdscript
class_name Hole
extends Node3D

## The ball dropped below the hole, or fell into its water (FLOW-04).
signal ball_fell_out
## Another hole is in place, with another tee and cup.
signal build_changed

@export var environment: LevelEnvironmentConfig

func open_file(path: String) -> void
func open_hole(hole: HoleData) -> void
func show_biome(id: StringName) -> void
func apply_environment(config: LevelEnvironmentConfig) -> void
## Puts the ball back on the tee, at rest (FLOW-01, FLOW-03).
func reset() -> void
func set_shooting_enabled(is_enabled: bool) -> void
```

- **Any hole.** `Hole` opens a hole file or a `HoleData`, bakes it, and shows the biome it names. Another one can take its place while it runs, as the editor's play-test will need (EDIT-17).
- **Lost ball.** A wide sensor lies below the hole, its top at the hole's out-of-bounds height, 25 cm below the lowest floor. A ball that drops into it, or into water, makes `Hole` send `ball_fell_out`. Nothing is checked every frame.
- **No cutout in the cup or in the water.** `Hole` switches its cutout off when the cup says the ball entered, and on again when it left; and off when the ball falls into the water, until it is back on the tee. A reset closes the circle at once (SCN-07, ARC-07).
- **The level's environment.** `LevelEnvironmentConfig` is made of one small config per feature, `SunConfig` and `WindConfig`, and `LevelEnvironment` has one child part for each, built like the biome's (ARC-04). One environment is in the tree at a time, because what it gives the shaders is global; a part that leaves the tree takes what it wrote with it.
- **The sun.** `LevelSun` gives the world shaders `sun_direction`, which picks the lit sides, and `sun_shadow_strength`. The shadow caster under it is turned the same way and adds no light, so the lit sides and the shadows always agree. By default the sun stands 22.5° off the grid and 45° high.
- **The wind only shows.** It turns and waves the flag. It does not push the ball.

**As built.** The sun and the wind are one file for every hole: a hole file has no place for them. A level of GDD 3 can bring its own (LVL-08 there).

#### ARC-11 · Input: router and draggables

*Kept.*

One input layer turns mouse and touch into the same gestures (SHOT-01, SCN-04, SCN-08, FLOW-03). Nothing in it knows about golf: the drags are a library, `lib/drag_input/`, and the tap and pinch detectors live in `utils/`. A loop's controller holds its router and detectors (ARC-17), so they take input only while that loop has the focus.

- **One path.** Godot turns the mouse into touch events, so the router only handles touch, and the desktop runs the phone's code.
- **Gestures.** A press and drag; a double press and drag (two presses close in time and place); a tap with two or more fingers, all lifted soon after the first went down and none moved (`InputConfig.tap_time` and `tap_distance`); a pinch of two fingers.
- **Router and tap detector.** The `DragInputRouter` follows only the finger of the drag. A separate `TapDetector` counts fingers for taps and reports `tapped(finger_count)`. It watches touches without taking them, and the router turns it off while a drag is taken, so a shot or a turn never ends in a reset. A second finger cancels the drag and turns it back on, so a two-finger tap that starts on the ball still resets.
- **Pinch detector.** A `PinchDetector` follows two fingers and reports `pinched(factor)` and `pinch_ended`: how much the fingers spread since the last event. A pinch starts once a finger moves past `InputConfig.tap_distance`, so a gesture is a tap or a pinch, never both. A third finger, a lost touch, losing focus or being turned off ends it. On desktop and the web, the mouse wheel, a trackpad pinch (`InputEventMagnifyGesture`) and a trackpad scroll (`InputEventPanGesture`) are each a whole short pinch, `pinched` then `pinch_ended`, and are ignored while a finger is down. A browser sends a trackpad's scroll and pinch as a burst of wheel notches, so notches closer than `InputConfig.wheel_notch_time` count for less. It watches touches without taking them, like the tap detector; the wheel and the trackpad it takes, after the UI had its turn.
- **One finger alone drags.** The router counts the fingers down and starts a drag only for a press with no other finger down. A pinch finger lifted and put down again, with the other still down, therefore aims nothing.
- **`Draggable`** is a node component added to whatever can be dragged. It says which gesture it answers to and where it can be grabbed. `Draggable3D` can only be grabbed within a circle around a 3D node on screen, at least `InputConfig.min_touch_size` across.
- **The router only reads.** It turns touches into events (`drag_offered`, `drag_started`, `drag_moved`, `drag_ended`, `drag_cancelled`) and knows no draggable.
- **Draggables connect.** A draggable is given its router (`Draggable.router`) and connects itself; without one it is never dragged. Whoever wires a part of the game hands its router to the draggables under it (`Draggable.connect_all_in`). There is no global group, so two routers never feed each other's draggables.
- **Who gets a drag.** On each press, the router offers the drag. Every connected, enabled draggable that accepts it bids on the drag itself (`DragData.bid`); the highest priority keeps it (`DragData.taker`). Every draggable hears the events that follow, and only the taker passes them on. The shot answers to a single press and the camera to a double press, both anywhere on screen.
- **UI first.** The router listens to unhandled input, so on-screen controls, such as the editor's, take their events first. The game's own buttons are not such controls: Godot's buttons answer the mouse, not a finger, so a control of the UI follows its finger itself and stops the press there (ARC-21).
- **Cancel.** Losing focus or going to the background mid-drag cancels the drag. So does a second finger: the gesture is then a possible multi-finger tap, so a reset never starts a shot, and fingers pressed within `tap_time` after it start no drag. A Draggable disabled or taken out of the tree mid-drag cancels its own drag and gives it up. A router turned off, as when its loop loses the focus, cancels the drag under way. A lift can be lost (released outside the page): the finger pressed again starts afresh. A press with another finger counts as a second finger, so that one press is lost and the next one drags.

```gdscript
class_name DragInputRouter
extends Node
## Reads one finger's touches and says what it does. It knows nothing about who listens.

signal drag_offered(drag: DragData)    # a finger went down: listeners bid for the drag
signal drag_started(drag: DragData)
signal drag_moved(drag: DragData)
signal drag_ended(drag: DragData)
signal drag_cancelled(drag: DragData)
```

```gdscript
class_name Draggable
extends Node
## Lets its owner be dragged. It connects to the router it is given, bids for the drags it
## accepts, and passes on the one it takes.

signal drag_started(drag: DragData)
signal drag_moved(drag: DragData)
signal drag_ended(drag: DragData)
signal drag_cancelled(drag: DragData)

@export_range(1, 2) var press_count: int = 1  ## 1 for a press, 2 for a double press
@export var priority: int = 0
@export var enabled: bool = true

var router: DragInputRouter                   ## connects on set
```

```gdscript
# DragData: who took the drag
var taker: Draggable
func bid(draggable: Draggable) -> void   # the highest priority keeps it
func release() -> void                   # the taker gives it up
```

**As built.** `Draggable3D` exists and is tested, but no scene uses it: the shot's drag is a plain `Draggable`.

#### ARC-12 · Shot

*Kept.*

Turns a pull-back into a shot (SHOT-01 to SHOT-03). `ShotController` has its own `ShotDrag`, a `Draggable` taken anywhere on screen. It measures the pull, from where the finger went down to where it is, on the ball's horizontal plane, and on a release past the cancel distance shoots once the HUD's dot has dived into the ball (SHOT-08).

```gdscript
class_name ShotController
extends Node

## 0 up to the cancel distance, rising to 1 at the max-power distance, then staying at 1.
static func power_at(pull_distance: float, shot_config: ShotConfig) -> float:
	var share: float = inverse_lerp(
		shot_config.cancel_distance, shot_config.max_power_distance, pull_distance
	)
	return pow(clampf(share, 0.0, 1.0), shot_config.power_exponent)
```

- **The shot's maths** are static functions of `ShotController`: whether a pull is armed, its power, and the velocity it gives. They need no scene, so tests call them directly.
- **`AimData`** is the shot being aimed. It holds only the ball's centre, where the finger went down, the pull and the config; direction, power, whether a release would shoot and the velocity are worked out from them, so they always agree.
- **Signals.** `aim_started`, `aim_changed`, `aim_cancelled`, `shot_released` and `shot_fired`. The HUD listens to them.
- **The dive.** A release past the cancel distance emits `shot_released`; the ball is shot, and `shot_fired` emitted, `ShotConfig.dive_time` later, counted in physics steps (SHOT-08). The delay changes when the ball leaves, so the controller owns it and the HUD only draws it. Until then a new drag is ignored, and `cancel()` or a ball that left rest drops the shot with `aim_cancelled`. With a dive time of zero the ball is shot on the release.
- **Only at rest.** A drag that starts while the ball moves is ignored (SHOT-03).
- **Switched off.** `ShotController.enabled` off, no pull-back aims or shoots, and the shot being aimed or on its way is dropped. The level passes it on as `Hole.set_shooting_enabled`, for the level game loop to use while the ball is holed (ARC-14).
- **No predictor.** The path of a shot cannot be computed ahead (ARC-08), so the trajectory preview waits (DBG-03). The keyboard aim gives the controller exact shots instead (DBG-04).

#### ARC-13 · Shot HUD

*Kept.*

The aiming HUD (SHOT-04 to SHOT-07, SHOT-09): cancel circle, drag dot and dashed line, direction arrow and power arc round the ball, and the start gauge where the finger went down.

- **One scene per shape.** `ShotHud` places six parts: `CancelCircle`, `PowerArc`, `DirectionArrow`, `DragLine`, `DragDot` and `StartGauge`. Each is a small scene that extends `ShotHudPart`: one flat quad whose shader draws the shape mathematically, crisp at any resolution. Every width, length and opacity is a shader value set from `ShotHudConfig`.
- **Shadows.** The sun's shadow map is too coarse for lines a few millimetres wide, so the HUD casts none. Each part but the start gauge has a shadow copy instead: the same scene with `is_shadow` on, drawn dark and with the normal depth test, under a `Shadows` node that `ShotHud` shifts down to the ground and along the rays of the level's light (SHOT-07, ARC-10).
- **Over everything.** The parts are drawn right in front of the camera's depth, so walls in front never hide the HUD (SHOT-07). The shadow copies are not.
- **`ShotHudLayout`** works out where every part goes from an `AimData`: whether the shot is armed, the start of the line, the arrow's start and length (its tip mirrors the pointer), and where the arc starts and how far it runs. It is plain code, so tests can check it.
- **Animated by the parts.** A part animates itself when the shot arms or disarms: the circle and the dot blend between faint and solid, the arrow pops, and the circle's shader runs the wave from the angle where the dot crossed. The dashes flow on the shader's own clock.
- **Appears on a real pull.** A press shows nothing, and plays nothing, until the pull is longer than a small `show_distance`, so a tap, or the first press of the double press that turns the view, never flashes the HUD. It fades in on the first move and fades out where the shot was taken.
- **The start gauge.** `AimData` carries where the finger went down, and the layout says where the gauge goes, whether the drag started far enough from the ball for it to show (`ShotHudConfig.gauge_hide_distance`) and whether the pull is at full power. Its shader turns the quad to face the camera, like the hit pop's, and its circles are the two distances times `ShotHudConfig.gauge_scale`. The gauge has no shadow copy (SHOT-09).
- **The dive.** On `shot_released` the HUD fades, but the dot and its line stay solid: `ShotHudLayout.dive_to()` moves the pointer towards the ball and the two parts follow it, over the shot's dive time (SHOT-08). On `shot_fired` they hide.
- **The hit pop.** `ShotHudHitPop` is one more quad, flat to the screen and over everything, whose shader draws every particle of ART-04. It plays on `shot_fired` with the shot's direction and power, counts its own age, and works the particles' size and place out from `ShotHudConfig`.

**As built.** The HUD floats 2 mm above the ball's centre. Its three sounds (show, arm, disarm) are plain audio players in the scene, with one volume in `ShotHudConfig`.

#### ARC-14 · Level game loop

*Kept.*

The game's flow while a level is played (FLOW-01 to FLOW-05): a loop (ARC-17), and the one the game starts with. `LevelGameLoop` holds the `Hole`, tells a `LevelGameState` what the ball and the cup report, and acts when the status changes.

```gdscript
class_name LevelGameState
extends RefCounted
## What is going on in the hole, from what the ball, the cup and the level report.

signal changed(status: Status)
signal shots_changed(shots: int)
signal seconds_changed(seconds: int)

enum Status { READY, ROLLING, HOLED, LOST }

var status: Status = Status.READY
var shots: int = 0
var elapsed: float = 0.0

func ball_shot() -> void          # ROLLING, one more shot
func tick(delta: float) -> void   # the time, from the first shot until holed
func ball_entered_cup() -> void   # remembered
func ball_left_cup() -> void      # forgotten: the ball lipped out
func ball_stopped() -> void       # HOLED when it is in the cup, READY otherwise
func ball_fell_out() -> void      # LOST
func reset() -> void              # READY, no shot and no time
```

```gdscript
class_name LevelGameLoop
extends Loop
## Start straight into the hole, reset on request or when the ball is lost, end when holed.

## How the loop ends: the ball was holed.
const HOLED: StringName = &"holed"

@onready var hole: Hole = %Hole

func _ready() -> void:
	hole.ball.shot_taken.connect(_state.ball_shot.unbind(1))
	hole.ball.came_to_rest.connect(_on_ball_came_to_rest)
	hole.build.cup.ball_entered.connect(_state.ball_entered_cup.unbind(1))
	hole.build.cup.ball_left.connect(_state.ball_left_cup.unbind(1))
	hole.ball_fell_out.connect(_state.ball_fell_out)
	_state.changed.connect(_on_state_changed)
	level_controller.reset_requested.connect(reset)
	Draggable.connect_all_in(hole, level_controller.drag_input_router)

func _start(_data: Dictionary) -> void:
	reset()
```

```
LevelGameLoop (Loop)
├── LevelGameController (LoopController)   reset_requested
│   ├── DragInputRouter                    feeds the shot and the turn of the view
│   ├── TapDetector
│   └── PinchDetector
├── Hole
└── HudLayer (CanvasLayer)
    └── LevelGameHud                       the shots and the time (ARC-19)
```

- **The state holds the rules.** `LevelGameState` is plain code without nodes, so tests tell it what happened and read its status (CODE-04). It says `changed` only when the status really changes, so each thing is reported once.
- **Ready.** When the ball comes to rest and the status is `READY`, the loop tells the ball to show its ready pulse (BALL-09). A holed or lost ball gets none, and neither does a reset, which is no rest.
- **Holed out.** The ball comes to rest while it is in the cup. A ball that dips in and lips out leaves the cup again, and never rests there (BALL-05).
- **Lost.** The level reports that the ball fell out (ARC-10). The loop resets the hole at once (FLOW-04).
- **Zoom.** The loop gives the pinches of its controller's `PinchDetector` to the level's camera rig (`Hole.camera_rig`), settles the zoom when a pinch ends, and gives the rig's zoom to the HUD. A reset eases the view back to the whole hole (SCN-08, HUD-02).
- **Reset.** The loop's controller, `LevelGameController`, asks for a reset on the `reset` input action (R) or a two-finger tap. The loop puts the ball back on the tee, and the state back to `READY`.
- **Holed.** After a short pause for the drop sound, the loop ends with `HOLED`. What comes next is the main loop's word (ARC-17). A reset during the pause calls the end off.
- **No shot once holed.** Shooting follows the status: the loop turns it off in the level (`Hole.set_shooting_enabled`) whenever the status is `HOLED`, so a pull-back during the pause cannot shoot the ball out of the cup, and on for every other status, so a reset turns it back on. The reset input and the turn of the view stay.
- **Shots and time.** The state counts them (FLOW-05): a shot on `ball_shot`, and the time in `tick`, which the loop calls on every physics step while its controller is on, so the time runs as the ball does and waits while the player cannot play. The state says `shots_changed` on each shot and `seconds_changed` on each new whole second, and the loop connects both to its HUD, so the HUD does no work between two changes.
- **No autoloads.** Prototype I needs none: parents wire their children.

**As built.** The loop can now also be started with a `Level` of GDD 3, and ends with `COMPLETED` or `FAILED`, by the level's rules, in place of `HOLED` (RULE-05, ARC-26 there). A hole started alone is played to hole out. The pause before the end is `hole_out_delay`, an export of the loop (1 s), not a config value. The loop also has `status_changed`, `get_status()` and a public `reset()`.

#### ARC-15 · Debug tools

*Not built.*

None of this exists yet: there is no `DebugGame`, config panel, keyboard aim or performance overlay, and every build starts `Game`. The plan stays: a debug build starts a `DebugGame` scene that holds the real game and adds the tools around it, and release builds leave `scenes/debug/` out. The biomes panel of the editor takes the Biome Lab's place (EDIT-13).

`scenes/debug/` holds two scenes to run on their own: `ui_style_guide`, with every UI component in its themes, and `level_editor_hud_preview`, the editor's screen over made-up levels.

#### ARC-16 · Global shader parameters

*Changed.* The mechanism stays; the list of parameters follows the painted light, the skies, the water and the level's environment.

Values many shaders share. A global shader parameter is a value every shader can read, whatever material it belongs to, so one write reaches the whole world and the shaders never know who wrote it.

Each parameter lives in three places that must agree: a declaration in the project settings, with the value it has before anyone writes it; a `global uniform` of the same name in a shader; and one owner that writes it.

The world's parameters, the biome's and the level's environment's, go through one gate, `BiomeShaderParameters`. It names every one of them as a constant and has the only function that writes them, so code never spells a name by hand and no other script calls the `RenderingServer` for them. It also remembers what it wrote, because the `RenderingServer` cannot be asked without a screen: that is how the tests check the values.

The parameters and their owners:

| Parameter | Written by | Read by |
|---|---|---|
| `ground_…`, `floor_…` and `wall_…`, each with<br>`top_color` `lit_color` `shade_color` | `BiomePalette` | the hole's model |
| `tee_color` `cup_color` `flag_color` | `BiomePalette` | the hole's model, flag |
| `trail_color` | `BiomePalette` | nothing yet (BALL-08) |
| `water_color` `water_deep_color`<br>`water_foam_color` `water_reflection_color` | `BiomePalette` | the water |
| `ambient_shadow_tint` | `BiomeAmbient` | every world shader |
| `depth_strength` `depth_color`<br>`depth_top_height` `depth_distance` | `BiomeDepth` | every world shader |
| `fog_strength` `fog_top` `fog_bottom` | `BiomeFog` | every world shader |
| `sky_…`: the sky's colours, its shape and its disc | `BiomeSky` | every world shader |
| `sun_direction` `sun_shadow_strength` | `LevelSun` | every world shader |
| `wind_direction` `wind_strength` | `LevelWind` | flag |
| `cutout` `cutout_min_height`<br>`cutout_kept` `cutout_shade` | `OcclusionCutoutParameters` | the hole's model, the water |

#### ARC-17 · Loops

*Kept.*

The game is made of loops: a level being played, and later the editor and the menus. A loop knows how it starts and how it ends, and nothing about the other loops. One main loop holds the loop being played, listens to it, and starts the next one when it ends. The pattern is a library, `lib/loop/`.

```gdscript
class_name Loop
extends Node
## One part of the game, with a start and an end.

## The loop is over. `outcome` says how; `data` carries what the next loop needs.
signal ended(outcome: StringName, data: Dictionary)

var is_running: bool

func start(data: Dictionary = {}) -> void                          # calls _start
func end(outcome: StringName, data: Dictionary = {}) -> void       # calls _end, says ended
func _start(_data: Dictionary) -> void                             # each loop: how it starts
func _end() -> void                                                # each loop: how it tidies up
```

```gdscript
class_name GameLoop
extends Node
## The main loop: it plays one loop at a time and moves between loops.

signal loop_changed(loop: Loop)
## A loop ended with an outcome that leads nowhere: the game is over.
signal finished(outcome: StringName, data: Dictionary)

func add_loop(loop_name: StringName, scene: PackedScene) -> void
func add_transition(from: StringName, outcome: StringName, to: StringName) -> void
func start(loop_name: StringName, data: Dictionary = {}) -> void
func get_active() -> Loop
```

```gdscript
class_name Game
extends GameLoop
## The main scene of release builds: the game's loops and how one leads to the next.

func _ready() -> void:
	add_loop(LEVEL, LEVEL_GAME_LOOP)
	if not can_close:
		add_transition(LEVEL, LevelGameLoop.HOLED, LEVEL)
	finished.connect(get_tree().quit.unbind(2))
	start(LEVEL)
```

```gdscript
class_name LoopController
extends Node
## Where a loop's input comes in. Off until its loop is given the focus.

var enabled: bool = false
```

- **Controllers.** A loop's controller is the one place where its input comes in. It turns keys and touches into what the player asks for (`reset_requested`), and the loop decides what to do. `Loop.controller` names it; a loop that takes no input has none.
- **Focus.** Only the loop being played has the focus: the main loop gives it, the loop turns its controller on, and off when the loop is replaced or the game finishes. Off, neither the controller nor the nodes under it (the router, the tap detector) receive input, and a drag under way is cancelled. This is how a pause will take the input away from a level that stays alive.
- **The main loop is called `GameLoop`.** Godot already has a class named `MainLoop`.
- **Loops end with an outcome.** A loop calls `end()` with a name for how it ended (`HOLED`) and the data the next loop needs. Ending a loop that is not running does nothing.
- **Transitions.** `add_transition(from, outcome, to)`: when `from` ends with `outcome`, `to` starts with the data `from` ended with. The loop that ended is freed. A loop that leads to itself is started again without being rebuilt.
- **The end of the game.** An outcome without a transition finishes the main loop. `Game` then closes the window (FLOW-02).
- **The one platform branch.** A browser tab and a phone app cannot close themselves, so there `Game` leads the holed level back to itself, and the hole starts again (FLOW-02). `Game.can_close` holds that answer.
- **Nesting.** The main loop is not a loop itself. A loop can hold loops of its own since Prototype III: ARC-25 in GDD 3 says how. A loop shown over another one, as an options menu over a level, is left for the milestone that needs it.
- **Inside a loop.** What happens while a loop runs is the loop's own business: a reset starts the hole again without ending the level loop.

**As built.** With the landing page of GDD 3, `Game` is no longer a `GameLoop`: it holds the level loop and the menu loop itself, both always alive, and gives one of them the focus. `GameLoop` stays in the library. `Game` also holds a `GameCursor`, which draws the game's own mouse pointer, sized by the width of the window. There is no debug build yet, so `Game` is the main scene of every build.

#### ARC-18 · Feedback

*Kept.*

Things in the game answer what happens to them: a ball that hits a wall knocks and throws sparks. The pattern is a library, `lib/feedback/`, so that every such answer is built the same way and a new one is a node added to a scene.

```
Feedback                    everything one thing gives back: the ball's, later a cup's or a bumper's
└── FeedbackEvent           one thing that happens to it: a wall hit, a landing, a roll
    └── FeedbackChannel     one answer to it: a sound, a burst of particles
```

```gdscript
class_name FeedbackCue
extends RefCounted
## What happened, for whatever answers it.

var subject: Node3D      # what it happened to
var other: Object        # what was touched, for what it is made of
var point: Vector3       # where
var direction: Vector3   # which way: off the surface, or where the thing goes
var speed: float         # how fast the two met

static func from_collision(collided: Node3D, collision: Collision3D) -> FeedbackCue
static func from_launch(launched: Node3D, velocity: Vector3) -> FeedbackCue
```

```gdscript
class_name FeedbackEvent
extends Node3D
## One thing that happens. Its children are the channels that answer it.

func play(feedback_cue: FeedbackCue) -> void   # it happened; every step, for what lasts
func stop() -> void                            # it is over: ends what still plays
```

```gdscript
class_name FeedbackChannel
extends Node3D
## One answer. It knows how to play it, not when.

@export var speeds: FeedbackSpeeds   # empty: every cue, at full strength

func play(feedback_cue: FeedbackCue) -> void
func stop() -> void

func _play(_feedback_cue: FeedbackCue, _strength: float) -> void   # each channel writes its own
func _stop() -> void                                               # for an answer that can be ended
```

```gdscript
class_name BallFeedback
extends Feedback
## What the ball gives back: the game's words for what happens to it.

func hit_wall(collision: Collision3D) -> void
func land(collision: Collision3D) -> void
func shoot(velocity: Vector3) -> void
func roll_on(ground: Object) -> void
func leave_ground() -> void
func become_ready() -> void
func stop_being_ready() -> void
```

```
Feedback (BallFeedback)
├── Roll      └── Sound       ContinuousSoundFeedbackChannel
├── WallHit   ├── Sound       BurstSoundFeedbackChannel            sound = KNOCK
│             └── Particles   BallBounceParticlesFeedbackChannel   speeds, config
├── Landing   └── Sound       BurstSoundFeedbackChannel            sound = THUD
├── Shot      └── Sound       BurstSoundFeedbackChannel            tones = the swing's
└── Ready     └── ReadyPulse  BallReadyPulseFeedbackChannel        config
```

- **What feedback is.** An answer to something that happens to a thing, that shows or sounds and changes nothing in the game: a sound, a burst of particles, a pulse, a flash, later a rumble or a shake. Every such answer is a channel under the thing's `Feedback`, and the thing itself holds no effect nodes and plays none: it only says what happened. What shows a state for as long as it holds and takes part in play, as the shot HUD does while the player aims, is not feedback.
- **Three levels.** A feedback, its events, their channels, and nothing else in that tree: a child of the wrong kind is reported as an error.
- **The game says what happens.** A feedback of the game, such as `BallFeedback`, extends `Feedback` with one method per event, in the game's words, and turns what it is given into a cue. An event does not say when it happens; it says what answers it.
- **One cue for every channel.** To what, against what, where, which way and how fast. Each channel takes what it needs. The cue carries its subject, so no channel is wired to the thing it speaks for.
- **One verb.** A channel is played. One that answers once plays once; one whose answer lasts, as a roll's sound, is played every step. `stop` ends an answer still playing, in the channel's own way: the roll's sound dies away, the ready pulse is cut at once. It does nothing to an answer that is over.
- **What moves without touching.** A sound channel with set tones follows the cue's own speed when nothing is touched, as a notebook that slides (GDD 3 FRONT-08).
- **A channel knows how, not when.** Whether a cue is fast enough, and how strong the answer is from 0 to 1, come from the channel's `FeedbackSpeeds`, set in the scene: its base decides, and the channel only plays at the strength it is given. So a soft touch can knock without throwing sparks (BALL-07). The sound channels take no speeds: how loud a speed is depends on the two materials, which the contact sounds say (ARC-09).
- **Channels are named for how they play.** `BurstSoundFeedbackChannel`, `ContinuousSoundFeedbackChannel`: the library's names say how an answer plays, and the game's event names say what happened. A channel is set up in the scene by its parameters; a thing needs no sound script of its own.
- **Long names, no doubt.** Every channel class ends in `FeedbackChannel`, and code says `feedback_cue`, `feedback_channel` and `feedback_event` in full.
- **One folder per kind of answer.** `core/` holds the three levels, the cue and the speeds, and knows no kind of answer. `sound/` holds the two sound channels, which play the contact sounds of `lib/contact_sound/`. A kind depends on the core only, never on another kind.
- **The looks are the game's.** What a burst of particles or a pulse looks like is not the library's: the ball's sparks and its ready pulse are channels in the ball's folder that extend `FeedbackChannel` and draw (ARC-09). What such a channel needs of its thing beyond the cue, as the pulse needs the ball's mesh, its feedback hands it.
- **Later kinds.** A rumble on a phone or a shake of the view would be one more folder and one more channel, added to the events that want it.

#### ARC-19 · Level game HUD

*Kept.*

The pill with the shots and the time (HUD-01), the zoom beside it (HUD-02) and the help button with its gesture guide (HUD-03). `LevelGameHud` is a `UiRoot` (ARC-20) on a `CanvasLayer` of the level game loop, so what is under it is drawn with the UI theme, over the sky of the level. It holds the player's settings, at their defaults until the game has a settings screen, and sets less motion from the device's own setting. It shows what it is told and knows nothing about the rules.

```gdscript
class_name LevelGameHud
extends UiRoot
## The HUD of a level being played: a small glass pill with the shots and the time.

func show_shots(shots: int) -> void
func show_time(seconds: int) -> void
func show_holed(is_holed: bool) -> void
## Shows the zoom as a percentage, or nothing at 100%.
func show_zoom(zoom: float) -> void
## Picks the ink that reads over `background`: light on a dark one, dark on a light one.
func use_ink_for(background: Color) -> void
## Puts the pill in the top left corner of `safe_area`.
func place_in(safe_area: Rect2) -> void
```

- **Glass.** One quad with a small canvas shader, `glass.gdshader`, in `utils/shaders/`: any panel of the UI can be given it as its material (ARC-21). It reads the screen behind the pill from a smaller copy of it, a few times around each pixel, which blurs it at a low cost in the Compatibility renderer (PLAT-06). The same shader draws the pill's shape and its hairline. A `BackBufferCopy` copies the screen around the pill only, so a phone never copies its whole screen for it.
- **Ink.** The loop gives the HUD the top colour of the biome's sky, and `LevelGameHudConfig` picks the ink by how bright it is. No biome file says which ink to use.
- **Place.** The HUD asks `DeviceScreen` for the safe area and puts the pill in its corner, again when the window changes (PLAT-07).
- **Digits.** `RollingText` (in `utils/nodes/`) shows a text as one `RollingTextCell` per character, and only the characters that change slide. Every digit takes the width of the widest one, so the pill does not shake as the time runs.
- **Zoom.** A second, small pill right of the first, in no container of the pill's, so the pill keeps its size: its own glass (the same shader, with its own copy of the screen behind it), an icon and a `RollingText`, which is never animated here and gives the digits their even width. It shows the zoom the view is heading for, rounded to `LevelGameHudConfig.zoom_step` (`zoom_percent`), and fades in and out over `zoom_fade_time` (HUD-02). The glass draws what is behind it whatever its node is tinted with, so the fade also sets the shader's `opacity`. Faded out, it is hidden, so nothing is copied for it, and it keeps its last number, so it never counts down to 100% on its way out.
- **Guide.** `GestureGuide` is a part of the HUD with a folder of its own, `gesture_guide/`: the help button, the card and one `GestureGuideRow` for each gesture (HUD-03). It is built from the UI's components (ARC-21). The HUD gives it its config, and puts it in the top right corner of the safe area.
  - **Presses.** The button is a `UiIconButton`, which takes its own presses (ARC-21), so a press on it never aims a shot or turns the view. The loop turns the HUD's presses off when it loses the focus. The guide opens or closes when the button says `pressed`, and asks it to turn its question mark into a cross, or back.
  - **Reveal.** One value, from 0 to 1, is the card's way in from the right edge of the screen, in the time the theme gives. Away, the card is hidden, so nothing is copied for its glass and its pictures stop.
  - **Card.** The card is a `UiPanel` of the card surface with a `UiDividedList` of rows in it, and it and the button are given the glass as their material. One `UiBackdrop` serves the two. The card is dark over every sky, so the HUD gives its rows the theme for the card's own colour, and they stay light over a light sky.
  - **Pictures.** Each picture is one quad whose shader draws its gesture at a `phase` of its loop, from 0 to 1, with shapes worked out from distances, so it is sharp on any screen. What the four share (the hand, lines, rings) is in `gesture_icon.gdshaderinc`. The guide moves the phase of every row while the card shows.
- **Font.** Jost Light, in `assets/fonts/`, under the Open Font License (PLAT-09).
- **Tuned live.** The pill's inks and glass, margins, the slide time, and the guide's gap and loop time are in `LevelGameHudConfig` (ARC-03); the guide's look is the UI theme's.

#### ARC-20 · UI theme

*Kept.*

The look of the UI is not written on its nodes. It lives in one theme, built in three layers as a design system is, in `lib/ui/themes/`; the game's values are `.tres` files in `resources/core/ui/`.

- **Scales.** `UiScalesConfig` holds a few steps of each measure: text sizes (`XS` to `XL`), spaces, corner radii (`SM`, `MD` and `FULL`, which rounds a box into a pill) and times (`FAST`, `NORMAL`, `SLOW`). It also holds the font, Jost, a variable font. Nothing above it carries a number of its own.
- **Roles.** A role says what a value is for. A `UiTextRoleConfig` is one kind of text: `Title`, `Body`, `Numeric` (numbers that change, with digits all as wide) and `Caption`. Each names a step of the type scale, a weight and a colour of the scheme. A `UiColourSchemeConfig` names the colours: `ink`, `ink_quiet`, `ink_faint`, `accent`, `border` and `background`. The theme holds two, for dark backgrounds and for light ones, and picks one by the brightness of what the UI is over (ART-01).
- **Surfaces.** A `UiSurfaceConfig` is one kind of surface: its radius and padding as steps, and its border width. It says nothing of what the surface is made of: glass is a material a panel is given (ARC-21). It takes its background and border from the scheme, or keeps its own to look the same over every background, as a card does. The theme holds `panel`, for pills and buttons, and `card`.
- **Steps and roles are typed.** Steps and colours are enums, and each role and surface is a field of the theme, not a name in a dictionary, so a wrong one does not parse and the config panel edits them like any config (ARC-03). A text role is also the name of its label variation, as Godot asks: the theme gives each a constant (`UiThemeConfig.BODY`), and a name that is none of them is an error when it is asked for.

```gdscript
class_name UiThemeConfig
extends EditableConfig
## The look of a UI: its scales, its roles and its surfaces.

func scheme_for(background: Color) -> UiColourSchemeConfig
## The Godot theme of a UI, for a player's settings and over a background.
func build_theme(settings: UiSettings, scheme: UiColourSchemeConfig) -> Theme
## A time of the built theme, in seconds.
static func duration_in(control: Control, step: StringName) -> float
```

- **The built theme.** `build_theme` writes everything a UI needs into one Godot `Theme`, with the player's settings already applied: a `Label` variation for each text role; the surface of a panel under the type `UiPanel`, and of a card under its variation `UiCard`; the inks under `UiInk`; and the times under `UiMotion`, in milliseconds.
- **`UiRoot`.** The root of a UI is a `UiRoot`. It is given the config, the settings and the colour it is over, builds the theme and takes it as its own, and Godot hands it to every node under it. It builds it again when the config or the settings change, and when its background turns from dark to light. Nothing is handed from node to node.

```gdscript
class_name UiRoot
extends Control

@export var ui_theme: UiThemeConfig
@export var settings: UiSettings
@export var background: Color
```

- **How a UI uses it.** A label only names its role (`theme_type_variation = &"Body"`), and one that names none is written as the body; a component reads its surface, an ink or a time from the theme it is drawn with, and shows itself again when that theme changes. The Godot theme is derived from the config, which stays the one resource that is authored.
- **The player's settings.** `UiSettings` holds what the player adjusts: `text_scale` and `reduces_motion` (PLAT-11). The theme applies them to what it gives, a larger size or a time of zero, and is never changed by them. Its defaults are fixed in the class until a settings screen exists; whoever makes the settings sets less motion from the device's own setting, as the level game HUD does today.
- **One signal.** The theme sends `changed` when any of its parts does, so a UI listens to the theme alone.

The editor has a theme of its own, denser and set in Inter, in `resources/core/ui/editor/`. A UI over a card with its own colours gets the inks that read on the card, not the ones for the sky.

#### ARC-21 · UI components

*Changed.* The library grew from the few pieces of the level game HUD to what the editor needs.

The pieces a UI is built from, in `lib/ui/components/`. They know nothing of how the game looks: each reads its colours, measures and times from the theme it is drawn with (ARC-20), so a new screen places them under a `UiRoot` and writes no styling code. A component's own measures, such as a button's size, are values of its scene.

The components in `in_game/` are the exception: they are made of paper in a 3D world of their own, so they take their look from their own configs and not from the theme (GDD 3 FRONT-06).

- **`UiPanel`** is a container with a background behind its content: a pill, a card. Its background, border, corners and padding are its surface's in the theme: the panel's, or the card's when it names the variation (`theme_type_variation = &"UiCard"`). It draws itself flat, or with a **material** when it is given one. Its `opacity` fades the background, which a node's own tint does not.
- **Glass is a material.** A panel's material is a canvas shader that is told the panel's size, corners, background, border and opacity; what else it needs, such as how much it blurs, is the material's own. The game's glass is `glass.gdshader` in a material of `resources/core/ui/`. A panel keeps its own copy of the material it enters the tree with, since it tells it its own size.
- **`UiBackdrop`** is not a component: it draws nothing, and sits beside `UiRoot` in `lib/ui/`. It is the copy of the screen a material such as a glass reads: one for all the panels it is given, and only around those that show, as far as its `margin`, which is how far the material reads: for a blur, how far it reaches. A panel says where it shows and when that may have changed, because it moved, changed size, came or went; a panel that is freed is left out. While no panel shows the backdrop copies nothing (PLAT-08).
- **`UiIconButton`** is a round panel with an icon, so it takes a material as a panel does. It says `pressed` when the finger lifts still on it. At rest its icon is in the quiet ink; under the pointer or a finger the icon and the border ease to the solid ink. `show_icon` turns its icon into another with a quarter turn, and back from wherever it is if asked again on the way.
- **`UiDividedList`** is a column that draws a hairline in the faint ink between its rows; a hidden row gets none.
- **Motion.** Times are read from the theme, so with less motion a button lights and turns at once (PLAT-11).

```gdscript
class_name UiPanel
extends MarginContainer

signal shown_rect_changed

@export var has_padding: bool = true
@export var opacity: float = 1.0

## Where its background shows, in the viewport's pixels.
func get_shown_rect() -> Rect2
```

```gdscript
class_name UiIconButton
extends UiPressable

@export var icon: Texture2D

func show_icon(texture: Texture2D, is_animated: bool = true) -> void
```

A glass card in a scene is a panel with two values, listed in the scene's backdrop:

```
[node name="Backdrop" type="BackBufferCopy"]
script = ui_backdrop.gd
panels = [NodePath("../Card")]

[node name="Card" type="MarginContainer"]
script = ui_panel.gd
theme_type_variation = &"UiCard"
material = ui_glass.tres
```

The gesture guide of the level game HUD is built from these (ARC-19); its pill and its zoom were built before them and still draw their glass by hand.

**What Prototype II adds.**

- **Presses.** A control follows its own finger with a `UiPress`, a small node it makes itself. A press it takes stops there, so nothing behind the UI gets it, and nothing has to be wired. `UiPressable` is the base of everything that is pressed: it lights up under the pointer, fills under a finger, and can be on, off or disabled.
- **Controls:** buttons, choices, switches, sliders, number and text fields, selects, chips, tabs, forms, colour swatches and a colour picker.
- **Lists and cards:** list rows, grids, thumbnails, scroll areas, windows, tips and key hints.
- **`UiBrowserPanel`** browses a set of things and picks one: a search, filters, starred items, the list and the details of the picked one. What it shows is held in a status object apart from it, so its owner can open, close and restore it. The tiles, biomes and palettes panels are built on it.
- **Searching.** `lib/filters/` filters a list by criteria; its `FuzzySearchCriterion` forgives a wrong letter.
- **`ui_style_guide`** shows every component, in every theme (ARC-15).

#### ARC-22 · Tiles, levels and their files

*New, built.*

**Tiles** (TILE-04 to TILE-08). In `scenes/core/world/tile_library/`:

```gdscript
class_name CourseTile
extends Resource
## One tile: what it is called, what it covers and what stands on it.

@export var id: StringName               ## unique in the library, never reused: &"ramp_1"
@export var display_name: String         ## a translation key
@export var kind: Kind                   ## FLAT, TURN, RAMP, OBSTACLE, WATER
@export var marker: Marker               ## NONE, TEE, CUP
@export var size: Vector2i               ## cells covered, before it is turned
@export var rise: int                    ## height steps from its west edge to its east edge
@export var wall_sides: int              ## the sides that can carry a wall
@export var wall_variants: Dictionary    ## named sets of walls: "Lane", "Corner"
@export var blocks: Array[PackedVector2Array]  ## outlines of its wall-high pieces
```

- **`CourseTileLibrary`** holds every tile and the grid, and finds a tile by id with `find(id)`. It is one file, `resources/core/tile_libraries/course_tiles.tres`.
- **`CourseGridData`** holds the sizes of TILE-03. `GridSide` names the four sides: north is -Z and east is +X.
- **Rules, not models.** A tile has no mesh. The bake makes its surface from its size, its rise and its blocks, so every tile meets its neighbours exactly.
- **Turns are clockwise,** seen from above.

**Holes** (CMD-01). In `scenes/core/world/hole_data/`. `HoleData`, the level of this document, is what the editor changes, what the checks will read and what the bake turns into a `HoleBuild`:

```gdscript
class_name HoleData
extends RefCounted

var name: String
var biome: StringName
var ground_depth: int
var layers: Array[HoleLayer]            # each: its tiles by cell
var ramps: Array[HoleRamp]              # the flexible ramps

func tile_at(layer: int, cell: Vector2i) -> HoleTile   # a HoleTile: tile, turns, walls
func set_tile(layer: int, cell: Vector2i, tile: HoleTile) -> void
func has_ground(cell: Vector2i) -> bool
func set_ground(cell: Vector2i, is_solid: bool) -> void
```

The file is JSON, readable and stable, with one tile per line:

```json
{
	"version": 1,
	"name": "First steps",
	"biome": "rose_terrace",
	"ground_depth": 16,
	"layers": [
		{ "tiles": [
			{ "x": 2, "y": 0, "tile": "ramp_1", "rot": 2, "walls": ["north"] },
			{ "x": 2, "y": 1, "tile": "ramp_1", "rot": 2, "walls": ["south"] },
			{ "x": 3, "y": 0, "tile": "floor", "rot": 0, "walls": ["north", "east"] },
			{ "x": 3, "y": 1, "tile": "cup", "rot": 0, "walls": ["east", "south"] }
		] },
		{ "tiles": [
			{ "x": 1, "y": 0, "tile": "tee", "rot": 0, "walls": ["north", "west"] },
			{ "x": 1, "y": 1, "tile": "floor", "rot": 0, "walls": ["south", "west"] }
		] }
	],
	"ground": [
		{ "rect": [3, 0, 3, 1], "mode": "none" }
	]
}
```

- **Layers are in order,** from the lowest: the first is layer 0, and each is one height step above the one before (TILE-02).
- **Walls are sides of the world,** already turned, so a reader needs no maths: `"north"` is north whatever the tile's turn.
- **Ground is solid unless listed.** `ground` lists rectangles of cells without it, for every layer (TILE-13).
- **Flexible ramps** (TILE-14), when there are any, are a list `ramps`, one per line. Each end is a side of a rectangle of tiles on a layer:

```json
{ "from": { "layer": 0, "rect": [2, 0, 2, 0], "side": "east" },
  "to": { "layer": 4, "rect": [6, 2, 6, 2], "side": "west" },
  "curve": 0.5, "slope": 0.0, "width": 1.0 }
```

- **Refused whole.** An unknown key, a wrong type or a value past its limit refuses the file, with a message. The limits: 32 layers, 4096 tiles, 64 flexible ramps, cells up to 512 from the origin, 64 steps of ground, names of 64 letters. A tile id the library does not know is not refused: it is left out of the hole (TILE-06).
- **Never stored:** the baked hole, its pictures, and whether the level is Ready. They are worked out from the file.
- **Not stored yet:** the names of layers (EDIT-05), and the sun and the wind (ARC-10).
- **Where they live.** The game's holes are in `resources/core/holes/`; a person's go to `user://levels`, a folder that keeps its first name so older files still open. `HoleLibrary` lists both, and a person's copy takes the place of the game's hole with the same id in the editor. `resources/core/levels/` holds the levels of GDD 3, which name their hole.

**Storage.** Levels, biomes, skies and palettes are all kept the same way, by one library, `lib/storage/`:

| Class | Does |
|---|---|
| `TextFormat`, `JsonFormat` | Turns a kind of data into text and back, and checks every field |
| `Parsed` | What reading gave: a value, or the reason it was refused |
| `FileStore` | Loads and saves one file. It has a largest size, and a save cut short never spoils the old file |
| `FileLibrary` | Lists, reads, saves and deletes the files of a kind: the game's and the person's |
| `StorageId` | What a file's id may be |
| `Duplicator` | Copies a value field by field, for copies and drafts |

`HoleLibrary`, `BiomeLibrary`, `ColourPaletteLibrary` and the sky designs extend `FileLibrary`. `FileLibrary.free_id()` turns a name into an id no other file has.

#### ARC-23 · The bake

*New, built.*

Turns a `HoleData` into the `HoleBuild` the game plays. `TileHoleBuilder` is plain code: the same level always gives the same model, and tests bake levels without a screen.

```gdscript
var build: HoleBuild = TileHoleBuilder.new(library).bake(hole)
```

It avoids the problems tiles cause when each is its own model:

| Problem | How the bake avoids it |
|---|---|
| **Seams the ball catches on.** Two shapes side by side leave an edge a fast ball can hop on. | The floors, the ground and the cup's pocket are one mesh, with a material each, and one collision shape for the whole level; the walls are another. Neighbouring tiles share the very same corners: a floor keeps whole edges at its tile's border, the cup's tile too. |
| **Hidden faces.** Tiles with their own sides would draw, and collide with, faces buried between neighbours. | Tiles have no sides (TILE-04). Every covered cell is a block from its floor down to the ground's depth, and `PrismMesher` leaves out the part of a side that another block covers. A tile wholly inside the block of a higher one is not built. The bottoms of blocks and walls are a mesh with no shape, seen only through the cutout (ARC-07). |
| **Overlapping walls.** Two neighbours that both wall their shared edge, or two walls meeting at a corner, would overlap. | Walls are made of pieces that never overlap: a strip along each walled edge, a square in each corner a wall reaches, a post where two neighbours' walls meet only at a point (TILE-09), and the tile's own blocks, cut clear of them all. |
| **Z-fighting.** Two faces in the same plane flicker. | A face two pieces share is made once or not at all. The tee's ring floats a hair above the floor. |
| **Shadow leaks.** Thin or open shapes let light through where they join. | The walls that cast are one mesh, standing on the floor with no gap. |
| **Draw calls on phones and the web.** One mesh per tile is hundreds of calls. | A level is three meshes with four materials between them, the tee, the cup and the flag, whatever its size. Water adds one surface per layer, and its mirror draws the hole again. |

- **Water.** A water tile has no floor. Its cell gets the ground alone, up to the water, and `TileWaterBaker` makes one `Water` per layer: a mesh cut finely enough for waves, which knows how far the shore is at every corner, and the boxes of its sensor.
- **Flexible ramps.** `HoleRampBaker` sweeps each ramp along its curve in 16 stretches: a floor with ground under it and a wall along each edge. The tiles it joins open their border wall there, and both floors share the same corners, so the ball rolls over the join without a hop.
- **When it runs.** Every time a level opens, in the game too: there is no baked file to keep in step with the level.
- **Measured from the result.** The playing bounds come from the floors and the walls, without the blocks below; the ball counts as lost 25 cm under the lowest floor.
- **Tested by rolling.** Simulation tests bake small levels and fire the ball across the joins, and a test player finishes the game's hole (QA-02).

**As built.** How long a bake takes on a phone has not been measured. If it shows, a level can be baked ahead and saved as a scene, without changing anything else.

#### ARC-24 · Level editor

*New, in part.*

**What is built** is the editor's loop, its view, its screen and the commands that change a level.

```
LevelEditorLoop (Loop)                   turns what the person asks for into commands
├── LevelEditorController                the mouse over the level, and the keys
├── LevelEditorView (Node3D)             the level, baked, in its biome, with the game's camera
│   └── LevelEditorGrid                  the grid of the active layer; finds the cell under a point
├── HudLayer (CanvasLayer)
│   └── LevelEditorTabs                  the screen, below, and the levels window
└── LevelEditorWindow                    the editor's window, and the game's back after it
```

The screen, where each piece shows what it is told and says what the person asks for:

```
LevelEditorTabs                          the open levels, over the HUD (EDIT-20)
└── LevelEditorHud (UiRoot)              everything else on the screen (EDIT-02)
    ├── LevelEditorBiomesPanel           browse, make and change biomes (EDIT-12, EDIT-13)
    ├── LevelEditorPalettesPanel         the same for palettes
    ├── LevelEditorLayerStack            the layers (EDIT-05)
    ├── LevelEditorName                  the level's name
    ├── LevelEditorTools                 the tools column and the picked tool's options (EDIT-06)
    │   └── LevelEditorTilesPanel        the tiles, and the picked tile alone (EDIT-08)
    └── LevelEditorViewControls          grid, phone frame, zoom (EDIT-04)
```

- **The loop decides.** It connects the screen, the keys and the view. When something is asked for, it runs a command on the history of the level shown; when the history says `changed`, it shows the level again.
- **Tools work on cells.** The controller reads the mouse, the view finds the cell under it, and the tool only gets cells. `LevelEditorDrawTileTool` runs its commands while the pointer is down, commits them as one step on release, and calls them off with `LevelEditHistory.cancel()`. A press on the screen's controls never reaches a tool.
- **The view is the bake.** The level is baked again after a change, at most once a frame, so what is seen is what will be played. The whole level is baked each time: about 11 ms for 256 tiles, 46 ms for 1,024 and 195 ms for 4,096, the most a file takes, so drawing on very large levels feels slow.
- **An open level** is a `LevelEditorTabData`: the level, its history, its file and the layer being edited. A layer keeps its identity in every copy of the level, so the layer being edited stays the same one through undo.
- **A panel has a status.** What a browser panel shows, its pick, search, filter and drafts, is an object of its own (`LevelEditorBiomesPanelStatus`), held by the panel's owner. So a panel can be closed and opened again as it was.
- **Pictures are the real thing.** A tile's picture is a level of that one tile, baked as the game bakes it. Biome colours are global (ARC-16), so the pictures of biomes and palettes are drawn one at a time, out of sight between two frames, and the game's own biome is put back.
- **Drafts.** `LevelEditorDrafts` holds the rules for a file changed in a panel and not saved yet: how it starts, and how it is copied, saved, given up and deleted. The biomes and the palettes share it (EDIT-13).
- **The levels window** is a `UiWindow` with a browser panel in it (EDIT-18). It asks `HoleLibrary` to copy and delete, and draws one picture a frame, so a long list does not hold the editor up.
- **Sharp on any screen.** The game's window has the shape of a phone and stretches its picture, which blurs fine lines. `LevelEditorWindow` makes it wide and draws it at the screen's own scale while the editor shows.

**Changing a level** (EDIT-03, EDIT-19). A tool, a key or a line of text never writes to the `HoleData` itself. It takes a command from the library and gives it to the level's history:

```gdscript
history.run(LevelCommandLibrary.place_tile(0, cell, HoleTile.new(&"floor")))
history.commit()    # the gesture is over: one step, however many cells
history.undo()
```

- **`LevelCommand`** is a name, the key of the text that describes it, and the operation on the level. It only knows how to make its change, not how to take it back.
- **`LevelCommandLibrary`** makes every command there is, one short function each: `place_tile`, `remove_tile`, `set_walls`, `set_ground`, `set_ground_depth`, `move_level`, `add_layer`, `remove_layer`, `move_layer`, `rename_level` and `set_biome`.
- **`LevelEditHistory`** runs the commands of one open level and says `changed`. It keeps a copy of the level after each step, so undo and redo put a copy back, and a new command needs no code to be undone. It keeps up to 200 steps. A step is known by the first command that changed something in it (`command_to_undo()`, `command_to_redo()`).

**What is to build.** An earlier version of the whole editor exists outside the game and is the base for it; the names below are a proposal.

- **The way in.** The main loop opens the editor from a key in a desktop build; phone and web builds leave it out (PLAT-12). Until then its scene starts itself when it is run alone.
- **The other tools.** One script per tool, working as the draw tile tool does.
- **Checks.** Plain code that takes a level and returns its issues, each with its cells (EDIT-16). Reaching the cup is a walk over the tiles, through open edges and ramps, with drops down from open edges.
- **Play-test.** The level loop is started with the level being edited, inside the phone frame, and gives the editor back when it ends (EDIT-17).
- **Commands as text** (CMD-02 to CMD-04). A line of text makes the same edit a tool would, on the same history, or says what is wrong. A script runs a file of commands without a window, prints each result, and ends with an error when a line failed.

### 4.3 · Conventions and quality

How the code is written, checked, tested and built. The repository's `code-quality` skill holds the full checklist that reviews apply; the rules below are the ones this document relies on.

#### CODE-01 · Style and typing

*Kept.*

Code follows the GDScript style guide, formatted by gdformat and checked by gdlint with the repository's settings: tabs, lines of at most 100 characters, the standard member order. Every variable, parameter and return value has a static type, and the project treats untyped and unsafe code as errors.

#### CODE-02 · Names

*Kept.*

Files and folders in `snake_case`, classes in `PascalCase`, private members with a leading `_`. Booleans start with `is_`, `has_` or `can_`; signals are past-tense events (`came_to_rest`); signal callbacks are `_on_<node>_<signal>`. Type names follow ARC-02.

#### CODE-03 · Communication

*Kept.*

A node calls methods on its own children and signals up to whoever cares. Siblings never reach each other: their parent wires them, by connecting signals or by giving a typed reference through an export. No `get_parent()`, no paths up the tree, no autoloads in Prototype I. A group a script relies on is a named constant. The parts of the game talk the same way one level up: a loop says how it ended and the main loop decides what follows, and a loop's input comes in through its controller (ARC-17).

#### CODE-04 · Data and rules

*Kept.*

No design value in code: tuning lives in configs (ARC-03), level data in resources. Rules the game depends on (shot maths, holed and lost) live in classes that run without the scene tree, and have tests. The ball's physics and its rest rule live in the `Ball` scene, and are tested by firing shots at it without a screen (QA-02).

**As built.** A few values still live outside the configs: the cup's radius and depth and the hole-out pause (exports on their nodes), the flag's wave (its material), and the shape constants of the hit pop and the sparks.

#### CODE-05 · Requirement IDs stay out of the code

*Changed.*

Code, tests and commit messages do not cite requirement IDs: they say what they do in plain words. Tickets and pull requests name the IDs they cover, and link the section of this document. A change of numbering then touches no code.

**As built.** The code still cites IDs of GDD 1 and of drafts of this document, on some 530 lines. Those are out of date: do not look them up here. The project's skills still ask for them too. Removing them is a task of its own.

#### QA-01 · CI on request

*Changed.*

GitHub Actions checks the code style and runs every test without a screen when a pull request to `main` gets the `run-ci` label. It does not run on every push, to save minutes. `tools/lint.sh` and `tools/test.sh` run the same checks on the developer's machine.

#### QA-02 · Three levels of tests

*Kept.*

- **Unit tests** check logic, such as the drag thresholds, the power curve and the camera framing.
- **Simulation tests** fire shots without a screen and check the outcome: the ball climbs a ramp, bounces off a bank wall, rolls across joins without a bump, drops into the cup.
- **Scene tests** drive a drag with simulated input and check the HUD and the shot states.

Prototype II adds: the tile library's rules, reading and writing every kind of file, every UI component and editor panel, the texts and their translations, and the bake, tested by rolling the ball over what it makes (ARC-23). Still to come with the editor: the checks, each edit and its undo, and each text command.

#### QA-04 · Web build on itch.io

*Not built.*

Every merge to the main branch exports the web build and publishes it to a private itch.io page, so the latest version can be played on a phone's browser.

**As built.** Not automated. The web build is exported and uploaded to itch.io by hand (`docs/itch/`).

#### QA-05 · Local builds for devices

*Not built.*

One command on the developer's Mac exports the iOS project and the Android package, ready to install on our own devices: the iOS project through Xcode with a free Apple account, the Android package directly on the phone. These builds are not automated in CI.

**As built.** No such command exists yet.

## A · Glossary

### A.1 · The hole

| Term | Meaning |
|---|---|
| **Course** | A set of levels played in order (GDD 3). |
| **Hole**, **level** | From tee to cup. This document uses both words for the same thing. In code the tiles are a `HoleData`, and `Level` is GDD 3's: a hole with a name, rules and a difficulty. |
| **Tee** | Where the ball starts. |
| **Cup** | The target the ball must drop into. The ball is in when it falls in and stops. |
| **Tile** | A piece of playing surface with its own walls, placed on the grid (TILE-04). |
| **Tile library** | The list of every tile, each found by its id (TILE-06). |
| **Grid**, **cell** | The squares of 25 cm on which tiles sit. A cell is one square, named by `x`, `y` and layer (TILE-01). |
| **Height step** | A quarter tile, 6.25 cm: the unit of every height in a hole (TILE-02). |
| **Layer** | All the tiles at one height step. The editor works on one layer at a time. |
| **Deck** | A stretch of floor at one height. |
| **Floor** | Every surface the ball rolls on. |
| **Ground** | The blocks under the tiles, made by the bake (TILE-13). |
| **Wall**, **border wall** | A raised edge of a tile that the ball bounces off. Edges without a wall are open. |
| **Wall variant** | One named choice of walls for a tile, such as Lane or Corner (TILE-08). |
| **Ramp** | An inclined tile. The ball rolls up or down it, and can jump off its edge. |
| **Rise** | How many height steps a tile climbs from one end to the other. |
| **Bank corner** | A corner cut by a wall at 45°, so that one bounce turns the ball into the next stretch. |
| **Bumper** | An obstacle inside the hole that the ball bounces off. |
| **Kicker** | A ramp that ends in the air and launches the ball. |
| **Flight** | A run of ramps between two corners of the Tower Stair (ART-02). |
| **Biome** | A small palette of flat, vibrant colours, with its sky and fog, that dresses a hole and evokes a place. |
| **Material** | One of the three things a biome colours with three colours each: ground, floor and border walls (ART-01). |
| **Deep colour** | The colour the ground's sides blend into as they go down. |
| **Water** | A tile the ball is lost in. It mirrors the hole (TILE-15). |
| **Marker** | What a tile stands for besides its surface: the tee or the cup (TILE-05). |
| **Palette** | The colours of a biome kept under a name, without its numbers (EDIT-13). |
| **Sky design** | A ready shape for a biome's sky, without colours (ART-01). |
| **Bake** | Turning a level file into the model the game plays (ARC-23). |
| **Occluder** | A part of the hole that stands between the camera and something behind it. |
| **Occlusion cutout** | The circle cut through occluders around the ball, so it stays visible (SCN-07). |
| **Kept part** | The ground or the walls of one tile, or of a stretch of a flexible ramp, that the cutout leaves whole (ARC-07). |

### A.2 · Play

| Term | Meaning |
|---|---|
| **Ball** | The golf ball the player shoots. |
| **Shot** | One drag and release that sends the ball moving. |
| **At rest** | The ball has fully stopped: it has stayed still for a short moment (BALL-10). |
| **Lie** | Where the ball rests before a shot. |
| **Holing out** | The ball dropping into the cup and staying there. |
| **Out of bounds** | The ball falling off the hole's surface. In Prototype I, this resets the game. |
| **Reset** | Putting the ball back on the tee, at rest. |
| **Shots** | How many shots were taken on the hole since it started or was last reset (FLOW-05). |
| **Time** | The time of the hole: from the first shot until the ball is holed (FLOW-05). |
| **Trail** | The mark the ball leaves on the floor as it rolls. It keeps every attempt, with gaps where the ball was in the air. |

### A.3 · Controls

| Term | Meaning |
|---|---|
| **Drag** | Pressing anywhere on the screen and pulling back, with a single press. The drag sets the shot's direction and power. |
| **Double press** | Pressing, letting go and pressing again quickly in the same place. A double press and drag turns the view. |
| **Direction** | Where the ball will travel. It points opposite to the drag: the player pulls back and the ball goes forward. |
| **Power** | How hard the ball is shot. It grows with the length of the drag, up to a maximum. |
| **Release** | Letting go at the end of a drag, which fires the shot. |
| **Cancel** | Releasing the drag inside the cancel distance. The shot is abandoned and the ball does not move. |
| **Cancel distance** | How far the finger must move from where it went down before a release shoots. |
| **Max-power distance** | The drag length at which power is full. Dragging further adds no power. |
| **Rotate** | A double press and drag anywhere, to turn the view around the hole. On release, the view settles on the nearest 90° step. |

### A.4 · HUD

| Term | Meaning |
|---|---|
| **Cancel circle** | The faint circle around the ball, shown during a drag, that marks the cancel distance. |
| **Drag dot** | The dot that follows the pointer during a drag. |
| **Drag line** | The dashed line from the cancel circle to the drag dot, flowing toward the ball. |
| **Direction arrow** | The arrow from the cancel circle that shows where the ball will go. It grows with power. |
| **Power arc** | The arc drawn along the cancel circle that shows the power. It closes into a full circle at max power. |
| **Start gauge** | The mark where the finger went down while aiming: a filled circle for the cancel distance and a dotted ring for the max-power distance (SHOT-09). |
| **Dive** | What the drag dot does on the release of a shot: it runs into the ball, which leaves when the dot reaches it (SHOT-08). |
| **Hit pop** | The burst of sharp particles round the ball when the dot hits it (ART-04). |
| **Ready pulse** | The cue a ball shows when it is fully stopped and ready to be hit again: it pops, and an echo of it grows out and fades (ART-03). |
| **Shot HUD** | The aiming marks around the ball during a drag: every term above. |
| **Level game HUD** | The glass pill in the top left corner with the shots and the time of the hole (HUD-01), the zoom beside it while the view is zoomed in (HUD-02), and the help button in the top right corner with its gesture guide (HUD-03). |
| **Gesture guide** | The card under the help button that shows the gestures of the game, each with a moving picture (HUD-03). |

### A.5 · Development

| Term | Meaning |
|---|---|
| **Config** | A set of values we tune by playing, such as the ball's friction or the HUD's line width. |
| **Level editor** | The tool inside the game where holes are built from tiles (2.6). |
| **Tool** | One way of editing in the level editor: Area, Draw tile, Ramp, Move or Ground. |
| **Command** | One change to a level that can be done and undone. Buttons, undo and agents all use commands (EDIT-03). |
| **Level file** | The readable file that holds a level (ARC-22). |
| **Browser panel** | A card to browse things and pick one, with a search, filters and stars: tiles, biomes, palettes (ARC-21). |
| **Draft** | The changes of a biome or a palette that are not saved yet (EDIT-13). |
| **Tab** | One open level in the editor (EDIT-20). |
| **UI component** | A piece a UI is built from, drawn from the theme: a panel, a button, a slider (ARC-21). |
| **UI theme** | The scales, roles and surfaces every piece of the UI takes its look from, so one change reaches all of it (ARC-20). |
| **Check**, **issue** | A rule a level must meet to be played, and a level's failure to meet it (EDIT-16). |
| **Ready**, **Needs work** | A level with no issues, and one with some. |
| **Play-test** | Playing the level being edited, from inside the editor (EDIT-17). |
| **Phone frame** | The outline of the reference phone shown over the editor's view. |
| **Agent** | A code agent that builds or tunes levels and biomes through text commands and files (2.7). |
| **Trajectory preview** | A debug line that shows the path the ball will take while aiming (DBG-03). Not built. |
| **Debug build** | A build with the development tools. There is none yet (ARC-15). |
