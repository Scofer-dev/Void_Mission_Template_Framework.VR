// Return the map color for a unit's assigned fireteam.
// Example: [player] call VMF_fnc_markerColour;
// Author: Scofer

if (!hasInterface) exitWith {};

params [
    ["_unit", objNull, [objNull]]
];

if (isNull _unit) exitWith {};

private _team = assignedTeam _unit;
private _markerColour = "";

switch (_team) do {
    case "MAIN": {
        _markerColour = "ColorWhite";
    };
    case "RED": {
        _markerColour = "ColorRed";
    };
    case "GREEN": {
        _markerColour = "ColorGreen";
    };
    case "BLUE": {
        _markerColour = "ColorBlue";
    };
    case "YELLOW": {
        _markerColour = "ColorYellow";
    };
};

_markerColour
