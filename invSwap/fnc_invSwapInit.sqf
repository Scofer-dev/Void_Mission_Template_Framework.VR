// Restore swapped kits on respawn and register the Zeus loadout module on each client.
// Author: Solskii

if (!hasInterface) exitWith {};
if (isRemoteExecuted && {remoteExecutedOwner isNotEqualTo 2}) exitWith {};
if (missionNamespace getVariable ["VMF_invSwapInitialized", false]) exitWith {};

// Set the guard before scheduling to prevent duplicate handlers.
missionNamespace setVariable ["VMF_invSwapInitialized", true];

[] spawn {
    // Install after the mission's initial respawn handler.
    waitUntil {
        sleep 0.1;
        !isNull player && {local player && {time > 0}}
    };

    player addEventHandler ["Respawn", {
        params ["_unit", "_oldUnit"];

        private _role = _oldUnit getVariable ["VMF_invSwapRole", ""];
        private _loadout = _oldUnit getVariable ["VMF_invSwapLoadout", []];

        _unit setVariable ["VMF_invSwapRole", _role, true];

        if !(_loadout isEqualTo []) then {
            private _appliedRole = _oldUnit getVariable ["VMF_invSwapAppliedRole", _role];

            [_unit, _loadout, _appliedRole] call VMF_fnc_invSwapLocal;
        };
    }];

    if (isNil "zen_custom_modules_fnc_register") exitWith {};

    [
        "Void Mission Framework", "Swap Player Loadout",
        {
            params ["_position", "_unit"];

            [_unit] call VMF_fnc_invSwapDialog;
        }
    ] call zen_custom_modules_fnc_register;
};
