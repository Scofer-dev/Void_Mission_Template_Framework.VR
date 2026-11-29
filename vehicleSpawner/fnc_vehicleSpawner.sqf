// Register one terminal or an array of terminals on the server, after defining the pool.
// [terminal(s), pool, optional pad, action condition, server access condition]
// The fourth argument runs on the client and may use player, uiNamespace, _this, or _target.
// The optional fifth argument runs on the server with _this = caller and _target = terminal.
// It defaults to true, or to the fourth argument when that is a simple boolean.
// Example: [sign, "Vehicles", pad, {leader player == player}, {leader _this == _this}]
//   call VMF_fnc_vehicleSpawner;
if (!isServer || {isRemoteExecuted && {remoteExecutedOwner != 2}}) exitWith {};
params [
    ["_terminals", objNull, [objNull, []]],
    ["_poolName", "Vehicles", [""]],
    ["_pad", objNull, [objNull]],
    ["_condition", true, [true, {}, ""]],
    ["_access", true, [true, {}, ""]]
];

private _poolKey = "VMF_vehiclePool_" + _poolName;
private _pool = localNamespace getVariable [_poolKey, []];
if (_pool isEqualTo []) exitWith {
    ["Define vehicle pool '%1' before registering its terminal.", _poolName] call BIS_fnc_error;
};
if (_terminals isEqualType objNull) then {_terminals = [_terminals]};

if (count _this < 5 && {_condition isEqualType true}) then {_access = _condition};
private _asCode = {
    if (_this isEqualType {}) exitWith {_this};
    compile (if (_this isEqualType "") then {_this} else {str _this})
};
private _conditionCode = _condition call _asCode;
private _accessCode = _access call _asCode;
// Only menu/preview fields leave the server. No mission-authored init callbacks.
private _catalog = _pool apply {
    private _row = +_x;
    _row set [10, []];
    _row
};
private _registry = localNamespace getVariable ["VMF_vehicleTerminals", []];
{
    private _terminal = _x;
    if !(_terminal isEqualType objNull && {!isNull _terminal}) then {continue};
    private _padState = [objNull, 0];
    if (!isNull _pad) then {
        private _index = _registry findIf {(_x select 2) isEqualTo _pad};
        if (_index >= 0) then {_padState = (_registry select _index) select 5};
    };
    private _entry = [_terminal, _poolKey, _pad, !isNull _pad, _accessCode, _padState];
    private _index = _registry findIf {(_x select 0) isEqualTo _terminal};
    if (_index < 0) then {_registry pushBack _entry} else {_registry set [_index, _entry]};
    localNamespace setVariable ["VMF_vehicleTerminals", _registry];
    [_terminal, _pad, _catalog, _conditionCode] remoteExecCall [
        "VMF_fnc_addSpawnerAction", [0, -2] select isDedicated, _terminal
    ];
} forEach _terminals;
