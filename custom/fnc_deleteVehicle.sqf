// Delete the group leader's vehicle and its crew on the vehicle owner.
// Author: Scofer
// Waypoint activation: [this] call VMF_fnc_deleteVehicle;

params [
    ["_groupLeader", objNull, [objNull]]
];
if (isNull _groupLeader) exitWith {};

private _vehicle = vehicle leader _groupLeader;
private _group = group _groupLeader;

{
    deleteVehicle _x;
} forEach crew _vehicle + [_vehicle];

if (count (units _group) == 0) then {
    deleteGroup _group;
};
