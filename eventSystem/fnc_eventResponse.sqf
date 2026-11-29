// Only the server can authorize a callback on the requesting Zeus client.
if (!hasInterface || {isRemoteExecutedJIP}) exitWith {};
if (isMultiplayer && {!isRemoteExecuted || {remoteExecutedOwner != 2}}) exitWith {};
params [["_accepted", false, [true]], ["_nameOrMessage", "", [""]], ["_code", {}, [{}]]];
if (!_accepted) exitWith {
    [objNull, _nameOrMessage] call BIS_fnc_showCuratorFeedbackMessage;
};

// Run in a local frame, as with the original ZEN confirmation callback.
[{
    params ["_name", "_eventCode"];
    [] call _eventCode;
    [objNull, format ["Event '%1' called", _name]] call BIS_fnc_showCuratorFeedbackMessage;
}, [_nameOrMessage, _code]] call CBA_fnc_execNextFrame;
