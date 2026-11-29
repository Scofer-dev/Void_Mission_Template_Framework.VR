// Eject the local player and open their parachute.
// Author: Scofer

if !(hasInterface) exitWith {};

params [
    ["_parachute", "B_Parachute", [""]]
];

player allowDamage false;

player setVariable ["VMF_backpackData", [backpack player, backpackItems player]];

removeBackpack player;
player addBackpack _parachute;

[player] remoteExec ["unassignVehicle", 0];
moveOut player;

sleep 2;

player action ["OpenParachute"];

waitUntil {sleep 3; isNull objectParent player && isTouchingGround player};

removeBackpack player;

player getVariable ["VMF_backpackData", ["", []]] params [
    ["_backpack", "", [""]],
    ["_backpackItems", [], [[]]]
];

player addBackpack _backpack;
{
    (unitBackpack player) addItemCargoGlobal [_x, 1];
} forEach _backpackItems;

player allowDamage true;
