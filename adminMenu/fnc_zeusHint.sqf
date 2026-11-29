// Show a hint to logic-side players in multiplayer or to the single-player client.
// Author: Scofer
// Example: ["Task Update", "Objective complete", 5] remoteExec ["VMF_fnc_zeusHint", 0];

if !(hasInterface) exitWith {};

params [
    ["_title", "", [""]],
    ["_text", "", [""]],
    ["_duration", 5, [0]]
];

if (playerSide == sideLogic || !isMultiplayer) then {
    if !(isNull (findDisplay 312)) then {
        [_title, _text, _duration] call BIS_fnc_curatorHint;
    } else {
        hintSilent _text;
    };
};
