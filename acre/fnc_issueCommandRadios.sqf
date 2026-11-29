// Run on the inventory owner after distributing a complete kit. Only add missing
// PRC-148s. A regular Take/Put event never replenishes an already issued kit.
params [["_unit", objNull, [objNull]]];
if (isRemoteExecuted && {remoteExecutedOwner != 2}) exitWith {false};
if (isNull _unit || {!local _unit} || {!alive _unit}) exitWith {false};
if (canSuspend) exitWith {
    private _done = false;
    isNil {_done = [_unit] call VMF_fnc_issueCommandRadios};
    _done
};
_unit setVariable ["VMF_commandIssueCount", -1];
if (isNil "VMF_radioRosterReady") exitWith {false};
private _plan = [group _unit] call VMF_fnc_radioPlan;
private _needed = count ([_unit, _plan] call VMF_fnc_commandRadioChannels);
if (_needed == 0) exitWith {_unit setVariable ["VMF_commandIssueCount", 0]; true};

// Read each worn container directly. Count base radios and converted ACRE IDs.
// Do not count a radio in a vehicle rack or a headset connected to someone else.
private _carried = 0;
{
    if (!isNull _x) then {
        (getItemCargo _x) params ["_classes", "_counts"];
        {
            private _class = toUpper _x;
            if (_class == "ACRE_PRC148" || {_class find "ACRE_PRC148_ID_" == 0}) then {
                _carried = _carried + (_counts select _forEachIndex);
            };
        } forEach _classes;
    };
} forEach [uniformContainer _unit, vestContainer _unit, backpackContainer _unit];
while {_carried < _needed} do {
    if !([_unit, "ACRE_PRC148"] call VMF_fnc_insertRadio) exitWith {};
    _carried = _carried + 1;
};
if (_carried < _needed) exitWith {false};
_unit setVariable ["VMF_commandIssueCount", _needed];
true
