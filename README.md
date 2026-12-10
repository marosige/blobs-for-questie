# Blobs for Questie

An unofficial addon for **Questie** that declutters the map: far quest objectives become soft blobs, while Questie's own icons show near your character and the mouse. Colors by level, objective type or drop rate. It never changes Questie's files; it only decides which of Questie's own icons are shown.

**For WoW Classic Forever only.** Other game versions are not supported.

## Features

- **Blobs instead of far icons:** quest objectives far from you turn into soft blobs that follow their spawn points, so the map stays readable with a full quest log. Walking mobs include their whole patrol route, and coming near any part of it (with your character or the mouse) shows the mob's icon and route.
- **Questie's own icons where it matters:** near your character and around the mouse pointer you see the normal Questie icons, with Questie's own tooltips. Both distances are yours to set, and they are what "Nearby" means for available quests too. You can also show the objectives' icons everywhere.
- **Colors:** blobs can be colored by quest level (like quest titles in the game), by objective (kill blue, other white, loot) or all in one color. Loot is shaded by drop rate like a traffic light (green 80% and up, yellow 55-80%, orange 40-55%, red under 40%), so you see where farming is slow. Quests only a party member has get blobs of their own, fainter and in the party chat color. All colors can be changed.
- **Grouping:** none (every objective its own blob), all together (close objectives share one blob), or by color (one blob per color).
- **Continent and world map:** one blob per zone.
- **Minimap:** optional blobs on the minimap too.
- **Available quests:** show them everywhere or only nearby (the same nearby as for objectives), and leave out quests started by a dropped item, PvP, repeatable and dungeon quests, and "side errands, donations [60]" (marked level 60 but open from level 40 or lower: cloth donations, work orders, holiday errands).
- **Quest markers:** the ! and the turn-in ? get an outline in the color of their difficulty (on by default), like quest titles (a green ? : turn it in before it goes grey). Quests new in WoW Classic Forever get a small badge. Both show on the world map and on the minimap. The markers are the addon's own pictures and sit above Questie's icon, so another addon's tint does not cover them.
- **Also show on the map:** on a zone map, the neighbor zones can be shown like your own zone, as blobs and icons with Questie's town icons, or left empty (by default); a city always shows in its own zone. The dungeon quest icons Questie draws at dungeon entrances can be hidden on every map.
- **Focus on a quest or objective on the map:** point at a Questie icon to see that objective in every blob. Hold Shift to show only it, with no other icons, quest givers, turn-ins or town icons. The same works in the quest log: hold Shift and point at a quest to show only its icons on the map. Opening a quest's details does the same, and Shift then shows everything again; for a quest ready to turn in, the map also goes to the zone of its ?. Shift + click on an icon opens that quest's details (its own switch). All of this can be switched on the Questie icons tab. Blobs always stay.

## Install

Requires WoW Classic Forever and Questie. Copy the `BlobsForQuestie` folder into `World of Warcraft/<version>/Interface/AddOns/` and restart the game.

## Use

- `/blob` (also `/bq`, `/blobs`) lists the commands. `/blob gui` opens the settings, as does the Blobs for Questie entry in Options > AddOns. The minimap button does the same; right-click turns the addon on or off.
- **Quest log tab:** the Blobs for Questie tab beside the quest log (next to the world map) shows right there the switches for what the map shows. From the top: the addon's on/off switch, blob color and grouping, neighbor zones, dungeon goals, quest objectives and available quests everywhere or nearby (with what nearby means: around your character, the mouse, or both), the kinds of available quests, and "All settings" for the rest. The ! tab brings the quests back. "Map tab" at the bottom of the settings window turns the tab off.
- **Map button:** "Map button" at the bottom of the settings window adds a round button under Questie's own button at the top left of the world map, with a small bar next to it. Hover a button to see what it does. The buttons switch the addon, available quests, quests started by a drop, the neighbor zones, the blob color and the grouping. Click the color and grouping buttons for the next mode, right-click for the one before. The arrow next to the first button folds the rest away.
- **Macros:** the same switches work as commands. Add `on` or `off`, or leave it out to flip the setting.
  - `/blob on`, `/blob off`, `/blob toggle`: the addon itself
  - `/blob buttons [on|off]`: the map buttons
  - `/blob avail [on|off]`: all available quests (off: only nearby ones)
  - `/blob drop [on|off]`: quests started by a dropped item
  - `/blob zones [on|off]`: Questie icons of neighbor zones on a zone map
  - `/blob errands [on|off]`: side errands and donations [60] (marked level 60, open from level 40 or lower)
  - `/blob color [one|level|kind]`: how blobs are colored (no word: next)
  - `/blob group [none|all|color]`: how blobs are grouped (no word: next)
  - `/blob debug`: what the addon found (Questie, map libraries, last scan), in a window to copy from. Paste it when reporting a problem.

## Files

`Core` (settings, hiding rules), `Geometry` (blob shapes), `Layer` (drawing, mouse over), `Markers` (the ! and ? markers), `Scan` (what to show, minimap), `Widgets` and `Settings` (settings window), `QuestTab` (the quest log tab), `MapButtons`, `Commands`, `Main` (startup). They share one table, so the load order in the `.toc` matters.

## Notes

- Questie asks at the start which objective style to use. Blobs for Questie works with the Questie and pfQuest styles. With the Blizzard style Questie draws no objectives, so there is nothing to show; the addon tells you in chat. You can change the style later in Questie's icon options.
- Blizzard's own map pins (not drawn by Questie) cannot be hidden by this addon.
- If something looks wrong, `/blob off` brings Questie back to normal at once.
