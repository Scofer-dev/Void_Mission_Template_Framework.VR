// End safe start on the server and announce the mission start to players.
// Author: Scofer
// Example: ["Mission is live"] call VMF_fnc_missionStart;

params [["_hintMessage", "", [""]]];

if (!isServer) exitWith {};
missionNamespace setVariable ["FDZ_enabled", false, true];

// Announce the transition once, even if the server reapplies the state.
if !(missionNamespace getVariable ["VMF_missionLive", false]) then {
    [_hintMessage] remoteExec ["hint", [0, -2] select isDedicated];
};

missionNamespace setVariable ["VMF_missionLive", true, true];
missionNamespace setVariable ["VMF_safeStartEnabled", false, true];
missionNamespace setVariable ["VMF_safeStartRunning", false, true];
missionNamespace setVariable ["VMF_disableArsenal", true, true];
