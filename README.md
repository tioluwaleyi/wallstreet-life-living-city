# Wallstreet Life — Living City v6

## Run
Extract Wallstreet-Life-Living-City-v6.zip into a fresh folder. Import project.godot in Godot 4.7.2, wait for the art import, then run. The title is Wallstreet Life - Living City v6.

New players choose Male/Female, enter a name, select a jacket colour and choose a college route. Existing players can choose Load v5 save when a saved v5 profile is found in the standard Godot user-data location. The old file is read without being changed; the next save writes a separate v6 profile. This automatic fallback applies when no v6 save exists. Saves relocated elsewhere must first be returned to their normal v5 location.

## The three upgrade areas
### World and interiors
The 2D town retains 30 separate buildings across the city and two campuses. New grass, paving, asphalt and water materials replace the plain ground. Six realistic overhead traffic appearances rotate along the roads. Furnishings have upgraded material detail. Outdoor lighting changes from daylight to evening and night; interiors stay lit. Traffic remains decorative.

### Goals and interaction
Press Q or use the Daily goals button. Three objectives rotate daily from cafe orders, correct lessons, paid shifts, conversations and completed mental-arithmetic rounds. Each objective explains where to go. Complete the activity through its real game interaction, then collect the reward on the goals screen. A goal pays once per game day; claimed rewards and progress survive saves. Sessions crossing midnight are credited on their completion day. Uncollected goals expire when the day changes.

A community goals board stands in the central park. Use E nearby. Clicking a building shows the activities inside, a walking-route button and Enter now when you are close enough to its entrance. The original E entrance action remains.

### Character and wardrobe
Pause > Character & wardrobe lets you change name, Male/Female appearance and jacket colour. The apartment wardrobe opens the same screen. Preview changes, then Apply appearance or Cancel changes. Applying does not reset cash, college progress, time or activities. Choices are Original, Navy, Teal, Burgundy and Charcoal. These recolour the existing jacket, not the whole body or a new garment model. NPCs have matching colour variants, and their conversation pictures use the same palette. There are two base faces/bodies, not unique models for every NPC.

## Controls
WASD / arrows: move. E: interact. Left click building: inspect/walk/enter. Q: daily goals. M: actual town/campus map. J: journal. Esc: pause/settings. F5/F9: save/load during gameplay.

B outdoors opens decorations: tree $8, bench $12, flowerbed $3, path $1. Left click clear grass to place; right click or Esc finishes. Roads, entrances, occupied areas and river are protected. Save to retain placements and collision. Existing building plots are fixed.

## Retained gameplay
The 21 environments retain cafe orders, gym membership/renewal, recruiter interviews and paid student shifts, study and research questions, trading and five-round NPC challenges, chess, draw poker with practice chips and 60-second arithmetic. The starter apartment retains working doors and access to its desk, sink and shower. NPCs are offline game characters.

## Verification and scope
Six source regression suites cover identity, palettes/save-load/import, daily-goal payments and reset boundaries, direct building entry, lighting, all room spawns and marker reachability, apartment movement, NPC interaction, purchases, lesson rewards, game rules and town placement. The rendered wardrobe, goals and world screens were inspected. See docs/VERIFICATION_V6.txt and the separate delivery verification for extracted-ZIP checks.

The game remains a 2D prototype. Some indoor scenes use illustrated rooms with approximate collision/activity areas; town buildings and newer rooms are separate objects. A full construction economy, building relocation, a full career playthrough, unique NPC wardrobes and online multiplayer remain outside this build.

## Art and source
New art was generated with the built-in image tool. Full prompts and saved source/project paths are in docs/ART_GENERATION_V6.json; base character/building records are in ART_GENERATION_V5.json. Runtime artwork lives in art/. The ZIP contains the actual Godot source, integrated art and tests, without the engine executable or import cache.
