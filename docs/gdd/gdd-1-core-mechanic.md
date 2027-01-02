---
id: GDD-1
title: "Prototype I: Core Mechanic"
subtitle: "GDD Document 1 – A Minigolf Game"
description: "First iteration of “A Minigolf Game”, which explores the basic player mechanics of the game."
author: Alberto Hernández Cerezo
date: December 2026
version: "0.1"
source: gdd/gdd-1-core-mechanic.md
---

# Prototype I: Core Mechanic

## 0 · About this document

This is the game design document for Prototype I of A Minigolf Game. It says what the prototype must do, how it should look, and how it is built, so the person or code agent who builds it can work from it alone.

- **The Markdown file is the source of truth.** The PDF is a print of it. When the two differ, the Markdown wins.
- **Requirements have IDs.** Each one is a prefix and a number, such as `BALL-05`. Code, tests, commits and pull requests cite them. Once given, an ID is never reused or renumbered.
- **How it is organised.** Sections 1 and 2 say what the prototype does, section 3 how it looks, section 4 how it is built. The glossary in Appendix A fixes the words we use.
- **Values found by playing.** Where a number is given as a starting point, the final value is found by playing, with the development tools of 2.6.
- **Changes.** A change to the game is made here first, then in the code.

## 1 · Goal and scope

### 1.1 · Goal

Build a simple prototype that runs on a computer, in a window with the dimensions of a mobile screen in portrait mode, where the player guides a golf ball across a hole by dragging and releasing.

This first prototype proves that we can build the basic game mechanics, and explores how to code them so they reach the level of player satisfaction we want for the final game. That is why we focus on the main mechanics: how the ball rolls, and how the player interacts with it.

### 1.2 · In scope

- One simple hole.
- Player interaction with the ball, using the mouse in place of a finger.
- Ball physics: rolling, bouncing, stopping and dropping into the cup.
- A desktop build in a portrait, phone-sized window.

## 2 · Game requirements

### 2.1 · Game flow

The prototype is a single hole: it opens straight into play and closes when the ball drops into the cup.

#### FLOW-01 · Start on launch

The game starts as soon as the application launches, with the ball resting on the tee and ready to be shot. There is no welcome screen, start button or menu.

#### FLOW-02 · End on holing out

The game ends when the ball drops into the cup, and the application closes after a short pause, so the drop can be heard. There are no win messages, animations or summary screens. On the web and on phones, where the game cannot close itself, the hole starts again instead.

#### FLOW-03 · Reset at any time

At any point in the game, whether the ball is resting or rolling, the player can reset the game. The ball goes back to the tee, at rest, ready for a new shot. The player resets with a single dedicated input: the R key, or a two-finger tap on a touch screen.

#### FLOW-04 · Falling off resets the game

If the ball goes out of bounds, the game resets exactly as in FLOW-03: the ball goes back to the tee, at rest, ready for a new shot.

#### FLOW-05 · Shots and time

The game counts the shots of the hole and its time, and shows them on the level game HUD (HUD-01).

- **Shots.** A shot counts when the ball is shot. A cancelled pull is no shot.
- **Time.** The time starts with the first shot. It runs while the ball rolls and while it rests, and stops when the ball is holed. It is the game's time, the one the ball moves in: time the game spends in the background does not count, and neither does time the player cannot play, as when the level lies behind the menu.
- **Reset.** A reset, asked for by the player (FLOW-03) or after a fall (FLOW-04), puts the shots and the time back to zero, and the time waits for a first shot again.

### 2.2 · Level design

The prototype has one hole, built by hand to test the shot and the ball physics rather than to be a fun puzzle. Its design is in ART-02.

#### LVL-01 · One hole

The prototype has a single hole, from tee to cup.

#### LVL-02 · Several levels

The hole is built on several levels. The ball goes down and up between them on ramps, and the hole ends with a jump down onto the green.

#### LVL-03 · Whole hole on one screen

The whole hole, from tee to cup, fits on screen at once, so the player always sees where the ball is going.

#### LVL-04 · Walls everywhere but the jump

Every edge of the fairway has a wall, including behind the tee, so the ball can only leave the hole at the end. The kicker has no walls, and the ball can roll off its sides. Missing the island green also takes the ball out of bounds (FLOW-04).

#### LVL-05 · Elements for testing the mechanics

The hole contains every element needed to test the shot and the ball physics:

- **Ramps down and up**, to test the ball speeding up, slowing down and rolling back.
- **Flat landings**, to test how the ball slows down and comes to rest.
- **Corners**, square and cut at 45°, to test bouncing off walls.
- **A jump**, an open ramp over a gap, to test the ball flying and landing on a lower green.
- **The cup**, to test holing out, including a ball that arrives too fast and rolls over the rim.

### 2.3 · Scene design

The scene shows the hole as a small 3D world, seen from a fixed isometric angle that the player can rotate, with lighting and a background in the spirit of Monument Valley.

#### SCN-01 · 3D world

The hole and the ball exist in a 3D world. Ramps, drops and jumps are real height in the world, not a visual trick, and the ball moves through that space under physics.

#### SCN-02 · Raised isometric camera

The camera looks down at the hole with no perspective: parallel lines stay parallel and nothing shrinks with distance. Like an isometric view, it faces the hole at 45° between two of its sides, but it sits higher: 45° above the horizon instead of about 35°, so more of each playing surface shows. This gives the Monument Valley look, as defined in 3 · Art direction.

#### SCN-03 · Fixed camera framing the whole hole

The camera does not move by itself during play. At full zoom-out, the view a hole starts in, it does not follow the ball, and it frames all the playing surfaces of the hole on the portrait screen, as required by LVL-03. Only the player moves it: by turning the view (SCN-04) or zooming it (SCN-08). A zoomed view stays on the ball. The blocks under them may fade out of frame (SCN-06).

#### SCN-04 · Rotating the view

The player can rotate the view around the hole to see it from another side. The camera turns around the hole's vertical axis, and the hole itself never moves. At full zoom-out, the whole hole stays framed at every angle.

- The player rotates the view with a double press and drag, anywhere on screen: press, let go, press again and drag. A single drag is always a shot, so the two never mix.
- While dragging, the view follows the pointer freely, to any angle, as if the player were turning the hole by hand.
- On release, the view settles on the nearest 90° step with a smooth, eased animation. A quick flick carries on to the next step.

#### SCN-05 · Environment

The scene has a sun that casts shadows, so the player can read heights, the drop, and the ball in the air. Behind the hole is a background in the style of Monument Valley. Their exact look is defined in 3.1 · Inspiration and references and 3.2 · Design guidelines.

#### SCN-06 · Fog under the hole

Below the lowest deck, the blocks fade into the sky behind them, as in IsoPutt (REF-03), so the hole floats and only its playing surfaces need to fit on screen. The fog depends on height in the world, not on distance from the camera, so every deck stays solid and the heights between decks still read.

#### SCN-07 · Ball always visible

When part of the hole stands between the ball and the camera, a circle around the ball makes that part see-through, with a thin ring marking its edge: an occlusion cutout. The player always sees the ball: at rest, rolling, or while turning the view. Only surfaces in front of the ball are cut; their shadows stay whole.

Floor the ball can go on to from where it is, such as a ramp in front of it, stays whole in the circle with its walls, so the player sees where to shoot. A tile that hides the ball itself is cut, and so is the floor the ball reaches only through it.

A ball in the cup or in the water is the exception: the circle closes. It works again when the ball leaves the cup, or is put back on the tee.

#### SCN-08 · Zooming the view

The player can zoom the view in to look at the ball and what is around it more closely, and back out.

- The player zooms with a pinch of two fingers: spreading them zooms in, closing them zooms out. On desktop and the web, the mouse wheel, a pinch on the trackpad and a scroll on it do the same.
- The zoom centres on the ball, wherever the fingers are. As the view zooms in, it glides from the middle of the hole to the ball; zoomed in, the ball stays in the middle of the screen, also while it rolls.
- The zoom goes from the whole hole, shown as 100%, to a closest view. At 100% the hole is centred again.
- The zoom is eased, never a jump. A pinch can pass either end a little, and the view springs back when the fingers lift.
- A pinch never shoots: a second finger cancels the shot being aimed, and no shot fires when the pinch ends, even if a finger is put down again (SHOT-01). A quick tap of two fingers that do not move is still a reset (FLOW-03).
- Turning the view (SCN-04) keeps the zoom, and turns around the ball. A reset returns to the whole hole.

### 2.4 · Player mechanics

The player shoots the ball like a slingshot: press on the ball, pull back, and let go.

#### SHOT-01 · Pull back and release

The player presses anywhere on the screen, drags and releases. The ball travels in the opposite direction to the drag. The press does not have to be on the ball: the pull is how far the finger moved from where it went down, and the HUD shows it around the ball.

#### SHOT-02 · Drag thresholds

Two lengths of the pull control the shot:

- **Inside the cancel distance**, releasing cancels the shot and the ball does not move. This is how the player changes their mind.
- **Past the cancel distance**, releasing shoots. Power grows from zero at the cancel distance to full at the max-power distance.
- **Beyond the max-power distance**, power stays at full.

We find both distances by playing.

![Mockup · SHOT-02: inside the cancel circle, about half power, and max power](assets/mockups/shot-02-states.svg)

#### SHOT-03 · Shoot only at rest

The player can only shoot when the ball is at rest. A drag that starts while the ball is moving does nothing.

#### SHOT-04 · Cancel circle and drag indicator

From the moment a drag starts, a faint circle around the ball marks the cancel distance, and a dot shows the pull from the ball's centre, moving as the finger moves, but goes no further from the ball than the max-power distance: pulling further adds no power. Past the circle, a dashed line joins the circle to the dot: its dashes are square and move toward the ball. Inside the circle everything stays faint; past it, it all turns solid. The change blends over a short moment, never at once, and each time the dot crosses the circle, in or out, a small wave starts where it crossed, runs round the circle and dies away. A soft sound plays when the circle shows, a rising one when the dot leaves the circle and a falling one when it comes back in.

![Mockup · SHOT-04: the dashed line runs from the circle to the dot](assets/mockups/shot-04-drag-indicator.svg)

#### SHOT-05 · Direction arrow

Past the cancel distance, an arrow starts on the circle and points where the ball will go. It pops in with a small bounce and shrinks away the same way when the dot goes back inside. Its tip mirrors the dot: as far from the ball as the pointer, on the other side. It stops growing at the max-power distance.

#### SHOT-06 · Power arc

Past the cancel distance, an arc starts drawing along the circle from the base of the arrow, clockwise seen from above, one way only. Its length shows the power. At max power it closes into a full circle, back at the base of the arrow. Its start is cut flat, flush with the arrow's side, so arrow and arc read as one shape; its growing tip is rounded.

![Mockup · SHOT-06: at max power the arc is a full circle](assets/mockups/shot-06-power-arc.svg)

#### SHOT-07 · HUD aligned with the ball

The circle, arrow, line and dot are flat shapes in a horizontal plane through the ball's centre, centred on the ball. They can have a flat, crisp shadow on the ground where the sun would throw it, so the player can see how they line up with the ball. The shadow is drawn, not cast: it does not bend over a slope or an edge. It is switched off for now, until its look is settled. They are drawn over everything: a wall in front of the ball never hides them.

#### SHOT-08 · Release

When the player lets go of a shot that is past the cancel distance, the dot dives along its line into the ball, slowly at first and then fast, and the line shortens with it. The ball leaves the moment the dot reaches it, not before, and a pop of particles marks the hit (ART-04). The circle, the arc and the arrow fade where they are meanwhile. The dive is short, so the shot never feels late. During it a new drag does nothing; a reset, or a ball that moved by itself, drops the shot. A shot released inside the cancel circle has no dive and no pop.

#### SHOT-09 · Start gauge

While aiming, a gauge marks where the finger went down, so the player sees what they are pulling away from and how far full power is. It has a filled circle for the cancel distance, a dotted ring for the max-power distance and a small dot at its centre, white like the rest of the HUD. Unlike the HUD round the ball it is flat to the screen, so its circles are round whatever the view. The pull is measured on the ground, which the camera sees at an angle, so round circles cannot match it in every direction: they are drawn a little smaller than the distances, the size at which a pull up or down the screen crosses them where the shot arms and where power is full. The animations follow the shot, not the circles.

- **Leaving the circle**, its fill fades away and a ripple runs outwards from it.
- **Coming back in**, the fill returns and a ripple runs inwards.
- **At the max-power distance**, the dotted ring turns solid and pulses once.

A drag that starts close to the ball shows no gauge: the HUD round the ball already says it all there. The gauge shows and fades with the rest of the HUD, and can run off the screen when the drag starts near an edge.

![The start gauge in the game: inside the cancel area, past it, and at full power](assets/screens/shot-09-start-gauge.png)

### 2.5 · Ball

The ball should feel as close as possible to a real minigolf ball, in how it moves, how it sounds and how it marks the hole.

#### BALL-01 · Real minigolf ball

The ball behaves as close as possible to a real minigolf ball: its weight, speed, grip on the surface and response to impacts. Every other BALL requirement is judged against this one.

#### BALL-02 · Rolling and slowing down

The ball rolls on the surface, turning as it moves, and slows down by friction until it comes to rest. Just before it stops on level ground it slows more gently, so it glides to a halt instead of stopping dead. A soft shot dies quickly; a strong shot carries across the hole.

#### BALL-03 · Bouncing off walls

When the ball hits a wall, it bounces off at a natural angle and loses some speed. A harder hit bounces back harder.

#### BALL-04 · Ramps, jumps and landing

On a ramp, the ball slows down going up and speeds up coming down, and rolls back if it lacks the speed to reach the top. Off an edge, it flies under gravity, lands, bounces a little and rolls on.

#### BALL-05 · Dropping into the cup

A ball that reaches the cup slowly enough drops in. A ball that arrives too fast rolls over or around the rim and keeps going.

#### BALL-06 · Ball sounds

The ball makes simple sounds close to a real ball:

- the putter's hit when it is shot: a duller one for a soft shot, a brighter one for a hard shot;
- a rolling sound that follows its speed, and dies away as the ball stops;
- a knock when it hits a wall, louder for a harder hit;
- a thud when it lands after a jump;
- a drop when it falls into the cup.

The roll, the knock and the thud depend on what the ball and the surface it touches are made of, so a new kind of surface can bring its own. Today the floor and the walls sound the same, and the cup has its own sounds.

#### BALL-07 · Bounce particles

When the ball hits a wall hard enough, a few white sparks pop out of the point of contact: water drops, tail towards the hit, that fly out a short way and fade as they keep drifting out. They lie flat on the screen and fan out up, down, left or right, whichever is nearest the way the wall faces on screen. Each drop's way bends a little, so no two bursts look the same. A gentle touch makes none; a harder hit throws more drops, bigger, faster and further. Landings make no sparks.

#### BALL-08 · Trail

While the ball rolls, it leaves a trail on the floor that shows the path it took. A jump shows as a gap in the trail, because the ball is in the air. The trail stays for the whole game and is not cleared on reset, so it keeps every attempt.

#### BALL-09 · Ready pulse

When the ball comes fully to rest on the hole, it shows that it is ready to be hit again: it swells and settles back with a small bounce, and an echo of it grows out of the ball and fades, clear at the ball and brightening to white at its edge. It plays once. A ball that is holed, lost or put back on the tee shows none, and the cue ends at once when the ball moves again. Its exact look is defined in ART-03.

#### BALL-10 · Fully stopped before the next shot

The ball counts as stopped only when it has stayed still for a short moment, not when it merely slows down or pauses at the top of a ramp. Only then can the player shoot again (SHOT-03), and only then does the ready pulse play (BALL-09).

### 2.6 · Development tools

Tools for tuning and designing the game while we build it. They exist only in debug builds: release builds leave them out entirely.

#### DBG-01 · Config panel

Every tunable value of the game (ball, shot, camera, HUD, biome, the level's sun and wind) can be changed live while playing, from a panel opened with F1 on desktop or a three-finger tap on the phone. Changes apply at once and can be saved, so the values that make the game feel right are found by playing.

#### DBG-02 · Biome Lab

A scene that shows the real hole, for making and tuning biomes. It switches between biomes, branches a new one from an existing one, compares two, turns the view, and checks on-screen colours against the targets of ART-01. Each biome is saved as a file the game can load.

#### DBG-03 · Trajectory preview

While aiming, an animated dashed line can show the path the ball will take: along the floor, off the walls and through the air. It is off by default, and how much of the path it shows can be limited, from a short guide to the full path to where the ball stops. It helps us design holes and judge how easy their solution is to find. It is never part of the game.

It waits: the physics engine cannot run the ball ahead of time (ARC-08), so the path cannot be computed while aiming. One way to build it later is to play the shot out of sight once the aim settles, and draw the path it took.

#### DBG-04 · Keyboard aim

On desktop, the shot can also be aimed with the keyboard: the direction and the power are set with the arrow keys and shown as numbers, and a key shoots. It gives exact shots that can be repeated, for tuning the ball and judging holes. It is never part of the game.

### 2.7 · Level game HUD

What the player reads while a level is played, apart from the shot HUD of 2.4.

#### HUD-01 · Shots and time on a glass pill

A small pill in the top left corner of the screen shows the shots taken and the time of the hole (FLOW-05). It is quiet: it blends with the scene and never asks for attention.

- **Content.** A club-and-ball icon with the shots, a thin divider, then a clock icon with the time as minutes and seconds, such as `1:07`. The shots always have room for two digits and the time for `00:00`, so the pill keeps its size at the tenth shot and at the tenth minute.
- **Place.** Inside the safe area, under the Dynamic Island (PLAT-07). It takes no input.
- **Glass.** The pill has no fill: it blurs what is behind it, with a hairline around it.
- **Ink.** White over a dark sky and dark over a light one, so it reads in every biome (ART-01).
- **Numbers.** Set in Jost Light. A digit that changes slides up and fades out, and the new one comes in from below; the digits that stay do not move. On a device set to reduce motion, digits change at once.
- **Waiting.** Until the first shot, the time is faint.
- **Holed.** When the ball is holed, a mark takes the place of the shot icon.

#### HUD-02 · Zoom level

While the view is zoomed in (SCN-08), the zoom shows as a percentage, such as `150%`, right of the pill and outside it.

- **Its own glass.** A small pill of the same glass as the pill's, as tall as it, with a magnifier icon before the number, in the pill's ink and font and a little fainter. At 100% it fades away, glass and all, so the HUD is only the pill until the player zooms.
- **Numbers.** The number changes at once, with no slide: a pinch changes it faster than a digit can slide, and sliding digits would show numbers the zoom never had. Every digit is as wide as the widest, and the number moves in steps, so it stays steady during a pinch.
- **Less motion.** When the device asks for less motion, the zoom comes and goes at once, without fading.

#### HUD-03 · Gesture guide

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

![Monument Valley · The Garden](assets/refs/mv-garden.svg)
![Monument Valley · The Spire](assets/refs/mv-spire-dusk.svg)
![Monument Valley · Water Palace](assets/refs/mv-water-palace.svg)

Sources: [Creative Bloq](https://creativebloq.com/computer-arts/making-monument-valley-71412213) · [Wallpaper*](https://www.wallpaper.com/tech/monument-valley-at-10-the-story-of-the-most-meticulous-puzzle-game-ever-created) · [GDC: The Art of Monument Valley](https://gdcvault.com/play/1022299/The-Art-of-Monument) · Screenshots © ustwo games, via [Monument Palettes](https://github.com/enatario/monument-palettes)

#### REF-02 · Cocoon

Geometric Interactive, 2023, art direction by Erwin Kho. Great visual design, good colour palettes and ambient design.

- **Low-poly, minimal shapes.** Colour is painted into the geometry, not carried by detailed textures.
- **One dominant colour per world.** Orange canyons, a flat green world, an organic purple one. A neutral grey hub makes each colour stand out.
- **Atmosphere from light.** Fog, soft indirect light and bright highlights give the worlds volume and a touchable feel.
- **Soft, synthesised ambience.** Ambient music without loops, and musical cues that confirm the player's progress.

![Cocoon · an orange canyon world](assets/refs/cocoon-1.svg)
![Cocoon · a flat green world](assets/refs/cocoon-2.svg)
![Cocoon · atmosphere from light and fog](assets/refs/cocoon-3.svg)
![Cocoon · a neutral grey structure](assets/refs/cocoon-4.svg)

Sources: [SUPERJUMP](https://www.superjumpmagazine.com/the-making-of-cocoons-synth-filled-world/) · [Aalto: Erwin Kho talk](https://gamesnow.aalto.fi/erwin-kho-2024/) · [Game Developer](https://www.gamedeveloper.com/art/why-art-from-the-70s-is-great-inspiration-for-games-like-cocoon) · Screenshots © Geometric Interactive / Annapurna Interactive, from the [Steam store page](https://store.steampowered.com/app/1497440/COCOON/)

#### REF-03 · IsoPutt

Night Owl Games, Saskatoon, announced 2020. The game that first inspired this one, for its approach to level design and its modular tile system.

- **Same genre and tone.** The studio calls it "a soothing minimalist 3D golf game", seen in isometric. It appears to be made in Godot.
- **Holes built from modular tiles.** For later prototypes: Prototype I uses one hand-built hole (LVL-05).
- **Ball trails.** The studio wrote a dev blog post about them, directly relevant to BALL-08.

![IsoPutt · a hole built as a tower, its base fading into the background](assets/refs/isoputt-1.svg)

Sources: [IsoPutt](https://nightowl.games/isoputt/) · [Ball Trails in IsoPutt](https://nightowl.games/blog/isoputt/ball-trails-in-isoputt/) · [SaskGameDev 2020](https://saskgamedev.com/year-in-review-2020/)

#### What Prototype I takes

| Aspect | What we take | From | Decided in |
|---|---|---|---|
| Shapes | Simple blocks and minimal geometry, with colour on the shapes instead of detailed textures. | REF-01, REF-02 | 3.2 |
| Palette | Biomes made of small palettes of flat, vibrant colours that evoke a place, on a neutral base with one strong accent. | REF-01, REF-02 | 3.2 |
| Light | Colour comes first. Light is painted with authored tones; the sun only casts shadows. | REF-01, REF-02 | ART-01 |
| Atmosphere | Soft fog and light for depth, and a background in the same spirit as the hole. | REF-02 | SCN-05, SCN-06, ART-01 |
| Camera | A fixed axonometric view where every screen is worth framing, rotating in 90° steps. | REF-01 | SCN-02 to SCN-04, SCN-08 |
| Feedback and sound | Every interaction answered with sound and clear feedback, over a soft ambience. | REF-01, REF-02 | BALL-06, BALL-09 |
| Trail | The ball's path marked on the hole without cluttering it. | REF-03 | BALL-08 |
| Levels | Hand-built blocks now; modular tiles when we design real levels. | REF-03 | LVL-05 |

### 3.2 · Design guidelines

Concrete look rules for Prototype I, drawn from the references in 3.1. Each rule has an ID so code can cite it.

#### ART-01 · Palette and light

The prototype uses one biome: The Garden's field from Monument Valley under the dusk violet sky of The Spire. The dark, muted sky gives the green field strong contrast while staying in harmony with it, so the hole is the brightest thing on screen.

<div class="split" markdown="1">
<div markdown="1">

| Role | Hex | Used for |
|---|---|---|
| Sky, edges | `#3A3647` | Background gradient, top and bottom |
| Sky, centre | `#42405A` | Background gradient, middle |
| Floor | `#B9C76A` | Every surface the ball rolls on, and the blocks under it |
| Walls | `#DDD3AC` | Walls the ball bounces off |
| Tee | to pick | The tee: a chalk ring on the floor, just wider than the ball. Picked in the Biome Lab (DBG-02) |
| Trail | to pick | The ball's trail on the floor, picked in the Biome Lab |
| Cup | `#4E5A45` | The cup's opening |
| Flag | `#F2542D` | The flag |
| Ball | `#FFFFFF` | The ball |
| HUD | `#FFFFFF` | Cancel circle, drag line and dot, direction arrow, power arc, ready pulse |
| Game HUD ink | `#FFFFFF`, `#23283F` | The level game HUD's icons and numbers: white over a dark sky, dark over a light one (HUD-01) |
| Game HUD mark | `#FF7A52`, `#A64B00` | The level game HUD's holed mark, over a dark sky and over a light one |

These are the only base colours, and code never writes a colour directly. The biome colours the world: sky, floor, walls, tee, trail, cup, flag and fog. The ball and the HUD carry their own colours, so a later ball skin needs no biome change. The fog uses the sky colours (SCN-06). The mockups in 2.4 predate the palette: the HUD is white.

The flag is the one saturated colour, so the target stands out. The HUD is white like the ball. The ball is flat: its colour with no tone, light or shadow on it, so it reads as a clean dot on the hole; it reads apart from the HUD by its shadow on the floor.

</div>
<div markdown="1">

![Our hole painted with the palette](assets/art/art-01-palette-hole.svg)

![Field · The Garden](assets/refs/mv-garden.svg)
![Sky · The Spire](assets/refs/mv-spire-dusk.svg)

Sources: Monument Valley screenshots © ustwo games, via [Monument Palettes](https://github.com/enatario/monument-palettes).

</div>
</div>

<div class="keep" markdown="1">

The light is painted, as in Monument Valley (REF-01), not computed. Materials carry only the base colours above. Every face takes a tone from the way it points: one for the faces that point up, one for the walls that face the sun and one for the walls that face away. A fourth tone colours the shadows. Walls can also darken softly towards their base. The sun adds no light: it only casts shadows, and only the floors show them. The tones are set so the hole matches these targets:

| Target | Hex | Where |
|---|---|---|
| Top, in the sun | `#B9C76A` | Flat surfaces in full light |
| Side, lit | `#8E9A66` | Walls that face the sun |
| Side, shade | `#6F7D61` | Walls that face away from the sun |
| Shadow | `#4E5A45` | Shadows cast on the floors |

The four tones are the biome's. The sun is the level's: where it stands depends on the shape of the hole, so its cup and its heights read well, and it stays the same under any biome (ARC-10). The sun's direction sets both the lit side of the walls and the way the shadows fall, so the two always agree; how strong the shadows are is the sun's too; their edges are crisp. On the Tower Stair the sun stands to the right of the screen at the starting view, 45° above the horizon. It is fixed in the world: when the view turns, the tones and the shadows stay where they are on the hole. The shadows are cast, not painted as tones: the ones of the hole are worked out from its shape, and the ball's from where the ball is. The flag casts none. When a level's sun turns, the walls slide between the biome's lit and shade tones while the shadows turn with it. The sun has no colour or intensity of its own yet; when it gets them they will multiply the tones, never add light. A tone multiplies the surface's colour: for the targets above the lit side is `#C4C5F5`, the shade side `#99A0E9` and the shadow `#6C73A6`. The darkening of the walls is subtle, and a biome can leave it out: in the references most walls are flat, and only tall walls, or walls that meet the ground, darken towards their base.

</div>

#### ART-02 · The hole: Tower Stair

The hole is a square stairwell. The tee sits on a tower at the top. The fairway goes down round a central void in flights joined by flat landings, climbs back up one level, and ends at a kicker that jumps inwards onto an island green in the middle, where the cup is. The fairway is a little under six ball widths wide, with low cream walls along every edge. The mockup uses the camera of SCN-02 and the fog of SCN-06. Proportions and scale will be tuned while we build it.

<div class="split" markdown="1">
<div markdown="1">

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

</div>
<div markdown="1">

![The Tower Stair, with its elements numbered](assets/mockups/art-02-tower-stair.svg)

</div>
</div>

#### ART-03 · Ready pulse

The cue that the ball can be hit again (BALL-09). It comes from the ball itself and is white like the ball, with a crisp outer edge and no ring line, glow or blur. The whole cue takes 0.8 s.

- **The pop.** The ball swells to a quarter over its size within the first tenth of a second, dips a little under it and settles: one small bounce. It grows from the ground up, so it never sinks into the floor, and its shadow grows with it.
- **The echo.** As the pop peaks, a copy of the ball's outline leaves it at the swollen ball's size. It is clear at the ball and brightens evenly to white at its outer edge, which starts three quarters solid. It grows fast at first and then slows, to nearly three times the ball's size, and fades evenly to nothing as it grows.
- **Always whole.** The echo is flat to the screen and drawn over whatever stands in front of the ball, like the shot HUD (SHOT-07).

![The ready pulse in the game, from the ball coming to rest to the end of the cue](assets/screens/art-03-ready-pulse.png)

#### ART-04 · Hit pop

The burst on the ball when the dot hits it (SHOT-08). It is sharp where the wall-hit drops (BALL-07) are round, to show the strength of the hit, and white like the HUD.

- **The particles.** Six flat trapezoids all round the ball, evenly spaced, with the shot's direction running between two of them, so none is in the ball's way. Each points away from the ball: its side towards the ball is about a quarter as wide as its outer side, and all four sides are straight and crisp. Long and short ones alternate.
- **The move.** They pop up just off the ball, stretched thin while they fly out fast, then slow to a drift, shorten and fade. The whole pop takes under half a second.
- **The strength.** A full-power shot gives the biggest pop; the softest shot one a little over half as big and as far.
- **Always whole.** The pop is flat to the screen and drawn over whatever stands in front of the ball, like the shot HUD (SHOT-07).

![The release in the game: the dot dives into the ball, the ball leaves and the pop flies out and fades](assets/screens/art-04-hit-pop.png)

## 4 · Implementation

### 4.1 · Platform and constraints

The game is made for phones and built so it can ship on iOS, Android and the web without changing engines or tools.

#### PLAT-01 · Mobile first

The game is designed for phones held in one hand. Controls, layout, text size and performance are all decided for a phone first.

#### PLAT-02 · Portrait only

The game always runs in portrait and never turns to landscape. Prototype I runs on a computer, in a window with the shape of a phone held upright (PLAT-07).

#### PLAT-03 · Godot

The game is built in Godot 4. We use the latest stable version when we start (4.8, released in December 2026) and stay on it for the whole prototype. Godot is MIT-licensed: there are no royalties, fees or revenue share, even for a commercial game. The only obligation is to include Godot's licence notice, for example in the credits.

#### PLAT-04 · Export targets

The project is set up to export to iOS, Android and the web. Prototype I is tested in the desktop window and on the web, through itch.io, so it can also be played on a phone's browser (QA-04). Builds for iOS and Android are made locally (QA-05).

The level editor is exported as an app of its own, for the computer. Its export preset turns on the feature `level_editor`, and the settings of the project that end in `.level_editor` give it its own main scene and name. It keeps the save folder of the game, where the levels made so far are. Each preset leaves out what only the other app uses, so a folder of `resources/` or `assets/` that only one of them needs is added to the filter of the other.

#### PLAT-05 · GDScript

All game code is written in GDScript. Godot's C# cannot export to the web yet.

#### PLAT-06 · Compatibility renderer

The game uses Godot's Compatibility renderer, the one that runs on the web and on older phones. The look of 3 · Art direction needs nothing more.

#### PLAT-07 · Screen sizes

The reference screen is the current iPhone Pro: 1206 × 2622 pixels, a 19.5:9 portrait shared by iPhone 17, 17 Pro and 18 Pro. The layout adapts to other shapes down to 16:9, and the hole and the HUD stay clear of the Dynamic Island and the home indicator. Prototype I's window is 402 × 874, the iPhone Pro's screen size in points.

#### PLAT-08 · Performance

The game aims for 60 frames per second on the reference phone (PLAT-07) and on a mid-range phone. Where a device cannot hold 60, the game runs at a steady 30 instead: a stable lower rate feels better than one that keeps jumping between the two. The ball behaves the same at either rate (ARC-01).

#### PLAT-09 · Royalty-free assets

Every asset (fonts, sounds, textures, models) allows commercial use without royalties, for example under CC0 or the SIL Open Font License. The licence of each asset is recorded in the repository.

#### PLAT-10 · Licence

The repository is public. The code is under the PolyForm Noncommercial 1.0.0 licence, and the art, audio and documents under CC BY-NC-ND 4.0: others can read the project and play it, but not use it commercially. The owner keeps every right to sell the game. Godot's MIT notice and the licences of third-party assets are included.

#### PLAT-11 · Adjustable UI

The player can make the UI's text larger or smaller, from 80% to 160% of its designed size, and can ask for less motion; the UI then changes at once instead of animating. Layouts hold at every size. Prototype I has no settings screen: the text is at its designed size, and less motion follows the device's own setting, also when it changes while the game is open.

### 4.2 · Architecture

How the code of Prototype I is organised: which scenes, nodes, classes and resources make up the game, what each one does, and how they talk to each other. The items below follow the order in which they should be built. The diagrams give the overview, drawn like UML: boxes are classes or scenes, a filled diamond means "is made of", a hollow triangle "extends", a solid arrow "holds a reference to", a dashed arrow "uses". Each ARC item gives the detail, with short code sketches that show the shape of a class, not its final code.

The architecture rests on a few ideas:

- **Small scenes, composed.** Each concept is its own scene with its own folder. A parent places its children and wires their signals: it calls down, and children signal up.
- **Values in configs.** Every value we tune lives in a `*Config` resource that can be edited live while playing (DBG-01). No design value is written in code.
- **Rules without the game.** The shot maths and the hole rules are plain classes that run without the scene tree, so tests can check them directly (QA-02).
- **The engine's physics, tuned.** The ball is a rigid body that Godot's physics engine moves, with the engine's settings sized for a small ball and a little code of ours for rolling resistance and the rest rule (ARC-08). Tests fire real shots at it without a screen (QA-02).
- **Shared building blocks.** Code that knows nothing about minigolf lives in `utils/`, so later prototypes and other games can reuse it.
- **A game of loops.** Each part of the game is a loop that knows how it starts and how it ends, and one main loop moves between them (ARC-17). The pattern lives in `lib/`.
- **Feedback built one way.** What a thing gives back for what happens to it, its sounds and its particles, is a tree of events and channels (ARC-18). The pattern lives in `lib/`, and so do the contact sounds it plays.

![Diagram · Folders, libraries and how they depend on each other](assets/diagrams/arc-packages.svg)

![Diagram · Scenes and nodes that make up the game](assets/diagrams/arc-scenes.svg)

![Diagram · The hole's main classes: game loop, level, course, biome and camera](assets/diagrams/arc-classes-hole.svg)

![Diagram · The ball and shot classes](assets/diagrams/arc-classes-ball.svg)

![Diagram · Shared building blocks in utils, and the configs](assets/diagrams/arc-classes-utils.svg)

![Diagram · What happens during one shot](assets/diagrams/arc-shot-sequence.svg)

#### ARC-01 · Frame rate and physics steps

- **Physics apart from drawing.** The ball's physics runs at a fixed number of steps per second (60, Godot's default), separate from how often the screen is drawn. The ball moves the same at 30 or 60 frames per second, and the simulation tests (QA-02) fire the same ball the game plays.
- **Smooth movement.** Godot's physics interpolation draws the ball between physics steps, so it moves smoothly when frames and steps don't line up.
- **A fixed cap.** The frame rate is capped at 60, also on 120 Hz screens, to save battery and make every device feel the same. Where a platform cannot hold 60, its cap is set to 30 with a project-setting override for that platform. The rate is never left to swing between the two.
- **A frame budget.** At 60 frames per second each frame has 16.6 ms. The costs to watch on a phone are the particles and the number of draw calls. The sun's shadows are drawn once for a hole, not in every frame (ARC-10). The painted light is a few multiplications per pixel and no extra pass, so it costs next to nothing during play.
- **No waste per frame.** Code that runs every frame or every physics step creates no new arrays, objects or strings, and looks up no nodes: it reuses what it made at start. The one exception is the ball's collision records (ARC-08).
- **Measured, not assumed.** Debug builds show the frame rate, the frame time and the slowest recent frame (ARC-15). Before a prototype is closed, it is profiled on a real phone.

#### ARC-02 · Folders and names

```
scenes/                 one folder per scene, holding its scripts, shaders and materials
  core/                 the game, in six groups
    game/               the game itself, with no folder per scene: starts everything, and joins
                        the menu and play: game.tscn, game.gd, game_cursor.gd, sound_volumes.tscn
    menu/               everything in front of the level: menu_loop, menu_transition,
                        notebook_stack, notebook_page, journey_page, single_hole_page
    play/               playing courses and levels: course, course_loop, level, level_game_loop,
                        level_game_mode, level_game_hud, level_introduction, level_transitions,
                        level_snapshot, level_picture_library, hole, hole_cutout,
                        shot_controller, shot_hud, journey,
                        progress (reads and saves it, and asks the course what follows),
                        pause_loop, level_pull
    world/              what a hole is made of: ball, tee, cup, flag, water, tile_library,
                        hole_data, hole_build, hole_picture, biome, colour_palette,
                        level_environment, camera_rig
    data/               what was played and how the player wants things, as plain classes with no
                        nodes: result (results, replays, shots), progress (progress, records)
                        (GDD 3 ARC-41), settings
    editor/             the level editor: level_editor, level_editor_grid, level_editor_hud,
                        level_editor_levels_window, level_editor_tabs
  debug/                development tools, left out of release builds: debug_game,
                        config_panel, biome_lab, keyboard_aim, trajectory_preview,
                        performance_overlay
utils/                  shared building blocks that know nothing about minigolf
  nodes/                node components: tap_detector, rolling_text, rolling_text_cell
  resources/            resource classes: editable_config, input_config
  shaders/              shaders: dashes, glass
  scripts/              plain code: camera_frame_settings, device_screen, screen_projection, collision_3d
lib/                    libraries: one folder per pattern the game is built on
  loop/                 loop, game_loop, loop_controller (ARC-17)
  drag_input/           drag_input_router, draggable, draggable_3d, draggable_control, drag_data (ARC-11)
  feedback/             core/ and sound/: what things give back for what happens to them (ARC-18)
  contact_sound/        what two materials sound like in contact: sources, sounds, tones and their player (ARC-09)
  parameter_animation/  numbers on their way to a target: glide, spring, parameter_sequence
  occlusion/            occlusion_probe, occlusion_cutout, its ring, config, parameters and shaders (ARC-07)
  ui/                   themes/: the scales, roles and surfaces a UI is drawn with; ui_settings, ui_root (ARC-20), ui_backdrop (ARC-21)
                        components/: ui_panel, ui_icon_button, ui_divided_list (ARC-21)
                        components/in_game/: what is made of paper: sticker/ (GDD 3 FRONT-06)
resources/core/         the .tres files: biomes/, levels/ and the configs in play
assets/                 sounds, fonts and other files made outside Godot
addons/                 third-party Godot add-ons, such as gdUnit4
tests/                  mirrors scenes/, utils/, lib/ and resources/
tools/  docs/           scripts and documents, hidden from Godot with .gdignore
```

- **Scenes.** A scene, its root node and its script share one name, and every script of the game lives in the folder of the scene that owns it. A feature without nodes of its own becomes a small scene. The `game` group is just the game, so its files sit in `game/` itself, with no folder per scene. Baked course scenes are the one exception: they are data made by the baker (ARC-05), named after their level, and all use `hole_build.gd`. The `data` group has no scenes at all: it holds only plain classes, and how each is saved.
- **Groups.** A scene of the game goes in the group that says what it is for, and a group uses only the ones after it: game, menu, play, world. Under them all is the data, which every group may use and which uses none. The editor uses only the world and the data, and no other group uses the editor: the game and the level editor are two apps made from one project, and each is exported without the other (PLAT-04). Tests check what each group uses. So the `hole` is in play, as it wires the ball, the camera and the shot of the hole being played, while what it is made of is in the world.
- **Settings.** `Settings` is the one place the game asks how the player wants things, such as less motion. `DeviceSettings` beside it is the one place that asks the system. What the device says is asked each time it is needed and never saved, and nobody keeps a copy or hands it on. What the player chooses is saved on the device, and `Settings` answers for it too (GDD 3 ARC-42). `utils/` and `lib/` cannot use it, so who places a part of theirs tells it.

```gdscript
# DeviceSettings
func reduces_motion() -> bool:
	return DisplayServer.accessibility_should_reduce_animation() == _REDUCE

# Settings
static var device := DeviceSettings.new()

static func reduces_motion() -> bool:
	return device.reduces_motion()

# anywhere in the game
_leaving.play(_FADE if Settings.reduces_motion() else _LEAVE)
```

- **Configs.** The script of a config goes with the scene it configures (`BallConfig` in `ball/`). Generic configs go in `utils/resources/`. The `.tres` files go in `resources/core/`.
- **Utils.** Files are sorted by what they extend, with no folder per item; a shared prefix keeps a feature together (`rolling_text*`).
- **Libraries.** A library is a pattern the game is built on, with a folder of its own under `lib/`. It knows nothing about minigolf, like `utils/`, but it shapes how the game's code is written instead of being a part to place in a scene. A library with parts that stand apart keeps each in a folder of its own, as `lib/feedback/` does with its kinds of answer. A library may build on another, as the feedback's sound channels do on `lib/contact_sound/`.
- **One-way dependencies.** Core uses utils and lib; utils and lib never use core or `scenes/`. A library may use utils. Core never refers to `scenes/debug/`; the debug tools wrap the game instead (ARC-15). Tests check these rules too.
- **Type names.** `*Config` for values tuned live (extends `EditableConfig`), `*Data` for data that is authored or passed around, `*Controller` for nodes that turn input into actions. `*Library` for what the rest of the game asks for a level, a biome or a picture (`LevelLibrary`, `LevelPictureLibrary`), which is no library of `lib/`, and `*Store` for what reads and writes the files of a kind, under the library when there is one (`LevelStore`, `ImageStore`). Pure logic is named after what it computes (`CameraFrameSettings`).

#### ARC-03 · Configs

Every tunable value lives in a config: a resource whose exported values can be edited live from the config panel (DBG-01). Code that uses a config reads its values each time, or applies them again when the config sends `changed`.

```gdscript
class_name EditableConfig
extends Resource
## Base of every *Config: its exported values can be edited live from the config panel.


func set_value(property: StringName, value: Variant) -> void:
	set(property, value)
	emit_changed()


## The name shown in the config panel: "ShotHudConfig" shows as "Shot Hud".
func get_display_name() -> String:
	return (get_script() as Script).get_global_name().trim_suffix("Config").capitalize()
```

| Config | Holds | Used by |
|---|---|---|
| `BallConfig` | radius, mass, grip, gravity, rolling, bounce, rest rule, colour | `Ball` |
| `BallTrailConfig` | width, opacity, spacing of the trail | `BallTrail` |
| `BallBounceParticlesConfig` | sparks, shape, fan, timing | `BallBounceParticlesFeedbackChannel` |
| `FeedbackSpeeds` | the slowest speed a channel answers and the one where its answer is strongest | `FeedbackChannel` |
| `BallReadyPulseConfig` | length of the cue, size and bounce of the pop, start, reach, opacity and gradient of the echo, colour | `BallReadyPulseFeedbackChannel` |
| `ContactSound`, `MaterialContactSoundTones` | a recording with its volume, pitch and pace; the tones of a contact and the contact speeds that pick among them | `ContactSoundPlayer`, the sound channels |
| `ShotConfig` | cancel and max-power distances, power curve, maximum speed, dive time | `ShotController`, `ShotHud` |
| `ShotHudConfig` | colour, widths, dashes, arrow, arc, opacities, fades, arming blend, arrow pop, wave, hit pop | `ShotHud` and its parts |
| `CameraConfig` | elevation, start angle, turning, settling, flick, margin, view depth, closest zoom, zoom easing and overshoot, the zoom the ball is centred by | `CameraRig` |
| `BiomeConfig` | five small configs: `SkyConfig`, `AmbientConfig`, `DepthConfig`, `PaletteConfig`, `FogConfig` | `Biome` |
| `LevelEnvironmentConfig` | two small configs: `SunConfig` (direction, height and strength of the shadows) and `WindConfig` (direction, strength) | `LevelEnvironment` |
| `InputConfig` | double-press time and distance, touch size, velocity window, tap time and distance, wheel zoom step and pace | `DragInputRouter`, `TapDetector`, `PinchDetector`, `Draggable3D`, `DraggableControl` |
| `UiThemeConfig` | the look of the UI, in small configs: `UiScalesConfig` (text sizes, spaces, radii, times), one `UiTextRoleConfig` for each kind of text, two `UiColourSchemeConfig` and one `UiSurfaceConfig` for each kind of surface | the UI (ARC-20) |
| `OcclusionCutoutConfig` | radius, shade, fade time and curve, ring and glow of the cutout | `OcclusionCutout` |
| `TrajectoryPreviewConfig` | not built yet (DBG-03): on or off, how much to show, the line's look | `TrajectoryPreview` |

World units are real metres. Colours follow ART-01: the biome colours the world; what belongs to the player carries its own colour.

#### ARC-04 · Biome

The place around the hole: sky, ambient light, depth, palette and fog (SCN-05, SCN-06, ART-01). Each feature of a biome is a child part that applies its own small config and applies it again when it changes. To add a feature, such as clouds, add a part and a config. A biome is a look. What depends on the hole and not on the place, the sun and the wind, belongs to the level (ARC-10).

```
Biome (Node3D)                       biome.gd
├── Sky (BiomeSky)                   sky.gdshader: the background gradient
│   └── WorldEnvironment             linear tone mapping, no ambient light of its own
├── Ambient (BiomeAmbient)           the painted tones of the faces
├── Depth (BiomeDepth)               walls darkening towards their base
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

- **Colours reach the hole through global shader parameters.** `BiomePalette`, `BiomeAmbient`, `BiomeDepth`, `BiomeFog` and `BiomeSky` write them through `BiomeShaderParameters` (ARC-16); the course, tee, cup, flag and trail shaders read them and never know about the biome.
- **The light is painted by the surface shaders.** Every world shader includes `painted_light.gdshaderinc`, which gives a surface its tone from the way it points and from its height (ART-01). `BiomeAmbient` writes the tones, the shadow's included, and `BiomeDepth` the darkening of walls towards their base. A biome without the first shows every surface in its plain colour, shadows and all; one without the second has flat walls. Godot's own ambient light is off.
- **The biome has no sun.** Which walls are the lit side, which way the shadows fall and how strong they are come from the level's sun (ARC-10). The biome only gives the shadow its tone, so swapping the biome recolours the hole and moves nothing.
- **Shadows show on the floors.** `in_sun()` tells a world shader how much of the sun reaches a place (ARC-10), and a surface shows the shadow by how much it points up: all of it on a floor, none on a wall.
- **The fog has no colour of its own.** A block in the fog fades into the sky's colour at its own place on the screen, worked out by the same function the sky shader uses (`sky_gradient.gdshaderinc`), so it ends in exactly what is behind it, whatever the sky's gradient. It looks like the block turning transparent, without the cost and the sorting of real transparency. `BiomeSky` gives its colours to the world shaders for this, and a biome without a sky has no fog.
- **No light in the scene.** The world shaders are unshaded: a light would add to the painted colours.
- **Editor preview.** `Biome` and its parts are tool scripts, so a biome can be tuned in the editor's Inspector and seen at once in the viewport.

#### ARC-05 · Course, tee, cup and flag

The hole the ball plays on (LVL-01 to LVL-05, ART-02, SCN-06, BALL-05). It is built by hand with CSG shapes in the editor, then baked into the simple meshes and collision shapes the game loads.

```
prototype_level_csg.tscn (source, left out of exports)
└── PrototypeLevelCsg (Node3D)       course_baker.gd: the Bake button
    ├── Floor (CSGCombiner3D)        blocks, ramps, kicker, island green
    │   └── CupHole (CSGCylinder3D)  subtracted, placed by the baker
    └── Walls (CSGCombiner3D)        walls and 45° bank corners

prototype_level.tscn (baked)
└── PrototypeLevel (HoleBuild)       hole_build.gd
    ├── Floor (MeshInstance3D)       + StaticBody3D on the "ground" layer
    ├── Walls (MeshInstance3D)       + StaticBody3D on the "walls" layer
    ├── Tee (tee.tscn)
    └── Cup (cup.tscn)               cup.gd: ball_entered, ball_left
        ├── Flag (flag.tscn)         waves in the wind: flag.gdshader
        ├── Sensor (Area3D)          the lower half of the pocket
        └── Liner (StaticBody3D)     the same half, on the "cup" layer, made of the cup's sound material
```

```gdscript
class_name HoleBuild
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
- **A fixed interface.** The rest of the game only uses `HoleBuild`, never the nodes inside it. A later tile system can build the same scene from tiles, merging them into as few shapes as possible, without changing anything else.
- **Numbered parts.** In a hole built from tiles, every corner of the ground and wall meshes carries the number of the part it belongs to: the ground of one tile, or its walls. The hole stays a few meshes, and the cutout can still tell its tiles apart (ARC-07).
- **The cup is real geometry.** A slow ball loses its support over the hole and falls in; a fast one crosses it and catches the far rim (BALL-05). `Cup.holds(point)` says whether a point is inside the cup. A sensor in the lower half of the pocket sees the ball: the cup sends `ball_entered` and `ball_left`. A ball that only dips over the rim never reaches the sensor.
- **The cup sounds like a cup.** A thin liner lines the lower half of the pocket, where the sensor is, on a physics layer of its own, `cup`, and carries the cup's sound material. A ball that has fallen in touches the liner, not the floor, so its landing is the drop, and its knocks and its roll down there sound hollow (BALL-06, ARC-09). A ball that lips out only reaches the upper half, so it never meets the liner: it bounces and sounds as on the floor.
- **The flag shows the wind.** Its shader reads the global parameters `wind_direction` and `wind_strength`, which the level's wind writes (ARC-10): the cloth points the way the wind blows, hangs down the pole in still air, lifts as the wind picks up until a steady breeze holds it level, and waves more the harder it blows. The flag is how the player reads the wind.

#### ARC-06 · Camera rig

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
- **A tight depth.** The camera sees only `CameraConfig.view_depth` metres, centred on the hole.
- **Not interpolated.** The rig turns on screen frames, so physics interpolation is off for it: an interpolated camera would project screen points from where it was a tick ago.
- **Projection for the shot.** `ScreenProjection.screen_to_world(camera, point, height)` (in `utils/scripts/`) finds where a screen point lands on a horizontal plane, used to measure the pull (ARC-12); `world_to_screen` goes the other way. Neither needs the rig, only its camera.

#### ARC-07 · Occlusion cutout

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
- **No dither, one see-through mesh.** The cut is a plain `discard`, which works the same in every renderer and costs little on phones. The ring's mesh is the only see-through thing it adds. The sun's shadows are drawn without the cut, so those of the walls stay whole.

```glsl
render_mode cull_disabled;

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 view_ray = occlusion_cutout_view_ray(INV_VIEW_MATRIX, PROJECTION_MATRIX, world);
	if (occlusion_cutout(world, view_ray, kept)) {  // kept: 0 cut, 1 whole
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

#### ARC-08 · Ball physics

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

#### ARC-09 · Ball

The golf ball scene (BALL-01 to BALL-10). The root is the body the physics engine moves (ARC-08), and signals what happened; each part of the ball is a child node with its own config.

```
Ball (RigidBody3D)                    ball.gd
├── CollisionShape3D                  the ball's sphere
├── Mesh (MeshInstance3D)             the white sphere, turned by the body as it rolls
├── Trail (BallTrail)                 the mark on the floor, with gaps over jumps (BALL-08)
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

- **The parts listen.** `Ball` connects its own signals to its children in `_ready()`: its feedback hears the wall hits, the landings and the shots, and is told every step whether the ball rolls on the ground; leaving the ground and landing make the gaps in the trail.
- **Feedback.** `BallFeedback` is one scene that says what happens to the ball and what answers it, built on the feedback library (ARC-18). The ball knows nothing of sounds or sparks: a new answer is one more child of an event in that scene.
- **Trail.** A ribbon laid on the floor in chunks, so only the last chunk is rebuilt as it grows. It is never cleared, so it keeps every attempt. Its colour comes from the biome palette.
- **Particles.** `BallBounceParticlesFeedbackChannel` is a channel of the wall hits. A pool of three bursts of a few quads each; the strength of the hit, which the channel's speeds give, sets how many sparks a burst has and how far they fly. A shader draws each spark flat to the screen and runs its whole animation from its age, which the node counts up while a burst shows: no particle system, so it looks the same on every renderer.
- **Audio.** Sounds come from contacts between materials, built from the parts of the contact sound library, `lib/contact_sound/`, which know nothing of a ball or of feedback:
  - A `ContactSound` is one recording with its volume, pitch and pace. A `MaterialContactSoundTones` holds the tones of one kind of contact, from softest to hardest, and the contact speeds that pick among them. A `MaterialContactSounds` holds the roll, knock and thud of one pair of materials, and a `SoundMaterial` holds its pairs and a default.
  - A `ContactSoundSource`, a child of a physics body, says what the body is made of and how it moves. The ball has one; a floor or wall without one gets the ball's default sounds. A `SoundContact` pairs the moving source with the one it moves against, and tells how fast they move against each other and what that sounds like.
  - A `ContactSoundPlayer` plays one sound at a time as a small state machine: `SILENT`, `FOLLOWING` (a sound moves to the volume and pitch of the contact's strength; one that is no loop plays once each time), `CONTACT_LOST` (it plays on over the few steps the ball hops off the ground after a wall hit, then dies away) and `BURST`. Each sound channel has one, so the roll and a knock sound together.
  - The sound channels of the feedback library only route (ARC-18). A `BurstSoundFeedbackChannel` asks the two that met for their knock or their thud and tells its player to burst it; a `ContinuousSoundFeedbackChannel` follows the pair's roll for as long as it is played. The swing's channel is given its tones, since a putter is no body. The players are not positional: with a far orthographic camera, 3D distance means nothing. The drop into the cup is the ball's thud on the cup's material (ARC-05).
- **Ready pulse.** `BallReadyPulseFeedbackChannel` is the channel of the ball being ready: played, it runs the pulse once; stopped, by a shot or a placing, it ends at once with the ball as it was. It runs the cue of ART-03 from one number, how far through it is: it tells the ball's shader how big to draw the ball for the pop, so the mesh the body rolls is never moved, and sizes and fades a quad whose shader draws the echo flat to the screen, over everything. `BallReadyPulseConfig` says how big the pop and the echo are at any point of the cue, so the shape of the cue is tested without a scene. `Ball.show_ready()` plays it; it stops, and the mesh is put back, when the ball leaves rest or is placed. The ball does not play it by itself: only the level game loop knows whether a ball at rest is ready, holed or lost (ARC-14).

#### ARC-10 · Level

One hole in play: its model, a biome and an environment, with the ball, the camera, the shot and the HUD (LVL-01, FLOW-04, SCN-05). `Hole` only places and wires its children. It has no rules: what the hole's status is and what happens next belong to the level game loop (ARC-14).

```
Hole (Node3D)                         hole.gd: build_scene, biome and environment as exports
├── Biome
├── LevelEnvironment                  the level's sun and wind
│   ├── Sun (LevelSun)                where the sun stands
│   │   └── Shadow (SunShadow)        the shadows of the hole and of the ball
│   └── Wind (LevelWind)              where the wind blows, and how hard
├── (HoleBuild)                       made from build_scene at start
├── Ball
├── HoleCutout                        keeps the ball visible (SCN-07, ARC-07)
│   ├── OcclusionProbe                tells when the ball is hidden from the camera
│   └── OcclusionCutout               opens the circle round it
├── CameraRig
├── OutOfBounds (Area3D)              a wide sensor below the course
├── ShotController
└── ShotHud
```

```gdscript
class_name Hole
extends Node3D
## One hole in play: places its model, its biome, the ball, the camera, the shot and the HUD.

## The ball dropped below the model's out-of-bounds height (FLOW-04).
signal ball_fell_out

@export var build_scene: PackedScene
@export var biome: BiomeConfig
@export var environment: LevelEnvironmentConfig

var build: HoleBuild
var ball: Ball


## Puts the ball back on the tee, at rest (FLOW-01, FLOW-03).
func reset() -> void
func set_shooting_enabled(is_enabled: bool) -> void   # off: no pull-back aims or shoots
```

- **Out of bounds.** A wide sensor lies below the course, its top at the course's out-of-bounds height. A ball that falls off the sides of the kicker, or short of the island green, drops into it, and `Hole` sends `ball_fell_out`. Nothing is checked every frame.
- **No cutout in the cup or in the water.** Nobody has to follow a ball in there. `Hole` switches its cutout off when the cup says the ball entered, and on again when it says the ball left. It also switches it off when the ball falls into the water, until the ball is put back on the tee. A reset closes the circle at once, so it does not follow the ball to the tee (SCN-07, ARC-07).
- **Sensors see the ball.** The ball is on a physics layer of its own, `ball`, which only sensors look at: the cup's (ARC-05) and the level's.
- **Any hole.** `Hole` gets its model as a scene and its biome and environment as configs, so the same scene plays any hole, and the Biome Lab uses it too.
- **The level's environment.** The sun and the wind belong to the level, whatever biome it is shown in (ART-01). `LevelEnvironmentConfig` is made of one small config per feature, `SunConfig` and `WindConfig`, and `LevelEnvironment` has one child part for each, built like the biome's (ARC-04): a part applies its config, applies it again when it changes, and is left out when the environment has none. A level without a sun has no cast shadows, and one without a wind has still air. One environment is in the tree at a time, because what it gives the shaders is global; a part that leaves the tree takes what it wrote with it.
- **The sun.** `LevelSun` gives the world shaders `sun_direction`, which the painted light uses to pick the lit walls, and `sun_shadow_strength`, how much of the biome's shadow tone the shadows show (ARC-16). Without a sun the strength is 0, and no shadow shows. There is no light: the colours are painted (ARC-04).
- **The sun's shadows.** Neither the hole nor the sun moves during play, so `SunShadow`, under `LevelSun`, has the shadows of the hole drawn once, and again only when one of the two changes. A light with a shadow map would draw the same shadows in every frame, and its map was the largest thing in memory (PLAT-08).
  - **The image.** `SunShadowMap` looks at the hole from straight above, with everything slanted along the sun's rays: all that stands on one ray lands on one texel, which holds the height of the highest thing there. A place is in the shade when its ray holds something higher. A texel is 1 mm, and larger only in a hole that would need more than 2048 along a side.
  - **The ball** moves, so it is not in the image: the shader works out whether a place's ray to the sun meets the sphere of the ball. `Hole` has `SunShadow` follow the ball.
  - **What casts.** The meshes of the hole that cast shadows, and one ball. Something else that moves would need a shadow worked out like the ball's, or the image drawn again as it moves, which takes longer than a frame.
  - **Who shows them.** Only the meshes of the hole the image was drawn for, by a value of their own, `catches_sun_shadow`: the level pictures and the editor's previews are drawn beside the game and read the same global parameters. A `LevelPicture` has shadows of its own and writes them once for its picture.
- **The wind.** `LevelWind` gives the shaders `wind_direction` and `wind_strength`, which the flag shows (ARC-05, ARC-16).
- **The wind only shows.** It turns and waves the flag. It does not push the ball in Prototype I.

#### ARC-11 · Input: router and draggables

One input layer turns mouse and touch into the same gestures (SHOT-01, SCN-04, SCN-08, FLOW-03). Nothing in it knows about golf: the drags are a library, `lib/drag_input/`, and the tap and pinch detectors live in `utils/`. A loop's controller holds its router and detectors (ARC-17), so they take input only while that loop has the focus.

- **One path.** Godot turns the mouse into touch events, so the router only handles touch, and the desktop runs the phone's code.
- **Gestures.** A press and drag; a double press and drag (two presses close in time and place); a tap with two or more fingers, all lifted soon after the first went down and none moved (`InputConfig.tap_time` and `tap_distance`); a pinch of two fingers.
- **Router and tap detector.** The `DragInputRouter` follows only the finger of the drag. A separate `TapDetector` counts fingers for taps and reports `tapped(finger_count)`. It watches touches without taking them, and the router turns it off while a drag is taken, so a shot or a turn never ends in a reset. A second finger cancels the drag and turns it back on, so a two-finger tap that starts on the ball still resets.
- **Pinch detector.** A `PinchDetector` follows two fingers and reports `pinched(factor)` and `pinch_ended`: how much the fingers spread since the last event. A pinch starts once a finger moves past `InputConfig.tap_distance`, so a gesture is a tap or a pinch, never both. A third finger, a lost touch, losing focus or being turned off ends it. On desktop and the web, the mouse wheel, a trackpad pinch (`InputEventMagnifyGesture`) and a trackpad scroll (`InputEventPanGesture`) are each a whole short pinch, `pinched` then `pinch_ended`, and are ignored while a finger is down. A browser sends a trackpad's scroll and pinch as a burst of wheel notches, so notches closer than `InputConfig.wheel_notch_time` count for less. It watches touches without taking them, like the tap detector; the wheel and the trackpad it takes, after the UI had its turn.
- **One finger alone drags.** The router counts the fingers down and starts a drag only for a press with no other finger down. A pinch finger lifted and put down again, with the other still down, therefore aims nothing.
- **`Draggable`** is a node component added to whatever can be dragged. It says which gesture it answers to and where it can be grabbed. `Draggable3D` can only be grabbed within a circle around a 3D node on screen, at least `InputConfig.min_touch_size` across. `DraggableControl` can only be grabbed on a control, on an area at least as wide and as tall as that, and answers to a press and to a double press alike, so two quick taps on a button are two presses.
- **The router only reads.** It turns touches into events (`drag_offered`, `drag_started`, `drag_moved`, `drag_ended`, `drag_cancelled`) and knows no draggable.
- **Draggables connect.** A draggable is given its router (`Draggable.router`) and connects itself; without one it is never dragged. Whoever wires a part of the game hands its router to the draggables under it (`Draggable.connect_all_in`). There is no global group, so two routers never feed each other's draggables.
- **Who gets a drag.** On each press, the router offers the drag. Every connected, enabled draggable that accepts it bids on the drag itself (`DragData.bid`); the highest priority keeps it (`DragData.taker`). Every draggable hears the events that follow, and only the taker passes them on. The shot answers to a press on the ball; the camera to a double press anywhere.
- **UI first.** The router listens to unhandled input, so on-screen controls such as the config panel take their events first. The game's own buttons are not such controls: Godot's buttons answer the mouse, not a finger, so a button of the HUD is a control with a `DraggableControl`, with a priority above the shot's and the turn's (HUD-03).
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

#### ARC-12 · Shot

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

The aiming HUD (SHOT-04 to SHOT-07, SHOT-09): cancel circle, drag dot and dashed line, direction arrow and power arc round the ball, and the start gauge where the finger went down.

- **One scene per shape.** `ShotHud` places six parts: `CancelCircle`, `PowerArc`, `DirectionArrow`, `DragLine`, `DragDot` and `StartGauge`. Each is a small scene that extends `ShotHudPart`: one flat quad whose shader draws the shape mathematically, crisp at any resolution. All but the gauge share one shader, told by a setting which shape to draw, as every shader in 3D takes memory and time to start however short it is. Every width, length and opacity is a shader value set from `ShotHudConfig`.
- **Shadows.** The sun's shadows are drawn once for the hole (ARC-10), and the HUD moves, so it casts none there. Each part but the start gauge has a shadow copy instead: the same scene with `is_shadow` on, drawn dark and with the normal depth test, under a `Shadows` node that `ShotHud` shifts down to the ground and along the rays of the level's light (SHOT-07, ARC-10).
- **Over everything.** The parts are drawn right in front of the camera's depth, so walls in front never hide the HUD (SHOT-07). The shadow copies are not.
- **`ShotHudLayout`** works out where every part goes from an `AimData`: whether the shot is armed, the start of the line, the arrow's start and length (its tip mirrors the pointer), and where the arc starts and how far it runs. It is plain code, so tests can check it.
- **Animated by the parts.** A part animates itself when the shot arms or disarms: the circle and the dot blend between faint and solid, the arrow pops, and the circle's shader runs the wave from the angle where the dot crossed. The dashes flow on the shader's own clock.
- **Appears on a real pull.** A press shows nothing, and plays nothing, until the pull is longer than a small `show_distance`, so a tap, or the first press of the double press that turns the view, never flashes the HUD. It fades in on the first move and fades out where the shot was taken.
- **The start gauge.** `AimData` carries where the finger went down, and the layout says where the gauge goes, whether the drag started far enough from the ball for it to show (`ShotHudConfig.gauge_hide_distance`) and whether the pull is at full power. Its shader turns the quad to face the camera, like the hit pop's, and its circles are the two distances times `ShotHudConfig.gauge_scale`. The gauge has no shadow copy (SHOT-09).
- **The dive.** On `shot_released` the HUD fades, but the dot and its line stay solid: `ShotHudLayout.dive_to()` moves the pointer towards the ball and the two parts follow it, over the shot's dive time (SHOT-08). On `shot_fired` they hide.
- **The hit pop.** `ShotHudHitPop` is one more quad, flat to the screen and over everything, whose shader draws every particle of ART-04. It plays on `shot_fired` with the shot's direction and power, counts its own age, and works the particles' size and place out from `ShotHudConfig`.

#### ARC-14 · Level game loop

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

#### ARC-15 · Debug tools

Development tools (DBG-01 to DBG-04). Debug builds start `DebugGame`, which holds the real game and adds the tools around it; release builds start `Game` (ARC-17) and leave `scenes/debug/` out entirely.

```
DebugGame (Node)                      debug_game.gd: wires the tools to the game
├── Game
├── ConfigPanel                       every config in play, edited live (DBG-01)
├── KeyboardAim                       exact shots from the keyboard (DBG-04)
└── PerformanceOverlay                frame rate, frame time, slowest frame (ARC-01)
```

- **Config panel.** Opened with F1 or a three-finger tap. A picker lists every config by name; nested configs show as sections. Fields are built in code from each config's exported values. Reset, Save and Copy.
- **Biome Lab.** Its own scene: the real `Hole` with the config panel and a bar to switch, branch, save and compare biomes (DBG-02).
- **Keyboard aim.** Left and right turn the aim, up and down set the power, space shoots. It shows the angle and the power as numbers, so a shot can be repeated exactly.
- **Trajectory preview.** Not built yet: it waits for a way to compute the path (DBG-03).

#### ARC-16 · Global shader parameters

Values many shaders share. A global shader parameter is a value every shader can read, whatever material it belongs to, so one write reaches the whole world and the shaders never know who wrote it.

Each parameter lives in three places that must agree: a declaration in the project settings, with the value it has before anyone writes it; a `global uniform` of the same name in a shader; and one owner that writes it.

The world's parameters, the biome's and the level's environment's, go through one gate, `BiomeShaderParameters`. It names every one of them as a constant and has the only function that writes them, so code never spells a name by hand and no other script calls the `RenderingServer` for them. It also remembers what it wrote, because the `RenderingServer` cannot be asked without a screen: that is how the specs check the values. They check what the parts handed over, not what the shaders received, which is checked by eye. The parts reach the class as `const Parameters = preload("…/biome_shader_parameters.gd")`: a short name for it, written as a preload because the linter refuses a capitalised constant that is not one.

```gdscript
# BiomeDepth
func _refresh() -> void:
	var depth := _settings as DepthConfig
	Parameters.write(Parameters.DEPTH_STRENGTH, depth.strength)
```

```glsl
// painted_light.gdshaderinc
global uniform float depth_strength;
```

The parameters and their owners:

| Parameter | Written by | Read by |
|---|---|---|
| `floor_color` `wall_color` `tee_color`<br>`cup_color` `flag_color` `trail_color` | `BiomePalette` | course, tee, cup, flag, trail |
| `ambient_top_tint` `ambient_light_side_tint`<br>`ambient_shade_side_tint` `ambient_shadow_tint` | `BiomeAmbient` | every world shader |
| `depth_strength` `depth_tint`<br>`depth_top_height` `depth_distance` | `BiomeDepth` | every world shader |
| `fog_strength` `fog_top` `fog_bottom` | `BiomeFog` | every world shader |
| `sky_top_color` `sky_center_color`<br>`sky_bottom_color` `sky_center_height` | `BiomeSky` | every world shader, the title's sky veil |
| `sun_direction` `sun_shadow_strength` | `LevelSun` | every world shader |
| `sun_shadow_map` `sun_shadow_area`<br>`sun_shadow_heights` `sun_shadow_ball` | `SunShadow` | course (floor, walls, cup, tee), water |
| `wind_direction` `wind_strength` | `LevelWind` | flag |
| `cutout` `cutout_min_height`<br>`cutout_kept` `cutout_shade` | `OcclusionCutoutParameters` | course (floor, walls, cup, tee), water |

Before building on them, one small test scene checks three things in the Compatibility renderer: the painted light with the sun's shadows, global shader parameters, and the fog fading into the sky.

#### ARC-17 · Loops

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

#### ARC-18 · Feedback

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

The pill with the shots and the time (HUD-01), the zoom beside it (HUD-02) and the help button with its gesture guide (HUD-03). `LevelGameHud` is a `UiRoot` (ARC-20) on a `CanvasLayer` of the level game loop, so what is under it is drawn with the UI theme, over the sky of the level. It makes the settings of its theme, a `UiSettings`, at their defaults until the game has a settings screen, and sets less motion from `Settings` (ARC-02). It shows what it is told and knows nothing about the rules.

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
  - **Presses.** The button is a `UiIconButton`, which holds a `DraggableControl` (ARC-11). The loop hands it its controller's router, so a press on the button is a drag the button wins over the shot and the turn, and the button goes quiet when the loop loses the focus. The guide opens or closes when the button says `pressed`, and asks it to turn its question mark into a cross, or back.
  - **Reveal.** One value, from 0 to 1, is the card's way in from the right edge of the screen, in the time the theme gives. Away, the card is hidden, so nothing is copied for its glass and its pictures stop.
  - **Card.** The card is a `UiPanel` of the card surface with a `UiDividedList` of rows in it, and it and the button are given the glass as their material. One `UiBackdrop` serves the two. The card is dark over every sky, so the HUD gives its rows the theme for the card's own colour, and they stay light over a light sky.
  - **Pictures.** Each picture is one quad whose shader draws its gesture at a `phase` of its loop, from 0 to 1, with shapes worked out from distances, so it is sharp on any screen. What the four share (the hand, lines, rings) is in `gesture_icon.gdshaderinc`. The guide moves the phase of every row while the card shows.
- **Font.** Jost Light, in `assets/fonts/`, under the Open Font License (PLAT-09).
- **Tuned live.** The pill's inks and glass, margins, the slide time, and the guide's gap and loop time are in `LevelGameHudConfig` (ARC-03); the guide's look is the UI theme's.

#### ARC-20 · UI theme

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
- **The player's settings.** `UiSettings` holds what the player adjusts: `text_scale` and `reduces_motion` (PLAT-11). The theme applies them to what it gives, a larger size or a time of zero, and is never changed by them. Its defaults are fixed in the class until a settings screen exists; `lib/` does not know the game's own `Settings` (ARC-02), so whoever makes a `UiSettings` fills it from there, as the level game HUD does today: as it is made, and again each time the player comes back to the game, as the device's setting lies outside it.
- **One signal.** The theme sends `changed` when any of its parts does, so a UI listens to the theme alone.

#### ARC-21 · UI components

The pieces a UI is built from, in `lib/ui/components/`. They know nothing of how the game looks: each reads its colours, measures and times from the theme it is drawn with (ARC-20), so a new screen places them under a `UiRoot` and writes no styling code. A component's own measures, such as a button's size, are values of its scene.

The components in `in_game/` are the exception: they are made of paper in a 3D world of their own, so they take their look from their own configs and not from the theme (GDD 3 FRONT-06).

- **`UiPanel`** is a container with a background behind its content: a pill, a card. Its background, border, corners and padding are its surface's in the theme: the panel's, or the card's when it names the variation (`theme_type_variation = &"UiCard"`). It draws itself flat, or with a **material** when it is given one. Its `opacity` fades the background, which a node's own tint does not.
- **Glass is a material.** A panel's material is a canvas shader that is told the panel's size, corners, background, border and opacity; what else it needs, such as how much it blurs, is the material's own. The game's glass is `glass.gdshader` in a material of `resources/core/ui/`. A panel keeps its own copy of the material it enters the tree with, since it tells it its own size.
- **`UiBackdrop`** is not a component: it draws nothing, and sits beside `UiRoot` in `lib/ui/`. It is the copy of the screen a material such as a glass reads: one for all the panels it is given, and only around those that show, as far as its `margin`, which is how far the material reads: for a blur, how far it reaches. A panel says where it shows and when that may have changed, because it moved, changed size, came or went; a panel that is freed is left out. While no panel shows the backdrop copies nothing (PLAT-08).
- **`UiIconButton`** is a round panel with an icon, so it takes a material as a panel does. It holds the `DraggableControl` that takes its presses through the router (ARC-11) and says `pressed` when the finger lifts still on it. At rest its icon is in the quiet ink; under the pointer or a finger the icon and the border ease to the solid ink. `show_icon` turns its icon into another with a quarter turn, and back from wherever it is if asked again on the way.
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
extends UiPanel

signal pressed

@export var icon: Texture2D
@export var input_config: InputConfig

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

### 4.3 · Conventions and quality

How the code is written, checked, tested and built. The repository's `code-quality` skill holds the full checklist that reviews apply; the rules below are the ones this document relies on.

#### CODE-01 · Style and typing

Code follows the GDScript style guide, formatted by gdformat and checked by gdlint with the repository's settings: tabs, lines of at most 100 characters, the standard member order. Every variable, parameter and return value has a static type, and the project treats untyped and unsafe code as errors.

#### CODE-02 · Names

Files and folders in `snake_case`, classes in `PascalCase`, private members with a leading `_`. Booleans start with `is_`, `has_` or `can_`; signals are past-tense events (`came_to_rest`); signal callbacks are `_on_<node>_<signal>`. A name says what it is of when its class does not: `level_picture` on a page of the menu, not `picture`. Two functions that undo each other are named as a pair, `load_level_pictures()` and `unload_level_pictures()`. Type names follow ARC-02.

#### CODE-03 · Communication

A node calls methods on its own children and signals up to whoever cares. Siblings never reach each other: their parent wires them, by connecting signals or by giving a typed reference through an export. No `get_parent()`, no paths up the tree, no autoloads in Prototype I. A group a script relies on is a named constant. The parts of the game talk the same way one level up: a loop says how it ended and the main loop decides what follows, and a loop's input comes in through its controller (ARC-17).

#### CODE-04 · Data and rules

No design value in code: tuning lives in configs (ARC-03), level data in resources. Rules the game depends on (shot maths, holed and lost) live in classes that run without the scene tree, and have tests. The ball's physics and its rest rule live in the `Ball` scene, and are tested by firing shots at it without a screen (QA-02).

#### CODE-05 · Requirement IDs

Every class's `##` doc comment names the requirement IDs it covers. Test suites, commits and pull requests cite them too.

#### QA-01 · CI on every push

On every push, GitHub Actions checks the code style and runs every test without a screen.

#### QA-02 · Three levels of tests

- **Unit tests** check logic, such as the drag thresholds, the power curve and the camera framing.
- **Simulation tests** fire shots without a screen and check the outcome: the ball climbs a ramp, bounces off a bank wall, rolls across joins without a bump, drops into the cup.
- **Scene tests** drive a drag with simulated input and check the HUD and the shot states.

#### QA-04 · Web build on itch.io

Every merge to the main branch exports the web build and publishes it to a private itch.io page, so the latest version can be played on a phone's browser.

#### QA-05 · Local builds for devices

One command on the developer's Mac exports the iOS project and the Android package, ready to install on our own devices: the iOS project through Xcode with a free Apple account, the Android package directly on the phone. These builds are not automated in CI.

## A · Glossary

### A.1 · The hole

| Term | Meaning |
|---|---|
| **Course** | A set of holes played in order. Prototype I has a single hole, not a course. |
| **Hole** | One level, from tee to cup. |
| **Tee** | Where the ball starts. |
| **Cup** | The target the ball must drop into. The ball is in when it falls in and stops. |
| **Wall** | A raised edge of the hole that the ball bounces off. Edges without a wall are open. |
| **Ramp** | An inclined part of the hole's surface. The ball rolls up or down it, and can jump off its edge. |
| **Bumper** | An obstacle inside the hole that the ball bounces off. |
| **Flight** | A ramp between two landings of the stairwell. |
| **Landing** | A flat stretch of fairway between two flights, usually round a corner. |
| **Bank corner** | A corner cut by a wall at 45°, so that one bounce turns the ball into the next stretch. |
| **Kicker** | The open ramp without walls at the end of the fairway, which launches the ball. |
| **Island green** | The separate green that holds the cup, reached by jumping from the kicker. |
| **Biome** | A small palette of flat, vibrant colours, with its sky and fog, that dresses a hole and evokes a place. |
| **Occluder** | A part of the hole that stands between the camera and something behind it. |
| **Occlusion cutout** | The circle cut through occluders around the ball, so it stays visible (SCN-07). |
| **Kept part** | The ground or the walls of a tile that stay whole in the cutout, because the ball can go on to that tile (SCN-07). |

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
| **Drag** | Pressing on the ball and pulling back, with a single press. The drag sets the shot's direction and power. |
| **Double press** | Pressing, letting go and pressing again quickly in the same place. A double press and drag turns the view. |
| **Direction** | Where the ball will travel. It points opposite to the drag: the player pulls back and the ball goes forward. |
| **Power** | How hard the ball is shot. It grows with the length of the drag, up to a maximum. |
| **Release** | Letting go at the end of a drag, which fires the shot. |
| **Cancel** | Releasing the drag inside the cancel distance. The shot is abandoned and the ball does not move. |
| **Cancel distance** | How far from the ball's centre the drag must go before a release shoots. |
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
| **Config** | A set of values we tune by playing, such as the ball's friction or the HUD's line width, edited live in debug builds (DBG-01). |
| **Biome Lab** | The debug scene for making, tuning and saving biomes on the real hole (DBG-02). |
| **Trajectory preview** | A debug line that shows the path the ball will take while aiming (DBG-03). Never in the game. |
| **UI component** | A piece a UI is built from, drawn from the theme: a panel, an icon button, a divided list (ARC-21). |
| **UI theme** | The scales, roles and surfaces every piece of the UI takes its look from, so one change reaches all of it (ARC-20). |
| **Debug build** | A build with the development tools. Release builds leave them out. |
