# Changelog

## 1.3.1

### Fixed
- Questie's icons lie over the blobs again. Questie's latest update gives every map icon a fixed level of its own (no longer the level of its pin), and the blob layer, placed by the pins' levels, could end up above them. The layer now goes below the lowest icon level, however the icons are placed on the map. `/blob debug` also lists the frame levels of the layer and a few icons.

## 1.3.0

### Changed
- Quests only a party member has (Questie draws the objectives of party members who use Questie too) form blobs of their own, never merged with yours, in one party color in every color mode (the party chat color, can be changed next to the blob colors) and half as strong as your own, on the map, the minimap and the continent maps. Before, they took the colors of your own blobs and merged into them. A quest you have too keeps your own colors, also where Questie adds the objectives a party member still needs.
- Loot colored by drop rate has four bands, with a new orange between yellow and red: green 80% and up, yellow 55-80%, orange 40-55%, red under 40% (before: yellow 30-80%, red under 30%). The orange can be changed like the other colors.
- Questie's white glow behind the icons of a quest pointed at in the quest log or the tracker (new in Questie's December update) no longer shows on a blob: blob and glow together were far too strong. Questie's slightly larger icon for that quest stays.
- Minimap: a capital city and the zone around it count as one in both directions. Standing in Stormwind, the Elwynn Forest objectives outside the gate form blobs too (before, only the other way round).

### Fixed
- Quests started by a dropped item or an object: with the difficulty outline on, Questie's full-size ! covered the marker and the loot bag was gone (Questie draws these quests differently since its November update). The marker now shows the outlined ! with a small loot bag or cogwheel in its corner, as in the settings window.
- Minimap blobs take new colors at once: the mid and poor drop-rate colors, "Color loot by drop rate", and the level colors after a level up.
- "Show quest objectives: Everywhere": icons Questie draws anew no longer hide for a moment.
- Blob shapes no longer drawn are freed after a few minutes instead of staying in memory until logout (with "None" grouping, one per objective).
- "Defaults" in the settings window: an earlier click's timer no longer takes back a later "Sure?".
- The color and grouping pictures (map buttons, quest log tab, settings window) no longer keep an old color gradient after switching to one color.
- Blobs follow Questie's own icon switches within a second (the tracker focus with "hide unfocused objectives", hiding or showing a quest, exploring an area); before, they changed only once you moved or the map changed.
- A Questie icon could turn invisible and unclickable, on the minimap until Questie redrew it, when Questie took back or reused the frame of a blob icon while the mouse moved over the map.
- Opening the map: quest givers, turn-ins and town icons no longer hide for a moment because a quest's details were open the last time.
- Town icons with a patrol route (a wandering vendor, say), hidden for a neighbor zone or a quest in focus, stay hidden when Questie shows its icons again (an area explored, its icons switched on); before, they came back until you moved.
- In a game client that cannot bend textures, the cells along a blob's edge took the blob's base color instead of its kind, level or drop-rate colors.
- Settings window: the blob preview could show at full strength instead of the "Blob strength" setting.
- Questie's "Show on map" (tracker, Journey): the quest's icons standing in a blob show while Questie pulses them, those with a patrol route too. Before, every other icon vanished and the pulsed ones stayed hidden, so nothing could be seen.
- Minimap: icons Questie hides itself (a hidden quest, "only show the focused quest's objectives", its minimap icons switched off) no longer form minimap blobs.

## 1.2.2

### Fixed
- Some blobs (large green ones) had no fill, or a stale one: a piece that once had a color gradient now keeps showing the right color when reused.
- The minimap's blob layer is no longer named like a minimap button, so button collector addons leave it alone.

## 1.2.1

### Changed
- Minimap blobs follow the same switches as the map: neighbor zones, dungeon goals at entrances and the "nearby" settings.
- "Nearby" on the minimap means the same distance as on the map (percent of the zone's width), not of the small minimap.
- Questie's icons always show on the minimap; only the blobs follow the settings.
- Minimap blobs are half as strong as the map's blob strength.

## 1.2.0

### New
- A Blobs for Questie tab beside the quest log, right of the world map: the switches for what the map shows (blob color and grouping, neighbor zones, dungeon goals, objectives and available quests everywhere or nearby, the kinds of available quests) and the addon's on/off switch. A ! tab leads back to the quests. "Map tab" at the bottom of the settings window turns it off.
- New filter "Side errands, donations [60]": hides the quests marked level 60 that open from level 40 or lower, such as cloth donations, work orders and holiday errands.
- A patrolling mob's icon and route also show when your character is near any part of the route.
- `/blob errands [on|off]` for the new filter.

### Changed
- "Everywhere" for Questie icons now means the objectives only: available quests set to "Nearby" stay that way.
- Settings window, Questie icons tab: "Show quest objectives" Everywhere / Nearby, then "Nearby means" (around your character, around the mouse, each with its radius) for objectives and available quests alike, then "Also show on the map" (neighbor zones, dungeon goals at entrances). With both of the nearby switches off, Nearby reads "Nowhere".
- The blob color and grouping choices show the same pictures as the map buttons and the quest log tab; the quest types use the same names and pictures as the quest log tab.
- The quest focus switches have their own section title, "Focus on a quest or objective on the map", and pictures.
- The settings window's on/off switch is gold, like on the quest log tab; "Dungeon and raid" and "Dungeon goals at entrances" show the game's instance sign instead of a key.
- "Outline the ! and ? by difficulty" is on by default for new installs (a saved choice stays; "Defaults" turns it on).
- The quest markers always show on the minimap too; the separate checkbox is gone.
- The bottom of the settings window has three checkboxes in one line: Minimap button, Map button and Map tab. The "Questie options" button is gone (Questie's own settings open from Questie).

## 1.1.1

### Changed
- `/blob debug` shows its report in a window you can copy from.
- Objective icons on blobs no longer have Questie's colored glow behind them: the blob is background enough.

### Fixed
- Patrol routes show when the mouse is near any part of them, not only near the mob's icon.
- Shift + click on an icon: the quest details of a quest from another map no longer close right away, and the map stays where you are looking.
- Shift + click on a quest that is not in your log (a party member's) now says so instead of doing nothing.

## 1.1.0

### New
- **Quest markers:** the ! and ? get an outline in the color of the quest's difficulty (a green ? : turn it in before it goes grey), also on the minimap. Quests new in WoW Classic Forever get a small badge.
- **Neighbouring zones** can be shown like your own zone (blobs and icons) or left empty. New map bar switch and `/blob zones`.
- **Quest details:** a quest ready to turn in takes the map to its ?, and only its icons stay (Shift shows all).
- **Colors:** kill blue, other white, loot green / yellow / red by drop rate. Grouping: None, By color, All together.
- **Map bar:** right-click steps back; buttons have pictures and update their tooltips.

### Changed
- Settings text and layout written again for clarity; the radius sliders can be dragged.

### Fixed
- Icons stuck hidden or without tooltip after Questie redraws; `/blob off` not restoring every icon.
- Thin lines and grey fill in blobs; much less CPU load.
- Minimap blobs now slide smoothly instead of jumping.
- Shift + click on an icon no longer moves the map.

## 1.0

First release.
