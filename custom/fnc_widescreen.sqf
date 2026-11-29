// Show cinematic bars on a player client with optional title text and duration in seconds.
// Author: Scofer

if !(hasInterface) exitWith {};

params [
    ["_titleText", "", [""]],
    ["_duration", 8, [-1]]
];

"VMF_widescreen" cutRsc ["VMF_widescreen", "PLAIN", 2, true, true];

private _widescreenDisplay = uiNamespace getVariable ["VMF_widescreen", displayNull];
if (isNull _widescreenDisplay) exitWith {};

private _titleBox = _widescreenDisplay displayCtrl 16120251;

_titleBox ctrlSetFade 1;
_titleBox ctrlCommit 0;

_titleBox ctrlSetText _titleText;

sleep 2;

_titleBox ctrlSetFade 0;
_titleBox ctrlCommit 2;

sleep _duration;

"VMF_widescreen" cutFadeOut 3;
