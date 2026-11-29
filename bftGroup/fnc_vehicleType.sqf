// Choose the map symbol for a mounted group.
// Example: [vehicle player] call VMF_fnc_vehicleType;
// Author: Scofer

if (!hasInterface) exitWith {};

params [
    ["_vehicle", objNull, [objNull]]
];

if (isNull _vehicle) exitWith {"b_inf"};

private _return = "b_inf";
private _vehicleKinds = [(configFile >> "CfgVehicles" >> typeOf _vehicle), true] call BIS_fnc_returnParents;

switch (true) do {
    case ("APC_Tracked_01_base_F" in _vehicleKinds): {
        _return = "b_mech_inf";
    };
    case ("APC_Tracked_02_base_F" in _vehicleKinds): {
        _return = "b_mech_inf";
    };
    case ("Wheeled_APC_F" in _vehicleKinds): {
        _return = "b_mech_inf";
    };
    case ("Tank" in _vehicleKinds): {
        _return = "b_armor";
    };
    case ("Plane" in _vehicleKinds): {
        _return = "b_plane";
    };
    case ("Helicopter" in _vehicleKinds): {
        _return = "b_air";
    };
    case ("Car" in _vehicleKinds): {
        _return = "b_motor_inf";
    };
    case ("Ship" in _vehicleKinds): {
        _return = "b_naval";
    };
};

_return
