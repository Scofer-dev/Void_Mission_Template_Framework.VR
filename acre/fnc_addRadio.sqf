/*
    Issue a radio on the owning client. Existing callers can still restrict it by
    unit class and issue one missing radio of that model per life. Signals passes
    true as the third argument to allow spares, including another of the same model.
*/
if (isRemoteExecuted && {remoteExecutedOwner != 2}) exitWith {};
// Keep the allowance check, inventory grant, and debit together if called from scheduled code.
if (canSuspend) exitWith {isNil {_this call VMF_fnc_addRadio}};
params [["_radioType", "ACRE_PRC343", [""]], ["_unitTypes", [], [[]]], ["_allowSpares", false, [true]]];
if (!hasInterface || {isNull player} || {!alive player} || {!local player} || {playerSide == sideLogic}) exitWith {};
if !(_radioType in ["ACRE_PRC343", "ACRE_PRC148", "ACRE_PRC152", "ACRE_PRC77", "ACRE_PRC117F",
    "ACRE_SEM52SL", "ACRE_SEM70", "ACRE_BF888S"]) exitWith {
    ["Invalid radio classname passed to VMF_fnc_addRadio: %1", _radioType] call BIS_fnc_error;
};
if (_unitTypes isNotEqualTo [] && {!(typeOf player in _unitTypes)}) exitWith {
    systemChat format ["Your slot cannot request a %1.", _radioType];
};
private _issued = player getVariable ["VMF_diaryRadiosIssued", []];
if (!_allowSpares && {_radioType in _issued}) exitWith {systemChat "You already requested this model this life."};
private _key = toUpper _radioType;
if (!_allowSpares && {((items player + assignedItems player) findIf {
    private _class = toUpper _x;
    _class == _key || {_class find (_key + "_ID_") == 0}
}) >= 0}) exitWith {systemChat "You already have this radio."};
if (!isClass (configFile >> "CfgWeapons" >> _radioType)) exitWith {hintSilent "This radio is unavailable."};
private _unit = player;
private _remaining = _unit getVariable ["VMF_diaryRadiosLeft", floor (getMissionConfigValue ["VMF_spareRadioLimit", -1])];
if (_allowSpares && {_remaining == 0}) exitWith {systemChat "No spare radios remaining this life."};
if (isNull uniformContainer _unit && {isNull vestContainer _unit} && {isNull backpackContainer _unit}) exitWith {
    hintSilent "Equip a uniform, vest, or backpack to carry a radio.";
};

if !([_unit, _radioType] call VMF_fnc_insertRadio) exitWith {systemChat "The radio could not be added."};
if (_allowSpares) then {
    if (_remaining > 0) then {
        _unit setVariable ["VMF_diaryRadiosLeft", _remaining - 1, true];
    };
    // Send a single receipt to the requester and the logged-in session admin.
    if (isMultiplayer && {!isServer}) then {
        [_unit, _radioType] remoteExecCall ["VMF_fnc_reportRadioIssue", 2, false];
    } else {
        [_unit, _radioType] call VMF_fnc_reportRadioIssue;
    };
    if (_remaining > 0) then {[] call VMF_fnc_signals};
} else {
    _issued pushBackUnique _radioType;
    _unit setVariable ["VMF_diaryRadiosIssued", _issued];
    systemChat format ["%1 added to inventory.", getText (configFile >> "CfgWeapons" >> _radioType >> "displayName")];
};
