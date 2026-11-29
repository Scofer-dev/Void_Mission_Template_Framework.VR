/* ----------------------------------------------------------------------------
Function: VMF_fnc_callEventDialog

Description:
    Opens the dialog for selecting which event to execute for the local player

Execution:
    - Client: Yes
    - Server: No
    - Global: No

Parameters:
    N/A

Example:
    call VMF_fnc_callEventDialog;

Returns:
    Nothing

Author:
    Scofer
---------------------------------------------------------------------------- */
if (!hasInterface) exitWith {};

private _events = missionNamespace getVariable ["VMF_eventSystemArray", []];
if (_events isEqualTo []) exitWith {
    [objNull, "No events have been defined"] call BIS_fnc_showCuratorFeedbackMessage;
};

[
    "Call Event",
    [["COMBO", "Event Name", [
        _events apply {[_x select 0, _x select 4]},
        _events apply {[_x select 0, _x select 1]},
        0
    ]]],
    {
        params ["_values"];
        (_values select 0) params ["_name", "_id"];
        [objNull, format ["Confirmation required to call event '%1'", _name]] call BIS_fnc_showCuratorFeedbackMessage;

        [
            "Confirm Event Call",
            [["CHECKBOX", "Confirmation", false, true]],
            {
                params ["_values", "_args"];
                _args params ["_name", "_id"];
                if !(_values select 0) exitWith {
                    [objNull, format ["Event '%1' did not receive confirmation.", _name]] call BIS_fnc_showCuratorFeedbackMessage;
                };
                [player, _id] remoteExecCall ["VMF_fnc_requestEvent", 2];
            },
            {
                params ["", "_args"];
                [objNull, format ["Event '%1' did not receive confirmation.", _args select 0]] call BIS_fnc_showCuratorFeedbackMessage;
            },
            [_name, _id]
        ] call zen_dialog_fnc_create;
    }
] call zen_dialog_fnc_create;
