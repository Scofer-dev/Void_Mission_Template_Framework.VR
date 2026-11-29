// Remove local fireteam markers.
// Example: [] call VMF_fnc_disableTeamMarkers;
// Author: Scofer

if (!hasInterface) exitWith {};

missionNamespace setVariable ["VMF_teamBFT_active", false];
missionNamespace setVariable ["VMF_teamBFT_activeLoop", false];

{
    private _unit = _x;
    private _marker = _unit getVariable ["VMF_teamBFTMarker", ""];

    if (_marker isNotEqualTo "") then {
        deleteMarkerLocal _marker;
        _unit setVariable ["VMF_teamBFTMarker", ""];
    };
} forEach (units (group player));
