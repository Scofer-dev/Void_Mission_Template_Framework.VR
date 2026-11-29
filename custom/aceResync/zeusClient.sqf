// All player clients can receive a request. Only the module palette depends on ZEN.
VMF_resync_fnc_receiveZeus = {
    if (isMultiplayer && {!(isRemoteExecuted && {remoteExecutedOwner == 2} && {!isRemoteExecutedJIP})}) exitWith {};
    if !(params [["_curator", objNull, [objNull]], ["_unit", objNull, [objNull]]]) exitWith {};
    if (isNull _curator) exitWith {};
    if (isNull _unit || {_unit isNotEqualTo player} || {!local _unit} || {!alive _unit}) exitWith {
        ["VMF_resync_zeusStatus", ["Target", "The selected player character is no longer available."], _curator] call CBA_fnc_targetEvent;
    };
    private _curators = _unit getVariable ["VMF_resync_curators", []];
    _curators pushBackUnique _curator;
    _unit setVariable ["VMF_resync_curators", _curators];
    call VMF_resync_fnc_request;
};

["VMF_resync_zeusStatus", {
    params ["_name", "_status"];
    if (isNull (getAssignedCuratorLogic player)) exitWith {};
    private _message = format ["ACE Resync | %1 | %2", _name, _status];
    systemChat _message;
    if (!isNull (findDisplay 312)) then {
        [objNull, _message] call BIS_fnc_showCuratorFeedbackMessage;
    };
}] call CBA_fnc_addEventHandler;

if (isNil "zen_custom_modules_fnc_register") exitWith {};
["Void Mission Framework", "ACE Resync", {
    params ["_position", "_target"];
    if (isNull _target || {!isPlayer _target} || {!(_target isKindOf "CAManBase")} || {_target isKindOf "HeadlessClient_F"}) exitWith {
        [objNull, "ACE Resync | Place the module directly on a player."] call BIS_fnc_showCuratorFeedbackMessage;
    };
    [objNull, format ["ACE Resync | %1 | Request submitted.", name _target]] call BIS_fnc_showCuratorFeedbackMessage;
    if (isMultiplayer) then {
        [player, _target] remoteExecCall ["VMF_resync_fnc_zeusRequest", 2];
    } else {
        [player, _target] call VMF_resync_fnc_zeusRequest;
    };
}] call zen_custom_modules_fnc_register;
