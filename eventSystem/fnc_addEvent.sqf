/* ----------------------------------------------------------------------------
Function: VMF_fnc_addEvent

Description:
    Adds a new event to the list of possible events to call

Execution:
    - Client: No
    - Server: Yes
    - Global: No

Parameters:
    0: Event Name (String)
	1: Event Tooltip (String)
	2: Event Code (Code)
	3: Single Use Event (Bool)
	4: Exclusive Group (String, optional). Confirming any event in this group removes all of them.
	5: Run callback on server (Bool, default false). Only server-originated registrations may opt in.

Example:
    [
		"Event One",
		"The first event to call",
		{["First Event Called"] remoteExec ["hint",0]},
		true
	] call VMF_fnc_addEvent;

Returns:
    Nothing

Author:
    Scofer
---------------------------------------------------------------------------- */
if !(call VMF_fnc_eventManagerAllowed) exitWith {};

params [
    ["_eventName", "", [""]],
    ["_eventTooltip", "", [""]],
    ["_eventCode", {}, [{}]],
    ["_singleUse", true, [true]],
    ["_exclusiveGroup", "", [""]],
    ["_runOnServer", false, [true]]
];

if (_runOnServer && {isRemoteExecuted && {remoteExecutedOwner != 2}}) exitWith {};
if (_eventName == "") exitWith {
    ["No event name given to VMF_fnc_addEvent"] call BIS_fnc_error;
};
if (_eventCode isEqualTo {}) exitWith {
    ["No event code given to VMF_fnc_addEvent: %1", _eventName] call BIS_fnc_error;
};

// Keep the registry server-local. The public copy is used to populate the menu.
isNil {
    private _events = localNamespace getVariable ["VMF_registeredEvents", []];
    if (_events findIf {(_x select 0) == _eventName} >= 0) exitWith {
        ["Duplicate event name given to VMF_fnc_addEvent: %1", _eventName] call BIS_fnc_error;
    };

    private _id = localNamespace getVariable ["VMF_nextEventId", 0];
    localNamespace setVariable ["VMF_nextEventId", _id + 1];
    _events pushBack [_eventName, _eventTooltip, _eventCode, _singleUse, _id, _exclusiveGroup, _runOnServer];
    localNamespace setVariable ["VMF_registeredEvents", _events];
    missionNamespace setVariable ["VMF_eventSystemArray", +_events, true];

    if !(localNamespace getVariable ["VMF_eventModuleRegistered", false]) then {
        localNamespace setVariable ["VMF_eventModuleRegistered", true];
        [
            "Void Mission Framework",
            "Call Custom Event",
            {call VMF_fnc_callEventDialog}
        ] remoteExec ["zen_custom_modules_fnc_register", [0, -2] select isDedicated, "VMF_callCustomEventModule"];
    };
};
