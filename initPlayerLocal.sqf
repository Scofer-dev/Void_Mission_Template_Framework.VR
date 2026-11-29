// Filter unique ACRE radio IDs before saving the respawn kit.
private _startingKit = getUnitLoadout player;
if (!isNil "acre_api_fnc_filterUnitLoadout") then {
    _startingKit = [_startingKit] call acre_api_fnc_filterUnitLoadout;
};
player setVariable ["VMF_LoadoutStart", _startingKit];
if (hasInterface) then {[player, _startingKit] execVM "roster.sqf";};

player addEventHandler ["Respawn", {
    params ["_unit", "_oldUnit"];
    if (!isNil {_unit getVariable "VMF_diaryRadiosLeft"}) then {_unit setVariable ["VMF_diaryRadiosLeft", nil, true]};
    if (isNil {_unit getVariable "VMF_commandRadioChannels"} && {!isNil {_oldUnit getVariable "VMF_commandRadioChannels"}}) then {
        _unit setVariable ["VMF_commandRadioChannels", _oldUnit getVariable "VMF_commandRadioChannels", true];
    };
    private _slot = _oldUnit getVariable ["VMF_roster_slotKey", ""];
    if (_slot != "") then {_unit setVariable ["VMF_roster_slotKey", _slot]};
    _unit setVariable ["VMF_commandIssueCount", -1];
    // The inventory-swap handler restores a swapped kit and its role together.
    if (missionNamespace getVariable ["VMF_invSwapInitialized", false] && {
        (_oldUnit getVariable ["VMF_invSwapLoadout", []]) isNotEqualTo []
    }) exitWith {};
    private _kit = _oldUnit getVariable ["VMF_LoadoutStart", []];
    if (count _kit == 10) then {
        _unit setUnitLoadout _kit;
        _unit setVariable ["VMF_LoadoutStart", _kit];
    };
    [_unit] call VMF_fnc_issueCommandRadios;
}];

call VMF_fnc_medicalNotification;
[] execVM "custom\aceResync\init.sqf";

[3] spawn VMF_fnc_teamMarkers;
// Update interval (seconds), maximum distance from the leader (meters), and allied markers.
[3, 100, true] spawn VMF_fnc_groupMarkers;

_arsenalArray = call compile preprocessFileLineNumbers "arsenalArrays.sqf";
[_arsenalArray] spawn VMF_fnc_addArsenal;

// Enable firefight, explosion, and aircraft sounds independently.
[true, true, false] spawn VMF_fnc_battlefieldSounds;
