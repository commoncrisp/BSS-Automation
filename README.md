# BSS-Automation

A client-side test for the first five bees. The character walks between three temporary pads. The script simulates the economy in memory and never touches saved player data.

## Try it

1. Open a blank Baseplate in Studio. Use a separate test place because this script moves the character.
2. Add a LocalScript under StarterPlayer > StarterPlayerScripts. Replace its contents with [FiveBees.client.lua](FiveBees.client.lua).
3. Disable the old server demo if installed. Press Play and leave the movement controls alone. Watch the status panel. Gold is the hive, green is the field and blue is the shop.
4. Look for **PASS** with 5 bees and 542 honey. Use **Stop / close** to dismiss the demo. Restart Play to reset. If a check fails, the panel displays the error.

The LocalScript runs automatically on join, including outside Studio, so use a dedicated test place. Each player sees their own pads and simulated balances. Character movement can be visible to others. The original FiveBees.server.lua is a separate Studio-only option. Run only one version at a time.

## What the test covers

Eight assertions check claim, hatch, missing price, gather, full bag, enough pollen to afford an egg, exact purchase price and stopping at five. The demo then uses Roblox pathfinding and checks arrival before each simulated interaction.

The fixture starts with one free egg. Three accelerated 5,000-pollen trips convert to 15,000 honey. Four purchases cost 1,000 + 2,500 + 4,250 + 6,708 = 14,458 honey. The 5,000 capacity and instant gathering are test shortcuts.

## Next integration step

Keep the decision function separate from the game. In your own Studio project, map the state fields to your existing player profile and replace the temporary pads with your own interaction points. Confirm that ownership, bag totals and egg counts change after each successful action before moving on. Real quests, inventory reads and game-specific interactions are still pending.
