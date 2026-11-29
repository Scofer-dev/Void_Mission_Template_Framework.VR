// Load once per client from initPlayerLocal.sqf.
if (!hasInterface || {!isNil "VMF_resync_fnc_request"}) exitWith {};
if (isNil "ace_common_fnc_canInteractWith" || {isNil "CBA_fnc_addPauseMenuOption"} || {isNil "CBA_fnc_remoteEvent"}) exitWith {
    diag_log "[VMF ACE Resync] ACE or CBA pause menu/events unavailable.";
};

VMF_resync_fnc_awakeOnFoot = {
    params ["_unit"];
    alive _unit
        && {lifeState _unit in ["HEALTHY", "INJURED"]}
        && {!(_unit getVariable ["ACE_isUnconscious", false])}
        && {isNull (objectParent _unit)}
        && {isNull (attachedTo _unit)}
};

// Accept ordinary standing, kneeling, or prone idle moves, including weapon variants.
VMF_resync_fnc_isIdleMove = {
    params ["_move"];
    _move regexMatch "^amovp(erc|knl|pne)mstp[a-z0-9]+dnon$/i"
};

VMF_resync_fnc_logView = {
    params ["_unit", "_requestTime", "_stage"];
    diag_log format [
        "[VMF ACE Resync] unit=%1 request=%2 stage=%3 posWorld=%4 move=%5 life=%6 aceUncon=%7 physxAwake=%8",
        netId _unit, _requestTime, _stage, getPosWorld _unit, animationState _unit,
        lifeState _unit, _unit getVariable ["ACE_isUnconscious", false], isAwake _unit
    ];
};

["VMF_resync_refreshView", {
    if !(params [["_unit", objNull, [objNull]], ["_move", "", [""]], ["_requestTime", -1, [0]]]) exitWith {};
    if (isNull _unit || {local _unit} || {!isPlayer _unit}) exitWith {};
    if !([_move] call VMF_resync_fnc_isIdleMove) exitWith {};
    if (abs (serverTime - _requestTime) > 6) exitWith {
        [_unit, _requestTime, "observer/expired"] call VMF_resync_fnc_logView;
    };
    if !([_unit] call VMF_resync_fnc_awakeOnFoot) exitWith {
        [_unit, _requestTime, "observer/skipped-state"] call VMF_resync_fnc_logView;
    };
    [_unit, _requestTime, "observer/received"] call VMF_resync_fnc_logView;
    // A frozen ragdoll can report the same move as the owner. Refresh it anyway.
    _unit switchMove [_move, 0, 1, false];
    [{
        params ["_unit", "_requestTime"];
        if (!isNull _unit) then {
            [_unit, _requestTime, "observer/after-1s"] call VMF_resync_fnc_logView;
        };
    }, [_unit, _requestTime], 1] call CBA_fnc_waitAndExecute;
}] call CBA_fnc_addEventHandler;

// Show status on the pause display even when the unconscious screen covers the HUD.
VMF_resync_fnc_notify = {
    params ["_message"];
    systemChat _message;
    disableSerialization;
    private _display = findDisplay 49;
    if (isNull _display) exitWith {};

    private _status = _display getVariable ["VMF_resync_status", controlNull];
    if (isNull _status) then {
        _status = _display ctrlCreate ["RscStructuredText", -1];
        _status ctrlSetBackgroundColor [0, 0, 0, 0.85];
        _display setVariable ["VMF_resync_status", _status];
    };
    private _width = 0.46 * safeZoneW;
    private _xPos = safeZoneX + (safeZoneW - _width) / 2;
    private _yPos = safeZoneY + 0.04 * safeZoneH;
    _status ctrlSetPosition [_xPos, _yPos, _width, 0.1 * safeZoneH];
    _status ctrlCommit 0;
    _status ctrlSetStructuredText (parseText _message);
    _status ctrlSetPositionH ((ctrlTextHeight _status) + 0.012 * safeZoneH);
    _status ctrlCommit 0;
};

// Only the owner tracks which Zeus players requested this particular character.
VMF_resync_fnc_reportToZeus = {
    params ["_unit", "_status", ["_finished", true]];
    private _curators = _unit getVariable ["VMF_resync_curators", []];
    if (_curators isEqualTo []) exitWith {};
    if (_finished) then {_unit setVariable ["VMF_resync_curators", nil]};
    ["VMF_resync_zeusStatus", [name _unit, _status], _curators] call CBA_fnc_targetEvent;
};

// Run immediately on click. Only a pending request schedules a further check.
VMF_resync_fnc_processRequest = {
    if (isRemoteExecuted && {remoteExecutedOwner != 2}) exitWith {};
    params ["_unit", "_deadline", "_firstCheck"];
    if (isNull _unit) exitWith {};
    if (!alive _unit || {_unit isNotEqualTo player} || {!local _unit}) exitWith {
        _unit setVariable ["VMF_resync_pending", nil];
        [_unit, "Canceled. The original character is no longer available."] call VMF_resync_fnc_reportToZeus;
    };

    private _down = (_unit getVariable ["ACE_isUnconscious", false]) || {lifeState _unit == "INCAPACITATED"};
    if (_down) then {
        _deadline = -1;
    } else {
        if (_deadline < 0) then {_deadline = diag_tickTime + 30};
    };

    if (_deadline >= 0 && {diag_tickTime >= _deadline}) exitWith {
        _unit setVariable ["VMF_resync_pending", nil];
        [_unit, "Expired. Try again when stationary on foot."] call VMF_resync_fnc_reportToZeus;
        ["ACE Resync expired. Stop on foot in a normal stance and click again."] call VMF_resync_fnc_notify;
    };

    private _move = animationState _unit;
    if (!_down
        && {[_unit] call VMF_resync_fnc_awakeOnFoot}
        && {isAwake _unit}
        && {isTouchingGround _unit}
        && {vectorMagnitude (velocity _unit) <= 0.35}
        && {[_move] call VMF_resync_fnc_isIdleMove}
        && {[_unit, _unit, []] call ace_common_fnc_canInteractWith}
        && {diag_tickTime >= (missionNamespace getVariable ["VMF_resync_nextUse", 0])}
    ) exitWith {
        _unit setVariable ["VMF_resync_pending", nil];
        missionNamespace setVariable ["VMF_resync_nextUse", diag_tickTime + 10];
        private _requestTime = serverTime;
        [_unit, _requestTime, "owner"] call VMF_resync_fnc_logView;
        // Read position and stance at execution, since the patient may have been carried.
        _unit setPosWorld (getPosWorld _unit);
        _unit switchMove [_move, 0, 1, false];
        ["VMF_resync_refreshView", [_unit, _move, _requestTime]] call CBA_fnc_remoteEvent;
        [_unit, "Sent."] call VMF_resync_fnc_reportToZeus;
        ["ACE Resync | Sent."] call VMF_resync_fnc_notify;
    };

    if (_firstCheck) then {
        private _message = if (_down) then {
            "ACE Resync queued. You can close the menu. It will run after you wake up and stop on foot."
        } else {
            "ACE Resync queued. Stop on firm ground in a normal stance within 30 seconds."
        };
        [_unit, ["Queued until stationary on foot.", "Queued until awake and stationary on foot."] select _down, false] call VMF_resync_fnc_reportToZeus;
        [_message] call VMF_resync_fnc_notify;
    };
    [VMF_resync_fnc_processRequest, [_unit, _deadline, false], 0.5] call CBA_fnc_waitAndExecute;
};

VMF_resync_fnc_request = {
    if (isRemoteExecuted && {remoteExecutedOwner != 2}) exitWith {};
    private _unit = player;
    if (isNull _unit || {!local _unit} || {!alive _unit} || {!(_unit isKindOf "CAManBase")}) exitWith {
        ["ACE Resync requires a living player character."] call VMF_resync_fnc_notify;
    };
    if (_unit getVariable ["VMF_resync_pending", false]) exitWith {
        [_unit, "Already queued.", false] call VMF_resync_fnc_reportToZeus;
        ["ACE Resync is already queued for this character."] call VMF_resync_fnc_notify;
    };
    if (diag_tickTime < (missionNamespace getVariable ["VMF_resync_nextUse", 0])
        && {!(_unit getVariable ["ACE_isUnconscious", false])} && {lifeState _unit != "INCAPACITATED"}
    ) exitWith {
        [_unit, "On cooldown. Try again in a few seconds."] call VMF_resync_fnc_reportToZeus;
        ["ACE Resync | Wait a few seconds before trying again."] call VMF_resync_fnc_notify;
    };
    _unit setVariable ["VMF_resync_pending", true];
    [_unit, -1, true] call VMF_resync_fnc_processRequest;
};

[
    ["ACE Resync", "Refresh how teammates see your character."],
    {with missionNamespace do {call VMF_resync_fnc_request}}
] call CBA_fnc_addPauseMenuOption;

call compile preprocessFileLineNumbers "custom\aceResync\zeusClient.sqf";
