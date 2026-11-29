params ["_playerUnit", "_didJIP"];

if (missionNamespace getVariable ["VMF_safeStartEnabled", true]) then {
    [] remoteExec ["VMF_fnc_safeStartInit", _playerUnit];
};

{
    if (!isNull (getAssignedCuratorUnit _x)) then {
        _unit = getAssignedCuratorUnit _x;
        if (isNull (getAssignedCuratorLogic _unit)) then {
            unassignCurator _x;
            sleep 1;
            _unit assignCurator _x;
        };
    };
} forEach allCurators;
