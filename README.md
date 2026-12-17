# BSS-Automation

[HiveStart.client.lua](HiveStart.client.lua) is the only script to install. It runs on the local player in a test place you control. No separate server script or simulated economy is included.

## Run

1. Disable any old FiveBees scripts in the place.
2. Put one LocalScript in StarterPlayer > StarterPlayerScripts and paste in HiveStart.client.lua.
3. Press Play. The script also runs on join outside Studio, so keep it in a dedicated test place. Use **Stop / close** to end the attempt.

## Expected behaviour

The panel reads honey, pollen, capacity, bee count and Basic Eggs from available client data. A question mark means the value is unavailable. The script waits up to 12 seconds for data and stops if no progress values are available.

If you already own a hive it leaves you there. Otherwise it chooses the nearest free hive with an enabled claim prompt, walks toward it, tries once and checks ownership for six seconds. It stops after this step.

## Game integration

The place must already provide player data and a working hive interaction. The reader tries ClientStatCache, player attributes, numeric values and leaderstats. The hive lookup expects Workspace.Honeycombs, an Owner ObjectValue per hive and a ProximityPrompt with Claim in its name or action text. Custom interactions need a matching adapter. The game remains responsible for granting ownership.

## Playtest checklist

- Join with a claimed hive. Expect no movement.
- Join with a free hive. Check the Owner value after the prompt fires.
- Disable the prompt. Expect a diagnostic instead of a successful claim.
- Stop during walking. Check that no claim follows.

Egg purchases, gathering and conversion are outside this first milestone.
