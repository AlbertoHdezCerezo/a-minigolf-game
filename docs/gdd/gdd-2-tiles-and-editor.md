---
id: GDD-2
title: "Prototype II: Tiles and Level Editor"
subtitle: "GDD Document 2 – A Minigolf Game"
description: "Second iteration of “A Minigolf Game”: holes built from tiles, a level editor inside the game, and the painted-light look."
author: Alberto Hernández Cerezo
date: December 2026
version: "0.1"
source: docs/gdd/gdd-2-tiles-and-editor.md
---

# Prototype II: Tiles and Level Editor

## 0 · About this document

This is the game design document for Prototype II of A Minigolf Game. It says what the prototype must do, how it should look, and how it is built, so the person or code agent who builds it can work from it alone.

- **It stands alone.** It describes the whole game: what Prototype I built, as the code is today, and what Prototype II adds or changes. Nobody needs GDD 1 to build from it. GDD 1 stays in the repository as the record of Prototype I.
- **The Markdown file is the source of truth.** Any print or copy of it comes second.
- **Requirements have IDs.** Each one is a prefix and a number, such as `TILE-03`. What Prototype I built keeps the ID it had in GDD 1; new areas have new prefixes (`TILE`, `EDIT`, `CMD`). A later GDD may number again.
- **Tickets cite IDs; code does not.** Tickets and pull requests name the IDs they cover. Code, tests and commits describe what they do in plain words, so a change of numbering never touches the code.
- **How it is organised.** Sections 1 and 2 say what the prototype does, section 3 how it looks, section 4 how it is built. The glossary in Appendix A fixes the words we use.
- **Every item carries a mark.** *Kept*: built in Prototype I and unchanged. *Changed*: built, and Prototype II changes it. *New*: Prototype II adds it. *Later*: part of Prototype II, built last. *Not built*: GDD 1 asked for it and the code does not have it yet. Where the code differs from the text in a detail, a line starting with **As built** says how.
- **Values found by playing.** Where a number is given as a starting point, the final value is found by playing, with the development tools of 2.8.
- **Changes.** A change to the game is made here first, then in the code.

## 1 · Goal and scope

### 1.1 · Goal

Prototype I proved the core mechanic: the shot and the ball, on one hole built by hand. Prototype II proves that we can make holes fast and that they look the way we want.

It has two goals, built side by side:

1. **A hole made of tiles, with the final look.** A hole is put together from a small library of tiles on a grid, baked into one clean model, and drawn with the painted light: colours by the way a face points, a light fixed to the world, and shadows only from the ball and the walls.
2. **A level editor inside the game.** A person, or a code agent, builds a hole from those tiles, checks it, saves it and plays it at once.

### 1.2 · In scope

- **Tiles.** One grid, one size and one height step. A first library of straight course tiles: floor, tee, cup, ramps, walls and a few obstacles, each registered by name in a tileset.
- **Level data.** A level is a file: its tiles by grid position, its walls, its ramps, its ground and its biome.
- **Bake.** The level file becomes the model the game plays: as few meshes and collision shapes as possible, with no seams, hidden faces or overlapping walls.
- **Rendering.** The painted light, the gradient and the fog, the shadows, and biomes with three colours per material.
- **Ball always visible.** The occlusion cutout, decided by grid cells.
- **Level editor.** Desktop only, with mouse and keyboard: the tools, layers, checks, save and load, play-test, undo and the levels window.
- **Biome editor.** Every colour of a biome can be edited, and a biome file changed on disk shows in the game at once.
- **Agents.** A level can be built and checked through text commands and the level file, without the screen.
- **Everything Prototype I built.** The shot, the ball, the camera, the HUD and the loops stay as they are. What GDD 1 asked for and the code never got, such as the ball's trail and the development tools, is listed and marked *Not built*.

### 1.3 · Later in Prototype II

Built last, once the rest works:

- **Curved, hill and pipe tiles.** The library starts with straight tiles only.
- **The flexible ramp.** A ramp stretched between any two tiles. It is the riskiest piece, so it comes after the editor is right. Fixed ramp tiles cover climbs until then.

### 1.4 · Out of scope

- **Automatic walls and corner posts.** Walls are set by hand for now; how the editor could add them is explored later.
- **Ground styles.** The ground under a tile is solid or absent. Pillars and arches come later.
- **Architecture and decoration tiles.**
- **The editor on phones.**
- **A level menu for players, scoring and progress between holes.**

## 2 · Game requirements

### 2.1 · Game flow

The game opens straight into one hole and closes when the ball drops into the cup.

#### FLOW-01 · Start on launch

*Kept.*

The game starts as soon as the application launches, with the ball resting on the tee and ready to be shot. There is no welcome screen, start button or menu.

#### FLOW-02 · End on holing out

*Kept.*

The game ends when the ball drops into the cup, and the application closes after a short pause, so the drop can be heard. There are no win messages, animations or summary screens. On the web and on phones, where the game cannot close itself, the hole starts again instead.

**As built.** The pause is one second. On the web and on phones the restart puts the ball back on the tee but leaves the view where the player turned it.

#### FLOW-03 · Reset at any time

*Kept.*

At any point in the game, whether the ball is resting or rolling, the player can reset the game. The ball goes back to the tee, at rest, ready for a new shot. The player resets with a single dedicated input: the R key, or a two-finger tap on a touch screen.

#### FLOW-04 · Falling off resets the game

*Kept.*

If the ball goes out of bounds, the game resets exactly as in FLOW-03: the ball goes back to the tee, at rest, ready for a new shot.

#### FLOW-05 · The hole the game opens

*New.*

The game opens one fixed hole. Until a tile hole is ready it is the Tower Stair (ART-02); then it is a hole built in the editor and baked (LVL-05). Other levels are reached only through the editor (EDIT-18). There is no level menu for players yet.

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

*New.*

A hole is made only of tiles from the tileset (TILE-06), placed on the grid, plus the ground the bake puts under them (TILE-13). It is saved as a level file (ARC-19) and baked into the model the game plays (ARC-20). The first tile hole must hold what the Tower Stair holds for testing the mechanics: ramps down and up, flat stretches, square and 45° corners, a drop onto a lower green, and the cup.

#### TILE-01 · One grid

*New.*

Every tile sits on one square grid. A cell is 25 cm on each side: six ball widths. A cell is named by its column and row, `x` and `y`, counted on the ground, and by its layer (TILE-02).

#### TILE-02 · Height steps and layers

*New.*

Heights go in steps of a quarter tile: 6.25 cm. A layer is one step: layer 0 is the lowest, and a tile on layer 3 has its surface 18.75 cm above a tile on layer 0. A ramp belongs to the layer of its low end. The editor works on one layer at a time (EDIT-05).

#### TILE-03 · Sizes

*New.*

| What | Size |
|---|---|
| Ball | 4.2 cm across |
| Tile | 25 cm square: 6 ball widths |
| Height step | 6.25 cm: a quarter tile |
| Border wall | A square section 3.4 cm wide and high: 0.8 ball |
| Lane between two walls on one tile | 18.5 cm: 4.4 ball widths |
| Narrow hall and gate opening | 9.7 cm: 2.3 ball widths |
| Cup | 3.6 cm radius |

#### TILE-04 · What a tile is

*New.*

A tile is a piece of playing surface with its own walls. It holds nothing else: not the ground under it, and no decoration. A tile gives the outline of its surface, so the bake can put the ground under it (TILE-13).

#### TILE-05 · What a tile says about itself

*New.*

Each tile has:

- an **id**, a short name unique in the tileset, such as `ramp_1` (TILE-06);
- a **display name** and a **kind** (TILE-11), for the editor's picker;
- a **footprint**: how many cells it covers, such as 1 × 1 or 1 × 2;
- a **rise**: how many height steps its far end is above its near end; 0 for a flat tile;
- the **edges that can carry a wall** (TILE-08);
- its **shape**: the surface the ball plays on.

#### TILE-06 · The tileset

*New.*

All tiles are registered in one tileset: a list where every tile is found by its id. The level file, the editor's picker, the bake and the agent commands all name tiles by that id and nothing else. An id is never reused for another tile, so old level files keep loading. A level that names an unknown id does not load, and says which id is missing.

#### TILE-07 · Rotation

*New.*

A tile can be placed in four directions, a quarter turn apart. Its footprint, its rise and its walls turn with it.

#### TILE-08 · Walls are set edge by edge

*New.*

Walls are not tiles. Every edge of a tile that can carry a wall is switched on or off on its own, by hand, and the level stores it. Walls set the width of the course: a fairway three tiles wide is a wall, no wall, a wall. The combinations worth naming are offered as variants in the editor's picker:

| Tiles | Variants |
|---|---|
| Floor, Tee, Cup | Open, One side, Lane, Corner, End, Closed |
| Ramps | Open, Left wall, Right wall, Lane |
| Funnels, narrow hall | Both sides, Left only, Right only |

The editor does not add or remove walls by itself, with one exception that the designer asks for: the Area tool walls the outside of the rectangle it places (EDIT-07). Walls that appear on their own on every edge without a neighbour are out of scope (1.4).

#### TILE-09 · Corners are closed

*New.*

Where two walls meet at a corner of a lane, the corner is closed: no gap the ball could see through or catch on. The bake fills it (ARC-20). At the inside of a turn the walls of two neighbours meet only at a point; the square post that would close it, and adding it automatically, are out of scope (1.4).

#### TILE-10 · Fixed ramps

*New.*

A ramp is a tile with a rise. The first ramps are straight:

| Tile | Rise | Length | Slope |
|---|---|---|---|
| Ramp, 1 step | 1 step | 1 tile | 14° |
| Ramp, 2 steps | 2 steps | 1 tile | 27° |
| Ramp, long | 1 step | 2 tiles | 7° |

All straight ramps come from one rule, ramp(length, steps), so more can be added without new shapes.

#### TILE-11 · The first tiles

*New.*

Twelve straight course tiles, in four kinds:

| Kind | Tiles |
|---|---|
| Flat | Floor; Tee; Cup |
| Turns | Bank corner (a wall at 45° across the corner) |
| Ramps | Ramp, 1 step; Ramp, 2 steps; Ramp, long |
| Obstacles | Gate; Funnel; Funnel, long (2 tiles); Narrow hall; Bumper post (as high as a wall) |

The floor is plain, the tee is a round mark on the floor, and the cup is a plain hole with its flag.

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

*New.*

The ground is the blocks under the tiles. Tiles do not carry it: the bake drops it from the outline of the tiles and merges neighbours, so there are no faces hidden between two tiles. Each area of a level has one of two ground modes: **Solid**, the default, or **None**, for floating tiles and bridges. The ground goes down to one depth for the whole level, where the fog takes it (SCN-06). Pillars and arches are out of scope (1.4).

#### TILE-14 · Flexible ramp

*Later.*

A ramp stretched between two groups of tiles at different heights: the same rule as the fixed ramps, with any length and rise, and a curve, a slope and a width the designer sets. It is the riskiest piece of the prototype and is built last, alone first: a curve swept into a mesh, with a collision shape that follows it (EDIT-09).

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

The camera does not move by itself during play. It does not follow the ball, and it always frames all the playing surfaces of the hole on the portrait screen, as required by LVL-03. The blocks under them may fade out of frame (SCN-06).

#### SCN-04 · Rotating the view

*Kept.*

The player can rotate the view around the hole to see it from another side. The camera turns around the hole's vertical axis, and the hole itself never moves. The whole hole stays framed at every angle.

- The player rotates the view with a double press and drag, anywhere on screen: press, let go, press again and drag. A single drag is always a shot, so the two never mix.
- While dragging, the view follows the pointer freely, to any angle, as if the player were turning the hole by hand.
- On release, the view settles on the nearest 90° step with a smooth, eased animation. A quick flick carries on to the next step.

#### SCN-05 · Environment

*Changed.*

The scene has a painted light and a few solid shadows, so the player can read heights, the drop, and the ball in the air. Behind the hole is a background in the style of Monument Valley.

- **Colour by direction.** A face takes its colour from the way it points, not from lamps. The light is fixed to the world: when the view turns, every side of the hole keeps its colour, and the player simply sees another pair of sides.
- **Only the ball and the border walls cast shadows.** The ground never does: a raised deck does not shade the decks below it.
- **Shadows show on floors only.** A wall shades only its own deck. A ball at rest shades the deck it stands on; a ball in the air shades whatever is below it.

The exact look is defined in ART-01.

#### SCN-06 · Gradient and fog under the hole

*Changed.*

The sides of the ground blend very slightly into one deep colour as they go down, so tall faces never look flat. Below the lowest deck, the blocks fade into the sky behind them, so the hole floats and only its playing surfaces need to fit on screen. Both depend on height in the world, not on distance from the camera, so every deck stays solid and the heights between decks still read.

#### SCN-07 · Ball always visible

*Changed.*

When part of the hole stands between the ball and the camera, a circle around the ball makes that part see-through, with a thin ring marking its edge and a soft glow inside it: an occlusion cutout. The player always sees the ball: at rest, rolling, or while turning the view. Only surfaces in front of the ball are cut; their shadows stay whole.

- **Decided on the grid.** What hides the ball, and what is cut, is worked out from the cells of the level between the ball and the camera, not from what the eye happens to cross (ARC-07).
- **Never for the ball's own tile.** A wall of the tile the ball stands on never opens the cutout, and is never cut. Neither is any border wall of the deck the ball is on: they are lower than the ball.
- **A ball in the cup is the exception.** The circle closes, and works again when the ball leaves the cup.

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

The editor is where holes are made. It runs inside the game, on a computer, and shows the level in the same 3D view the player gets. A person uses it with mouse and keyboard; a code agent uses the same actions as text (2.7). Its screens are drawn in the [editor mockups](https://claude.ai/artifact/8Ja1y4HgbWrJLHcZdwC3Cx).

#### EDIT-01 · Inside the game, on desktop

*New.*

The editor is part of the game, not a separate program and not a Godot editor plugin. It works with mouse and keyboard and is left out of phone builds. It shows one 3D view of the level, with the game's camera, light and biome.

#### EDIT-02 · Minimal screen

*New.*

No panels or boxes: only round icon buttons, pills and text drawn over the sky. The grid, the buttons and the text switch between white and dark by themselves, for contrast with the biome's sky.

| Where | What |
|---|---|
| Top left | The biome dropdown, then the layer stack |
| Top centre | The level's name, with a pencil to rename it and an arrow that opens the levels window |
| Top right | Play, Save (with a red dot when there are unsaved changes), Redo, Undo and a status text; the issue list under Save |
| Right, centred | The tools column: Area, Pencil, Ramp, Move, Ground. The picked tool's options stack to its left |
| Bottom left | Grid switch, phone-frame switch, zoom slider |
| Centre | The level, on a grid that fades with distance |

#### EDIT-03 · Every edit is a command

*New.*

Each change to a level is one command that can be done and undone: placing tiles, setting a wall, moving the level, adding a layer, renaming, changing the biome. The buttons, the undo history and the agent's text commands all go through the same commands, so anything a person can do an agent can do, and the other way round.

#### EDIT-04 · View: zoom, turn, grid and phone frame

*New.*

- **Zoom and turn only.** The view zooms between a smallest and a largest size, and turns as in the game (SCN-04). It does not pan: a level must fit a phone.
- **Grid.** The grid of the active layer can be shown or hidden.
- **Phone frame.** A frame with the shape of the reference phone (PLAT-07) can be shown over the view. What is inside is what the player will see (LVL-03).

#### EDIT-05 · Layers

*New.*

A level is a stack of layers, one height step apart (TILE-02). The stack is listed at the top left: the active layer solid, the others faded.

- Each row has its number, an eye to show or hide the layer, a handle to drag it to another place in the stack, and a button to remove it.
- A + above and below the stack adds a layer at the top or at the bottom.
- Every tool acts on the active layer only.
- Removing a layer removes its tiles at once, without asking; undo brings them back.

#### EDIT-06 · Tools and shortcuts

*New.*

Five tools, one active at a time. Holding Shift turns each into its opposite.

| Tool | Does | With Shift |
|---|---|---|
| Area | Places a rectangle of tiles (EDIT-07) | Erases a rectangle |
| Pencil | Places or replaces one tile at a time (EDIT-08) | Removes the tile under the cursor |
| Ramp | Joins two groups of tiles with a flexible ramp (EDIT-09) | Removes the ramp under the cursor |
| Move | Slides the whole level (EDIT-10) | Slides in one direction only |
| Ground | Sets the ground mode of an area (EDIT-11) | Sets it back to Solid |

| Key | Does |
|---|---|
| R | Turns the tile to place a quarter turn: the cursor, the picker and the preview turn with it |
| Ctrl/Cmd + S | Save |
| Ctrl/Cmd + Z | Undo |
| Ctrl/Cmd + Shift + Z, or Ctrl + Y | Redo |
| Ctrl/Cmd + Enter | Play-test |
| Esc | Cancels a ramp in progress, leaves the play-test, or closes a window |

#### EDIT-07 · Area tool

*New.*

Drag a rectangle on the active layer. While dragging, a preview shows the tiles; on release they are placed, with walls on the outside of the rectangle. Where the new rectangle touches tiles already there, on the same layer, the walls between them are left off on both sides, so two rectangles join into one surface. With Shift, the drag erases: the tiles to remove disappear in the preview, and the cursor is a bin.

#### EDIT-08 · Pencil tool and tile picker

*New.*

Click, or drag, to place one tile at a time, replacing what is there. The picker lists the tileset (TILE-06):

- a search field, and an icon per kind to filter;
- three columns of thumbnails, with the tile's name as a tooltip;
- the wall variants of the picked tile (TILE-08);
- favourites, kept at the top.

This is also how fixed ramps are placed (TILE-10), and how a single wall is switched: pick the variant with the walls wanted and place it over the tile.

#### EDIT-09 · Ramp tool

*Later.*

Places a flexible ramp (TILE-14) in five moves:

1. Drag over tiles on the active layer. They are tinted, and their free sides show as thick lines.
2. Click one free side.
3. Change layer, drag over the target tiles and hover one of their free sides: the ramp shows as a live preview, with its walls and its ground.
4. Click to connect. The walls open where the ramp joins.
5. Four icons float over the ramp: curve, slope, width and remove. Each opens one slider.

Until it is built, climbs are made with the fixed ramp tiles and the pencil.

#### EDIT-10 · Move tool

*New.*

Drag to slide the whole level, cell by cell. Tiles that end up outside the phone frame turn dashed red, with a count of them. A "Centre in phone" pill puts the level in the middle of the frame. The tool moves the whole level, never a part of it.

#### EDIT-11 · Ground tool

*New.*

Drag over tiles to set their ground mode: Solid or None (TILE-13). With the tool active, every area that is not Solid shows a dashed outline and a label, and a click selects it to change it. One slider sets the ground's depth for the whole level.

#### EDIT-12 · Biome picker

*New.*

A dropdown at the top left lists the biomes: a round preview of each one's sky, and its name. Picking one changes the level's biome at once. The list ends with "New biome".

#### EDIT-13 · Biome editor

*New.*

Makes a biome, or changes one. It takes the place of the layer stack and hides the tools, so the whole level shows while its colours change.

- **Every colour of the biome can be set:** the three colours of each material (ground, floor, border walls), the two sky colours, the deep colour, the shadow tint, and the tee, cup and flag colours (ART-01). Each is set with hue, saturation and lightness sliders, or a hex code.
- **Amounts:** how strong the gradient is and how far the fog reaches.
- **A name**, and Done and Delete buttons. A built-in biome is not deleted or overwritten: changing one makes a copy.
- **A biome is its own file**, so several levels can share it.

It takes over what GDD 1 planned as the Biome Lab (DBG-02).

#### EDIT-14 · Biomes refresh by themselves

*New.*

When a biome's file changes on disk, the running editor, and a debug build of the game, show the new colours within a second, without a restart or a click. A code agent can then tune a biome by editing its file while a person watches the result.

#### EDIT-15 · Save

*New.*

Save writes the level file (ARC-19). The file is named after the level; there is no "save as". A level with issues is saved all the same. A red dot on the Save button, and the status text, say when there are unsaved changes.

#### EDIT-16 · Checks

*New.*

A level is checked when it is saved and when it is played. The checks:

| Issue | Means |
|---|---|
| No tee | The level has no tee tile |
| Several tees | More than one |
| No cup | The level has no cup tile |
| Several cups | More than one |
| Cup out of reach | No way over tiles and ramps leads from the tee to the cup, counting a drop down from an open edge |
| Tiles cut off | Some tiles cannot be reached from the tee |

The issues are listed under the Save button. Clicking one marks its tiles in dashed red. The list follows the edits, and goes away when nothing is left. A level without issues is **Ready**; one with issues **Needs work**.

#### EDIT-17 · Play-test

*New.*

Play saves the level, bakes it (ARC-20) and plays it inside the phone frame, with the real game: the same ball, shot and camera. The editor's controls hide. "Back to editing", or Esc, returns to the editor with the same tool and the same view. A level with issues does not start: the issue list shows instead. There is no bake button: playing is baking.

#### EDIT-18 · Levels window

*New.*

Opened by the arrow beside the level's name: a window over the editor, with a blurred, darkened view of the level behind it.

- A search field, and a count: "3 levels · 2 ready".
- One card per level, three to a row: a 3D preview on the level's own sky, its name, when it was last saved, and Open, Duplicate and Delete. The open level is marked "Open now".
- Each preview has a badge: green "Ready" or red "Needs work"; hovering it lists the issues (EDIT-16).
- The last card is a dashed "New level": an empty grid with one layer.
- Delete asks first. Leaving a level with unsaved changes asks: Save, Discard or Cancel.

#### EDIT-19 · Undo and redo

*New.*

Undo and redo cover every change to the level: tiles, walls, ramps, layers, ground, name and biome. The history has no fixed end within a session. Opening another level clears it.

### 2.7 · Agents

A code agent must be able to build, change and check a level without the screen. It has two ways in, and both give the same level a person would make in the editor.

#### CMD-01 · A level is a readable file

*New.*

A level is one text file that a person or an agent can read and write directly (ARC-19). It holds everything needed to make the level again: nothing about a level lives only in the editor. One tile takes one line, so a change shows as a small diff.

#### CMD-02 · Text commands

*New.*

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

`<tile>` is an id of the tileset (TILE-06), `<rot>` is 0 to 3 quarter turns, `<side>` is `north`, `east`, `south` or `west`, and `<walls>` is a list of sides such as `north,west`. `fill` walls the outside of its rectangle, like the Area tool (EDIT-07). The flexible ramp's commands come with the tool (EDIT-09).

#### CMD-03 · Running commands without the screen

*New.*

The game can be started without a window to run a list of commands from a file or from standard input, and it prints the result of each. An agent can so build a level, check it and save it in one run.

#### CMD-04 · Checks as text

*New.*

`check` prints the issues the editor lists (EDIT-16), one per line, each with the cells involved, and nothing when the level is Ready. A wrong command prints what is wrong and changes nothing.

#### CMD-05 · Example

*New.*

A two-deck hole: a tee deck, a ramp down, and a green with the cup.

```
new "First steps"
layer add top
fill 1 0 0 1 1 floor
place 1 0 0 tee 0 north,west
place 0 2 0 ramp_1 3 north
place 0 2 1 ramp_1 3 south
fill 0 3 0 4 1 floor
place 0 4 1 cup 0 east,south
check
save
```

### 2.8 · Development tools

Tools for tuning the game while we build it. None of the tools GDD 1 asked for is built yet, and there is no debug build: every build starts the game itself. They stay here because the values "found by playing" need them. The level editor (2.6) is the first of these tools to be built, and its biome editor takes the Biome Lab's place.

#### DBG-01 · Config panel

*Not built.*

Every tunable value of the game (ball, shot, camera, HUD, biome) can be changed live while playing, from a panel opened with F1 on desktop or a three-finger tap on the phone. Changes apply at once and can be saved, so the values that make the game feel right are found by playing.

#### DBG-02 · Biome Lab

*Not built.* Replaced by the biome editor (EDIT-13) and the refresh of biome files (EDIT-14).

#### DBG-03 · Trajectory preview

*Not built.*

While aiming, an animated dashed line can show the path the ball will take: along the floor, off the walls and through the air. It is off by default, and how much of the path it shows can be limited, from a short guide to the full path to where the ball stops. It helps us design holes and judge how easy their solution is to find. It is never part of the game.

It waits: the physics engine cannot run the ball ahead of time (ARC-08), so the path cannot be computed while aiming. One way to build it later is to play the shot out of sight once the aim settles, and draw the path it took.

#### DBG-04 · Keyboard aim

*Not built.*

On desktop, the shot can also be aimed with the keyboard: the direction and the power are set with the arrow keys and shown as numbers, and a key shoots. It gives exact shots that can be repeated, for tuning the ball and judging holes. It is never part of the game.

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
| Camera | A fixed axonometric view where every screen is worth framing, rotating in 90° steps. | REF-01 | SCN-02 to SCN-04 |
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

- **Gradient.** Only the ground's sides have one. They blend into one deep colour per biome as they go down: at most 16 % at 1.2 tiles below the lowest deck, none at the highest deck, eased, and a little less on the lit side.
- **Tops.** Lower decks are a touch darker and cooler than higher ones: at most about 4 %.
- **Fog.** Below the lowest deck the blocks fade into the sky colour behind them, over about three tiles.

**Shadows** (SCN-05). Solid and hard-edged: a tint that multiplies the colour under it. The sun stands 45° above the horizon, on the side the light comes from, and never moves.

**What a biome gives.** Three colours for each of the three materials; two sky colours, for the edges and the centre of the background gradient; one deep colour; one shadow tint; and single colours for the tee, the cup and the flag. Code never writes a world colour directly. The ball and the HUD are white and carry their own colour, so a later ball skin needs no biome change; the ball is flat, with no tone, light or shadow on it, and reads apart from the HUD by its shadow on the floor. The flag is the one saturated colour, so the target stands out.

All the numbers above are starting values, found in the render lab and tuned while we build. Five biomes come built in. **Rose terrace** is the reference.

| Rose terrace | Top | Lit side | Shade side |
|---|---|---|---|
| Ground | `#FBD3C9` | `#F59C93` | `#C9708F` |
| Floor | `#9ED9A4` | `#6FBF8F` | `#4E9C8C` |
| Border walls | `#FFF7EE` | `#F3E6E0` | `#E2D2D6` |

Sky edges `#BFE3DC`, sky centre `#E9F4E6`, deep colour `#7A5AA8`, shadow tint `#9A8FD0`, tee `#FFF7EE`, cup `#3E6B66`, flag `#FFC93D`.

| Ember canyon | Top | Lit side | Shade side |
|---|---|---|---|
| Ground | `#FF9A3D` | `#F2622B` | `#A8322E` |
| Floor | `#FFD27A` | `#F2A24B` | `#C06A3C` |
| Border walls | `#FFE9C2` | `#F7D8A8` | `#E3BD92` |

Sky edges `#2A1A1E`, sky centre `#5A2E2A`, deep colour `#5A1E3C`, shadow tint `#B07090`, tee `#FFE9C2`, cup `#5A1E3C`, flag `#7EE0D0`.

| Moon harbour | Top | Lit side | Shade side |
|---|---|---|---|
| Ground | `#7C9BEA` | `#5568D6` | `#3B3BA0` |
| Floor | `#F2CD8E` | `#D2A677` | `#A6806F` |
| Border walls | `#F8F0E2` | `#E6E0E2` | `#CFCBDA` |

Sky edges `#162136`, sky centre `#24395A`, deep colour `#1B1F6B`, shadow tint `#8080A8`, tee `#F8F0E2`, cup `#3A2F4A`, flag `#FF6B6B`.

| Coral cliff | Top | Lit side | Shade side |
|---|---|---|---|
| Ground | `#F7A07E` | `#EC6F5E` | `#B8477A` |
| Floor | `#86D2B6` | `#62B09F` | `#4E8F90` |
| Border walls | `#FFF3E0` | `#F2E2D0` | `#DFCDC6` |

Sky edges `#F0BE9A`, sky centre `#F8E0C2`, deep colour `#7A3F9C`, shadow tint `#8FA8CC`, tee `#FFF3E0`, cup `#2F5560`, flag `#FFCB3D`.

| Garden at dusk | Top | Lit side | Shade side |
|---|---|---|---|
| Ground | `#B9C76A` | `#8E9A66` | `#6F7D61` |
| Floor | `#B9C76A` | `#8E9A66` | `#6F7D61` |
| Border walls | `#F7F0DA` | `#E8DEC4` | `#D2C7B4` |

Sky edges `#3A3647`, sky centre `#42405A`, deep colour `#4A4470`, shadow tint `#6B73A6`, tee `#F7F0DA`, cup `#4E5A45`, flag `#F2542D`.

**As built.** The game has one biome, Garden at dusk in its Prototype I form (`dusk_garden.tres`): one colour per surface (floor `#B9C76A`, walls `#DDD3AC`, tee about `#F5F2EB`, cup `#4E5A45`, flag `#F2542D`), tones that multiply it (lit side `#C4C5F5`, shade side `#99A0E9`, shadow `#6C73A6`), walls darkening towards their base (strength 0.5, tint `#8C8FC4`, over 0.9 m) and fog between 0.1 m and 1.3 m below the lowest deck. The light comes from the right of the screen at the starting view, with two side tones instead of four steps. Four colours sit outside the biome: the flag's pole, the cutout's ring, the HUD's shadow and the sparks.

#### ART-02 · The hole: Tower Stair

*Kept.* The hole of Prototype I, and the one the game opens until a tile hole takes its place (FLOW-05).

The hole is a square stairwell. The tee sits on a tower at the top. The fairway goes down round a central void in flights joined by flat landings, climbs back up one level, and ends at a kicker that jumps inwards onto an island green in the middle, where the cup is. The fairway is a little under six ball widths wide, with low cream walls along every edge. It is built by hand with CSG shapes (ARC-05).

1. **Tee deck.** A broad square deck on the tower, walled all round, with room to aim.
2. **First flight.** A ramp down; the ball speeds up and arrives on a long flat landing.
3. **Bank corner.** A 45° bank wall across the corner, to test whether one bounce carries the ball into the next flight.
4. **Second flight.** A ramp down towards the camera, ending on a long flat landing.
5. **Square corner.** A plain corner, to compare with the bank corners.
6. **Third flight.** The longest ramp down, to the lowest point of the hole, where the ball is fastest.
7. **Bank corner.** A second bank wall, hit at the highest speed, that turns the ball into the climb.
8. **Climb.** A ramp up one level; a soft shot rolls back down to the corner.
9. **Turn-in.** A square corner that turns the fairway towards the centre.
10. **Kicker.** A long open ramp without walls that launches the ball.
11. **Gap.** A short, forgiving jump over the void.
12. **Island green.** A square island on a pillar, a little lower than the kicker's lip, with walls on the three far sides and open towards the kicker.
13. **Cup.** Holing out, including a ball that arrives too fast and rolls over the rim.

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

*New.*

- **Plain shapes.** A tile is flat colour on simple geometry, with no texture. Its look comes from ART-01 alone.
- **Round is round.** Hills, curves, pipes, curved walls and the bumper post are smooth, never faceted (TILE-12).
- **One wall everywhere.** Every border wall has the same square section (TILE-03), so walls of different tiles join without a step.
- **Tee and cup.** The tee is a round mark on the floor, in the biome's tee colour; the cup is a plain hole in the cup colour, with the flag.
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

#### PLAT-11 · The editor is for desktop

*New.*

The level editor (2.6) needs a mouse and a keyboard and a landscape window. It runs in desktop builds only, and phone and web builds leave it out. What it makes is played in portrait, like the rest of the game.

### 4.2 · Architecture

How the code is organised: which scenes, nodes, classes and resources make up the game, what each one does, and how they talk to each other. Items ARC-01 to ARC-17 describe what Prototype I built; ARC-18 to ARC-24 are what Prototype II adds. Each item gives the detail, with short code sketches that show the shape of a class, not its final code. The names of the new classes and folders are a first proposal: where the code settles on another name, this document follows.

The architecture rests on a few ideas:

- **Small scenes, composed.** Each concept is its own scene with its own folder. A parent places its children and wires their signals: it calls down, and children signal up.
- **Values in configs.** Every value we tune lives in a `*Config` resource. No design value is written in code.
- **Rules without the game.** The shot maths, the hole rules, the level checks and the bake are plain classes that run without the scene tree, so tests can check them directly (QA-02).
- **The engine's physics, tuned.** The ball is a rigid body that Godot's physics engine moves, with the engine's settings sized for a small ball and a little code of ours for rolling resistance and the rest rule (ARC-08).
- **Shared building blocks.** Code that knows nothing about minigolf lives in `utils/`, so later prototypes and other games can reuse it.
- **A game of loops.** Each part of the game is a loop that knows how it starts and how it ends, and one main loop moves between them (ARC-17). The editor is one more loop (ARC-23).
- **A level is data.** A level is a file. The editor only changes that data, through commands; the bake turns it into the model the game plays, and nothing else knows how a level was made (ARC-19, ARC-20).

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
  core/                 the game: game, level_game_loop, level, biome, course, tee, cup,
                        flag, ball, camera_rig, shot_controller, shot_hud
  editor/               the level editor: level_editor_loop, the tools, the picker,
                        the layer stack, the levels window, the biome editor     (new)
  debug/                development tools; today only the trajectory preview's config
utils/                  shared building blocks that know nothing about minigolf
  nodes/                tap_detector, occlusion_probe, occlusion_cutout, occlusion_cutout_ring,
                        contact_sound_player, contact_sound_source
  resources/            editable_config, input_config, occlusion_cutout_config, contact_sound,
                        material_contact_sound_tones, material_contact_sounds, sound_material
  shaders/              occlusion_cutout, occlusion_cutout_ring, dashes
  scripts/              camera_frame_settings, device_screen, screen_projection,
                        occlusion_cutout_parameters, collision_3d, sound_contact
lib/                    libraries: one folder per pattern the game is built on
  loop/                 loop, game_loop, loop_controller (ARC-17)
  drag_input/           drag_input_router, draggable, draggable_3d, drag_data (ARC-11)
  tiles/                tile data, tileset, level data, level checks, level baker     (new)
  commands/             command, command stack, text command parser                  (new)
resources/core/         the .tres files: biomes/, levels/, tiles/ (new), camera/, input/,
                        sound/ and the configs in play
assets/                 files made outside Godot: audio/ today
addons/                 third-party Godot add-ons: gdUnit4
tests/                  mirrors scenes/, utils/ and lib/
tools/                  lint.sh, test.sh and the web shell's build scripts
web/  docs/             the web page's shell and the documents, hidden from Godot
```

- **Scenes.** A scene, its root node and its script share one name, and every script of the game lives in the folder of the scene that owns it. A feature without nodes of its own becomes a small scene. Larger scenes keep their parts in subfolders (`ball/sparks/`, `shot_hud/parts/`).
- **Configs.** The script of a config goes with the scene it configures (`BallConfig` in `ball/`). Generic configs go in `utils/resources/`. The `.tres` files go in `resources/core/`.
- **Utils.** Files are sorted by what they extend, with no folder per item; a shared prefix keeps a feature together (`occlusion_cutout_*`).
- **Libraries.** A library is a pattern the game is built on, with a folder of its own under `lib/`. It knows nothing about the game's scenes, like `utils/`, but it shapes how the game's code is written instead of being a part to place in a scene.
- **One-way dependencies.** Core uses utils and lib; utils and lib never use core or `scenes/`. A library may use utils. Core never refers to `scenes/editor/` or `scenes/debug/`: they wrap the game instead. Tests check that utils and lib stay clean; the test for core is still to write.
- **Type names.** `*Config` for values tuned live (extends `EditableConfig`), `*Data` for data that is authored or passed around, `*Controller` for nodes that turn input into actions. Pure logic is named after what it computes (`CameraFrameSettings`).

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

## The name shown to a person: "BallTrailConfig" shows as "Ball Trail".
func get_display_name() -> String
```

| Config | Holds | Used by |
|---|---|---|
| `BallConfig` | radius, mass, grip, gravity, rolling and glide, bounce, smallest impact, ground angle, rest rule, colour | `Ball` |
| `BallBounceParticlesConfig` | speeds that start and fill a burst, sparks, shape, fan, timing | `BallBounceParticles` |
| `BallReadyPulseConfig` | length of the cue, size and bounce of the pop, start, reach, opacity and gradient of the echo, colour | `BallReadyPulse` |
| `ContactSound`, `MaterialContactSoundTones` | a recording with its volume, pitch and pace; the tones of a contact and the contact speeds that pick among them | `ContactSoundPlayer`, `BallAudio` |
| `ShotConfig` | cancel and max-power distances, power curve, maximum speed, dive time | `ShotController`, `ShotHud` |
| `ShotHudConfig` | colour, widths, dashes, arrow, arc, opacities, fades, arming blend, arrow pop, wave, hit pop, shadow, show distance, height, sound volume | `ShotHud` and its parts |
| `CameraConfig` | elevation, start angle, turning, settling, flick, margin, view depth | `CameraRig` |
| `BiomeConfig` | six small configs: `SkyConfig`, `AmbientConfig`, `DepthConfig`, `SunConfig`, `PaletteConfig`, `FogConfig` | `Biome` |
| `InputConfig` | double-press time and distance, tap time and distance, touch size, velocity window | `DragInputRouter`, `TapDetector`, `Draggable3D` |
| `OcclusionCutoutConfig` | radius, fade time and curve, ring and glow of the cutout | `OcclusionCutout` |
| `BallTrailConfig`, `TrajectoryPreviewConfig` | the values of two features that are not built (BALL-08, DBG-03) | nothing yet |

Plain data that is not tuned live is a `Resource` of its own: `MaterialContactSounds`, `SoundMaterial`, `LevelLayoutData`, and the tile and level data of ARC-18 and ARC-19.

World units are real metres. Colours follow ART-01: the biome colours the world; what belongs to the player carries its own colour.

#### ARC-04 · Biome

*Changed.* The tree and the parts stay. The palette, the ambient light and the depth change to carry ART-01's three colours per material, the four side steps and the deep-colour gradient (ARC-21).

The place around the hole: sky, ambient light, depth, sun, palette and fog (SCN-05, SCN-06, ART-01). Each feature of a biome is a child part that applies its own small config and applies it again when it changes. To add a feature, such as wind, add a part and a config.

```
Biome (Node3D)                       biome.gd
├── Sky (BiomeSky)                   sky.gdshader: the background gradient
│   └── WorldEnvironment             linear tone mapping, no ambient light of its own
├── Ambient (BiomeAmbient)           the painted tones of the faces
├── Depth (BiomeDepth)               walls darkening towards their base
├── Sun (BiomeSun)                   direction, height and the shadows on the floors
│   └── Light (DirectionalLight3D)
├── Palette (BiomePalette)           floor, wall, tee, cup, flag and trail colours
└── Fog (BiomeFog)                   the heights between which the blocks fade into the sky
```

```gdscript
@abstract
class_name BiomePart
extends Node3D
## One feature of a biome. Picks its settings from the BiomeConfig, applies them,
## and applies them again when they change. Hidden when the biome leaves them out.

var _settings: EditableConfig

func apply(biome: BiomeConfig) -> void:
	if _settings:
		_settings.changed.disconnect(_refresh)
	_settings = _pick(biome)
	visible = _settings != null
	if _settings:
		_settings.changed.connect(_refresh)
		_refresh()

@abstract func _pick(biome: BiomeConfig) -> EditableConfig
@abstract func _refresh() -> void
```

- **Colours reach the hole through global shader parameters.** `BiomePalette`, `BiomeAmbient`, `BiomeDepth`, `BiomeSun`, `BiomeFog` and `BiomeSky` write them through `BiomeShaderParameters` (ARC-16); the course, tee, cup, flag and trail shaders read them and never know about the biome.
- **The light is painted by the surface shaders.** Every world shader includes `painted_light.gdshaderinc`, which gives a surface its tone from the way it points and from its height (ART-01). `BiomeAmbient` writes the tones and the light's direction, `BiomeDepth` the darkening of walls towards their base. A biome without the first shows every surface in its plain colour; one without the second has flat walls. Godot's own ambient light is off.
- **The sun only casts shadows, on the floors.** `SunConfig` gives its direction, its height and the shadow's tone. In the shader the sun's light is reduced to "in the open or not", and a surface shows the shadow by how much it points up: all of it on a floor, none on a wall. A biome without a sun has no shadows and loses nothing else.
- **The sun and the light are fixed in the world.** Turning the view changes nothing in the biome: the tones and the shadows stay on the hole (ART-01).
- **The fog has no colour of its own.** A block in the fog fades into the sky's colour at its own place on the screen, worked out by the same function the sky shader uses (`sky_gradient.gdshaderinc`), so it ends in exactly what is behind it, whatever the sky's gradient. It looks like the block turning transparent, without the cost and the sorting of real transparency. `BiomeSky` gives its colours to the world shaders for this, and a biome without a sky has no fog.
- **The camera's far plane stays close.** With the far plane left at Godot's default of 4000 m the sun's shadows fade to almost nothing; at 80 m they are sharp.
- **Editor preview.** `Biome` and its parts are tool scripts, so a biome can be tuned in the editor's Inspector and seen at once in the viewport.

**As built.** `BiomePart` is a tool script with one more hook, `_leave_out()`, for a biome that leaves the part out. The camera sees `CameraConfig.view_depth` metres, 16 today, and the sun's shadows reach 40 m. Every sky shares one environment resource, so one biome shows at a time.

#### ARC-05 · Course, tee, cup and flag

*Changed.* `Course` stays as the one thing the rest of the game knows about a hole. What changes is who makes it: the level baker, from tiles (ARC-20). The CSG source and `CourseBaker` described below stay until a tile hole plays as well as the Tower Stair; then they are removed, with `LevelLayoutData`.

The hole the ball plays on (LVL-01 to LVL-05, ART-02, SCN-06, BALL-05). It is built by hand with CSG shapes in the editor, then baked into the simple meshes and collision shapes the game loads.

```
prototype_level_csg.tscn (source, left out of exports)
└── PrototypeLevelCsg (Node3D)       course_baker.gd: the Bake button
    ├── Floor (CSGCombiner3D)        blocks, ramps, kicker, island green
    │   └── CupHole (CSGCylinder3D)  subtracted, placed by the baker
    └── Walls (CSGCombiner3D)        walls and 45° bank corners

prototype_level.tscn (baked)
└── PrototypeLevel (Course)          course.gd
    ├── Floor (MeshInstance3D)       + StaticBody3D on the "ground" layer
    ├── Walls (MeshInstance3D)       + StaticBody3D on the "walls" layer
    ├── Tee (tee.tscn)
    └── Cup (cup.tscn)               cup.gd: ball_entered, ball_left
        ├── Flag (flag.tscn)         waves in the wind: flag.gdshader
        ├── Sensor (Area3D)          the lower half of the pocket
        └── Liner (StaticBody3D)     the same half, on the "cup" layer, made of the cup's sound material
```

```gdscript
class_name Course
extends Node3D
## A baked hole: floor and walls, the tee, the cup, the area the camera must frame and the
## height below which the ball is lost. Made by CourseBaker today, by a tile compiler later.

@export var tee: Tee
@export var cup: Cup
## The playing surfaces and their walls, without the blocks below (SCN-03).
@export var playing_bounds: AABB
@export var out_of_bounds_height: float
```

- **The baker.** `CourseBaker` reads a `LevelLayoutData` resource with the tee and cup positions. It cuts the cup hole, bakes one mesh and one collision shape per surface type, places a `Tee` and a `Cup`, measures the playing bounds and the out-of-bounds height, and saves the scene. One shape per surface type means no seams for the ball to catch on inside a surface: a step of a fraction of a millimetre between two shapes is enough to make a fast ball hop (ARC-08).
- **Walls bounce more.** The walls are a body of their own, with a physics material that gives them more bounce and less grip than the floor (BALL-03).
- **A fixed interface.** The rest of the game only uses `Course`, never the nodes inside it. A later tile system can build the same scene from tiles, merging them into as few shapes as possible, without changing anything else.
- **The cup is real geometry.** A slow ball loses its support over the hole and falls in; a fast one crosses it and catches the far rim (BALL-05). `Cup.holds(point)` says whether a point is inside the cup. A sensor in the lower half of the pocket sees the ball: the cup sends `ball_entered` and `ball_left`. A ball that only dips over the rim never reaches the sensor.
- **The cup sounds like a cup.** A thin liner lines the lower half of the pocket, where the sensor is, on a physics layer of its own, `cup`, and carries the cup's sound material. A ball that has fallen in touches the liner, not the floor, so its landing is the drop, and its knocks and its roll down there sound hollow (BALL-06, ARC-09). A ball that lips out only reaches the upper half, so it never meets the liner: it bounces and sounds as on the floor.
- **The flag waves.** Its shader reads the global parameters `wind_direction` and `wind_strength`. Their defaults come from the project settings for now; a biome part can drive them later.

**As built.** The bodies sit under their meshes as `Floor/Body/Shape` and `Walls/Body/Shape`, on physics layers 1 (ground) and 2 (walls); the ball is on 3 and the cup on 4. The walls' physics material has friction 0.1 and bounce 0.3. The tee is one ring mesh and the flag a pole and a cloth, without scripts. Tee and cup have no shader of their own: they use the course's surface shader. The cup is 3.6 cm in radius and 6 cm deep. The out-of-bounds height is 25 cm below the lowest floor.

**With tiles.** `Course` gains what the grid knows: a `CourseGrid` that says, for any cell, how high the level stands there (ARC-07), and a third mesh, the ground (ARC-20).

#### ARC-06 · Camera rig

*Kept.*

The raised isometric camera (SCN-02 to SCN-04, PLAT-07). It frames the whole hole, turns when the player double-presses and drags, and settles on the nearest 90° view.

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
- **A tight depth.** The camera sees only `CameraConfig.view_depth` metres, centred on the hole: the sun's shadows band when it sees much deeper.
- **Not interpolated.** The rig turns on screen frames, so physics interpolation is off for it: an interpolated camera would project screen points from where it was a tick ago.
- **Projection for the shot.** `ScreenProjection.screen_to_world(camera, point, height)` (in `utils/scripts/`) finds where a screen point lands on a horizontal plane, used to measure the pull (ARC-12); `world_to_screen` goes the other way. Neither needs the rig, only its camera.

**As built.** The camera's near plane is 5 cm and its view depth 16 m. `CameraRig.frame(bounds)` frames any bounds it is given.

#### ARC-07 · Occlusion cutout

*Changed.* The two nodes, the ring, the fade and the shader's cut stay. What changes is how the probe decides that the ball is hidden, and how the shader knows what to cut: both now come from the grid (SCN-07).

**As built (Prototype I).**

Keeps the ball visible when part of the hole stands between it and the camera (SCN-07). It lives in `utils/`, so any object can use it.

- **Two nodes, two jobs.** `OcclusionProbe` tells whether its parent is hidden from the camera. `OcclusionCutout` opens a circle round its parent while its probe says so. Both are children of what must stay visible; the probe works on its own, and each is tested on its own.
- **`OcclusionProbe`** takes its size from the mesh it must keep visible, so its parent needs to know nothing about it. It casts rays each physics step from the camera to the target's centre and rim, against the physics bodies of the hole. The target is hidden when a ray meets something higher than the target's top, so the floor and the low kerbs beside it never count.
- **`OcclusionCutout`** is a small scene (`occlusion_cutout.tscn`: the node and its ring). When the probe's answer changes, a tween grows or shrinks the circle, over the config's fade time and along its curve. Each frame the cutout follows the target, tells the shaders what to cut and draws the ring. There is one cutout at a time: a second one in the tree is ignored, with a warning. A hidden cutout closes at once. It can be switched off (`is_enabled`): it then closes with its fade and stays closed, whatever its probe says.
- **`OcclusionCutoutParameters`** is the cutout as the shaders see it: the circle's centre and radius, and the height above which surfaces are cut. It owns the cutout's two global shader parameters and is the only one to write them (ARC-16).
- **`occlusion_cutout.gdshaderinc`** is included by every surface that can hide something. Today that is the course's surface shader: floor, walls, cup and tee. The flag is left whole.
- **Measured on the ground.** A surface is cut where it hides the ground within the radius of the target, and only if it is in front of the target and higher than its top, so the floor, the low kerbs beside the ball and whatever stands behind it stay. The opening is a circle lying on the floor, which the tilted camera shows as an ellipse. A tall block in front loses only the part that covers the ball's surroundings, not everything above the ball.
- **Both sides are drawn.** A surface that can be cut draws its inner side too, with its own colour and light. The blocks of the hole are hollow, so an opened block shows its inside, not the sky behind it.
- **The ring and the glow** are the scene's flat mesh, `OcclusionCutoutRing`, placed round the opening: an intense ring at the edge and a glow just inside it that fades towards the ball, so the eye reads the opening as a window. The mesh is drawn over everything, so the ring is always whole.
- **No dither, one see-through mesh.** The cut is a plain `discard`, which works the same in every renderer and costs little on phones. The ring's mesh is the only see-through thing it adds. The shadow pass skips the cut, so the shadows of the walls stay whole.

```glsl
render_mode cull_disabled;

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 view_ray = occlusion_cutout_view_ray(INV_VIEW_MATRIX, PROJECTION_MATRIX, world);
	if (!IN_SHADOW_PASS && occlusion_cutout(world, view_ray)) {
		discard;
	}
}
```

The probe casts five rays, to the centre and to four points of the rim.

**With tiles.** Rays against physics bodies cannot tell a wall of the ball's own tile from a block in front of it, and they cost five ray casts per step. The grid can say the same thing exactly:

- **`CourseGrid`.** The bake writes, for every cell of the level, the height of the highest thing standing in it: its surface, its walls, or the ground of a higher deck. It is a small table, a few bytes per cell.
- **The probe walks the grid.** Each physics step it takes the cell under the ball and walks, cell by cell, along the ground towards the camera. The camera looks down at 45°, so at a distance `d` along the ground the line of sight is `d` above the ball's top. A cell hides the ball when it stands higher than the line of sight where the line crosses it. The walk stops when the line of sight is above the highest point of the level: a handful of cells.
- **Rule one: never the ball's own cell.** The walk starts at the next cell. A wall of the tile the ball stands on never counts.
- **Rule two: never anything lower than the ball's top.** Border walls are lower than the ball, so the walls of the deck the ball is on never count, in any cell.
- **The cut follows the same cells.** The cells that hide the ball are written into a small mask image, one pixel per cell, which the surface shader reads as a global parameter. A surface is cut only where it lies inside the circle, in front of the ball, above its top, and in a cell the mask marks. The floor under the ball, its tile's walls and everything behind it are never cut, whatever the circle covers. The mask is written again only when the set of cells changes.
- **Outside the grid.** Anything without a grid, such as the Tower Stair, keeps the rays.

```gdscript
class_name CourseGrid
extends Resource
## What the bake knows about each cell of a level: how high it stands.

@export var cell_size: float
@export var origin: Vector3
@export var size: Vector2i
@export var top_heights: PackedFloat32Array

func cell_at(point: Vector3) -> Vector2i
func top_height(cell: Vector2i) -> float

## The cells that stand between `point` and a camera looking along `view_direction`.
func cells_hiding(point: Vector3, top: float, view_direction: Vector3) -> Array[Vector2i]
```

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
├── BounceParticles (BallBounceParticles)   sparks on wall hits (BALL-07)
├── ReadyPulse (BallReadyPulse)       the pop and the echo of a ball ready to be hit (BALL-09)
├── ContactSoundSource                what the ball is made of, for its sounds (BALL-06)
├── Audio (BallAudio)                 swing, roll, knock and thud (BALL-06)
│   └── Roll, Knock, Thud, Swing      one ContactSoundPlayer each
├── OcclusionProbe                    tells when the ball is hidden from the camera (SCN-07)
└── OcclusionCutout                   keeps the ball visible (SCN-07)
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

- **The parts listen.** `Ball` connects its own signals to its children in `_ready()`: wall hits make sparks, impacts make sounds.
- **Trail.** Not built (BALL-08). The plan: a ribbon laid on the floor in chunks, so only the last chunk is rebuilt as it grows, never cleared, coloured by the biome. `left_ground` and `landed` would make its gaps.
- **Particles.** A pool of three bursts of a few quads each; the impact speed sets how many sparks a burst has and how far they fly. A shader draws each spark flat to the screen and runs its whole animation from its age, which the node counts up while a burst shows: no particle system, so it looks the same on every renderer.
- **Audio.** Sounds come from contacts between materials, built from parts in `utils/` that know nothing of a ball:
  - A `ContactSound` is one recording with its volume, pitch and pace. A `MaterialContactSoundTones` holds the tones of one kind of contact, from softest to hardest, and the contact speeds that pick among them. A `MaterialContactSounds` holds the roll, knock and thud of one pair of materials, and a `SoundMaterial` holds its pairs and a default.
  - A `ContactSoundSource`, a child of a physics body, says what the body is made of and how it moves. The ball has one; a floor or wall without one gets the ball's default sounds. A `SoundContact` pairs the moving source with the one it moves against, and tells how fast they move against each other and what that sounds like.
  - A `ContactSoundPlayer` plays one sound at a time as a small state machine: `SILENT`, `FOLLOWING` (a continuous sound moves to the volume and pitch of the contact's strength), `CONTACT_LOST` (it plays on over the few steps the ball hops off the ground after a wall hit, then dies away) and `BURST`. The ball has one per kind of contact, so the roll and a knock sound together.
  - `BallAudio` only routes: it finds the other body's source, asks for the pair's sounds and tells a player. The players are not positional: with a far orthographic camera, 3D distance means nothing. The drop into the cup is the ball's thud on the cup's material (ARC-05).
- **Ready pulse.** `BallReadyPulse` runs the cue of ART-03 from one number, how far through it is: it tells the ball's shader how big to draw the ball for the pop, so the mesh the body rolls is never moved, and sizes and fades a quad whose shader draws the echo flat to the screen, over everything. `BallReadyPulseConfig` says how big the pop and the echo are at any point of the cue, so the shape of the cue is tested without a scene. `Ball.show_ready()` plays it; it stops, and the mesh is put back, when the ball leaves rest or is placed. The ball does not play it by itself: only the level game loop knows whether a ball at rest is ready, holed or lost (ARC-14).

**As built.** The sparks are four small classes under `ball/sparks/` (`BallSpark`, `BallSparkBurst`, `BallSparkLayout`, `BallSparkMaterials`). `Ball` also has `is_grounded` and `set_cutout_enabled()`, and drives the roll sound each physics step. `BallConfig` has no file: the ball makes its own with the default values.

#### ARC-10 · Level

*Kept.*

One hole in play: a course and a biome, with the ball, the camera, the shot and the HUD (LVL-01, FLOW-04). `Level` only places and wires its children. It has no rules: what the hole's status is and what happens next belong to the level game loop (ARC-14).

```
Level (Node3D)                        level.gd: course_scene and biome as exports
├── Biome
├── (Course)                          made from course_scene at start
├── Ball
├── CameraRig
├── OutOfBounds (Area3D)              a wide sensor below the course
├── ShotController
└── ShotHud
```

```gdscript
class_name Level
extends Node3D
## One hole in play: places the course, its biome, the ball, the camera, the shot and the HUD.

## The ball dropped below the course's out-of-bounds height (FLOW-04).
signal ball_fell_out

@export var course_scene: PackedScene
@export var biome: BiomeConfig

var course: Course
var ball: Ball

## Puts the ball back on the tee, at rest (FLOW-01, FLOW-03).
func reset() -> void
func set_shooting_enabled(is_enabled: bool) -> void   # off: no pull-back aims or shoots
```

- **Out of bounds.** A wide sensor lies below the course, its top at the course's out-of-bounds height. A ball that falls off the sides of the kicker, or short of the island green, drops into it, and `Level` sends `ball_fell_out`. Nothing is checked every frame.
- **No cutout in the cup.** The cup hides a ball inside it, but nobody has to follow that ball. `Level` switches the ball's occlusion cutout off when the cup says the ball entered, and on again when it says the ball left: by lipping out or by a reset, which moves the ball out of the cup's sensor (SCN-07, ARC-07).
- **Sensors see the ball.** The ball is on a physics layer of its own, `ball`, which only sensors look at: the cup's (ARC-05) and the level's.
- **Any hole.** `Level` gets its course as a scene and its biome as a config, so the same scene plays any hole, and the editor's play-test uses it too (EDIT-17).

**As built.** The out-of-bounds sensor is a box 200 m wide and 20 m deep. `Level.apply_biome()` changes the biome while the hole is shown.

#### ARC-11 · Input: router and draggables

*Kept.*

One input layer turns mouse and touch into the same gestures (SHOT-01, SCN-04, FLOW-03). Nothing in it knows about golf: the drags are a library, `lib/drag_input/`, and the tap detector lives in `utils/`. A loop's controller holds its router and tap detector (ARC-17), so they take input only while that loop has the focus.

- **One path.** Godot turns the mouse into touch events, so the router only handles touch, and the desktop runs the phone's code.
- **Gestures.** A press and drag; a double press and drag (two presses close in time and place); a tap with two or more fingers, all lifted soon after the first went down and none moved (`InputConfig.tap_time` and `tap_distance`).
- **Router and tap detector.** The `DragInputRouter` follows only the finger of the drag. A separate `TapDetector` counts fingers for taps and reports `tapped(finger_count)`. It watches touches without taking them, and the router turns it off while a drag is taken, so a shot or a turn never ends in a reset. A second finger cancels the drag and turns it back on, so a two-finger tap that starts on the ball still resets.
- **`Draggable`** is a node component added to whatever can be dragged. It says which gesture it answers to and where it can be grabbed. `Draggable3D` can only be grabbed within a circle around a 3D node on screen, at least `InputConfig.min_touch_size` across.
- **The router only reads.** It turns touches into events (`drag_offered`, `drag_started`, `drag_moved`, `drag_ended`, `drag_cancelled`) and knows no draggable.
- **Draggables connect.** A draggable is given its router (`Draggable.router`) and connects itself; without one it is never dragged. Whoever wires a part of the game hands its router to the draggables under it (`Draggable.connect_all_in`). There is no global group, so two routers never feed each other's draggables.
- **Who gets a drag.** On each press, the router offers the drag. Every connected, enabled draggable that accepts it bids on the drag itself (`DragData.bid`); the highest priority keeps it (`DragData.taker`). Every draggable hears the events that follow, and only the taker passes them on. The shot answers to a single press and the camera to a double press, both anywhere on screen.
- **UI first.** The router listens to unhandled input, so on-screen controls, such as the editor's, take their events first.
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

**As built.** `Draggable3D` exists and is tested, but no scene uses it: the shot's drag is a plain `Draggable`. The router marks the touch events it uses as handled.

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
- **`AimData`** is the shot being aimed. It holds only the ball's centre, the pull and the config; direction, power, whether a release would shoot and the velocity are worked out from them, so they always agree.
- **Signals.** `aim_started`, `aim_changed`, `aim_cancelled`, `shot_released` and `shot_fired`. The HUD listens to them.
- **The dive.** A release past the cancel distance emits `shot_released`; the ball is shot, and `shot_fired` emitted, `ShotConfig.dive_time` later, counted in physics steps (SHOT-08). The delay changes when the ball leaves, so the controller owns it and the HUD only draws it. Until then a new drag is ignored, and `cancel()` or a ball that left rest drops the shot with `aim_cancelled`. With a dive time of zero the ball is shot on the release.
- **Only at rest.** A drag that starts while the ball moves is ignored (SHOT-03).
- **Switched off.** `ShotController.enabled` off, no pull-back aims or shoots, and the shot being aimed or on its way is dropped. The level passes it on as `Level.set_shooting_enabled`, for the level game loop to use while the ball is holed (ARC-14).
- **No predictor.** The path of a shot cannot be computed ahead (ARC-08), so the trajectory preview waits (DBG-03). The keyboard aim gives the controller exact shots instead (DBG-04).

#### ARC-13 · Shot HUD

*Kept.*

The aiming HUD (SHOT-04 to SHOT-07): cancel circle, drag dot and dashed line, direction arrow and power arc.

- **One scene per shape.** `ShotHud` places five parts: `CancelCircle`, `PowerArc`, `DirectionArrow`, `DragLine` and `DragDot`. Each is a small scene that extends `ShotHudPart`: one flat quad whose shader draws the shape mathematically, crisp at any resolution. Every width, length and opacity is a shader value set from `ShotHudConfig`.
- **Shadows.** The sun's shadow map is too coarse for lines a few millimetres wide, so the HUD casts none. Each part has a shadow copy instead: the same scene with `is_shadow` on, drawn dark and with the normal depth test, under a `Shadows` node that `ShotHud` shifts down to the ground and along the sun's rays (SHOT-07).
- **Over everything.** The parts are drawn right in front of the camera's depth, so walls in front never hide the HUD (SHOT-07). The shadow copies are not.
- **`ShotHudLayout`** works out where every part goes from an `AimData`: whether the shot is armed, the start of the line, the arrow's start and length (its tip mirrors the pointer), and where the arc starts and how far it runs. It is plain code, so tests can check it.
- **Animated by the parts.** A part animates itself when the shot arms or disarms: the circle and the dot blend between faint and solid, the arrow pops, and the circle's shader runs the wave from the angle where the dot crossed. The dashes flow on the shader's own clock.
- **Appears on a real pull.** A press shows nothing, and plays nothing, until the pull is longer than a small `show_distance`, so a tap, or the first press of the double press that turns the view, never flashes the HUD. It fades in on the first move and fades out where the shot was taken.
- **The dive.** On `shot_released` the HUD fades, but the dot and its line stay solid: `ShotHudLayout.dive_to()` moves the pointer towards the ball and the two parts follow it, over the shot's dive time (SHOT-08). On `shot_fired` they hide.
- **The hit pop.** `ShotHudHitPop` is one more quad, flat to the screen and over everything, whose shader draws every particle of ART-04. It plays on `shot_fired` with the shot's direction and power, counts its own age, and works the particles' size and place out from `ShotHudConfig`.

**As built.** The HUD floats 2 mm above the ball's centre. Its three sounds (show, arm, disarm) are plain audio players in the scene, with one volume in `ShotHudConfig`.

#### ARC-14 · Level game loop

*Kept.*

The game's flow while a level is played (FLOW-01 to FLOW-04): a loop (ARC-17), and the one the game starts with. `LevelGameLoop` holds the `Level`, tells a `LevelGameState` what the ball and the cup report, and acts when the status changes.

```gdscript
class_name LevelGameState
extends RefCounted
## What is going on in the hole, from what the ball, the cup and the level report.

signal changed(status: Status)

enum Status { READY, ROLLING, HOLED, LOST }

var status: Status = Status.READY

func ball_shot() -> void          # ROLLING
func ball_entered_cup() -> void   # remembered
func ball_left_cup() -> void      # forgotten: the ball lipped out
func ball_stopped() -> void       # HOLED when it is in the cup, READY otherwise
func ball_fell_out() -> void      # LOST
func reset() -> void              # READY
```

```gdscript
class_name LevelGameLoop
extends Loop
## Start straight into the hole, reset on request or when the ball is lost, end when holed.

## How the loop ends: the ball was holed.
const HOLED: StringName = &"holed"

@onready var level: Level = %Level

func _ready() -> void:
	level.ball.shot_taken.connect(_state.ball_shot.unbind(1))
	level.ball.came_to_rest.connect(_on_ball_came_to_rest)
	level.course.cup.ball_entered.connect(_state.ball_entered_cup.unbind(1))
	level.course.cup.ball_left.connect(_state.ball_left_cup.unbind(1))
	level.ball_fell_out.connect(_state.ball_fell_out)
	_state.changed.connect(_on_state_changed)
	level_controller.reset_requested.connect(reset)
	Draggable.connect_all_in(level, level_controller.drag_input_router)

func _start(_data: Dictionary) -> void:
	reset()
```

```
LevelGameLoop (Loop)
├── LevelGameController (LoopController)   reset_requested
│   ├── DragInputRouter                    feeds the shot and the turn of the view
│   └── TapDetector
└── Level
```

- **The state holds the rules.** `LevelGameState` is plain code without nodes, so tests tell it what happened and read its status (CODE-04). It says `changed` only when the status really changes, so each thing is reported once.
- **Ready.** When the ball comes to rest and the status is `READY`, the loop tells the ball to show its ready pulse (BALL-09). A holed or lost ball gets none, and neither does a reset, which is no rest.
- **Holed out.** The ball comes to rest while it is in the cup. A ball that dips in and lips out leaves the cup again, and never rests there (BALL-05).
- **Lost.** The level reports that the ball fell out (ARC-10). The loop resets the hole at once (FLOW-04).
- **Reset.** The loop's controller, `LevelGameController`, asks for a reset on the `reset` input action (R) or a two-finger tap. The loop puts the ball back on the tee, and the state back to `READY`.
- **Holed.** After a short pause for the drop sound, the loop ends with `HOLED`. What comes next is the main loop's word (ARC-17). A reset during the pause calls the end off.
- **No shot once holed.** Shooting follows the status: the loop turns it off in the level (`Level.set_shooting_enabled`) whenever the status is `HOLED`, so a pull-back during the pause cannot shoot the ball out of the cup, and on for every other status, so a reset turns it back on. The reset input and the turn of the view stay.
- **No autoloads.** Prototype I needs none: parents wire their children.

**As built.** The pause before the end is `hole_out_delay`, an export of the loop (1 s), not a config value. The loop also has `status_changed`, `get_status()` and a public `reset()`.

#### ARC-15 · Debug tools

*Not built.*

None of this exists yet: there is no `DebugGame`, config panel, keyboard aim, performance overlay or Biome Lab, and every build starts `Game`. The plan stays: a debug build starts a `DebugGame` scene that holds the real game and adds the tools around it, and release builds leave `scenes/debug/` out. The level editor is built the same way, as a wrapper round the game (ARC-23), and the biome editor takes the Biome Lab's place (EDIT-13).

#### ARC-16 · Global shader parameters

*Changed.* The mechanism stays; the list of parameters changes with the painted light (ARC-21) and the cutout's mask (ARC-07).

Values many shaders share. A global shader parameter is a value every shader can read, whatever material it belongs to, so one write reaches the whole world and the shaders never know who wrote it.

Each parameter lives in three places that must agree: a declaration in the project settings, with the value it has before anyone writes it; a `global uniform` of the same name in a shader; and one owner that writes it.

The biome's parameters go through one gate, `BiomeShaderParameters`. It names every one of them as a constant and has the only function that writes them, so code never spells a name by hand and no other script calls the `RenderingServer` for them. It also remembers what it wrote, because the `RenderingServer` cannot be asked without a screen: that is how the tests check the values.

The parameters today, and what Prototype II does with them:

| Parameter | Written by | Prototype II |
|---|---|---|
| `floor_color` `wall_color` | `BiomePalette` | Replaced by three colours for each of ground, floor and wall |
| `tee_color` `cup_color` `flag_color` | `BiomePalette` | Kept |
| `trail_color` | `BiomePalette` | Kept; no shader reads it yet (BALL-08) |
| `ambient_top_tint` `ambient_light_side_tint`<br>`ambient_shade_side_tint` | `BiomeAmbient` | Removed: the materials carry their own side colours |
| `ambient_light_direction` | `BiomeAmbient` | Kept: the light's direction along the ground |
| `depth_strength` `depth_tint`<br>`depth_top_height` `depth_distance` | `BiomeDepth` | Become the gradient: the deep colour, its amount, the highest and the lowest deck |
| `sun_shadow_tint` `sun_shadow_strength` | `BiomeSun` | Kept |
| `fog_strength` `fog_top` `fog_bottom` | `BiomeFog` | Kept |
| `sky_top_color` `sky_center_color`<br>`sky_bottom_color` `sky_center_height` | `BiomeSky` | Kept |
| `wind_direction` `wind_strength` | nobody: project defaults | Kept |
| `cutout` `cutout_min_height` | `OcclusionCutoutParameters` | Kept, plus the grid's mask image, its origin and its cell size |

The world shaders are two: `course_surface.gdshader`, for the floor, the walls, the cup and the tee, and `flag.gdshader`.

#### ARC-17 · Loops

*Kept.*

The game is made of loops: a level being played, and later the level selection and the options menu. A loop knows how it starts and how it ends, and nothing about the other loops. One main loop holds the loop being played, listens to it, and starts the next one when it ends. The pattern is a library, `lib/loop/`.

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
signal finished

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
	finished.connect(get_tree().quit)
	start(LEVEL)
```

```gdscript
class_name LoopController
extends Node
## Where a loop's input comes in. Off until the main loop gives its loop the focus.

var enabled: bool = false
```

- **Controllers.** A loop's controller is the one place where its input comes in. It turns keys and touches into what the player asks for (`reset_requested`), and the loop decides what to do. `Loop.controller` names it; a loop that takes no input has none.
- **Focus.** Only the loop being played has the focus: the main loop turns its controller on, and off when the loop is replaced or the game finishes. Off, neither the controller nor the nodes under it (the router, the tap detector) receive input, and a drag under way is cancelled. This is how a pause will take the input away from a level that stays alive.
- **The main loop is called `GameLoop`.** Godot already has a class named `MainLoop`.
- **Loops end with an outcome.** A loop calls `end()` with a name for how it ended (`HOLED`) and the data the next loop needs. Ending a loop that is not running does nothing.
- **Transitions.** `add_transition(from, outcome, to)`: when `from` ends with `outcome`, `to` starts with the data `from` ended with. The loop that ended is freed. A loop that leads to itself is started again without being rebuilt.
- **The end of the game.** An outcome without a transition finishes the main loop. `Game` then closes the window (FLOW-02).
- **The one platform branch.** A browser tab and a phone app cannot close themselves, so there `Game` leads the holed level back to itself, and the hole starts again (FLOW-02). `Game.can_close` holds that answer.
- **No nesting.** The main loop is not a loop itself, and a loop does not hold loops. A loop shown over another one, as an options menu over a level, is left for the milestone that needs it.
- **Inside a loop.** What happens while a loop runs is the loop's own business: a reset starts the hole again without ending the level loop.

**As built.** `Loop.controller` is an export. There is no debug build yet, so `Game` is the main scene of every build.

#### ARC-18 · Tiles and the tileset

*New.*

What a tile is in code (TILE-04 to TILE-08), and where tiles are found.

```gdscript
class_name TileData
extends Resource
## One tile of the tileset: what it is called, what it covers and the surface it gives.

enum Kind { FLAT, TURN, RAMP, OBSTACLE, HILL, PIPE }

@export var id: StringName              ## unique in the tileset, never reused: &"ramp_1"
@export var display_name: String
@export var kind: Kind
@export var footprint: Vector2i = Vector2i.ONE   ## cells covered, before rotation
@export var rise: int                   ## height steps from the near end to the far end
@export var wall_edges: Array[TileEdge] ## the edges that can carry a wall
@export var shape: TileShape            ## how its surface is made
```

```gdscript
class_name Tileset
extends Resource
## Every tile of the game, found by id.

@export var tiles: Array[TileData]

func find(id: StringName) -> TileData        # null when unknown
func of_kind(kind: TileData.Kind) -> Array[TileData]
```

- **One tileset file.** `resources/core/tiles/course_tileset.tres` lists every tile. A test checks that ids are unique and that every tile has a shape.
- **Shapes are rules, not models.** A `TileShape` makes the tile's surface from a few numbers: `FlatTileShape`, `RampTileShape` (length and steps: every straight ramp), and later a height profile, a height field, a swept section and a quarter ring (TILE-12). Nothing is modelled outside Godot, so every tile meets its neighbours exactly.
- **A shape gives three things:** the triangles of its playing surface, the outline of that surface for the ground, and the line each wall edge follows, so the bake can build walls along it.
- **Special tiles are plain tiles with a role.** The tee and the cup are floor tiles that also say where the `Tee` and the `Cup` scenes go; the cup's shape has the hole in it.
- **Edges are named in the tile's own frame**, before rotation; a level stores walls by the side of the cell they end up on (ARC-19).
- **Pure data.** Tiles and the tileset live in `lib/tiles/` and need no scene.

#### ARC-19 · Level data and the level file

*New.*

A level as data (LVL-05, CMD-01). `LevelData` is what the editor changes, what the checks read and what the bake turns into a `Course`.

```gdscript
class_name LevelData
extends Resource
## One level: its tiles by layer and cell, its ground and its biome.

@export var name: String
@export var biome: StringName
@export var ground_depth: int            ## height steps below the lowest layer
@export var layers: Array[LevelLayerData]

func tile_at(layer: int, cell: Vector2i) -> PlacedTileData
static func from_json(text: String, tileset: Tileset) -> LevelData   # says what is wrong
func to_json() -> String
```

```gdscript
class_name PlacedTileData
extends Resource
## A tile in a level: which one, where, which way and with which walls.

@export var tile: StringName             ## an id of the tileset
@export var cell: Vector2i               ## the cell of its first corner
@export_range(0, 3) var rotation: int    ## quarter turns
@export var walls: Array[StringName]     ## sides of the tile that have a wall: north, east…
```

The file is JSON, readable and stable, with one tile per line:

```json
{
  "version": 1,
  "name": "First steps",
  "biome": "rose_terrace",
  "ground_depth": 8,
  "layers": [
    { "tiles": [
      { "x": 2, "y": 0, "tile": "ramp_1", "rot": 3, "walls": ["north"] },
      { "x": 2, "y": 1, "tile": "ramp_1", "rot": 3, "walls": ["south"] },
      { "x": 3, "y": 0, "tile": "floor", "rot": 0, "walls": ["north"] },
      { "x": 4, "y": 1, "tile": "cup", "rot": 0, "walls": ["east", "south"] }
    ] },
    { "tiles": [
      { "x": 0, "y": 0, "tile": "tee", "rot": 0, "walls": ["north", "west"] },
      { "x": 1, "y": 1, "tile": "floor", "rot": 0, "walls": ["south"] }
    ] }
  ],
  "ground": [
    { "layer": 0, "rect": [3, 0, 4, 1], "mode": "none" }
  ]
}
```

- **Layers are in order,** from the lowest: the first is layer 0, and each is one height step above the one before (TILE-02).
- **Tiles are named by id** (TILE-06). An unknown id, a tile on top of another, or a wall on an edge that cannot carry one stops the load, with a message that names the line.
- **Walls are stored,** per tile and per side, because they are set by hand (TILE-08). A wall between two tiles belongs to one of them; the load keeps one when both name it.
- **Ground is Solid unless listed.** `ground` lists only the areas set to None (TILE-13).
- **Ramps of the flexible kind** get their own list, `ramps`, when the tool exists (TILE-14). Fixed ramps are tiles.
- **Never stored:** the ground's mesh, the baked model, thumbnails, and whether the level is Ready. They are worked out from the file.
- **A version number** lets a later format read older files.
- **Where they live.** Levels are `resources/core/levels/<name>.json`, named after the level (EDIT-15). Biomes are files of their own, so levels share them (EDIT-13).

#### ARC-20 · The bake

*New.*

Turns a `LevelData` into the `Course` the game plays (LVL-05, EDIT-17). `LevelBaker` is plain code: the same level always gives the same course, and tests bake levels without a screen. It replaces `CourseBaker` (ARC-05).

```
LevelData ─► LevelBaker.bake(level, tileset) ─► Course
                                                 ├── Floor   one mesh, one collision shape
                                                 ├── Walls   one mesh, one collision shape
                                                 ├── Ground  one mesh, one collision shape
                                                 ├── Tee, Cup (with its Flag)
                                                 └── grid: CourseGrid, playing bounds, out-of-bounds height
```

The bake renders only what is needed and avoids the problems tiles cause when each is its own model:

| Problem | How the bake avoids it |
|---|---|
| **Seams the ball catches on.** Two shapes side by side leave an edge a fast ball can hop on. | The floor of the whole level is one mesh and one collision shape. Every corner is snapped to the grid before the mesh is built, so two tiles share the very same points, and flat neighbours at one height are merged into large rectangles: no edge is left inside a flat stretch. Where a ramp meets a floor the edge is real, and shared. The physics engine's removal of inner edges is switched on if the tests need it. |
| **Hidden faces.** Tiles with their own sides would draw, and collide with, faces buried between neighbours. | Tiles have no sides (TILE-04). The ground is made from the outline of each deck: a side is built only where the neighbour cell is lower or empty, and only down to that neighbour's height. The ground has no top under a tile and no bottom at all. |
| **Overlapping walls.** Two neighbours that both wall their shared edge, or two walls meeting at a corner, would overlap. | Walls are built from edges, not from tiles. The bake gathers every walled edge once, joins the edges in a line into one long box, and ends each run with a corner piece cut to fit its neighbour, so corners are closed and nothing overlaps (TILE-09). |
| **Z-fighting.** Two faces in the same plane flicker. | No two meshes share a plane: walls stand on the floor's edge and their foot face is not built; the ground starts under the floor's rim; the tee's mark is lifted a hair above the floor, as today. |
| **Shadow leaks.** Thin or open shapes let light through where they join. | Only the walls and the ball cast shadows (SCN-05). Wall runs are closed boxes that sit on the floor with no gap. The floor and the ground cast nothing, so they cannot leak. |
| **Draw calls on phones and the web.** One mesh per tile is hundreds of calls. | A baked level is three meshes with one material each, plus the tee, the cup and the flag: under ten draw calls, whatever the level's size. |

- **Steps.** (1) Place every tile's shape in the world, turned and lifted to its layer. (2) Build the floor: snap, merge flat stretches, cut the cup's hole. (3) Build the walls from the walled edges. (4) Build the ground from each deck's outline, skipping the areas set to None. (5) Make one concave collision shape per mesh, on the ground and walls layers; the ground's sides collide like walls, so a ball on a low deck bounces off the block beside it. (6) Place the tee and the cup, fill the `CourseGrid`, and measure the playing bounds and the out-of-bounds height.
- **Walls bounce more,** as today: the walls' body keeps its own physics material (ARC-05).
- **When it runs.** In the editor, on every play-test, in memory. For the game, a level is baked once and saved as a scene, so a phone loads a finished model and never runs the bake.
- **Fast enough to feel instant.** A level that fits a phone has at most a few hundred tiles. The editor's own view does not wait for the bake: it shows tiles one by one, drawn with instancing, and bakes only to play.
- **Tested by rolling.** Simulation tests bake small levels and fire the ball along and across every kind of join: floor to floor, floor to ramp, ramp to ramp, along a wall run and into a corner. The ball must not hop, slow or turn at a join (QA-02).

#### ARC-21 · Painted light

*New.* It replaces the tones of Prototype I (ARC-04) with the rules of ART-01. The colours still come from the surface shader, and the sun still only casts shadows.

```glsl
// painted_light.gdshaderinc, in short
vec3 painted_color(vec3 top, vec3 lit, vec3 shade, vec3 normal, float height) {
	// how far round from the light the face points: 1 facing it, 0 facing away
	float step_to_lit = 1.0 - acos(dot(normalize(normal.xz), light_direction)) / PI;
	vec3 side = mix(shade, lit, step_to_lit);
	// slopes blend to the top colour by how much they point up, cubed
	vec3 color = mix(side, top, pow(max(normal.y, 0.0), 3.0));
	// ground only: a slight blend into the deep colour, going down
	color = mix(color, deep_color, gradient_amount(height, normal));
	return color;
}
```

- **One shader, three materials.** The floor, the walls and the ground use the same surface shader with a different `surface` value, which picks the material's three colours. The walls skip the gradient.
- **The light's direction** is one global parameter, 22.5° off the grid, fixed in the world.
- **Gradient and tops.** The gradient is measured between the highest and the lowest deck of the level, which the bake writes; lower tops darken by the same measure (ART-01).
- **Fog.** Unchanged from Prototype I: a block in the fog takes the sky's colour at its own place on the screen, so it ends in exactly what is behind it (ARC-04).
- **Shadows.** The sun's light is reduced to "in the open or not", and a face shows the shadow tint by how much it points up: all of it on a floor, none on a wall. Faces that only graze the sun fade the shadow out, so round tiles do not flicker (TILE-12).
- **Cost.** A few blends per pixel and no extra pass.
- **Biomes.** `PaletteConfig` holds the three colours of each material and the single colours; `DepthConfig` becomes the gradient. The five palettes of ART-01 are five biome files.
- **Refreshing a biome** (EDIT-14). In the editor and in debug builds a small watcher looks at the open biome's file once a second and, when its date changes, loads it again and applies it. Applying a biome is only a few global parameter writes, so the change shows on the next frame.

#### ARC-22 · Shadows: an open spike

*New.* One question is not answered yet and needs a short experiment in Godot before the shadows are built.

**The problem.** Only the ball and the border walls cast shadows, and a wall must shade only its own deck (SCN-05). Godot's sun shadow tells the shader only "lit or not". With only the walls casting, a wall on a raised deck also throws its shadow on the deck below.

**Routes, in order of effort:**

1. **The built-in shadow as it is.** Build a real level and look at how much the stray shadows matter. Walls are 3.4 cm high and the sun is at 45°, so a wall's shadow is 3.4 cm long on its own deck; on a deck one step lower it lands a little further out. It may read as right.
2. **Our own depth pass.** Draw the walls and the ball from the sun's direction into a small depth image, and let the surface shader compare: it can then tell how far above the floor the caster is, and drop a wall's shadow on any deck but its own. This is what the render lab does.
3. **Baked strips.** The light never moves, so the bake can lay a flat shadow strip beside each wall, on its own deck only. Only the ball then needs a live shadow.

**What decides.** How it looks on the reference hole, and the frame time on a mid-range phone and on the web (PLAT-08). Route 1 is tried first because it costs nothing.

**Also to check in the same spike:** that the floor and the ground can be left out of the shadow pass without losing the shadows that fall on them, and that the far plane and the shadow distance still give sharp shadows on a level of the largest size (ARC-04).

#### ARC-23 · The level editor

*New.*

The editor's code (EDIT-01 to EDIT-19). It is a loop like the level being played (ARC-17), and it wraps the game without the game knowing it.

```
LevelEditorLoop (Loop)                  holds the LevelData being edited
├── LevelEditorController (LoopController)   keys and mouse: tools, shortcuts
├── LevelView (Node3D)                  the tiles of the level, drawn one by one
│   ├── Biome
│   ├── CameraRig                       the game's camera, with zoom
│   ├── Tiles                           one MultiMesh per tile shape
│   ├── Grid                            the active layer's grid
│   └── Preview                         what the tool is about to do
├── Tools                               one node and one script per tool
│   └── AreaTool, PencilTool, RampTool, MoveTool, GroundTool
└── Screen (CanvasLayer)                buttons, layer stack, picker, issue list,
                                        levels window, biome editor
```

- **Commands.** Every edit is a `Command` with `do()` and `undo()`, kept on a `CommandStack` (`lib/commands/`). A tool never changes the `LevelData` itself: it builds a command and hands it to the stack. Undo, redo and the unsaved-changes dot all read the stack (EDIT-03, EDIT-19).

```gdscript
@abstract
class_name Command
extends RefCounted
## One change that can be done and undone.

@abstract func do() -> void
@abstract func undo() -> void
```

- **The view follows the data.** `LevelData` says `changed` with the cells that changed, and `LevelView` redraws only those. Tiles are drawn with instancing, one `MultiMesh` per shape, so the editor stays smooth without baking.
- **Picking.** A tool finds the cell under the mouse by crossing the mouse's ray with the plane of the active layer (`ScreenProjection`, ARC-06). No physics is involved.
- **Checks.** `LevelChecks.run(level, tileset)` returns the list of issues, each with its cells (EDIT-16). It is plain code: reaching the cup is a walk over the tiles, through open edges and ramps, with drops down from open edges.
- **Play-test.** Play saves, runs the checks, bakes, and asks the main loop for the level loop with the baked course; leaving it comes back to the editor loop, which kept its level, tool and view (EDIT-17). `Game` gains the two transitions.
- **Levels on disk.** A `LevelLibrary` lists, loads, saves, duplicates and deletes level files, and gives each its state: Ready or Needs work (EDIT-18). Previews are drawn from the level's data when the window opens, not stored.
- **Entering the editor.** A desktop build opens the editor from a key in the game, or straight away with a command-line flag. Which key is settled while building.
- **Desktop only.** `scenes/editor/` is left out of phone and web exports (PLAT-11), and core never refers to it (ARC-02).

#### ARC-24 · Commands as text

*New.*

How an agent drives the editor (CMD-02 to CMD-04).

- **One parser.** `TextCommands.parse(line, level, tileset)` turns a line into the same `Command` the tool would build, or into an error that says what is wrong. It lives in `lib/commands/` with the stack, and is tested line by line.
- **Without a window.** Started headless with a commands file, the game makes a `LevelData`, a `CommandStack` and the parser, runs the lines, prints each result and exits with an error code when a line failed. No scene of the editor is loaded.
- **Same path.** `save`, `check` and `play` call what the buttons call. A level made by commands and one made by hand give the same file.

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

**As built.** The code still cites GDD 1's IDs in its doc comments and tests. Removing them is a task of its own.

#### QA-01 · CI on request

*Changed.*

GitHub Actions checks the code style and runs every test without a screen when a pull request to `main` gets the `run-ci` label. It does not run on every push, to save minutes. `tools/lint.sh` and `tools/test.sh` run the same checks on the developer's machine.

#### QA-02 · Three levels of tests

*Kept.*

- **Unit tests** check logic, such as the drag thresholds, the power curve and the camera framing.
- **Simulation tests** fire shots without a screen and check the outcome: the ball climbs a ramp, bounces off a bank wall, rolls across joins without a bump, drops into the cup.
- **Scene tests** drive a drag with simulated input and check the HUD and the shot states.

Prototype II adds, at the first two levels: the tileset's rules, loading and saving level files, the level checks, each command and its undo, each text command, and the bake, tested by rolling the ball over what it makes (ARC-20).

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
| **Course** | A set of holes played in order. In code, `Course` is one baked hole. |
| **Hole**, **level** | One level, from tee to cup. |
| **Tee** | Where the ball starts. |
| **Cup** | The target the ball must drop into. The ball is in when it falls in and stops. |
| **Tile** | A piece of playing surface with its own walls, placed on the grid (TILE-04). |
| **Tileset** | The list of every tile, each found by its id (TILE-06). |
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
| **Kicker** | An open ramp without walls that launches the ball. |
| **Flight**, **landing**, **island green** | Parts of the Tower Stair: a ramp between two landings, a flat stretch between two flights, and the separate green that holds the cup (ART-02). |
| **Biome** | A small palette of flat, vibrant colours, with its sky and fog, that dresses a hole and evokes a place. |
| **Material** | One of the three things a biome colours with three colours each: ground, floor and border walls (ART-01). |
| **Deep colour** | The colour the ground's sides blend into as they go down. |
| **Bake** | Turning a level file into the model the game plays (ARC-20). |
| **Occluder** | A part of the hole that stands between the camera and something behind it. |
| **Occlusion cutout** | The circle cut through occluders around the ball, so it stays visible (SCN-07). |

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
| **Dive** | What the drag dot does on the release of a shot: it runs into the ball, which leaves when the dot reaches it (SHOT-08). |
| **Hit pop** | The burst of sharp particles round the ball when the dot hits it (ART-04). |
| **Ready pulse** | The cue a ball shows when it is fully stopped and ready to be hit again: it pops, and an echo of it grows out and fades (ART-03). |

### A.5 · Development

| Term | Meaning |
|---|---|
| **Config** | A set of values we tune by playing, such as the ball's friction or the HUD's line width. |
| **Level editor** | The tool inside the game where holes are built from tiles (2.6). |
| **Tool** | One way of editing in the level editor: Area, Pencil, Ramp, Move or Ground. |
| **Command** | One change to a level that can be done and undone. Buttons, undo and agents all use commands (EDIT-03). |
| **Level file** | The readable file that holds a level (ARC-19). |
| **Check**, **issue** | A rule a level must meet to be played, and a level's failure to meet it (EDIT-16). |
| **Ready**, **Needs work** | A level with no issues, and one with some. |
| **Play-test** | Playing the level being edited, from inside the editor (EDIT-17). |
| **Phone frame** | The outline of the reference phone shown over the editor's view. |
| **Agent** | A code agent that builds or tunes levels and biomes through text commands and files (2.7). |
| **Trajectory preview** | A debug line that shows the path the ball will take while aiming (DBG-03). Not built. |
| **Debug build** | A build with the development tools. There is none yet (ARC-15). |
