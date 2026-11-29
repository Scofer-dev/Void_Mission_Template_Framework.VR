// Reserve by registration ID before dispatching to the registered execution target.
if (!isServer || {isRemoteExecutedJIP}) exitWith {};
params [["_curator", objNull, [objNull]], ["_id", -1, [0]]];
if (isNull _curator || {!isPlayer _curator} || {isNull (getAssignedCuratorLogic _curator)}) exitWith {};
private _owner = owner _curator;
if (isMultiplayer && {!isRemoteExecuted || {remoteExecutedOwner != _owner} || {_owner < 2}}) exitWith {};

private _reply = [false, "This event is no longer available."];
private _serverCode = {};
isNil {
    private _events = localNamespace getVariable ["VMF_registeredEvents", []];
    private _index = _events findIf {(_x select 4) == _id};
    if (_index < 0) exitWith {};
    (_events select _index) params ["_name", "", "_code", "_singleUse", "", "_exclusiveGroup", "_runOnServer"];
    if (_runOnServer) then {
        _serverCode = _code;
        _reply = [true, _name];
    } else {
        _reply = [true, _name, _code];
    };

    if (_singleUse || {_exclusiveGroup != ""}) then {
        if (_exclusiveGroup == "") then {
            _events deleteAt _index;
        } else {
            _events = _events select {(_x select 5) != _exclusiveGroup};
        };
        localNamespace setVariable ["VMF_registeredEvents", _events];
        missionNamespace setVariable ["VMF_eventSystemArray", +_events, true];
    };
};
// Stock actions must still take effect if the curator disconnects before the receipt arrives.
[] call _serverCode;
if (isMultiplayer) then {
    _reply remoteExecCall ["VMF_fnc_eventResponse", _owner];
} else {
    _reply call VMF_fnc_eventResponse;
};
