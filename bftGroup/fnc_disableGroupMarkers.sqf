/* ----------------------------------------------------------------------------
Function: VMF_fnc_disableGroupMarkers

Description:
    Disables Group BFT; deleting markers and cleaning up event handlers

Execution:
	- Local: Yes
	- Server: No
	- Global: Yes

Parameters:
   	N/A

Example:
	Disable Group BFT for the local player
	[] call VMF_fnc_disableGroupMarkers;

	Disable Group BFT for all players
	[] remoteExec ["VMF_fnc_disableGroupMarkers",[0,-2] select isDedicated,true];

Returns:
    Nothing

Author:
    Scofer
---------------------------------------------------------------------------- */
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
