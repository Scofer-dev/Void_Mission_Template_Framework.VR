// Tell a player who started treating them through ACE Medical.
// Author: Scofer

if (hasInterface) then {
    // ACE fires this event on the treating player's client.
    ["ace_treatmentStarted", {
        params [
            "_caller",
            "_target",
            "_selectionName",
            "_className",
            "_itemUser",
            "_usedItem"
        ];

        if (_caller == _target) exitWith {};
        if !(isPlayer _target) exitWith {};

        private _playerName = profileName;

        if (alive _target) then {
            [[format ["<t color='#FFFFFF' size = '2'>%1 is helping you!</t>", _playerName], "PLAIN DOWN", 1, true, true]] remoteExec ["titleText", _target];
        };
    }] call CBA_fnc_addEventHandler;
};
