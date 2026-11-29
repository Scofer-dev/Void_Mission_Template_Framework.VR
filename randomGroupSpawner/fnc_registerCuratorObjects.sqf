// Keep the Zeus-spawned AI local to its creator. Only the server can grant editability.
params [["_objects", [], [[]]]];
if (_objects isEqualTo [] || {isRemoteExecutedJIP}) exitWith {};

if (!isServer) exitWith {
    if (!hasInterface || {isNull (getAssignedCuratorLogic player)}) exitWith {};
    if (isRemoteExecuted && {remoteExecutedOwner != 2}) exitWith {};
    _objects spawn {
        private _ids = _this apply {netId _x};
        private _deadline = diag_tickTime + 5;
        while {_ids findIf {_x in ["", "0:0"]} >= 0 && {diag_tickTime < _deadline}} do {
            sleep 0.1;
            _ids = (_this select {!isNull _x}) apply {netId _x};
        };
        _ids = _ids - ["", "0:0"];
        if (_ids isNotEqualTo []) then {[_ids] remoteExec ["RGS_fnc_registerCuratorObjects", 2]};
    };
};

if (isRemoteExecuted && {remoteExecutedOwner != 2}) then {
    private _sender = remoteExecutedOwner;
    private _curatorIndex = allCurators findIf {
        private _unit = getAssignedCuratorUnit _x;
        !isNull _unit && {isPlayer _unit} && {owner _unit == _sender}
    };
    if (_sender <= 2 || {_curatorIndex < 0} || {!canSuspend} ||
        {_objects findIf {!(_x isEqualType "")} >= 0}) exitWith {_objects = []};

    // Network IDs survive an ownership transfer and can arrive before the objects.
    private _ids = _objects;
    private _deadline = diag_tickTime + 5;
    _objects = _ids apply {objectFromNetId _x};
    while {_objects findIf {isNull _x} >= 0 && {diag_tickTime < _deadline}} do {
        sleep 0.1;
        _objects = _ids apply {objectFromNetId _x};
    };
    private _origin = format ["%1:", _sender];
    _objects = _objects select {
        !isNull _x && {!isPlayer _x} && {_x isKindOf "AllVehicles"} &&
        {owner _x == _sender || {(netId _x) find _origin == 0}}
    };
};

if (_objects isEqualTo []) exitWith {};
{
    // Crew are explicitly listed, so no unrelated occupants are added on arrival.
    _x addCuratorEditableObjects [_objects, false];
} forEach allCurators;
