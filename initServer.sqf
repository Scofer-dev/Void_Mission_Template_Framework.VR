[missionNamespace getVariable ["invSwapLogic", objNull]] call VMF_fnc_invSwapCapture;

VMF_resync_fnc_zeusRequest = compileFinal preprocessFileLineNumbers "custom\aceResync\zeusRequest.sqf";

execVM "defineRGS.sqf";

// Zeus events take a name, description, action, single-use flag, exclusive group, and server-execution flag.
[
    "Respawn Wave",
    "Respawns players",
    {[0] remoteExec ["VMF_fnc_missionUpdate", 0]},
    false,
    "",
    true
] call VMF_fnc_addEvent;

[
    "Mission Live",
    "Disables Safe Start",
    {[1] remoteExec ["VMF_fnc_missionUpdate", 0]},
    true,
    "",
    true
] call VMF_fnc_addEvent;

[
    "Mission Success",
    "Begins mission complete end sequence",
    {[8] remoteExec ["VMF_fnc_missionUpdate", 0]},
    true,
    "VMF_missionEnding",
    true
] call VMF_fnc_addEvent;

[
    "Mission Failure",
    "Begins mission failure end sequence",
    {[9] remoteExec ["VMF_fnc_missionUpdate", 0]},
    true,
    "VMF_missionEnding",
    true
] call VMF_fnc_addEvent;

// Pass objNull for the pad to let players choose a spawn location.
private _garage = missionNamespace getVariable ["vehicleSpawner", objNull];
private _templates = missionNamespace getVariable ["playerVehicles", objNull];
private _pad = missionNamespace getVariable ["spawnArea", objNull];
if (!isNull _garage && {!isNull _templates} && {!isNull _pad}) then {
    [_templates, "playerVehicles"] call VMF_fnc_defineVehicles;
    [_garage, "playerVehicles", _pad] call VMF_fnc_vehicleSpawner;
};
