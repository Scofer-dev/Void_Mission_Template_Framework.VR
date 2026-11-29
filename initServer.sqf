[missionNamespace getVariable ["invSwapLogic", objNull]] call VMF_fnc_invSwapCapture;

VMF_resync_fnc_zeusRequest = compileFinal preprocessFileLineNumbers "custom\aceResync\zeusRequest.sqf";

execVM "defineRGS.sqf";

[
	"Respawn Wave",	//Event Name
	"Respawns players",	//Event Description
	{[0] remoteExec ["VMF_fnc_missionUpdate",0]},	//Code to execute
	false,	//Single use
	"",	//Exclusive group
	true	//Dispatch from the server
] call VMF_fnc_addEvent;

[
	"Mission Live",	//Event Name
	"Disables Safe Start",	//Event Description
	{[1] remoteExec ["VMF_fnc_missionUpdate",0]},	//Code to execute
	true,	//Single use
	"",	//Exclusive group
	true	//Dispatch from the server
] call VMF_fnc_addEvent;

[
	"Mission Success",	//Event Name
	"Begins mission complete end sequence",	//Event Description
	{[8] remoteExec ["VMF_fnc_missionUpdate",0]},	//Code to execute
	true,	//Single use
	"VMF_missionEnding", // Only the first confirmed ending may run
	true	//Dispatch from the server
] call VMF_fnc_addEvent;

[
	"Mission Failure",	//Event Name
	"Begins mission failure end sequence",	//Event Description
	{[9] remoteExec ["VMF_fnc_missionUpdate",0]},	//Code to execute
	true,	//Single use
	"VMF_missionEnding", // Only the first confirmed ending may run
	true	//Dispatch from the server
] call VMF_fnc_addEvent;


// Stock garage: register one action on the sign and use its designated pad.
// For free placement, replace _pad with objNull in the vehicleSpawner call.
private _garage = missionNamespace getVariable ["vehicleSpawner", objNull];
private _templates = missionNamespace getVariable ["playerVehicles", objNull];
private _pad = missionNamespace getVariable ["spawnArea", objNull];
if (!isNull _garage && {!isNull _templates} && {!isNull _pad}) then {
	[_templates, "playerVehicles"] call VMF_fnc_defineVehicles;
	[_garage, "playerVehicles", _pad] call VMF_fnc_vehicleSpawner;
};

// Optional attach Franta cosmetic
//["76561198008368304"] spawn VMF_fnc_attachFranta;
