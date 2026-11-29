// Apply a kit on the unit's owner and save its loadout for respawn.
// Author: Solskii

if (isRemoteExecuted && {remoteExecutedOwner isNotEqualTo 2}) exitWith {false};

params [
    ["_unit", objNull, [objNull]],
    ["_loadout", [], [[]]],
    ["_role", "", [""]]
];

if !(!isNull _unit && {local _unit && {alive _unit}}) exitWith {false};

if (count _loadout isNotEqualTo 10) exitWith {
    ["[VMF invSwap] Invalid inventory passed to VMF_fnc_invSwapLocal for role '%1'. Expected a complete getUnitLoadout array.", _role] call BIS_fnc_error;
    false
};

// A captured template may already carry ACRE radio IDs owned by another unit.
if (!isNil "acre_api_fnc_filterUnitLoadout") then {
    _loadout = [_loadout] call acre_api_fnc_filterUnitLoadout;
};
_unit setUnitLoadout [_loadout, true];
[_unit] call VMF_fnc_issueCommandRadios;

// Remove unit-specific radio IDs before saving the respawn loadout.
private _applied = getUnitLoadout _unit;
if (!isNil "acre_api_fnc_filterUnitLoadout") then {
    _applied = [_applied] call acre_api_fnc_filterUnitLoadout;
};

_unit setVariable ["VMF_invSwapLoadout", _applied];
_unit setVariable ["VMF_LoadoutStart", _applied];

// Keep the applied kit separate from the slot role used by the dialog.
if (_role isNotEqualTo "") then {
    _unit setVariable ["VMF_invSwapAppliedRole", _role];
};

true
