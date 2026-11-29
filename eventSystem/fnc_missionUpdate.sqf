// Handle respawn waves, mission start, and mission endings.

params ["_messageType"];

if (playerSide == sideLogic) then {
    ["Event Activated", format ["Event: %1", _messageType], 5] remoteExec ["VMF_fnc_zeusHint", [0, -2] select isDedicated];
};

switch (_messageType) do {
    case 0: { // Respawn wave
        if (hasInterface) then {
            [] spawn {
                setPlayerRespawnTime 0;
                uiSleep 5;
                setPlayerRespawnTime 999999;
            };
        };
    };
    case 1: { // Mission live
        if (hasInterface) then {
            [] spawn {
                hint "Mission live in 5 seconds...";
                uiSleep 5;
                hint "Mission is live!";
            };
        };

        if (isServer) then {
            [] spawn {
                uiSleep 5;
                ["Mission is Live"] call VMF_fnc_missionStart;
            };
        };
    };
    case 8;
    case 9: {
        if (!isServer) exitWith {};
        isNil {
            if (localNamespace getVariable ["VMF_endingStarted", false]) exitWith {};
            localNamespace setVariable ["VMF_endingStarted", true];

            private _isVictory = _messageType == 8;
            // A trigger may call missionUpdate directly, bypassing the Zeus event reservation.
            private _otherEvent = ["Mission Success", "Mission Failure"] select _isVictory;
            private _events = localNamespace getVariable ["VMF_registeredEvents", []];
            if (_events findIf {(_x select 0) == _otherEvent} >= 0) then {
                [_otherEvent] call VMF_fnc_removeEvent;
            };
            private _ending = ["Defeat", "Victory"] select _isVictory;
            [_ending, _isVictory, true, false] remoteExec ["BIS_fnc_endMission", 0, true];
        };
    };
};
