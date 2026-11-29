// Return [loadout, role] from the cache, an exported loadout, or a live template.
// Author: Solskii

params [
    ["_unit", objNull, [objNull]],
    ["_role", "", [""]]
];

if (_role isEqualTo "") then {
    _role = [_unit] call VMF_fnc_invSwapRole;
};

// The cache remains available after template cleanup.
private _cache = missionNamespace getVariable ["VMF_invSwapCache", createHashMap];
private _loadout = +(_cache getOrDefault [_role, []]);

if (count _loadout isEqualTo 10) exitWith {[_loadout, _role]};

private _kits = missionNamespace getVariable ["VMF_invSwapKits", []];
private _index = _kits findIf {(_x select 0) isEqualTo _role};

if (_index >= 0) then {
    private _source = (_kits select _index) select 1;

    if (_source isEqualType []) then {
        _loadout = +_source;
    } else {
        private _template = missionNamespace getVariable [_source, objNull];

        if (!isNull _template && {_template isKindOf "CAManBase"}) then {
            _loadout = getUnitLoadout _template;
        };
    };
};

if (count _loadout isNotEqualTo 10) then {
    _loadout = [];

    ["[VMF invSwap] Missing/invalid kit for %1 (%2); retaining equipment. Check fnc_invSwapConfig.sqf and template units.", name _unit, _role] call BIS_fnc_error;
};

[_loadout, _role]
