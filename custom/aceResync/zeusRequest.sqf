// Server entry point. Derive authority from the actual caller and curator assignment.
if (!isServer || {isRemoteExecutedJIP}) exitWith {};
if !(params [["_curator", objNull, [objNull]], ["_target", objNull, [objNull]]]) exitWith {};
if (isNull _curator || {!isPlayer _curator} || {isNull (getAssignedCuratorLogic _curator)}) exitWith {};
private _authorized = if (isMultiplayer) then {
    isRemoteExecuted && {remoteExecutedOwner >= 2} && {owner _curator == remoteExecutedOwner}
} else {
    hasInterface && {_curator isEqualTo player}
};
if (!_authorized) exitWith {};
if (isNull _target || {!isPlayer _target} || {!(_target isKindOf "CAManBase")} || {_target isKindOf "HeadlessClient_F"}) exitWith {
    ["VMF_resync_zeusStatus", ["Target", "Select a connected player character."], _curator] call CBA_fnc_targetEvent;
};

// Let the owner decide whether their character is conscious or even still alive.
if (isMultiplayer) then {
    [_curator, _target] remoteExecCall ["VMF_resync_fnc_receiveZeus", _target];
} else {
    [_curator, _target] call VMF_resync_fnc_receiveZeus;
};
