// Client -> server: [unit, ACRE base class]. Server -> requester and logged-in admins: message text.
if (!isServer) exitWith {
    if (hasInterface && {isRemoteExecuted} && {remoteExecutedOwner == 2} && {_this isEqualType ""}) then {
        systemChat _this;
    };
};
if !(_this isEqualType []) exitWith {};
params [["_unit", objNull, [objNull]], ["_radioType", "", [""]]];
if (isNull _unit || {!isPlayer _unit} || {_unit isKindOf "HeadlessClient_F"}) exitWith {};
if (isMultiplayer && {
    if (isRemoteExecuted) then {remoteExecutedOwner < 2 || {remoteExecutedOwner != owner _unit}} else {
        !hasInterface || {_unit != player}
    }
}) exitWith {};
if !(_radioType in ["ACRE_PRC343", "ACRE_PRC148", "ACRE_PRC152", "ACRE_PRC77", "ACRE_PRC117F",
    "ACRE_SEM52SL", "ACRE_SEM70", "ACRE_BF888S"]) exitWith {};

private _model = switch (_radioType) do {
    case "ACRE_PRC343": {"PRC-343"};
    case "ACRE_PRC148": {"PRC-148"};
    default {getText (configFile >> "CfgWeapons" >> _radioType >> "displayName")};
};
private _text = format ["%1 took an extra %2.", name _unit, _model];
if (hasInterface) then {systemChat _text}; // Local host, including Eden preview.
if (!isMultiplayer) exitWith {};
private _recipients = [];
private _requester = owner _unit;
if (_requester > 2) then {_recipients pushBack _requester};
{
    private _owner = owner _x;
    if (_owner > 2 && {!(_x isKindOf "HeadlessClient_F")} && {admin _owner == 2}) then {
        _recipients pushBackUnique _owner;
    };
} forEach allPlayers;
if (_recipients isNotEqualTo []) then {
    _text remoteExecCall ["VMF_fnc_reportRadioIssue", _recipients, false];
};
