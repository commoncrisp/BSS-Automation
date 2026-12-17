# BSS-Automation

A single-player Roblox Studio test for the first five bees. The character walks between three temporary pads. The script simulates the economy in memory and never touches saved player data.

## Try it

1. Open a blank Baseplate in Studio. Use a separate test place because this script moves the character.
2. Add a Script to ServerScriptService. Replace its contents with [FiveBees.server.lua](FiveBees.server.lua).
3. Press Play and leave the movement controls alone. Watch the status panel. Gold is the hive, green is the field and blue is the shop.
4. Look for **PASS** with 5 bees and 542 honey. Stop and press Play to reset. If a check fails, the panel displays the error.

## What the test covers

Eight assertions check claim, hatch, missing price, gather, full bag, enough pollen to afford an egg, exact purchase price and stopping at five. The demo then uses Roblox pathfinding and checks arrival before each simulated interaction.

The fixture starts with one free egg. Three accelerated 5,000-pollen trips convert to 15,000 honey. Four purchases cost 1,000 + 2,500 + 4,250 + 6,708 = 14,458 honey. The 5,000 capacity and instant gathering are test shortcuts.

## Next integration step

Keep the decision function separate from the game. In your own Studio project, map the state fields to your existing player profile and replace the temporary pads with your own interaction points. Confirm that ownership, bag totals and egg counts change after each successful action before moving on. Real quests, inventory reads and game-specific interactions are still pending.

