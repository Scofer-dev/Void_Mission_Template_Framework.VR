// [Category, base color, aliases, role keywords, optional map prefix].
// Names and aliases accept numeric suffixes. For example, Ph2 is Phantom 2.
VMF_roster_categories = [
    ["Instructors", "#F2BD29", ["INSTRUCTORS", "INSTRUCTOR"], ["INSTRUCTOR"]],
    ["Company HQ", "#F2BD29", ["COY", "COYHQ", "COHQ", "COMPANY", "COMPANYHQ"], ["COMPANY", "COY", "COYHQ"]],
    ["Platoon",    "#FFD54F", ["PLT", "PLTHQ", "HQ"], ["PLATOON", "HEADQUARTERS"]],
    ["Alpha",      "#E60000", ["ASL", "A"], []],
    ["Bravo",      "#0000FF", ["BSL", "B"], []],
    ["Charlie",    "#00CC00", ["CSL", "C"], []],
    ["Delta",      "#FF4C66", ["DSL", "D"], []],
    ["Platoon 2",  "#EEEA76", ["PLT2", "PLTHQ2", "2PLT"], ["PLT2", "2PLT"]],
    ["Echo",       "#ADBF83", ["ESL", "E"], []],
    ["Foxtrot",    "#74C7CF", ["FSL", "F"], []],
    ["Reaper",     "#004C99", ["RP"], ["REAPER"], "Rp"],
    ["Phantom",    "#004C99", ["PH"], ["PHANTOM"], "Ph"],
    ["Ugly",       "#004C99", ["UG"], ["UGLY"], "Ug"],
    ["Hammer",     "#D96600", ["H"], ["HAMMER"], "H-"],
    ["Sierra",     "#D96600", ["S"], ["SIERRA"], "S-"],
    ["Mike",       "#D96600", ["M"], ["MIKE"], "M-"],
    ["MMG",        "#F08231", ["MMG"], ["MMG"]],
    ["HMG",        "#F08231", ["HMG"], ["HMG"]],
    ["MAT",        "#F08231", ["MAT", "AT", "ANTI-TANK", "ANTITANK"], ["MAT", "ANTITANK"]],
    ["HAT",        "#F08231", ["HAT"], ["HAT"]],
    ["Mortar",     "#F08231", ["MTR", "MORTAR", "MORTARS", "MORTARTEAM"], ["MTR", "MORTAR", "MORTARS"]],
    ["Weapons",    "#F08231", ["WEAPONS", "WEAPONTEAM", "WEAPONSTEAM", "WEAPONSSQUAD"], []],
    ["Recon",      "#90AA86", ["RECON", "REC", "SNIPER", "SCOUT"], ["RECON", "SNIPER", "SCOUT", "RECONNAISSANCE"]],
    ["Logistics",  "#C3A487", ["LOG", "LOGI", "SUPPLY", "ENG", "EOD"], ["LOGISTICS", "SUPPLY", "ENGINEER", "ENGINEERS", "EOD"]],
    ["Medical",    "#BADBE9", ["MED", "MEDICAL", "MEDEVAC"], ["MEDICAL", "MEDEVAC", "CORPSMAN", "MEDIC", "DOCTOR"]]
];

// Engine-assigned IDs such as "Alpha 1-1" are not authored "Alpha 11" fireteams.
VMF_fnc_rosterDefaultID = {
    params ["_label"];
    if ((_label find "-") < 0) exitWith {false};
    private _parts = (toUpper _label) splitString " ";
    if (count _parts != 2 || {!((_parts select 0) in ["ALPHA", "BRAVO", "CHARLIE", "DELTA", "ECHO", "FOXTROT", "GOLF", "HOTEL", "INDIA", "KILO"])}) exitWith {false};
    private _suffix = _parts select 1;
    private _numbers = _suffix splitString "-";
    count _numbers == 2 && {(_numbers joinString "-") == _suffix} && {
        (toArray (_numbers joinString "")) findIf {_x < 48 || {_x > 57}} < 0
    }
};

// Exact heading/alias or alias followed by a number. Returns [category index, row order].
VMF_fnc_rosterCategory = {
    params ["_label"];
    if ([_label] call VMF_fnc_rosterDefaultID) exitWith {[-1, 100]};
    private _upper = toUpper _label;
    private _compact = (_upper splitString " -_") joinString "";
    // "Platoon HQ 2" and "PLT HQ 2" use the same callsign.
    if ((_compact select [0, 7]) == "PLATOON") then {_compact = "PLT" + (_compact select [7])};
    private _chars = toArray _compact;
    private _digit = _chars findIf {_x >= 48 && {_x <= 57}};
    private _base = "";
    private _number = -1;
    if (_digit > 0) then {
        private _suffix = _chars select [_digit];
        if ((_suffix findIf {_x < 48 || {_x > 57}}) < 0) then {
            _base = _compact select [0, _digit];
            _number = parseNumber (_compact select [_digit]);
        };
    };
    // Match PLT2 before trying the unnumbered PLT alias.
    private _index = VMF_roster_categories findIf {
        _upper == toUpper (_x select 0) || {
            _upper in (_x select 2) || {_compact in (_x select 2)}
        }
    };
    if (_index < 0 && {_base != ""}) then {
        _index = VMF_roster_categories findIf {_base == toUpper (_x select 0) || {_base in (_x select 2)}};
    };
    private _order = 100;
    if (_index >= 0) then {
        _order = ((VMF_roster_categories select _index) select 2) find _upper;
        if (_number >= 0) then {_order = _number;};
        if (_order < 0) then {_order = 0;};
    };
    [_index, _order]
};

// Use full vehicle callsigns in the roster and short numbered callsigns on the map.
VMF_fnc_rosterDisplayLabel = {
    params ["_label", "_categoryIndex", ["_forMap", false]];
    if (_categoryIndex < 0) exitWith {_label};
    private _category = VMF_roster_categories select _categoryIndex;
    private _name = _category select 0;
    private _prefix = _category param [4, ""];
    if (_prefix == "") exitWith {_label};
    private _compact = ((toUpper _label) splitString " -_") joinString "";
    private _digit = (toArray _compact) findIf {_x >= 48 && {_x <= 57}};
    if (_digit < 0) exitWith {_name};
    private _suffix = _compact select [_digit];
    if (_forMap) then {_prefix + _suffix} else {format ["%1 %2", _name, _suffix]}
};
