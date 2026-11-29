# FORWARD DEPLOYMENT ZONES

During Safe Start, a living, conscious group leader selects **FDZ** from the action menu and clicks inside a permitted zone. Closing the map cancels the selection. The server checks the group's destination and the space needed by its formation. An invalid click gives the leader a local explanation.

Infantry deploy on dry ground. Occupied ground vehicles and boats move once per vehicle, with their crews seated. Boats need sufficient water depth. Aircraft, towed vehicles, and vehicles carrying other vehicles cannot deploy. If a vehicle carries people from multiple sides, every side aboard must be permitted at the destination. A confirmed or incomplete deployment starts a five-second cooldown by default.

Either **Mission Start** or **Mission Live** closes deployment. An open FDZ map selection is canceled, the action disappears, and joining players have no deployment action after the mission goes live.

## EDEN SETUP

The VR template includes three visible area markers. Each has an 80 m radius. Move or resize them in Eden for your scenario.

| Playable side | Eden marker name | Center (X, Y), meters |
| --- | --- | --- |
| BLUFOR | `fdz_zone_west` | 4220, 4100 |
| OPFOR | `fdz_zone_east` | 4700, 4100 |
| Independent | `fdz_zone_independent` | 4460, 4360 |

Edit `fdz_config.sqf` to assign additional rectangle or ellipse markers, or named triggers, to a side in `FDZ_allowedAreasBySide`. Marker color is cosmetic. The configured name controls access. A trigger uses its horizontal dimensions and does not draw an area on the map. A side with no valid area has no FDZ action. Use `FDZ_allowedAreas` for zones shared by every side. Set `FDZ_systemEnabled = false` and restart the mission to disable FDZ.

## MULTIPLAYER REMOTE EXECUTION

The template uses the game or mod pack’s existing remote execution policy. With the standard Arma settings, FDZ works without a mission-level `CfgRemoteExec` block. If your mission already uses a `mode = 1` function whitelist, put the following inside its existing `CfgRemoteExec` → `Functions` class. If your mod pack maintains the whitelist, copy all declarations from this file into that policy.

```cpp
#include "custom\fdz\fdz_remoteExec.hpp"
```

During Safe Start, each player client and headless client registers when it joins. It retries every two seconds until the server acknowledges registration. The current include lists `FDZ_fnc_confirmReady` as the client-side reply.

## INTEGRATION FILES

| Mission path | Change |
| --- | --- |
| `custom/fdz/fdz.sqf` | Added the leader action, map selection, server placement checks, and movement on the machine that owns each unit or vehicle. |
| `custom/fdz/fdz_config.sqf` | Added the master switch, permitted zones, spacing, water depth, slope, cooldown, and confirmation settings. |
| `custom/fdz/fdz_remoteExec.hpp` | Lists the FDZ multiplayer functions and their allowed targets. |
| `custom/fdz/README.md` | Added mission maker instructions and the file inventory. |
| `init.sqf` | Loads FDZ settings and starts FDZ on the server, player clients, and headless clients. |
| `description.ext` | Uses the game or mod pack’s remote execution policy. Loads the subtitles header with its repository filename. |
| `adminMenu/fnc_missionStart.sqf` | Closes FDZ on the server and broadcasts the closure. |
| `mission.sqm` | Adds the three Eden examples. |
