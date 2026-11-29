// Local group BFT: [marker type, marker color, display label].
// The roster owns category/color/callsign rules. A startup fallback keeps BFT usable
// if a mission removes the roster; subsequent updates pick up its functions when ready.
params ["_group"];
private _label = groupId _group;
private _color = "Color" + str (side _group);
private _section = "";
if !(isNil "VOID_fnc_rosterPlacement") then {
    private _placement = [_group] call VOID_fnc_rosterPlacement;
    _section = _placement select 0;
    _label = _placement select 1;
    _color = [_placement param [7,_placement select 2], _color] call VMF_fnc_groupMarkerColor;
};

private _key = ((toUpper _label) splitString " -_") joinString "";
private _digit = (toArray _key) findIf {_x >= 48 && {_x <= 57}};
if (_digit > 0) then {
    private _suffix = _key select [_digit,count _key - _digit];
    if ((toArray _suffix) findIf {_x < 48 || {_x > 57}} < 0) then {
        private _prefix = switch (_key select [0,_digit]) do {
            case "HAMMER"; case "H": {"H-"};
            case "SIERRA"; case "S": {"S-"};
            case "MIKE"; case "M": {"M-"};
            case "PHANTOM"; case "PH": {"Ph"};
            case "REAPER"; case "RP"; case "RPR": {"Rp"};
            case "UGLY"; case "UG": {"Ug"};
            default {""};
        };
        if (_prefix != "") then {_label = _prefix + _suffix};
    };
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
    if !(isNil "VOID_fnc_rosterCategory") exitWith {
        private _index = ([_text] call VOID_fnc_rosterCategory) select 0;
        _index >= 0 && {((VOID_roster_categories select _index) select 0) in ["Company HQ", "Platoon", "Platoon 2"]}
    };
    _compact in ["COY", "COYHQ", "COHQ", "COMPANYHQ", "HQ", "PLT", "PLTHQ", "PLTSL", "PLT1", "PLT2", "2PLT", "PLTHQ2", "2PLTHQ"]
};
private _hq = _section in ["Company HQ", "Platoon", "Platoon 2"] || {[_label] call _commandLabel};
// The engine's group leader can also be a fire-team leader. Only command callsigns
// or an actual squad/platoon/company role select HQ, never the leader command alone.
if (!_hq) then {
    _hq = (units _group) findIf {
        alive _x && {
            private _role = roleDescription _x;
            if !(isNil "VOID_fnc_rosterRole") then {_role = [_x] call VOID_fnc_rosterRole;};
            private _prefix = (_role splitString " -:|@") param [0, ""];
            if !(isNil "VOID_fnc_rosterRolePrefix") then {
                _prefix = ([_role] call VOID_fnc_rosterRolePrefix) select 0;
            };
            private _words = " " + (((toUpper _role) splitString " -_:|@/()[],.") joinString " ") + " ";
            // A co-pilot's role starts with "Co", which is also a command callsign.
            if ((_words find " CO PILOT ") == 0) then {_prefix = "";};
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
