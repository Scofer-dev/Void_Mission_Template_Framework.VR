// Install the server's action on each interface, including players joining in progress.
if (!hasInterface || {isRemoteExecuted && {remoteExecutedOwner != 2}}) exitWith {};
params ["_terminal", "_pad", "_catalog", "_condition"];
if (isNull _terminal) exitWith {};
private _old = _terminal getVariable ["VMF_garageAction", -1];
if (_old >= 0) then {_terminal removeAction _old};
_terminal setVariable ["VMF_garageCondition", _condition];
private _id = _terminal addAction [
    "Vehicle Spawner",
    {
        params ["_terminal", "_caller", "_actionId", "_args"];
        _args params ["_pad", "_catalog"];
        uiNamespace setVariable ["VMF_spawnVehicle_terminal", _terminal];
        uiNamespace setVariable ["VMF_spawnVehicle_vehicleData", _catalog];
        private _display = findDisplay 46 createDisplay "vmf_vehicleSpawner";
        [_display, _pad, _catalog] call VMF_fnc_initSpawnerDisplay;
    },
    [_pad, _catalog], 1, true, true, "",
    "alive _this && {_this distance _target < 5} && {isNull (uiNamespace getVariable ['VMF_spawnVehicle_display',displayNull])} && {isNull (uiNamespace getVariable ['VMF_spawnVehicle_displayVehicle',objNull])} && {_this call (_target getVariable ['VMF_garageCondition',{false}])}"
];
_terminal setVariable ["VMF_garageAction", _id];
