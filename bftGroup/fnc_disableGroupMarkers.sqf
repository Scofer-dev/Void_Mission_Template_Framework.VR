// Remove group markers and their event handlers on this client.
// Example: [] call VMF_fnc_disableGroupMarkers;
// Author: Scofer

if (!hasInterface) exitWith {};

// A quick off/on must stop the old worker before starting a replacement.
isNil {
    VMF_groupBFT_active = false;
    private _worker = missionNamespace getVariable ["VMF_groupBFT_worker", scriptNull];
    if (!scriptDone _worker) then {terminate _worker};
    {
        _x call VMF_groupBFT_removeMarker;
    } forEach (missionNamespace getVariable ["VMF_groupBFT_tracked", []]);
    VMF_groupBFT_tracked = [];
};
