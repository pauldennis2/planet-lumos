# Lumos: story and art direction

Direction agreed 2026-12-25. Items marked (done) are in the mod.

## The story in one line

Fulgora was running out of everything, so one group of Fulgorans made themselves smaller.

They are the **Minish Fulgorans** (working name; it appears only in the locale files). They were one faction, not
the whole society. What became of the rest is Fulgora's own mystery, and Lumos doesn't answer it.

## What happened (for us; the player is never told all of it)

- Vanilla already asks the question: Fulgora has ruins, vaults, scrap and no natural resources, but no people.
- One faction had an answer the others didn't want. Someone half the size needs less of everything. They built smaller bodies, moved
  into them, and what was left lasted longer. Then they did it again.
- Lumos suited them: no storms, and rock warm enough to run a town, if the town only needs a few watts.
- The "survey probe" at the landing site is not a probe. It is their ship. It looks unmanned because its doors are
  the size of a grain of sand.
- They settled in the microverse, through a crack in the rock. When that ran short they went on, through the hairline crack, and smaller again.
- Nobody knows how far down they got. The lights further in are still on.

This explains rules the mod already has: the dark, the cracks, thermocouples, micro machines on 150 W and nano
machines on 2 W, remote bodies, and why compact machines are learned here.

## How the player finds out

Only through things they see and short descriptions. No dialogue, no quest log, and nobody is ever met.

1. **Orbit.** (done) Planet description: old charts mark lights on the surface; there are none now.
2. **Landing.** (done) The wreck: "The cargo hold is full size. There are no seats, no controls and no cabins."
3. **Microverse.** (done) A row of ordinary lamps and poles still burns, and leads west to a dead settlement. Take the thermocouples
   that feed them and the lamps go out. Also the hull fragments from outside, now the
   size of houses: "There are doors in it."
4. **Nanoverse.** (done) The same buildings, with the lights on.
5. **Endless technology.** (done) "At the back of the last cave there is another opening. You can't fit. Not yet."

Joke worth keeping dry: the factory must shrink.

## Names

Players see "microverse" and "nanoverse". Code and prompts still say crack and hairline crack; that word stays out of
anything shown in the game.

## Tone

Quiet and a little eerie, but warm. The feeling is finding a lit window in a place you thought was empty.
Not horror: nothing hunts you. The science geekery lives in the numbers and the item descriptions.

## Visual rules

- **Motif: a small warm light inside something big, cold and dark.** Every key image should have it.
- **Second motif: a thing that contains a smaller copy of itself.**
- Colors:
  - rock: near-black blue-grey, `#14161C` to `#2E333D`
  - lumite, and the first crack's crystals: cold blue, `#5B8CFF`
  - hairline crack: violet, `#B78CFF`
  - **their light: pale candle gold, `#FFE2A0`. Used only for them and for liquid light.**
  - lava stays deep orange-red, so it can't be mistaken for their light
- Fulgoran things: rounded, fitted stone and corroded copper with green and pink patina.

## Image prompts

Generate square, as large as offered (1024 px or more), three or four tries each. Judge them shrunk to 64 px:
if the light isn't visible at that size, try again. Generators rarely give real transparency, so the prompts ask
for flat magenta, which is easy to remove. Ask for no shadow and no light spilling onto the background, because
the game adds both.

### 1. Planet icon: "The cracked world" (first choice)

> A single small planet, seen from space, centered and filling most of a square image. The planet is a sphere of
> dark blue-grey volcanic rock, almost black, with rough craters and faint cold-blue mineral veins. One bold, wide,
> jagged crack runs diagonally across the front of the sphere. Deep inside the crack, a tiny second planet, a
> miniature copy of the first, glows with pale candle-gold light that catches the inner walls of the crack. Soft
> cool light from the upper left, the lower right falling into darkness. Painterly, realistic 3D-rendered style of
> an industrial strategy game icon, high contrast, simple readable silhouette. Flat solid magenta background
> (#FF00FF). No stars, no rings, no atmosphere haze, no text, no border, no light spilling onto the background.

### 2. Planet icon: "Lights in the dark" (alternative)

> A single small planet, seen from space, centered and filling most of a square image. The planet is a dark,
> nearly black sphere of volcanic rock with thin cold-blue veins. A network of three or four thick cracks splits
> its surface. Inside the cracks, clusters of tiny warm gold points of light, like the windows of a hidden city at
> night. Soft cool light from the upper left. Painterly, realistic 3D-rendered style of an industrial strategy game
> icon, high contrast. Flat solid magenta background (#FF00FF). No stars, no rings, no text, no border.

### 3. Science pack: "Flask in a flask" (first choice)

> A round-bottomed laboratory flask with a short neck and a metal cap, standing upright, seen from slightly above
> at a three-quarter angle, centered in a square image. The glass is thick, smoky, dark indigo-blue. Suspended in
> the liquid inside is a second, much smaller flask of exactly the same shape, and inside that one is a single
> brilliant point of pale candle-gold light, the brightest thing in the image. The gold light glows softly through
> the dark blue liquid. Painterly, realistic 3D-rendered style of an industrial strategy game item icon, clean
> bold silhouette, strong highlights on the glass, lit from the upper left. Flat solid magenta background
> (#FF00FF). Exactly two flasks. No text, no label, no table, no shadow on the ground.

### 4. Science pack: "Gear in glass" (alternative, more industrial)

> A round-bottomed laboratory flask with a short neck and a metal cap, three-quarter view from slightly above,
> centered in a square image. Dark indigo liquid fills it. In the middle floats a tiny, perfect golden gear, very
> small compared to the flask, glowing pale candle-gold. The curved glass acts as a lens and shows a larger, fainter
> blue ghost of the same gear behind it. Painterly, realistic 3D-rendered industrial strategy game item icon, bold
> silhouette, lit from the upper left. Flat solid magenta background (#FF00FF). No text, no label, no shadow.

### 5. The crack: in the world

> A top-down view, tilted slightly toward the viewer, of a jagged crack in a floor of dark blue-grey volcanic rock.
> The crack is short, wide in the middle and pointed at both ends, running left to right, with deep black depth
> inside. Along its near inner wall, a tiny stone staircase leads down into it, far too small for a person, worn by
> long use. Deep inside, a few tiny lit windows glow pale candle-gold and light the inner walls. A few cold-blue
> crystals grow at the rim. The surrounding rock is a thin irregular ring of broken slabs with rough natural edges,
> so it can be laid over other ground. Realistic 3D-rendered sprite for an isometric industrial strategy game,
> crisp detail, lit from the upper left. Flat solid magenta background (#FF00FF) outside the rock. No people, no
> machines, no text, no light spilling onto the background.

For the **hairline crack**, use the best result as a reference image and add:

> Same style, angle and lighting. The crack is much narrower, barely a slit, with violet crystals instead of blue,
> and only one tiny gold window deep inside.

### 6. The crack: icon

> A small icon of a jagged vertical crack in a slab of near-black volcanic rock, filling a square image. The
> crack is wide enough to read at tiny size. At the bottom of the crack stands one tiny arched doorway, brightly lit
> from within in pale candle-gold, with light rising up the inner walls. Two or three small cold-blue crystals at
> the edge. Bold simple shapes, high contrast, painterly 3D-rendered industrial strategy game icon. Flat solid
> magenta background (#FF00FF) around the slab. No text, no border, no people.

### 7. Microverse exit, working

> The inside end of a mine shaft, seen from slightly above and in front, as a single object: a rough wall of dark
> blue-grey volcanic rock, wider than it is high, with one tall arched stone gateway in the middle. In front of the
> gateway stands an old hoist: a corroded copper frame with green and pink patina, a cable drum, new steel gears, and
> a taut cable running up into the dark above the arch with a small loaded tray hanging from it. Pale candle-gold
> light shines out of the gateway and from one small lamp on the frame. Realistic 3D-rendered sprite for an isometric
> industrial strategy game, crisp detail, lit from the upper left. Flat solid magenta background (#FF00FF). No
> people, no text, no light spilling onto the background.

### 8. Microverse exit, broken

Use the result of prompt 7 as a reference image, so both line up:

> Exactly the same object, angle, size and position. The hoist is broken: the frame leans, the drum has come off and
> lies on the ground, the cable hangs slack and torn, gears are missing. All lights are out and the gateway is dark.

## Sizes the game needs

| Image | Final size | Notes |
|---|---|---|
| Planet, science pack, crack icon | 64 x 64 | |
| Planet on the star map | 512 x 512 | from the same picture |
| Lumos discovery technology | 256 x 256 | from the same picture |
| Crack in the world | 256 x 256 | drawn at half scale, so four tiles wide including its ragged edge |

## Free art from the base game (done)

The wreck, its fragments and all ruins are Space Age's Fulgoran ruin sprites. Prototypes are in
`prototypes/micro.lua`, placement and window lights in `runtime/micro.lua`. Lights are drawn once, when a cave is
created, so they cost nothing per tick. Caves created before this have no ruins.

## Pictures in the game (2026-12-26)

From Gemini, prompts 1, 3, 5 and 6 above. Magenta removed, colors adjusted and all sizes made by script
(`docs/tools/art.ps1`, reads the originals from the Downloads folder and writes to `graphics/`).

- Planet, star map and discovery technology: the cracked world.
- Science pack: the flask in a flask.
- Microverse entrance: the crack with stairs. Doorway icon also used for the crafting tab and Smaller Hands.
- Nanoverse entrance: the same pictures in violet. Still to do: a narrower one of its own.
- Exits: the doorway picture, five tiles wide. The broken one is the same picture with the lights painted out by
  the script. Prompts 7 and 8 are for pictures of their own.
- Still placeholders: plates, ores, parts, catalysts, machines, most technologies, the testing facility.
