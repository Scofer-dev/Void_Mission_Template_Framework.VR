// Save a reusable kit. Each replacement radio needs its own ACRE ID.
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
    private _slot = _oldUnit getVariable ["VOID_roster_slotKey", ""];
    if (_slot != "") then {_unit setVariable ["VOID_roster_slotKey", _slot]};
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

[
    3,    //Update Delay in seconds
    100,  //Max distance between group leader and a unit for its position to be counted for the position centroid
    true //Add group markers for friendly sides
] spawn VMF_fnc_groupMarkers;

_arsenalArray = call compile preprocessFileLineNumbers "arsenalArrays.sqf";
[_arsenalArray] spawn VMF_fnc_addArsenal;

[
	true,	//Enable firefight sounds
	true,	//Enable explosion sounds
	false	//Enable aircraft sounds
] spawn VMF_fnc_battlefieldSounds;
