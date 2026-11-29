// Ask a connected player's client to apply a configured kit. The server accepts a unit or quoted Steam UID.
// Author: Solskii
// Example: [playerUnit, "medic"] remoteExecCall ["VMF_fnc_invSwap", 2];

if (!isServer) exitWith {false};

if (isRemoteExecuted && {remoteExecutedOwner isNotEqualTo 2 && {
    (allCurators findIf {
        private _zeus = getAssignedCuratorUnit _x;

        !isNull _zeus && {owner _zeus isEqualTo remoteExecutedOwner}
    }) < 0
}}) exitWith {false};

params [
    ["_target", objNull, [objNull, ""]],
    ["_role", "", [""]]
];

private _unit = _target;

// Resolve a quoted Steam UID to the connected player.
if (_target isEqualType "") then {
    _unit = objNull;

    {
        if (getPlayerUID _x isEqualTo _target && {alive _x}) exitWith {
            _unit = _x;
        };
    } forEach allPlayers;
};

if !(!isNull _unit && {isPlayer _unit && {alive _unit && {_unit isKindOf "CAManBase"}}}) exitWith {
    diag_log "[VMF invSwap] Target must be a connected, living player.";
    false
};

private _resolved = [_unit, _role] call VMF_fnc_invSwapLoadout;
_resolved params ["_loadout", "_resolvedRole"];

if (_loadout isEqualTo []) exitWith {
    if (isRemoteExecuted) then {
        [format ["No configured loadout for role '%1'. Check invSwap configuration and template units.", _resolvedRole]] remoteExecCall ["hint", remoteExecutedOwner];
    };

    false
};

[_unit, _loadout, _resolvedRole] remoteExecCall ["VMF_fnc_invSwapLocal", _unit];

true
