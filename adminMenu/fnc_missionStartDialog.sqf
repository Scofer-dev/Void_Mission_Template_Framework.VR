// Let Zeus enter the mission start announcement.
// Author: Scofer

if !(hasInterface) exitWith {};

[
    "Start Mission",
    [
        [
            "EDIT",
            ["Message", "Hint message displayed to all players"],
            ["Mission is Live"]
        ]
    ],
    {
        _this select 0 params ["_hintMessage"];

        [_hintMessage] remoteExec ["VMF_fnc_missionStart", 2];
        [objNull, "Mission live!"] call BIS_fnc_showCuratorFeedbackMessage;
    }
] call zen_dialog_fnc_create
