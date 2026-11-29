/* ----------------------------------------------------------------------------
Function: VMF_fnc_removeEvent

Description:
    Removes an existing event from the list of possible events to call

Execution:
    - Client: No
    - Server: Yes
    - Global: No

Parameters:
    0: Event Name (String)

Example:
    ["Event One"] call VMF_fnc_removeEvent;

Returns:
    Nothing

Author:
    Scofer
---------------------------------------------------------------------------- */
if !(call VMF_fnc_eventManagerAllowed) exitWith {};

params [
	["_eventName","",[""]]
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
