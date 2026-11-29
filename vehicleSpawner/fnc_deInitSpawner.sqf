// Clear the menu selection and release preview controls when free placement ends.

if !(hasInterface) exitWith {};

params [
    ["_exitCode", -1, [-1]]
];

uiNamespace setVariable ["VMF_spawnVehicle_lbLastSel", nil];

// Exit code 3 ends an active placement preview.
if (_exitCode isEqualTo 3) then {
    removeMissionEventHandler ["EachFrame", uiNamespace getVariable ["VMF_spawnVehicle_eachFrameEH", -1]];
    findDisplay 46 displayRemoveEventHandler ["KeyDown", uiNamespace getVariable ["VMF_spawnVehicle_keyDownEH", -1]];
    findDisplay 46 displayRemoveEventHandler ["KeyUp", uiNamespace getVariable ["VMF_spawnVehicle_keyUpEH", -1]];

    [player, "DefaultAction", uiNamespace getVariable ["VMF_spawnVehicle_fireActionEH", -1]] call ace_common_fnc_removeActionEventHandler;

    deleteVehicle (uiNamespace getVariable ["VMF_spawnVehicle_displayVehicle", objNull]);

    ctrlDelete (uiNamespace getVariable ["VMF_spawnVehicle_notice", controlNull]);
    uiNamespace setVariable ["VMF_spawnVehicle_displayVehicle", objNull];
    uiNamespace setVariable ["VMF_spawnVehicle_canSpawn", false];

    uiNamespace setVariable ["VMF_spawnVehicle_keyQ", nil];
    uiNamespace setVariable ["VMF_spawnVehicle_keyE", nil];
    uiNamespace setVariable ["VMF_spawnVehicle_keyShift", nil];
};
