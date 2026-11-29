// Register a named Zeus event on the server.
// Author: Scofer
// Example: ["Announcement", "Message all players", {"Stand by" remoteExec ["hint", 0]}] call VMF_fnc_addEvent;

if !(call VMF_fnc_eventManagerAllowed) exitWith {};

// Events in an exclusive group are consumed together. Only the server can register server callbacks.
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
