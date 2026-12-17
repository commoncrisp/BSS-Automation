# BSS-Automation

Install [HiveStart.client.lua](HiveStart.client.lua) as a LocalScript in StarterPlayer > StarterPlayerScripts in your own place. Disable previous demos and press Play. The script starts automatically. Use Stop / close to cancel.

The panel reads available progress before movement. A question mark means a value was unavailable. Existing hive ownership skips the claim.

## Hive setup

- Each hive under Workspace.Honeycombs needs an Owner ObjectValue pointing to its player or empty when free.
- Give each hive a unique HiveId attribute from 1 to 6 or a name ending in its number. Duplicate IDs are skipped.
- Put a ClaimPad part or attachment at the walkable claim point in each hive if your map differs from the old project. Otherwise the script uses the six positions from fuzzy_alt and hive_adjuster.
- The place must already handle ReplicatedStorage.Events.ClaimHive and validate proximity, availability and ownership on the server.

The client walks to the nearest eligible hive. If blocked or taken it can select another. It checks distance and ownership before sending the chosen number and waits up to six seconds for ownership. An unanswered request stops the run. The client never assigns ownership itself.
