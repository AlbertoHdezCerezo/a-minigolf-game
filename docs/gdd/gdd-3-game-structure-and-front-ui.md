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
- **Requirements have IDs.** New areas have new prefixes (`RULE`, `CRS`, `MODE`, `FRONT`, `SAVE`, `SND`). Levels go on from GDD 2's numbering at `LVL-06`, and architecture items at `ARC-25`. Tickets and pull requests cite IDs; code does not.
- **Every item carries a mark.** *New*: Prototype III adds it. *Changed*: built before, and Prototype III changes it. *Later*: agreed, and built in a later milestone.
- **Changes.** A change to the game is made here first, then in the code.

## 1 · Goal and scope

### 1.1 · Goal

Until now the game opens straight into one hole. Prototype III gives the game its structure: what completes a level, how levels follow each other, which ways there are to play, and the screens that lead the player from opening the game to the first shot.

People play this game for a few minutes at a time. Two principles follow, and every screen is judged by them:

1. **As little time in the UI as possible.** A returning player is one move away from the next shot.
2. **Learn by seeing.** A screen says what it is for without a manual.

The look comes first: the landing page is built with its final look over the game as it is, and the structure grows behind it. A page shows what it is given and says what was pressed, so the two can change apart.

### 1.2 · In scope

- **Game rules and constraints.** What completes a level, and the limits it is played under.
- **Levels.** A hole wrapped with a name, a biome, an environment, a soundscape and a level game mode.
- **Courses.** Levels, the ways from one to the next, and the conditions to take each way.
- **The course loop.** The loop that plays a course, level by level, beside the menu.
- **Game modes.** Journey and Single Hole.
- **Front UI.** The landing page, and the notebooks of Journey and Single Hole, with their final look. The notebook of the settings holds how loud the game is.
- **The score of a level.** What a play was worth, and the end of a level that shows it.
- **Progress.** Where a journey stands, which holes were played, and their scores.
- **Soundscapes.** The sounds of nature and the quiet music of each place.

### 1.3 · Later

- **Tournament.** Built in the next prototype. Until it exists the front UI does not show it.
- **The scorecard of a course** (CRS-05), and rankings between players.
- **The level and course editor**, and the simpler tournament builder that writes the same course files.
- **Playing a tournament across devices**, and an about page with the credits and the licences (GDD 1 PLAT-10).
- **The settings from the pause.**
- **The names of levels in other languages.** They stay as they were given until then.
- **Weather per level**, once weather is in the game.
- **Sounds that come now and then** in a soundscape, such as one gull.

## 2 · Game requirements

### 2.1 · Game flow

#### FLOW-01 · Start on launch · *Changed*

The game opens on the landing page (FRONT-01). It no longer opens straight into a hole.

#### FLOW-02 · End of a level · *Changed*

A level ends when it is completed or failed (RULE-05). The game no longer closes or restarts the hole by itself: the course the level is part of decides what can come next (CRS-03), and the player says when (FRONT-05).

#### FLOW-06 · Leaving a level · *New*

The player can leave a level at any time, from its pause (FLOW-09), and go back to the page they came from. Leaving asks nothing. The sheet of the pause goes away first, and after a short pause the menu comes back over the level, in the reverse of the way in (FLOW-08). In a course that keeps its progress, the level is kept as it stands, to go on from there (SAVE-01): one left while the ball rolls goes on from where the ball last lay. A level of Single Hole is dropped. From the end of a level (FRONT-05) the player leaves with everything already kept. A level that was left is neither completed nor failed, and adds no record.

#### FLOW-07 · From one level to the next · *New*

When the player goes on from the end of a level (FRONT-05), the game moves from one hole to the next with a short, smooth animation, never a cut. The next hole can be played as soon as its ball lies on the tee. A level played again puts the ball back on the tee, as a reset does. On a device set to reduce motion the change is a short fade.

The animation is **Tide**, picked from a [design exploration](https://claude.ai/artifact/KZNgpdPkwZqrGBDtgQxhAu): the hole sinks into the fog until only the sky is left, the sky takes the light of the next place, and the next hole rises out of the fog, as the first one does when the game opens. The HUD leaves with the hole. The next hole comes without its ball: first its name opens and closes (RULE-07), then the line it leaves shrinks to a dot, and the dot is the ball, which falls onto the tee with two small bounces while the HUD comes back. It takes about four seconds, and a press anywhere hurries it. With reduced motion the name fades in and out, and the ball is then on the tee.

#### FLOW-08 · Into a level and back · *New*

The menu lies in front of the level, and a level starts by the menu getting out of the way: the title and the hint fade and the notebooks drop, while the level behind them settles into its place and its HUD comes in. There is no cut, and one does not wait for the other. The name of the level and its limits come in meanwhile (RULE-07), over a ball that is already there, and leave with the first shot, or by themselves.

- **At once.** The level answers the player from the moment it is asked for, not when the animation ends.
- **The same level.** The level seen behind the menu is the one that is played. When the player picks another one, it takes its place behind the open notebook, with the fog hiding what the notebook does not cover, and the sky blends from one biome to the next.
- **It can turn round.** Left half-way, everything goes back from where it is.
- **Back.** Leaving the level plays it the other way and leads to the page the player came from. Finishing the course does the same and leads to the page of its game mode.

On a device set to reduce motion it is a short fade.

#### FLOW-09 · Pause · *New*

The pause button (HUD-04) stops the level and brings a sheet of paper up from the foot of the screen. The level slides up a little, so the hole stays in sight.

- **Everything waits.** The ball stands still, also in the middle of a roll, and so does the time of the hole. They go on as they were.
- **A drag goes on playing.** Dragged anywhere but on a sticker, the finger puts the sheet away and already aims, as on the landing page (FRONT-01). A tap outside the sheet puts it away too. A pale line on the paper says so.
- **Two stickers.** Start again puts the ball back on the tee (FLOW-03). Leave goes back to the menu (FLOW-06).
- **The best scores.** A yellow note behind the sheet shows the three best results of the level (SAVE-02), as many as there are. A level without any has no note.
- **Not once it is over.** A holed or failed level cannot be paused.

The look is **J1**, picked from a [design exploration](https://claude.ai/artifact/JMBL4WM6DRCMfnJME7E7Rw): a page torn from a notebook, on two more. The papers are stacked a little askew, and lean to a finger or a mouse as the notebooks do (section 3), each a little differently. With reduced motion the sheet fades in and out, nothing leans, and the level does not slide.

*Later:* the total score on the note, and a sticker that leads to the settings.

### 2.2 · Rules and constraints

#### RULE-01 · Game rules · *New*

A game rule is one condition a level must meet to be completed. A rule is either satisfied or not, and nothing else. A level is completed at the moment all its rules are satisfied.

#### RULE-02 · Hole out · *New*

The first rule: the ball is holed (BALL-05). More rules are added when a level needs them.

#### RULE-03 · Game constraints · *New*

A game constraint is a limit a level is played under. A constraint is either broken or not, and nothing else. What a broken constraint costs is not its own word but the level's: for now, any of them fails the level (RULE-05).

#### RULE-04 · The first constraints · *New*

- **Shot limit.** The level fails when the ball comes to rest outside the cup after the last shot allowed.
- **Time limit.** The level fails when the time of the hole (FLOW-05) passes the limit.

A reset (FLOW-03, FLOW-04) puts shots and time back to zero, so it also starts the limits again. That holds for a ball lost with the last shot too: the level starts again, and does not fail. A ball counts as holed once it rests in the cup, so when the time runs out before that, the level fails.

#### RULE-05 · Completed or failed · *New*

A level ends in one of two ways: completed, when every rule is satisfied, or failed, when a limit is passed first. Either way the level gives its result: the shots, the time, and whether it was completed. A completed one also has a score (RULE-08). The replay goes with it (RULE-09).

#### RULE-06 · Level game mode · *New*

A level game mode is a title, a description, a set of rules and a set of constraints. It is what a level is told to be played as: "Hole out", "Hole out in five shots".

#### RULE-07 · Limits while playing · *New*

- **Known from the start.** A level comes in with its name and, under it, its limits, as part of the animation that brings it (FLOW-07, FLOW-08). The player knows them before the first shot, without a tap, from a short introduction they can hurry. When that shot starts on the landing page (FRONT-01), it comes in as soon as the player begins to pull. A level played again is not introduced again.
- **Felt while playing.** The player can tell how close a limit is, and the last shot or the last seconds never come as a surprise: the HUD shows what is left of each limit (HUD-01).
- **Quiet.** The screen stays as minimal and clean as in a level without limits. Such a level is introduced by its name alone, and its HUD looks as it always did.

The introduction is **The line becomes the ball**, picked from a [design exploration](https://claude.ai/artifact/B5D2pTkxmqDrtVgQwnXWJP). A dot grows into a line, the name slides up out of it, and the limits show under it, as the hint of the landing page opens (FRONT-01). Then the name and the limits go back into the line.

**The sky veil.** A hole can reach up to where the name is, above all in a wide window. While the name shows, what is behind it and above it is blurred and takes part of the biome's own sky, so the hole still shows through, softly. The veil eases off towards its lower end and leaves with the name. The name and the limits are written in the dark or the light ink, whichever reads over the sky right behind them. With reduced motion it is the same fade.

#### RULE-08 · The score of a level · *New*

A completed level gives a score, and a failed one gives none. The score values style: a crazy shot is worth more than a plain one. It cannot be farmed, because every extra shot costs points and only one shot counts for style.

The points of each part simply add up. There is no multiplier.

| Part | Points |
|---|---|
| Shots | 1,000 at par (LVL-10), 500 more for each under it, 300 less for each over it |
| Time | 20 for each second the clock shows under the target time (LVL-10), 500 at most. Slower costs nothing |
| Bumps of the best shot | 50 for the first wall, and 50 more for each new one: 100, 150, 200, 250. Five at most |
| The same wall again | 25, four at most |
| Air of the best shot | 25 for each tenth of a second, for a flight of 0.2 s or longer |

- **The best shot** is the one whose bumps and air are worth the most. Only that one counts.
- **Never under 100.** Shots over par take no more than that.
- **What a bump is.** Hits less than a tenth of a second apart, as in a corner, are one bump. Two hits are on the same wall when they lie on one straight line, however many tiles it is made of.
- **A lost ball** starts the level again (FLOW-04), and its shots count no more.
- **Not shown while playing**, at least for now.

The numbers are a first guess. They are tuned by playing, in the config panel (DBG-01).

#### RULE-09 · The replay of a level · *New*

While a level is played, the game keeps where the ball went in every shot. Together they are the replay of the level, and its result carries it, so the play can be seen again later, also on another device.

- **Only what counts.** A level that starts again (FLOW-03, FLOW-04) starts its replay again too. The time spent aiming is not in it.
- **Up to the end.** When a limit fails the level while the ball still rolls, that last shot is in the replay as far as it got.
- **Moved, not simulated.** A replay moves the ball along the places it was in. The physics plays no part, because the same shot does not always end in the same place.
- **For one hole.** A replay says which hole it was played on, and is not shown on one that has changed since.

Nothing shows a replay yet.

### 2.3 · Levels

GDD 2 used "level" and "hole" for the same thing. From here on they are two: a hole is the tiles, a level is a hole made playable.

#### LVL-06 · What a level is · *Changed (LVL-01)*

A level is a hole (LVL-01) with a name, how hard it is (LVL-09), a par and a target time (LVL-10), a level game mode (RULE-06), and optionally a biome that replaces the hole's own, an environment (LVL-08) and a soundscape (SND-02). The same hole can be in many levels.

#### LVL-07 · A level is a file · *New*

A level is a readable file that names its hole, kept the same way hole files are (CMD-01). The game ships its own; later the player's are kept beside them.

#### LVL-08 · The environment of a level · *New*

A level can say what the air and the light are like while it is played: where the sun stands, and where the wind blows from and how hard. Each is a part of its own, and a part the level leaves out is the game's usual one. Weather is the next part to come (1.3), and a new part never changes the levels that already exist.

#### LVL-09 · How hard a level is · *New*

A level says how hard it is, from 1 to 5; one that does not is a 1. The Single Hole page shows it on the level's photo (FRONT-04).

#### LVL-10 · Par and target time · *New*

Each level says how many shots a good play takes, its par, and how fast a good play is, its target time. They are set by hand in the level file, and are only used for the score (RULE-08). They are no limits: those are constraints (RULE-03).

### 2.4 · Courses

#### CRS-01 · A course is made of course levels · *New*

A course is a set of levels and the order they are played in. Each course level names the level it plays, the course levels it can come from, and the conditions for each of them. The first course level comes from none. Ways through a course can split and join again. They should never lead back to an earlier level, so that a course always ends.

#### CRS-02 · Transition conditions · *New*

Conditions belong to a way from one course level to another, so the same level can follow one level when it is completed and another when it is failed. A transition condition is asked about the result of the course level just played (RULE-05), and nothing else.

- **The first conditions.** Failed; completed in at most so many shots; completed in at most so much time.
- **Several at once.** A way can have several conditions, and all of them must hold. One with none is open after a completed level, never after a failed one.
- **Which one is next.** Several ways can be open at once. The first is taken, in the order the course lists the course levels they lead to. A way with no conditions therefore goes after those that ask for a completed level.

#### CRS-03 · The end and the retry · *New*

- **End.** When a level is completed and no course level follows, because none comes from it or because no way is open, the course is finished.
- **Retry.** When a level is failed and no course level takes the failure, the same level is played again.
- **Again, by choice.** A completed level can be played again before going on (FRONT-05). It stays completed whatever happens then, so the way on stays open. Completed again, the course goes on from the new result, unless that would close a way the old one had opened.

#### CRS-04 · A course is a file · *New*

A course is a readable file with a name, kept the same way level files are. The Journey is one; a tournament will be another.

#### CRS-05 · Scorecard · *Later*

Playing a course keeps a scorecard: for each course level played, in order, each player's result. It is made of one `CourseResult` for each player (ARC-41).

### 2.5 · Game modes

#### MODE-01 · What a game mode is · *New*

A game mode is a way to play: a title, a description, which course it plays and with whom, and what it keeps afterwards.

#### MODE-02 · Journey · *New*

The game's own course, played from its first level to its end. One journey is in progress at a time. It can be left at any time and continued later from the level it reached; a level left half-way goes on with the ball, the shots and the time where they were (SAVE-01). A new journey can be started at any time, in place of the one in progress, after the player confirms. It takes nothing else away: records stay, and the levels already unlocked stay open in Single Hole.

#### MODE-03 · Single Hole · *New*

The player picks one level and plays it. When it ends, its result shows first (FRONT-05), and leaving it leads back to the list.

#### MODE-04 · Unlocking · *New*

A level can be marked as locked. A locked one shows in Single Hole with its name and a dark photo that is still developing, and cannot be played until it has been completed in the Journey. Once unlocked, it stays so.

#### MODE-05 · Tournament · *Later*

Several players, on one device or each on their own, play the same course, and the best score wins. The front UI does not show it until it exists.

### 2.6 · Front UI

The look and the movement of every page here are those of the [prototype of the front UI](https://claude.ai/artifact/EDmHycGEfdsxH99KosZLhq): what this section does not say, the prototype shows. The balls on its photos are shaded, while the game's are flat (FRONT-04), and its levels, names and scores are samples. On a device set to reduce motion, every move a page makes by itself is a short fade.

#### FRONT-01 · Landing page · *New*

The title of the game, the level the player will play, a hint that a swipe starts it, and the tops of the notebooks, Journey, Single Hole and Settings, at the foot of the screen.

- **The level.** The real one, in its biome: the one the journey stands at, or the Journey's first when none is in progress.
- **The first swipe is the first shot.** The player pulls back on the level as in the game (SHOT-01), and the page gives way while they aim (FLOW-08). There is no button to press first.
- **The notebooks.** A tap on one, or pulling it up, opens its page. The hole lies further away than in the game and the hint above the stack, so all of it fits on the screen.
- **The opening.** When the game starts, the level rises slowly out of the fog, the title shows as it settles, a thin line draws itself, the hints come out of it and the notebooks slide in. A tap hurries it, and the player never has to wait for it to play.
- **Readable everywhere.** Title and hints are black or white, whichever reads better over the sky behind them.

#### FRONT-02 · Mode pages share a layout · *New*

Each game mode is a notebook, and so are the settings. Opened, it slides up, its cover turns over the wire, and the page shows its title, a short description, then the mode's own content. The other notebooks stay in sight at the edges of the screen, the ones before it over it and the ones after it under it, and a tap on one goes straight there.

Every page has a way back to the landing page: a tap on the level outside the notebook, or pulling the notebook down. The pages of Journey and Settings also have an X. Single Hole has none, and a tap on the notebook's top closes it.

#### FRONT-03 · Journey page · *New*

An instant photo of the level reached, with its name, and two actions: continue, and new journey, which asks first on a sticky note (MODE-02). With no journey in progress there is only one: start.

#### FRONT-04 · Single Hole page · *New*

A strip of photos, one for each level, slides under the finger. When it slows down, the note of the level in the middle slides out from behind it: its name, its three best scores, and the action to play. Levels passed on the way show no note, so nothing flickers.

The strip comes up from under the screen, turning as its paper bends, and goes back down the same way: the same on a phone and in a wide window. It keeps its own pace, apart from the notebooks: it only lies on the page.

New, played and locked levels (MODE-04) are told apart at a glance.

A ball sticker on the corner of each photo says how hard its level is (LVL-09): white, yellow, orange, red, and for the hardest a red ball on fire. It is a plain drawing, with no shine. The ball and the flag of a new level cannot be pressed, so they hardly stand off the photo: a corner that barely peels, and a faint shadow in their own shape. A sticker that is a button peels more. A locked level shows its ball too, so the player sees what is coming.

#### FRONT-05 · The end of a level · *New*

When a level ends, the notebook of its game mode comes up half way from the foot of the screen, open at an empty page. The hole moves up to stay in sight. The HUD leaves first, and after a short pause the notebook follows, at the pace of the notebooks of the menu. The best shot then plays again, and becomes the result.

- **The shot is drawn again.** A ball runs the best shot over the hole and leaves its line behind, dotted where it flew. Each bump and each flight leaves a dot that says what it was worth: "+100 bump", "+50 0.2 s air". The shots are told at the tee and the time at the cup. What the dots say is white with a dark edge, so it reads over any level.
- **The score climbs with the ball**, on the page.
- **The shot becomes the line.** The drawn shot lifts off the hole and straightens into a line under the score. It keeps its dots, without numbers, and carries a small flag to its end. As it lands, so does the final score. There is no text under the line, and clear space over it.
- **A new best** is said over the score, when the level had a score to beat.
- **Failed.** The last shot becomes the line, and the page says why in place of the score: out of shots, or out of time.
- **Nobody waits.** The stickers work while the page is still coming up. A tap anywhere else finishes the drawing. Nothing moves on by itself.

The stickers:

- **Next**, when a level follows, puts the notebook away and brings the next level (FLOW-07).
- **Retry** puts it away and starts the level again (CRS-03).
- **Leave** turns the page over the wire. What is written fades first, and the blank page rests a moment. Then its notebook rises to its place and the page turns, in the time a notebook of the menu takes to open. Under it is the page of the game mode (FLOW-08).

It is heard on the harp that plays the music, in tune with it: a note for each bump, on top of its knock, a higher one for a flight, the notes again as the line straightens, and a chord with the final score. With reduced motion the shot, the line and the score fade in, and nothing moves.

In Single Hole it is the same on its own notebook, with Leave and Retry.

The look and the sounds are picked from a [design exploration](https://claude.ai/artifact/BAf3z72BS2i5BEAX64TffK).

#### FRONT-09 · Settings page · *New*

How loud the game is, and its language.

The sound is three bars of stickers: the sound effects, nature and the music (SND-05). The more stickers on a bar, the stronger it sounds.

- **Five places.** They are printed on the paper, pale, each with the picture of its sticker. A sticker stuck on one lies flat on it, with only a hint of a corner that lifts.
- **Tap or drag.** A tap on an empty place fills the bar up to it, and a tap on another sticker leaves it as the last. A tap on the last sticker peels it. A finger that slides along the bar sticks and peels as it goes, and past the left end it leaves none.
- **Heard at once.** Every change is heard at its new volume: the sound effects as a knock of the ball, the music as a note of its harp, and nature as the place behind the menu, which goes on sounding.

Under the bars is the language: a place for each, with its name in that language printed pale, and no flags, as a language is no country. The one in use has its sticker. A tap on another sticks that one and peels the one before, and every word of the game changes at once (PLAT-12).

With reduced motion the stickers are there, or not, without moving. The look is picked from a [design exploration](https://claude.ai/artifact/HVPvA4SZxnW2Jzjeyf56TA).

#### PLAT-12 · Languages · *New*

The game speaks English, Spanish, German, French, Italian and Portuguese. A new player gets the language of their device, or English when the game does not have it, until they pick one on the settings page (FRONT-09).

- **Everything the player reads** is in every language, and fits where it is in each. The names of levels stay as they were given, and the level editor is in English.
- **Checked by a person.** Someone who speaks a language reads its texts before they are released.

#### FRONT-06 · Made of paper · *New*

The menu is made of its own paper pieces: notebooks, sheets, stickers, photos and notes, with the look of section 3. They are components of their own in the UI library, the in-game ones, apart from the flat ones of the HUD, the level editor and the tools (GDD 2 UI theme and components).

A screen is put together from these components. It picks one of the few looks and colours each has, and fills in its words and pictures; how it is made comes with the look, so everything matches. A new look is added for all, never for one screen.

#### FRONT-07 · Pictures of levels · *New*

Every level has a picture: the hole as the player first sees it, in the level's biome and light. It is an image the game draws once from the hole itself, and it ships with the level. When the level changes, so does its picture. Screens that offer a level show it, whole or in part.

#### FRONT-08 · The paper is heard · *New*

What is made of paper sounds like paper, quietly: the notebooks when they come in, open and close, the strip of photos as it rolls and as it settles, and a sticker when it is pressed and when it peels again.

- **With the movement.** A notebook that comes in and a cover that opens are heard as the ball is when it rolls: as loud as they move fast. The ones that make way or leave are silent. So a sound is never cut and never outlasts its movement, also when it turns round halfway. A cover that closes is heard once, as it touches the page.
- **Never a rattle.** The faster the strip rolls the softer each photo is heard, and never two at once.
- **As calm as it looks.** With reduced motion nothing slides or turns, so only a rustle is heard when the page changes, and what the player's finger does.

### 2.7 · Progress

#### SAVE-01 · Journey progress · *New*

For each course that keeps its progress, today only the Journey, the game keeps the run in progress: the course levels played, in order, which is the way taken, since ways can join (CRS-02). For each level that is over it keeps its result, with its score (RULE-05), but not its replay. For the one being played it keeps the shots, the time, where the ball lies and the replay so far (RULE-09).

It is saved each time the ball comes to rest or goes back to the tee, and when a level ends. So closing the game loses at most the shot under way, and the time since the ball last stopped. When the hole of a level left half-way has changed since, the level starts again from its tee.

#### SAVE-02 · Records · *New*

For each level the game keeps whether it was played and its three best results, from any game mode. A level is played once it has ended, also when it was failed. A result counts when the level was completed; the highest score goes first (RULE-08), then fewest shots, then shortest time. A result kept before there were scores has none, and goes after those that do.

#### SAVE-03 · Saved on the device · *New*

Progress and records are files on the device, and the files never leave it. Those saved by an earlier version of the game are still read. A file that is missing or cannot be read is treated as no progress, and never stops the game. One that cannot be read leaves a reason in the log, and is set aside under another name before a new one takes its place.

#### SAVE-04 · The settings · *New*

What the player chose in the settings, how loud the game is and its language, is saved on the device each time they change it, apart from their progress. A file that is missing or cannot be read means the settings of a new player, as in SAVE-03.

### 2.8 · Sound

#### SND-01 · A soundscape · *New*

A soundscape is what a place sounds like: sounds of nature, such as wind, birds or the sea, and under them a very quiet music that belongs to the place. It is made of layers, each with its own volume. One can have only nature, only music, or several of each.

- **Quiet.** It is felt more than heard. Behind the menu there is only nature; the music comes in with the level (SND-03). The sounds of the ball (BALL-06) always read clearly over it.
- **Never a loop you notice.** The recordings of nature go round without a jump. The music has no loop: slow chords that come and go, a few soft notes, long silences, a little different each time.
- **One family.** The music of every place shares the same small ideas, each with its own instrument and pace, so a journey through several sounds like one game.

#### SND-02 · Every place has its own · *Changed (ARC-04)*

A biome was only a look. Now it also names its soundscape, so a level sounds like its place with nothing to set. A level can name another one instead. With neither there is silence, and a level that wants silence names a soundscape with no layers.

#### SND-03 · It never cuts · *New*

The soundscape follows the level in sight, also behind the menu (FRONT-01). When the place changes, one fades into the other while the levels change (FLOW-07, FLOW-08). When it does not change, it goes on as if nothing had happened: from the menu into a level, between two levels of the same place, and when a hole is played again. Only the music comes and goes: it fades in when a level is played, and out again behind the menu.

#### SND-04 · A good guest · *New*

The game's sound never surprises the player. On a phone it leaves the player's own music playing, and on an iPhone it respects the silent switch. On the web it starts with the first touch, as browsers ask. In the background it stops.

#### SND-05 · How loud it is · *New*

The player sets how loud the sound effects, nature and the music are, each on its own, in five steps from off to full (FRONT-09). A new player hears all of them in full.

### 2.9 · Level game HUD

#### HUD-01 · Shots and time on a glass pill · *Changed*

In a level with limits the pill shows its limits instead, each with its icon and what is left of it, and nothing else. Without limits it stays as GDD 2 says.

- **Shots.** The shots taken of the shots allowed, such as `2/5`.
- **Time.** What is left of it, counted down to `0:00`.
- **Close to the limit.** The colour of the entry changes to the accent, slowly and smoothly: on the last shot, and in the last 8 seconds. It changes back as the level starts again.
- **Pulse.** The numbers of a time that is running out also swell and settle a little, as one slow wave that rolls through them and never beats. With reduced motion only the colour changes.
- **Holed.** The mark takes the place of the first icon.

#### HUD-04 · Pause button · *New*

A round button left of the help button (GDD 1 HUD-03), of the same glass, size and ink. A tap on it pauses the level (FLOW-09). Like the help button it takes only a finger that goes down on it: a shot pulled over it never pauses.

## 3 · Art direction

The front UI is a stack of spiral notebooks lying in front of the level. The [prototype](https://claude.ai/artifact/EDmHycGEfdsxH99KosZLhq) is the reference for shapes, colours, sizes and times, and the [reveal of the hint](https://claude.ai/artifact/KeG8BRRsAzVZt6Dg6AnPVE) shows the landing page's line on its own.

- **Real things, drawn simply.** Hardcover notebooks with a pen in the wire, stickers, instant photos, torn notes. Flat colours and soft gradients close to the game's own, solid shadows as in the levels, and little texture: none on the stickers.
- **Printed or stuck.** Titles are printed on the covers. What can be pressed is a notebook, a sticker, a photo or a note.
- **Alive, not busy.** Things lean towards the finger and settle, each a little differently from what lies under it. Openings ease in and do not bounce.
- **The level stays the hero.** Few words, pale hints, and the hole in sight on the landing page.

## 4 · Implementation

Sketches of public interfaces. Each ticket's How refines its own.

#### ARC-25 · A loop can hold loops · *Changed (ARC-17)*

GDD 1 said "no nesting". The course loop needs it: it is one loop of `Game`, and it plays level loops inside itself. A `GameLoop` can now be the child of a `Loop`, which passes its focus down: the inner loop being played has the focus only while the outer loop has it. `Game` itself stops being a `GameLoop` (ARC-30).

```gdscript
class_name Loop
## The loops this one holds, if any: they get its focus, and its own controller stays off.
@export var nested_loop: GameLoop
## The loop this one is played inside; null when no loop holds it, as in `Game`.
var parent_loop: Loop
## Whether this loop may take input: the GameLoop or the `Game` that plays it sets it.
var has_focus: bool = false
```

```gdscript
class_name GameLoop
## The loop that holds this one; null for the main loop.
var parent_loop: Loop
## Whether the loop being played may take input: a loop that holds this sets it from its own focus.
var has_focus: bool = true
## A loop ended with an outcome that leads nowhere.
signal finished(outcome: StringName, data: Dictionary)
```

- **Only the innermost loop answers the player.** A loop that holds loops takes no input of its own: what it needs to ask the player is one more loop inside it.
- **Down.** The outer loop starts the inner ones with data, and passes its focus on.
- **Up.** An inner loop still ends with an outcome, and `finished` tells the outer loop how the last one ended. `parent_loop` is for reading: an inner loop never tells its parent what to do.

#### ARC-26 · Rules, constraints and level game mode · *New*

```gdscript
@abstract class_name GameRule extends RefCounted            # HoleOutRule
@abstract func is_satisfied(state: LevelGameState) -> bool

@abstract class_name GameConstraint extends RefCounted      # ShotLimit, TimeLimit
@abstract func is_broken(state: LevelGameState) -> bool
@abstract func is_close(state: LevelGameState) -> bool      # the last shot, the last 8 seconds
@abstract func icon() -> Texture2D
@abstract func text(state: LevelGameState) -> String        # what a player reads: 2/5, 0:12
@abstract func longest_text() -> String                     # the room it needs
func is_running_out(state: LevelGameState) -> bool          # close, and closer by itself: a time

class_name LevelGameMode extends RefCounted
var title: String
var description: String
var rules: Array[GameRule]                                  # holing out, unless told otherwise
var constraints: Array[GameConstraint]
func is_completed_by(state: LevelGameState) -> bool
func broken_constraints(state: LevelGameState) -> Array[GameConstraint]
```

`LevelGameLoop` is started with a level game mode; a hole started without one is played to hole out. On every physics step it asks the mode whether the level is completed, and then which constraints are broken, so holing out with the last shot allowed completes the level. What a broken constraint means is decided in the loop alone. How a constraint reads, its icon and when it is close are its own word, so the HUD and the introduction of a level (RULE-07) show any kind of constraint without knowing which it is: a new kind brings its class and nothing else. How it is drawn, such as the time its colour takes, is in the HUD's config. It ends with `COMPLETED` or `FAILED` and a `LevelResult` (in place of `HOLED`). Rules and constraints are written in files by kind and values: `{ "kind": "shot_limit", "shots": 5 }`.

What a `LevelResult` holds is in ARC-41.

#### ARC-27 · Level · *New*

```gdscript
class_name Level extends RefCounted
static var store := LevelStore.new()        # a TextStore, as HoleData's
var id: StringName
var name: String
var hole: StringName                        # the id of the hole file it plays
var difficulty: int                         # 1 to 5
var par: int                                # shots of a good play (LVL-10)
var target_seconds: float                   # time of a good play
var mode: LevelGameMode
var biome: StringName                       # empty: the hole's own
var environment: LevelEnvironmentConfig     # sun, wind, later weather; null: the usual one
var soundscape: StringName                  # empty: the biome's
var is_locked: bool                         # until completed in the Journey
```

`LevelEnvironmentConfig` exists already, with one small config for each part, and `LevelEnvironment` applies each part to the scene. A level brings its own config, so a new part, such as weather, is a new config in it and a node that applies it: neither the level nor its file format is written again. In the file each part is an optional section under `environment`, with its settings by name, as in a biome file.

#### ARC-28 · Course · *New*

```gdscript
class_name CourseLevel extends RefCounted
var id: StringName
var level: StringName                       # the id of the level it plays
var ways_in: Array[CourseTransition]        # none for the first

class_name CourseTransition extends RefCounted            # one way into a course level
var from: StringName                        # the course level before
var conditions: Array[CourseLevelTransitionCondition]     # all must hold; none: completed
func is_open_after(result: LevelResult) -> bool

class_name CourseLevelTransitionCondition extends RefCounted
func holds_for(result: LevelResult) -> bool
# FailedTransitionCondition, ShotsAtMostTransitionCondition, TimeAtMostTransitionCondition

class_name Course extends RefCounted
static var store := CourseStore.new()
var name: String
var levels: Array[CourseLevel]              # in the order the file lists them
func first() -> CourseLevel
func next_after(played: CourseLevel, result: LevelResult) -> CourseLevel   # itself: retry; null: the end
func levels_before(course_level: CourseLevel) -> Array[CourseLevel]
func levels_after(course_level: CourseLevel) -> Array[CourseLevel]
```

A course file is refused whole when a field is wrong: a course level listed twice, a way from one the course does not have, a kind of condition the game does not know. Whether its ways lead back to an earlier level, or leave a level out of reach, is not checked yet. The course does not know the way a player took, because ways join. Conditions are written by kind and values, as rules are: `{ "kind": "shots_at_most", "shots": 3 }`.

#### ARC-29 · Course loop · *New*

```gdscript
class_name CourseLoop extends Loop
## Plays a course level by level. Started with a course, and the course level to start at.
const FINISHED: StringName = &"finished"
const LEFT: StringName = &"left"            # the player left the level (FLOW-06)
const COURSE: StringName = &"course"              # start data: the course; without it, the same one again
const COURSE_LEVEL: StringName = &"course_level"  # start data: the id to start at; without it, the first
const LEVEL_PROGRESS: StringName = &"level_progress"  # start data: how far that course level was played
signal level_ended(course_level: CourseLevel, result: LevelResult)  # before the next one starts
signal level_progressed(course_level: CourseLevel, progress: LevelProgress)  # the ball lies ready for the next shot
```

Before it is played it shows the level it stands at, without the focus: that is the level behind the menu (ARC-30). The player then plays that same one.

Inside, a `GameLoop` plays the level loop (ARC-25). When a level ends, the course loop asks the course what follows and leads to it (ARC-34). The result of a level shows between two of them (ARC-40). A scorecard fits in the same place later.

A course that cannot go on ends, and the reason goes to the log. One with no first level, or that comes to a level whose file is refused, is finished there: no level is skipped, because the course could not know what result to go on with. Started at a course level it does not have, it starts at the first. The Journey is the level behind the menu, so the game needs its first level to open: the tests check that every course that ships can be played.

#### ARC-30 · Game modes and the main loop · *New*

A game mode is the code that knows which course to hand to the course loop and what to keep when a level ends. It plays nothing itself. The modes share one base, so `Game` tells the one being played what happened, whichever it is.

```gdscript
@abstract class_name GameMode extends RefCounted
func is_played_by(course_loop: CourseLoop) -> bool  # is its course the one in place?
func level_progressed(played: CourseLevel, progress: LevelProgress) -> void
func level_ended(played: CourseLevel, result: LevelResult) -> void
```

The Journey has its course and its progress (ARC-32), and says what the course loop starts with.

```gdscript
class_name Journey extends GameMode
func is_under_way() -> bool
func level() -> Level              # the one reached, or the first when none is under way
func resume() -> Dictionary        # to go on from where it stands
func reset() -> void               # drops the run; records and what is unlocked stay
func start() -> Dictionary         # reset, then from the first level
```

A level reached that no longer exists, or cannot be read, leaves the journey at its first level, with none under way.

Single Hole plays the level picked as a course of one level, so it fails, starts again and ends as in any course. It keeps the results and no run. It lists every level of the game, those of the Journey first and in its order, then the rest by name.

```gdscript
class_name SingleHole extends GameMode
func listings() -> Array[LevelListing]       # each level, its record, and whether it is new, played or locked
func start(level: StringName) -> Dictionary  # a course of one level
```

ARC-17 has one main loop that plays one loop at a time and frees the one before. `Game` no longer works that way: the level behind the menu is the one that is played, so the menu and the course both exist all the time, and only one of them has the focus.

```
Game (Node)
├── CourseLoop            plays the course; holds the level seen behind the menu
├── MenuLoop              everything on paper (ARC-31)
├── MenuTransition        one clock between the two (ARC-34)
└── SoundscapePlayer      what the place in sight sounds like (ARC-37)
```

```gdscript
_menu.play_requested.connect(_on_play_requested)   # focus to the course, the menu leaves
_course.ended.connect(_on_course_ended)            # focus to the menu, on the page of that mode
```

Neither loop knows the other: each says what happened, and `Game` decides. `GameLoop` stays, with what ARC-25 and ARC-34 add to it: the course loop uses it to go from level to level.

#### ARC-31 · The menu loop · *New*

`MenuLoop` is one loop with the landing page and every mode page, because they are on screen together and move together. Which page is open is a state inside it. It has a `LoopController`, and it never touches the level: it says which level to show or to play.

```gdscript
class_name MenuLoop extends Loop
signal play_requested(drag: DragInputRouter)   # from the landing page: the drag under way is the first shot (ARC-34)
signal journey_requested                     # start the journey, or go on with it
signal new_journey_requested                 # in place of the one under way, once the player confirmed
signal level_requested(level: StringName)    # one of Single Hole
signal level_focused(level: StringName)      # the page is now about this level: have it ready behind
func show_page(page: StringName, is_from_result: bool = false) -> void  # the landing page, or a mode's; from the end of a level, under the page that turns (FRONT-05)
func set_up(journey: Journey, single_hole: SingleHole, level_picture_library: LevelPictureLibrary) -> void  # the pages read them each time they open
```

`NotebookStack` holds the notebooks. Where each one lies and when it moves follows from its place in the stack, so one more notebook needs no moves of its own. `NotebookPage` is what the pages share: how a page opens, closes and leads back. Each mode's page extends it with its own content.

What the paper gives back is built as the ball's (ARC-18, FRONT-08). Each notebook has a `NotebookFeedback`, which follows how fast it slides and how fast its cover turns. `MenuFeedback` answers what happens once: a photo that passes, a sticker pressed.

The paper is drawn in a 3D world of its own, over the level: a transparent `SubViewport` with its camera and its pieces, so neither its light nor its camera touches the hole. The pieces are generic and live in `lib/paper`, and the components made of them in `lib/ui/components/in_game`. The title and the hint of the landing page lie between the level and the paper. How the page opens and how it leaves are animations of the scene, made in the editor, and it comes back the way it left.

What is written on paper is a `PaperPrint`: a picture, drawn once, and again when its words, the language or the window change. `PaperStage.is_away` says that a stage is out of sight, for the menu, the pause (ARC-38) and the result (ARC-40) alike. It then draws nothing and keeps no pictures in memory, neither its own, as large as the screen, nor those of its prints. What changes meanwhile waits. Back in sight, everything is drawn as it then is, before it shows. So it is with what lies under the closed cover of a notebook: it has its pictures from the moment the cover is about to lift until it has closed again.

The components so far are the stickers that work as buttons. `LabelSticker` has a word, with an icon before it, after it or both. `IconSticker` is round, with an icon alone. Every look and colour of both is in one config, `sticker.tres`, and so is that of the stickers stuck flat on the settings page, which are no buttons (FRONT-09).

```gdscript
class_name LabelSticker extends PaperSticker
@export var look: StickerConfig.LabelLook   # LARGE, MEDIUM, SMALL, COMPACT: its shape, letters and relief
@export var tint: StickerConfig.Tint        # YELLOW, GREEN, PINK, WHITE, DARK, BLUE
@export var word: String
@export var leading_icon: Texture2D
@export var trailing_icon: Texture2D
```

#### ARC-32 · Progress stores · *New*

Two kinds of data, each with a store on the storage library and one file per course or level, because they live differently: a new run clears the progress of its course, and the records stay.

```
user://progress/
├── courses/journey.json        CourseProgress: how a run of the course goes
└── levels/tower_stair.json     LevelRecord: what is kept of the level for good
```

```gdscript
class_name CourseProgress extends RefCounted
var results: CourseResult             # the levels that are over (ARC-41)
var current: LevelProgress            # the one being played; null when no run is under way

class_name LevelProgress extends RefCounted
var course_level: StringName
var shots: int
var seconds: float
var ball_position: Vector3            # a place in the hole of the replay
var replay: LevelReplay               # the shots so far (ARC-41); null before the first

class_name LevelRecord extends RefCounted
var best: Array[LevelResult]          # the three best (SAVE-02)
var is_unlocked: bool                 # completed in the Journey (MODE-04)
```

These classes are data (ARC-41). `Progress`, in play, reads and saves both, and asks the course what follows. `Game` holds it and tells it what the course loop says; the loops know nothing about saving. When a level ends, the course says what follows. If nothing does, the run is finished. If a level does, the run stands there, also when that level cannot be read, so a broken file never counts as a finished Journey.

#### ARC-33 · A hole is called a hole · *Changed*

In code `Level` and `LevelData` are the hole today, and `Course` is its baked model. They are renamed, so that `Level` and `Course` mean what the glossary says:

| Today | Becomes | What it is |
|---|---|---|
| `LevelData`, and its store, format, layer and tile | `HoleData`, `HoleStore`, `HoleFormat`, `HoleLayer`, `HoleTile` | the tiles, saved in a file |
| `Course`, `TileCourseBaker` | `HoleBuild`, `TileHoleBuilder` | the model baked from them |
| `Level` | `Hole` | the scene in play: the model, the ball, the camera |

`LevelGameLoop`, its HUD and its state play a level and keep their names. The level editor edits holes; it is renamed when an editor for levels is built.

#### ARC-34 · Transitions between loops · *New*

There are two kinds.

**Between two levels** (FLOW-07) the old one has to leave before the new one arrives. Only one hole can be in the tree at a time, because the sun, the wind and the biome's colours are global to the shaders. The course loop keeps one level loop and changes the level it plays, so a transition moves the level in place and no loop is swapped.

```gdscript
@abstract class_name LevelTransition extends Node
signal arrived
func go(level_loop: LevelGameLoop, change: Callable) -> void   # leave, change, arrive
func stop() -> void                                            # everything in its place at once
@abstract func _leave(tween: Tween) -> void
@abstract func _arrive(tween: Tween) -> void
func _settle() -> void                                         # for a kind that moves the hole
func hurry() -> void                                           # the rest goes by faster

class_name TideTransition extends LevelTransition   # the hole sinks into the fog, the next one rises
class_name FadeTransition extends LevelTransition   # one hole fades into the next, nothing moves
```

- **Leave, change, arrive, focus.** The next level is opened once the old one is out of sight, and the course gives it the focus when it is in place.
- **One picture hides the change.** `LevelSnapshot` holds a picture of the screen over the level, and the transition lets it fade out. The next hole is built behind it, so a short wait is not seen, and two skies blend whatever their shapes.
- **Every change of level is the course's.** A course loop started again over a level in place, as for a new journey or a level of Single Hole, fades from one to the other with the same picture. The next one is there at once, so the player can already play it.
- **A library of transitions.** They live together in `scenes/core/play/level_transitions/`, each with its own times. The order and the clock are the base's: a transition only says how a hole leaves and how the next one arrives, so a new one is one class and one node in the course loop's scene.
- **Then the introduction.** The hole arrives without its ball, and the transition moves the level's `LevelIntroduction` on the same clock: the title, the ball's fall and the HUD (RULE-07). So to stop or to hurry the transition moves all of it. Only the ball's picture falls: the ball itself waits on the tee, so its physics never notice. From the menu the introduction plays its title alone, by itself.
- **A press hurries it.** Nobody has the focus on the way from one level to the next, so the press comes in through a controller of the course loop's own, on only then (ARC-17).
- **The course picks.** The course loop has one transition for every day, `TideTransition`, and a calm one for reduced motion, `FadeTransition`. Either can be swapped in its scene.

**Between the menu and the level** (FLOW-08) both are there, so both move at once. `MenuTransition` belongs to `Game` and has one clock, from the menu to the level and back.

- **The focus goes first.** The level has it as the finger starts to pull, and takes over the drag under way (ARC-11).
- **From where things are.** Every value eases from its present place, so turning round is never a jump.
- **The hole does not move.** The camera slides its picture and the fog's heights shift with it, so the physics never notice. The ball fades into the fog as the course does.
- **Another level** is built behind the open notebook, before its turn: once the Single Hole page has settled on it and its note is out, or as a new journey is confirmed. When Single Hole closes, the journey's level is put back before the notebook leaves.

#### ARC-35 · Ready before it shows · *New*

The first time something is drawn, its shader is compiled, and the game stops for a moment. So before its first picture, `Game` draws everything it holds once, hidden or not, in a frame that never reaches the screen (`ShaderWarmUp`). The player waits a little longer for the game to open, and never in the middle of it.

The pictures of the levels (FRONT-07) are image files, in `resources/core/level_pictures/`. `LevelPictureLibrary`, a `FileLibrary` of images, is given a level and returns its picture; `LevelPictureDrawer` draws the missing ones:

- **The name says what it shows.** It is the level's id and a short fingerprint of all that decides how the level looks: its hole, its biome, and its own sun and wind. When one of them changes, the name does too, and the old picture no longer counts.
- **A missing one is drawn once.** The game draws it, saves it and loads it from then on, and deletes the outdated one. In the project it is saved with the others, to be committed; an exported game saves it on the device. So is, always, a picture that shows a biome of the player's own. Missing ones do not hold up the opening: they are drawn once the game is open, at most one a frame and none while a level is played, and until then the photo is blank paper. What draws them is there only meanwhile.
- **In memory only while it is needed.** The strip of photos has the pictures near its middle, and with the menu out of sight there are none.
- **Small in memory.** They are imported with the high quality compression: ASTC on phones, BPTC on computers.
- **None is forgotten.** A test fails when a level that ships has no picture with its present name.

The fingerprint does not know how the game draws: a new shader, tile or ball, or another usual sun, leaves the names as they are. Then the pictures are made again by hand: delete the files in the folder, run the game, pull the strip of Single Hole slowly past every level, open the project in the editor to import them, and commit them.

#### ARC-36 · Soundscapes · *New*

The library, `lib/soundscape/`, knows nothing of biomes, levels or minigolf.

```gdscript
class_name Soundscape extends EditableConfig
static var store := SoundscapeStore.new()    # a TextStore, as BiomeConfig's
var id: StringName                           # the name of its file
@export var volume: float                    # from 0 to 1, over all its layers
var layers: Array[SoundscapeLayer]           # not a setting: the file lists them by kind

@abstract class_name SoundscapeLayer extends EditableConfig
@export var volume: float                    # from 0 to 1
@abstract func new_player() -> SoundscapeLayerPlayer    # a node that plays this layer
# RecordingLayer: a recording, and how long its end fades into its start
# MusicLayer: an instrument, its chords, how it plays them and how slowly

class_name SoundscapePlayer extends Node
func play(soundscape: Soundscape) -> void    # fades from the one before; the same id goes on; null: silence
var has_music: bool                          # whether the music is heard; it fades in and out
```

A soundscape is a readable file in `resources/core/soundscapes/`. Its layers are written by kind and values, as rules are (ARC-26). `track` and `instrument` are names in the folders of recordings and instruments that the game gives the library:

```json
{
  "version": 1,
  "name": "Moon harbour",
  "volume": 0.45,
  "layers": [
    { "kind": "recording", "track": "sea_in_harbour", "volume": 0.5 },
    { "kind": "music", "instrument": "electric_piano", "volume": 0.18,
      "chords": [[0, 10, 15, 17], [-5, 5, 12, 15]], "seconds_per_chord": 17 }
  ]
}
```

- **Layers are open.** Each layer makes the node that plays it, so a new kind is one class and one kind in the file. The player and the soundscapes that exist do not change.
- **One way to read settings.** `ConfigValues`, which reads and checks a biome's settings, moves to `lib/storage/`, so both formats use it.
- **Notes are recordings.** An instrument is a few short notes and long chord tones, made for the game by a script, with their echo already in them. A pitch in between is the nearest file, played a little faster or slower, so a file can ask for any chord. The music layer picks which to play and when, and the engine only plays files. On the web Godot plays files as samples, which can be neither made nor filtered while the game runs, so no generated or polyphonic streams and no effects on a bus.
- **Recordings overlap.** A recording is not looped by the engine: on the web that clicks where the loop closes. It is started again before it ends, on a second player, and its end fades out while its start fades in.
- **Channels.** Nature, music and the sounds of the game each have an audio bus, and the sounds the game already has move to theirs. How loud each bus is follows the settings (ARC-42).

#### ARC-37 · Who plays the soundscape · *New*

`Game` holds one `SoundscapePlayer`, beside the course and the menu (ARC-30). The hole does not: it leaves the tree between two levels (ARC-34), and the sound would be cut with it. When the level in sight changes, `Game` plays the level's soundscape, or its biome's when it names none. A biome file names its own beside the biome's name: `"soundscape": "moon_harbour"`, `BiomeConfig.soundscape` in code. `Game` lets the music be heard while the level has the focus, and not behind the menu. It also pauses the player while the game is in the background, and goes on when it is back (SND-04).

#### ARC-38 · The pause loop · *New*

```gdscript
class_name PauseLoop extends Loop
## The pause of a level: a sheet of paper in front of it.
const RESUMED: StringName = &"resumed"
const RESTARTED: StringName = &"restarted"
const LEFT: StringName = &"left"
signal play_requested(drag: DragInputRouter)   # before it ends: the drag under way is already a shot
signal presence_changed(presence: float)       # how much of the sheet shows, for the level to slide
```

`LevelGameLoop` holds it for as long as it lives, as `Game` holds the menu, and gives the focus to one of the two (ARC-17). So the time waits by itself, and no press on the sheet reaches the level. `Hole.is_held` holds the ball where it is, with its sounds, and lets it go on with the speed and the spin it had.

- **Leaving.** The level ends with `LevelGameLoop.LEFT`, the course with `CourseLoop.LEFT` and no `level_ended`, and `Game` leads back to the page as at the end of a course (FLOW-08).
- **The records.** `Game` gives the course loop the player's `Progress`, and the course loop starts each level with its record.
- **The paper.** `PauseSheet` stands in a `PaperStage` of its own, drawn and kept in memory only while some of it shows (ARC-31).

#### ARC-39 · From the shot to the score · *New*

```gdscript
class_name ShotRecording extends RefCounted   # what happened in one shot
var points: PackedVector3Array                # where the ball went
var times: PackedFloat32Array                 # when it was there, from the shot on
var bumps: Array[ShotBump]
var flights: Array[ShotFlight]

class_name ShotRecorder extends Node          # listens to a ball
signal shot_recorded(recording: ShotRecording)

class_name ScoreConfig extends EditableConfig   # the numbers of RULE-08
class_name LevelScore extends RefCounted
var parts: Array[ScorePart]                   # one for each dot, in the order of the shot
func total() -> int
```

- **Three steps that do not know each other.** The recorder knows no points, the score knows no screen, and what draws them knows neither the ball nor the rules. The recording can later replay a whole hole.
- **The ball does not change.** It already says when it is shot, hits a wall and comes to rest, and whether it touches the ground. A soft landing sends no signal, so a flight is measured from the ground it touches.
- **Saved.** The shots of a level left half-way are kept with its progress (SAVE-01), as plain numbers. Which one is the best is not saved: the score says it again from the shots.

#### ARC-40 · The result loop · *New*

```gdscript
class_name ResultLoop extends Loop
## The end of a level: its best shot becomes its score, on a notebook in front of the hole.
const NEXT: StringName = &"next"
const RETRY: StringName = &"retry"
const LEFT: StringName = &"left"
signal presence_changed(presence: float)       # how much of the notebook shows, for the level to slide
```

`CourseLoop` holds it, because only a course knows whether a level follows. It works as the pause does (ARC-38): it lives as long as the course loop, has the focus while it runs, and out of sight it draws nothing and keeps no pictures (ARC-31).

- **Kept first.** The course loop sends `level_ended` as the level ends, before the result shows. So closing the game there loses nothing.
- **Played again.** A completed level played again sends `level_replayed` at its end, and no progress while it is played: the journey already stands at the next one.
- **The drawing** is a `Node2D` over the hole and the paper. Each point goes from its place on the hole to its place on the line.
- **The sounds** are a `Feedback` (ARC-18). A new channel plays notes of the game's `Instrument`, several at once.

#### ARC-41 · What was played, as data · *New*

What was played is held by plain classes in `scenes/core/data/`. Play, the menu and later the online modes use them, and they use none of those (ARC-02).

```gdscript
class_name LevelResult extends RefCounted     # how a level ended (RULE-05)
var shots: int
var seconds: float
var is_completed: bool
var score: int                                # 0 when it failed (RULE-08)
var replay: LevelReplay                       # null where it is not kept

class_name LevelReplay extends RefCounted     # where the ball went (RULE-09)
var hole_fingerprint: String                  # the hole it was played on
var shots: Array[ShotRecording]               # in order (ARC-39)

class_name CourseResult extends RefCounted    # how a course went
var course: StringName
var levels: Dictionary[StringName, LevelResult]   # by course level, in the order played
```

- **Two kinds.** A result is final: it does not change once the level is over, and can leave the device. Progress is there to go on from: it changes each time the ball stops, and stays on the device (ARC-32).
- **How they meet.** The level loop holds the replay and adds each shot to it, in every game mode. Progress takes it along each time it is saved, so a level left half-way goes on with it. When the level ends, it goes to the result.
- **Facts only.** No rule of the game is kept here. What a play is worth, which shot is the best and which level follows are worked out in play, and the data is told. A record only puts its results in order (SAVE-02).
- **What it is a result of.** A result does not name its level: what holds it does, as the course and the course level in a `CourseResult`. The fingerprint only tells whether the hole is still the same.
- **Who keeps the replay.** The level that ends gives it, whatever the game mode. The three best of a record and the finished levels of the Journey are saved without it, as nothing shows it there.
- **Not always whole.** A level left half-way in a file from before there were replays has only its best shot. That one shot is its replay so far, so its score loses nothing. A replay with fewer shots than its result counts is not whole, and is not shown.
- **What moves here.** `LevelResult`, `LevelProgress`, `CourseProgress`, `LevelRecord`, `ShotRecording`, `ShotBump` and `ShotFlight`, with the classes that save them. `ShotRecorder` and `Progress` stay in play.

#### ARC-42 · The player's settings · *New*

`Settings` (GDD 1 ARC-02) also answers for what the player chose. `PlayerSettings` is that as plain data, and says when something in it changes. `Settings` reads it from a file of its own, `user://settings/player.json`, the first time it is asked, and saves it each time it changes.

```gdscript
Settings.saved.set_volume(PlayerSettings.Sound.NATURE, 3)   # 0 is off, 5 is full; saved at once
Settings.saved.get_volume(PlayerSettings.Sound.NATURE)
signal volume_changed(sound: PlayerSettings.Sound)          # of PlayerSettings

Settings.saved.language = &"es"                              # empty: as the device says
Settings.language()                                         # the one in use, never empty
signal language_changed                                     # of PlayerSettings
```

`Game` holds one `SoundVolumes`, which sets each bus as loud as the settings say, when the game starts and whenever they change. Nobody else touches the volume of a bus. The steps are even to the ear, not in numbers.

`GameLanguage`, also in `Game`, gives the language to the engine in the same way, and the engine tells every text.

`SettingsPage` is a `NotebookPage` with three `StickerBar`s and a `LanguagePicker`. A bar knows nothing of sound: it has a value, and says when the player changes it.

Each language has its file of texts in `resources/core/translations/`, with everything the player reads. What only the level editor shows is in English alone, and the engine falls back to it. A word on a sticker, a label or a title is a `FittedLabel`: too long for its room, its letters get closer together, and then smaller.

## A · Glossary

Added to GDD 2's glossary, or changed in it.

| Term | Meaning |
|---|---|
| **Hole** | One layout from tee to cup, as the level editor saves it. |
| **Level** | A hole made playable: with a name, how hard it is, a level game mode, a biome, an environment and a soundscape (LVL-06). *Changed: it was another word for the hole.* |
| **Biome** | The place around a hole: its colours, its sky, its fog and what it sounds like (SND-02). *Changed: it was only a look.* |
| **Environment** | What the air and the light are like in a level: its sun, its wind, later its weather (LVL-08). |
| **Game rule** | One condition a level must meet to be completed. Satisfied or not (RULE-01). |
| **Game constraint** | One limit a level is played under, such as a shot limit (RULE-03). |
| **Level game mode** | A title, a description, rules and constraints: what a level is played as (RULE-06). |
| **Result** | How a level ended: shots, time, completed or failed, its score, and its replay (RULE-05). |
| **Score** | What a completed level was worth: shots, time, and the bumps and air of its best shot (RULE-08). |
| **Best shot** | The shot of a play whose bumps and air are worth the most (RULE-08). |
| **Replay** | Where the ball went in every shot of a play, to see it again (RULE-09). |
| **Par** | The shots a good play of a level takes (LVL-10). |
| **Course** | Levels, and the ways from one to the next, which can split and join (CRS-01). *Changed: it was "a set of holes played in order".* |
| **Course level** | One place in a course: a level, and the ways that lead to it. |
| **Way** | How one course level follows another, and on what conditions (CRS-02). In code, a `CourseTransition`. |
| **Transition condition** | What the result of a course level must be for another one to follow it (CRS-02). |
| **Course loop** | The loop that plays a course, level by level. |
| **Scorecard** | The results of a course being played, by level and by player (CRS-05). |
| **Game mode** | A way to play: Journey, Single Hole, Tournament (MODE-01). |
| **Journey** | The game's own course, played from its first level to its end (MODE-02). |
| **Menu** | Everything on paper in front of the level: the landing page and the notebooks (ARC-31). |
| **Landing page** | The first screen: the title, the level to play and the notebooks (FRONT-01). |
| **Notebook** | A game mode in the menu. Opened, it shows its mode page. |
| **Mode page** | The page of one game mode (FRONT-02). |
| **Level picture** | An image of the hole of a level as the player first sees it, shown where the level is offered (FRONT-07). |
| **Transition** | The short animation from one level to the next, or between the menu and a level (ARC-34). |
| **Pause** | The level stands still, with a sheet of paper in front of it (FLOW-09). |
| **Progress** | Where a run of a course stands, kept on the device to go on from there (SAVE-01). |
| **Record** | What the game keeps about a level: played, and its three best results (SAVE-02). |
| **Soundscape** | What a place sounds like: its sounds of nature and its quiet music, in layers (SND-01). |
