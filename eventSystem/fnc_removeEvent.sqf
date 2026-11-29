// Remove a named Zeus event on the server.
// Author: Scofer
// Example: ["Announcement"] call VMF_fnc_removeEvent;

if !(call VMF_fnc_eventManagerAllowed) exitWith {};

params [
    ["_eventName", "", [""]]
];

if (_eventName == "") exitWith {
    ["No event name given to VMF_fnc_removeEvent"] call BIS_fnc_error;
};

isNil {
    private _events = localNamespace getVariable ["VMF_registeredEvents", []];
    private _index = _events findIf {(_x select 0) == _eventName};
    if (_index < 0) exitWith {
        ["Invalid event name given to VMF_fnc_removeEvent: %1", _eventName] call BIS_fnc_error;
    };

    _events deleteAt _index;
    localNamespace setVariable ["VMF_registeredEvents", _events];
    missionNamespace setVariable ["VMF_eventSystemArray", +_events, true];
};
