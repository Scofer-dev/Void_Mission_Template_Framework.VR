// Return the local marker type, color, and callsign.
params ["_group"];
private _label = groupId _group;
private _color = "Color" + str (side _group);
private _section = "";
if !(isNil "VMF_fnc_rosterPlacement") then {
    private _placement = [_group, "", sideUnknown, [], true] call VMF_fnc_rosterPlacement;
    _section = _placement select 0;
    _label = _placement select 1;
    _color = [_placement param [7, _placement select 2], _color] call VMF_fnc_groupMarkerColor;
} else {
    if (isNil "VMF_fnc_rosterDisplayLabel") then {
#include "rosterCallsigns.hpp"
    };
    private _category = ([_label] call VMF_fnc_rosterCategory) select 0;
    _label = [_label, _category, true] call VMF_fnc_rosterDisplayLabel;
};

// Vehicle symbols take priority, including when a command group is embarked.
private _vehicle = objectParent (leader _group);
if !(isNull _vehicle) exitWith {
    [[_vehicle] call VMF_fnc_vehicleType, _color, _label]
};

private _commandLabel = {
    params ["_text"];
    private _compact = ((toUpper _text) splitString " -_") joinString "";
    if (_compact in ["ASL", "BSL", "CSL", "DSL", "ESL", "FSL", "SL"]) exitWith {true};
    private _index = ([_text] call VMF_fnc_rosterCategory) select 0;
    _index >= 0 && {((VMF_roster_categories select _index) select 0) in ["Company HQ", "Platoon", "Platoon 2"]}
};
private _hq = _section in ["Company HQ", "Platoon", "Platoon 2"] || {[_label] call _commandLabel};
// Fireteam leadership alone does not qualify a group for an HQ symbol.
if (!_hq) then {
    _hq = (units _group) findIf {
        alive _x && {
            private _role = roleDescription _x;
            if !(isNil "VMF_fnc_rosterRole") then {_role = [_x] call VMF_fnc_rosterRole;};
            private _prefix = (_role splitString " -:|@") param [0, ""];
            if !(isNil "VMF_fnc_rosterRolePrefix") then {
                _prefix = ([_role] call VMF_fnc_rosterRolePrefix) select 0;
            };
            private _words = " " + (((toUpper _role) splitString " -_:|@/()[],.") joinString " ") + " ";
            if ((_words find " CO PILOT ") == 0) then {_prefix = ""};
            [_prefix] call _commandLabel || {
                [" SQUAD LEADER ", " SQUAD COMMANDER ", " PLATOON LEADER ",
                 " PLATOON COMMANDER ", " PLATOON SERGEANT ", " COMPANY COMMANDER ",
                 " COMPANY HQ "] findIf {(_words find _x) >= 0} >= 0
            }
        }
    } >= 0;
};
// Optional mission-maker override; omit it to use automatic classification.
private _override = _group getVariable ["VMF_bftHQ", -1];
if (_override isEqualType true) then {_hq = _override;};
[["b_inf", "b_hq"] select _hq, _color, _label]
