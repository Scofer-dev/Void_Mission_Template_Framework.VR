// Play subtitle rows containing the speaker, text, and seconds from the start.
// Adapted from BIS_fnc_EXP_camp_playSubtitles by Thomas Ryan and Scofer.
// [["ION HQ", "Cleared for takeoff.", 0], ["Knight 1", "Copy.", 2]] spawn VMF_fnc_subtitles;

if !(hasInterface) exitWith {};

private _startTime = time;

private _timeStamp = (_this select 0) select 2;

waitUntil {sleep 0.1; time >= (_startTime + _timeStamp)};

{
    _x params [
        ["_title", "", [""]],
        ["_text", "", [""]],
        ["_timeStamp", 0, [0]]
    ];

    if (_forEachIndex != 0) then {
        waitUntil {sleep 0.1; time >= (_startTime + _timeStamp)};
    };

    [_title, _text] call VMF_fnc_showSubtitle;
} forEach _this;
