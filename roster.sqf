/*
    VOID connection-aware platoon roster, Arma 3 2.10+
    Original roster: Skippy. Previous VOID adaptation: Nillers.
    Replacement implementation: cached rows, connection checks and frozen initial details.

    Run once at mission startup on the server and each client: [] execVM "roster.sqf";
    dev2 passes [player, initial loadout] directly from initPlayerLocal.sqf.
    The server supplies the original issue for AI and any players taking over their slots.
*/

if (!isServer && {!hasInterface}) exitWith {};

if (missionNamespace getVariable ["VOID_roster_running", false]) exitWith {};
VOID_roster_running = true;

params [["_initialUnit", objNull, [objNull]], ["_initialKit", [], [[]]]];
if (hasInterface && {_initialKit isEqualTo []}) then {
    waitUntil {!isNull player};
    _initialUnit = player;
    _initialKit = _initialUnit getVariable ["VMF_LoadoutStart", getUnitLoadout _initialUnit];
};

// ============================ SETTINGS ============================
// Cheap local presence check only. Full rows rebuild on changed IDs or manual Refresh.
VOID_roster_connectionCheckSeconds = missionNamespace getVariable ["VOID_roster_connectionCheckSeconds", 10];
VOID_roster_side = "PLAYER";          // "PLAYER", "ALL", west, east, independent, civilian.
VOID_roster_includeAI = true;
VOID_roster_colorMode = "CATEGORY";   // "CATEGORY" (or "SQUAD"): palette below. "SIDE": side colors.
VOID_roster_useRolePrefixes = true;   // Infer ONE label for a group from its leader/member roles.
VOID_roster_showRoleInRow = false;    // Role always appears when a name is selected.
VOID_roster_title = "Platoon Roster";
VOID_roster_medicIcon = "\A3\ui_f\data\map\vehicleicons\iconManMedic_ca.paa";

// [Category, map color, group aliases, asset keywords]. Diary text gets a lighter shade for readability.
// Aliases accept any numeric suffix: Rp1, Ph2, H3, S1, M2, A10.
// The roster spells out armor and air callsigns. Map markers abbreviate numbered callsigns.
// One actual SQF group = one roster row, regardless of each member's role wording.
// Optional expansion: COY/COYHQ above Platoon; PLT2/2PLT then Echo and Foxtrot.
// Existing HQ/PLT names still mean the original platoon. Unused sections stay hidden.
VOID_roster_categories = [
    ["Instructors","#F2BD29", ["INSTRUCTORS", "INSTRUCTOR"], ["INSTRUCTOR"]],
    ["Company HQ", "#F2BD29", ["COY", "COYHQ", "COHQ", "COMPANY", "COMPANYHQ"], ["COMPANY", "COY", "COYHQ"]],
    ["Platoon",    "#FFD54F", ["PLT", "PL", "PLTSL", "PLTHQ", "HQ", "CO", "CMD", "PLATOON", "COMMAND", "PLT1", "1PLT", "PLTHQ1", "1PLTHQ", "PLATOON1"], ["HEADQUARTERS", "PLATOON", "COMMAND"]],
    ["Alpha",      "#E60000", ["ASL", "A1", "A2", "A3", "A4", "A"], []],
    ["Bravo",      "#0000FF", ["BSL", "B1", "B2", "B3", "B4", "B"], []],
    ["Charlie",    "#00CC00", ["CSL", "C1", "C2", "C3", "C4", "C"], []],
    ["Delta",      "#FF4C66", ["DSL", "D1", "D2", "D3", "D4", "D"], []],
    ["Platoon 2",  "#EEEA76", ["PLT2", "2PLT", "PL2", "2PL", "PLTHQ2", "2PLTHQ", "PLTSL2", "2PLTSL", "HQ2", "2HQ", "PLATOON2", "2NDPLATOON", "SECONDPLATOON"], ["PLT2", "2PLT", "PLTHQ2", "2PLTHQ", "SECONDPLATOON"]],
    ["Echo",       "#ADBF83", ["ESL", "E1", "E2", "E3", "E4", "E"], []],
    ["Foxtrot",    "#74C7CF", ["FSL", "F1", "F2", "F3", "F4", "F"], []],
    ["Reaper",     "#004C99", ["RP", "RPR", "REAPER"], ["REAPER"]],
    ["Phantom",    "#004C99", ["PH", "PHANTOM"], ["PHANTOM"]],
    ["Ugly",       "#004C99", ["UG", "UGLY"], ["UGLY"]],
    ["Hammer",     "#D96600", ["HAMMER", "H", "HAMMERH"], ["HAMMER"]],
    ["Sierra",     "#D96600", ["SIERRA", "S", "SIERRAS"], ["SIERRA"]],
    ["Mike",       "#D96600", ["MIKE", "M", "MIKEM"], ["MIKE"]],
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
// [Shared heading, base color, member categories].
// All headings are white and bold. Each actual group keeps its own row.
// In CATEGORY/SQUAD mode, this common color takes priority over per-group colors.
VOID_roster_sectionGroups = [
    ["Weapons Squad",      "#F08231", ["MMG", "HMG", "MAT", "HAT", "Mortar", "Weapons"]],
    ["Armored Detachment", "#D96600", ["Sierra", "Mike", "Hammer"]],
    ["Air Support",        "#004C99", ["Phantom", "Reaper", "Ugly"]]
];
// The placement helper uses these known sections to resolve custom colors.
// Display order comes from the multiplayer lobby.
VOID_roster_categoryOrder = missionNamespace getVariable ["VOID_roster_categoryOrder", [
    "Instructors", "Company HQ", "Platoon", "Alpha", "Bravo", "Charlie", "Delta",
    "Platoon 2", "Echo", "Foxtrot", "Weapons Squad",
    "Recon", "Logistics", "Medical", "Armored Detachment", "Air Support"
]];
// Unrecognized groups get a repeatable color from their heading, in CATEGORY mode.
VOID_roster_customColors = ["#80ACD4", "#BA91CA", "#80BFB3", "#E9B079", "#E69BA7", "#BBC7CB", "#C4D9A9", "#E4DCA2"];
// ========================== END SETTINGS ==========================

// Text never enters executable link expressions. Only stable numeric IDs do.
VOID_fnc_rosterEscape = {
    params ["_text"];
    private _parts = (toArray _text) apply {
        switch (_x) do {
            case 38: {"&amp;"};
            case 60: {"&lt;"};
            case 62: {"&gt;"};
            case 34: {"&quot;"};
            case 39: {"&apos;"};
            default {toString [_x]};
        }
    };
    _parts joinString ""
};

VOID_fnc_rosterSideColor = {
    params ["_side"];
    switch (_side) do {
        case west: {"#004C99"};
        case east: {"#800000"};
        case independent: {"#008000"};
        case civilian: {"#660080"};
        default {"#B0BEC5"};
    }
};

VOID_fnc_rosterColor = {
    params ["_value", "_fallback"];
    if !(_value isEqualType "") exitWith {_fallback};
    // Supports the original group's color variable containing '#RRGGBB' in quotes.
    private _color = (_value splitString "'""") joinString "";
    private _chars = toArray (toUpper _color);
    if (count _chars != 7) exitWith {_fallback};
    if ((_chars select 0) != 35) exitWith {_fallback};
    private _valid = true;
    {
        if !(_x in [48,49,50,51,52,53,54,55,56,57,65,66,67,68,69,70]) then {
            _valid = false;
        };
    } forEach (_chars select [1,6]);
    if (_valid) then {_color} else {_fallback}
};

VOID_fnc_rosterRole = {
    params ["_unit"];
    private _role = _unit getVariable ["VOID_rosterRole", ""];
    if (_role == "") then {_role = roleDescription _unit;};
    if (_role == "" && {!isNil "VOID_roster_lobbyRanks"}) then {
        private _entry = VOID_roster_lobbyRanks getOrDefault [[_unit] call VOID_fnc_rosterSlot, []];
        _role = _entry param [2, ""];
    };
    // No unit-class fallback: the role is the editor slot description or explicit override.
    // Eden's optional @Group suffix is not part of the individual role.
    private _at = _role find "@";
    if (_at >= 0) then {_role = _role select [0,_at];};
    _role
};

// Assigned qualification, independent of temporary medical and repair facility bonuses.
VOID_fnc_rosterTraits = {
    params ["_unit"];
    private _medical = _unit getVariable ["ace_medical_medicClass", _unit getUnitTrait "medic"];
    private _engineer = _unit getVariable ["ACE_isEngineer", _unit getUnitTrait "engineer"];
    private _eod = _unit getVariable ["ACE_isEOD", _unit getUnitTrait "explosiveSpecialist"];
    if (_medical isEqualType true) then {_medical = parseNumber _medical};
    if (_engineer isEqualType true) then {_engineer = parseNumber _engineer};
    [
        ["None", "Medic", "Doctor"] select ((floor _medical) max 0 min 2),
        ["None", "Engineer", "Adv. Engineer"] select ((floor _engineer) max 0 min 2),
        ["No", "Yes"] select (_eod in [true, 1])
    ]
};

// Engine-assigned IDs such as "Alpha 1-1" are not authored "Alpha 11" fireteams.
VOID_fnc_rosterDefaultID = {
    params ["_label"];
    if ((_label find "-") < 0) exitWith {false};
    private _parts = (toUpper _label) splitString " ";
    if (count _parts != 2 || {!((_parts select 0) in ["ALPHA","BRAVO","CHARLIE","DELTA","ECHO","FOXTROT","GOLF","HOTEL","INDIA","KILO"])}) exitWith {false};
    private _suffix = _parts select 1;
    private _numbers = _suffix splitString "-";
    count _numbers == 2 && {(_numbers joinString "-") == _suffix} && {
        (toArray (_numbers joinString "")) findIf {_x < 48 || {_x > 57}} < 0
    }
};

// Exact heading/alias or alias followed by a number. Returns [category index, row order].
VOID_fnc_rosterCategory = {
    params ["_label"];
    if ([_label] call VOID_fnc_rosterDefaultID) exitWith {[-1, 100]};
    private _upper = toUpper _label;
    private _compact = (_upper splitString " -_") joinString "";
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
    // Explicit numbered aliases take precedence: PLT2 is Platoon 2, not a
    // generic numeric suffix on the original PLT alias. Spaces are optional.
    private _index = VOID_roster_categories findIf {
        _upper == toUpper (_x select 0) || {
            _upper in (_x select 2) || {_compact in (_x select 2)}
        }
    };
    if (_index < 0 && {_base != ""}) then {
        _index = VOID_roster_categories findIf {_base == toUpper (_x select 0) || {_base in (_x select 2)}};
    };
    private _order = 100;
    if (_index >= 0) then {
        _order = ((VOID_roster_categories select _index) select 2) find _upper;
        if (_number >= 0) then {_order = _number;};
        if (_order < 0) then {_order = 0;};
    };
    [_index, _order]
};

// Display normalization only: do not rename the actual SQF group or change its ID.
// Category matching has already validated the numeric suffix (HMG/HAT stay weapons).
VOID_fnc_rosterDisplayLabel = {
    params ["_label", "_categoryIndex"];
    if (_categoryIndex < 0) exitWith {_label};
    private _category = (VOID_roster_categories select _categoryIndex) select 0;
    if !(_category in ["Hammer", "Sierra", "Mike", "Phantom", "Reaper", "Ugly"]) exitWith {_label};
    private _compact = ((toUpper _label) splitString " -_") joinString "";
    private _digit = (toArray _compact) findIf {_x >= 48 && {_x <= 57}};
    if (_digit < 0) exitWith {_category};
    private _suffix = _compact select [_digit];
    format ["%1 %2", _category, _suffix]
};

VOID_fnc_rosterKeywordCategory = {
    params ["_text"];
    private _words = (toUpper _text) splitString " -_:|@/()[],.";
    // Token matches keep a name such as AIRBORNE from being treated as AIR.
    VOID_roster_categories findIf {
        private _keywords = _x select 3;
        (_keywords findIf {_x in _words}) >= 0
    }
};

VOID_fnc_rosterCustomColor = {
    params ["_heading", "_fallback"];
    if (VOID_roster_customColors isEqualTo []) exitWith {_fallback};
    private _hash = 0;
    {_hash = (_hash * 31 + _x) mod 65521;} forEach (toArray (toUpper _heading));
    VOID_roster_customColors select (_hash mod count VOID_roster_customColors)
};

// Extract a recognized group tag from a slot description without assigning that unit a row.
VOID_fnc_rosterRolePrefix = {
    params ["_role"];
    private _tokens = _role splitString " -:|@";
    private _prefix = _tokens param [0, ""];
    private _separator = _role find " - ";
    if (_separator >= 0) then {_prefix = _role select [0, _separator];};
    private _info = [_prefix] call VOID_fnc_rosterCategory;
    if ((_info select 0) < 0) then {
        _prefix = _tokens param [0, ""];
        _info = [_prefix] call VOID_fnc_rosterCategory;
    };
    // Preserve spaced numbers and asset tags: "Rp 1 Pilot" / "Hammer H1 Crewman".
    if (_separator < 0 && {count _tokens > 1}) then {
        private _candidate = _prefix + " " + (_tokens select 1);
        private _candidateInfo = [_candidate] call VOID_fnc_rosterCategory;
        if ((_candidateInfo select 0) >= 0) then {
            _prefix = _candidate;
            _info = _candidateInfo;
        };
    };
    [_prefix, _info select 0]
};

VOID_fnc_rosterSpecificLabel = {
    params ["_label", "_categoryIndex"];
    if (_categoryIndex < 0) exitWith {false};
    private _upper = toUpper _label;
    _upper != toUpper ((VOID_roster_categories select _categoryIndex) select 0) && {
        !(_upper in ["A", "B", "C", "D", "PILOT", "CREW"])
    }
};

// ONE label for the actual group.
VOID_fnc_rosterGroupLabel = {
    params ["_group", ["_nativeLabel", ""], ["_roles", []], ["_slotLabel", ""]];
    private _live = !isNull _group;
    private _explicit = "";
    if (_live) then {
        _explicit = _group getVariable ["VOID_rosterLabel", ""];
        _nativeLabel = groupID _group;
    };
    if (_explicit != "") exitWith {_explicit};
    private _nativeIndex = ([_nativeLabel] call VOID_fnc_rosterCategory) select 0;
    if ([_nativeLabel, _nativeIndex] call VOID_fnc_rosterSpecificLabel) exitWith {_nativeLabel};
    private _defaultID = _nativeLabel == "" || {[_nativeLabel] call VOID_fnc_rosterDefaultID};
    if (!VOID_roster_useRolePrefixes && {!_defaultID}) exitWith {_nativeLabel};

    if (_live) then {
        private _members = units _group;
        private _leader = leader _group;
        if (!isNull _leader) then {_members = [_leader] + (_members - [_leader])};
        if (_defaultID) then {
            // Some clients expose only the individual role. The roster's authored slot index retains @Group.
            {
                private _raw = roleDescription _x;
                if ((_raw find "@") < 0 && {!isNil "VOID_roster_lobbyRanks"}) then {
                    private _rank = VOID_roster_lobbyRanks getOrDefault [[_x] call VOID_fnc_rosterSlot, []];
                    _raw = _rank param [2, _raw];
                };
                private _at = _raw find "@";
                if (_at >= 0 && {_at + 1 < count _raw}) exitWith {_slotLabel = _raw select [_at + 1]};
            } forEach _members;
        };
        if (_slotLabel == "") then {_roles = _members apply {[_x] call VOID_fnc_rosterRole}};
    };
    if (_defaultID && {_slotLabel != ""}) exitWith {_slotLabel};
    if (!VOID_roster_useRolePrefixes) exitWith {_nativeLabel};
    private _prefixes = _roles apply {[_x] call VOID_fnc_rosterRolePrefix};
    private _specific = _prefixes findIf {
        ([_x select 0, _x select 1] call VOID_fnc_rosterSpecificLabel) && {
            _nativeIndex < 0 || {(_x select 1) == _nativeIndex}
        }
    };
    if (_specific >= 0) exitWith {(_prefixes select _specific) select 0};
    if (_nativeIndex >= 0 || {!_defaultID}) exitWith {_nativeLabel};
    private _broad = _prefixes findIf {(_x select 1) >= 0};
    if (_broad >= 0) then {(_prefixes select _broad) select 0} else {_nativeLabel}
};

VOID_fnc_rosterPlacement = {
    // A vacant Eden group has no runtime object. Signals passes its authored label, side, and roles.
    params ["_group", ["_label", ""], ["_groupSide", sideUnknown], ["_slotRoles", []]];
    private _nativeLabel = _label;
    private _categoryOverride = "";
    private _sectionOverride = "";
    private _overrideColor = "";
    if (!isNull _group) then {
        _label = [_group] call VOID_fnc_rosterGroupLabel;
        _nativeLabel = groupID _group;
        if (_nativeLabel == "" || {[_nativeLabel] call VOID_fnc_rosterDefaultID}) then {_nativeLabel = _label};
        _groupSide = side _group;
        _categoryOverride = _group getVariable ["VOID_rosterCategory", ""];
        _sectionOverride = _group getVariable ["VOID_rosterSquad", ""];
        _overrideColor = _group getVariable ["VOID_rosterColor", _group getVariable ["color", ""]];
    };
    if (_label == "") then {_label = "Ungrouped";};
    ([_label] call VOID_fnc_rosterCategory) params ["_categoryIndex", "_rowOrder"];
    _label = [_label, _categoryIndex] call VOID_fnc_rosterDisplayLabel;
    // A broad squad name identifies its heading; the command group row is ASL/BSL/etc.
    if (_categoryIndex >= 0) then {
        private _category = VOID_roster_categories select _categoryIndex;
        private _heading = toUpper (_category select 0);
        if (_heading in ["COMPANY HQ", "PLATOON", "ALPHA", "BRAVO", "CHARLIE", "DELTA", "PLATOON 2", "ECHO", "FOXTROT"] && {toUpper _label == _heading}) then {
            _label = (_category select 2) select 0;
            _rowOrder = 0;
        };
    };
    if (_categoryOverride != "") then {
        _categoryIndex = ([_categoryOverride] call VOID_fnc_rosterCategory) select 0;
    } else {
        if (_categoryIndex < 0) then {_categoryIndex = [_label] call VOID_fnc_rosterKeywordCategory;};
        if (_categoryIndex < 0) then {
            if (!isNull _group) then {_slotRoles = (units _group) apply {[_x] call VOID_fnc_rosterRole};};
            private _assetCategories = _slotRoles apply {[_x] call VOID_fnc_rosterKeywordCategory};
            private _assetCategory = _assetCategories param [0, -1];
            if (_assetCategory >= 0 && {(_assetCategories findIf {_x != _assetCategory}) < 0}) then {
                _categoryIndex = _assetCategory;
            };
        };
    };
    private _section = _nativeLabel;
    private _color = [_groupSide] call VOID_fnc_rosterSideColor;
    if (_categoryOverride != "" && {_categoryIndex < 0}) then {_section = _categoryOverride;};
    if (_categoryIndex >= 0) then {
        private _category = VOID_roster_categories select _categoryIndex;
        _section = _category select 0;
        if (toUpper VOID_roster_colorMode != "SIDE") then {_color = _category select 1;};
    };
    if (_sectionOverride != "") then {
        _section = _sectionOverride;
        private _index = VOID_roster_categories findIf {toUpper (_x select 0) == toUpper _section};
        if (_index >= 0) then {
            _section = (VOID_roster_categories select _index) select 0;
            if (toUpper VOID_roster_colorMode != "SIDE") then {_color = (VOID_roster_categories select _index) select 1;};
        };
    };
    if (_section == "") then {_section = "Ungrouped";};
    // Accept the previous shared-heading name in existing mission overrides.
    if (toUpper _section == "WEAPONS") then {_section = "Weapons Squad";};

    // Consolidate display headings after resolving legacy squad/category overrides.
    // A direct shared-heading override also keeps the group's recognized type order.
    private _sectionGroupIndex = VOID_roster_sectionGroups findIf {
        toUpper _section == toUpper (_x select 0) || {
            ((_x select 2) findIf {toUpper _x == toUpper _section}) >= 0
        }
    };
    private _categoryOrder = 0;
    if (_sectionGroupIndex >= 0) then {
        private _sectionGroup = VOID_roster_sectionGroups select _sectionGroupIndex;
        private _categories = _sectionGroup select 2;
        _categoryOrder = _categories findIf {toUpper _x == toUpper _section};
        if (_categoryOrder < 0 && {_categoryIndex >= 0}) then {
            private _categoryName = (VOID_roster_categories select _categoryIndex) select 0;
            _categoryOrder = _categories findIf {toUpper _x == toUpper _categoryName};
        };
        if (_categoryOrder < 0) then {_categoryOrder = count _categories;};
        _section = _sectionGroup select 0;
    };
    private _sectionOrder = VOID_roster_categoryOrder findIf {toUpper _x == toUpper _section};
    if (_sectionOrder < 0) then {_sectionOrder = 100;};
    if (_categoryIndex < 0 && {_sectionOrder == 100} && {toUpper VOID_roster_colorMode != "SIDE"}) then {
        _color = [_section, _color] call VOID_fnc_rosterCustomColor;
    };
    if (!isNull _group) then {_rowOrder = _group getVariable ["VOID_rosterOrder", _rowOrder];};
    _color = [_overrideColor, _color] call VOID_fnc_rosterColor;
    if (_sectionGroupIndex >= 0 && {toUpper VOID_roster_colorMode != "SIDE"}) then {
        _color = (VOID_roster_sectionGroups select _sectionGroupIndex) select 1;
    };
    private _textColor = if (isNil "VMF_fnc_rosterTextColor") then {_color} else {[_color] call VMF_fnc_rosterTextColor};
    private _categoryName = if (_categoryIndex >= 0) then {(VOID_roster_categories select _categoryIndex) select 0} else {""};
    if (_sectionGroupIndex >= 0) then {
        private _categories = (VOID_roster_sectionGroups select _sectionGroupIndex) select 2;
        _categoryName = _categories param [_categoryOrder, _categoryName];
    };
    [_section, _label, _textColor, _sectionOrder, _rowOrder, _categoryOrder, "#FFFFFF", _color, _categoryName]
};

VOID_fnc_rosterEquipmentName = {
    params ["_class", ["_root", "CfgWeapons"]];
    if (_class == "") exitWith {"None"};
    private _displayName = getText (configFile >> _root >> _class >> "displayName");
    if (_displayName == "") then {_displayName = _class;};
    [_displayName] call VOID_fnc_rosterEscape
};

// Corpses, virtual spectators/curators and headless clients never appear.
VOID_fnc_rosterEligible = {
    params ["_unit"];
    !isNull _unit && {alive _unit} && {_unit isKindOf "CAManBase"} && {
        !(_unit isKindOf "HeadlessClient_F")
    } && {!(_unit isKindOf "VirtualMan_F")} && {
        !(_unit isKindOf "VirtualSpectator_F")
    }
};

// Every authored dev2 slot has an Eden variable name. An unnamed unit uses
// its network object ID, or its initial unit identifier in single-player.
VOID_fnc_rosterSlot = {
    params ["_unit"];
    private _slot = _unit getVariable ["VOID_roster_slotKey", ""];
    if (_slot != "") exitWith {_slot};
    _slot = vehicleVarName _unit;
    if (_slot == "") then {
        private _id = if (isMultiplayer) then {netId _unit} else {str _unit};
        _slot = "object_" + (((toArray _id) apply {str _x}) joinString "_");
    } else {
        _slot = "eden_" + toLower _slot;
    };
    _unit setVariable ["VOID_roster_slotKey", _slot];
    _slot
};

VOID_fnc_rosterIdentity = {
    params ["_unit"];
    private _slot = [_unit] call VOID_fnc_rosterSlot;
    if (!isPlayer _unit && {isMultiplayer || {_unit != player}}) exitWith {["AI", _slot]};
    private _uid = if (isMultiplayer) then {getPlayerUID _unit} else {"LOCAL"};
    ["UID", if (_uid == "") then {""} else {_uid + "/" + _slot}]
};

// The Put magazine classes are fixed for the loaded mod set.
VOID_roster_putMagazines = [];
private _put = configFile >> "CfgWeapons" >> "Put";
{
    private _muzzle = if (_x == "this") then {_put} else {_put >> _x};
    {VOID_roster_putMagazines pushBackUnique _x;} forEach getArray (_muzzle >> "magazines");
} forEach getArray (_put >> "muzzles");

VOID_fnc_rosterBuildSnapshot = {
    params ["_unit", ["_placement", []]];
    if (_placement isEqualTo []) then {_placement = [group _unit] call VOID_fnc_rosterPlacement};
    private _role = [_unit] call VOID_fnc_rosterRole;
    if (_role == "") then {_role = "Role description unavailable";};
    private _title = name _unit;
    [
        [_title] call VOID_fnc_rosterEscape,
        [_placement select 0] call VOID_fnc_rosterEscape,
        [_placement select 1] call VOID_fnc_rosterEscape,
        [_role] call VOID_fnc_rosterEscape
    ]
};

// Read the issued Unit Loadout Array once. Containers identify cargo locations only.
VOID_fnc_rosterEquipment = {
    params ["_kit", ["_issued148s", 0]];
    private _lines = [];
    {
        _x params ["_label", "_index"];
        private _class = (_kit select _index) param [0, ""];
        _lines pushBack format ["%1: %2<br/>", _label, [_class] call VOID_fnc_rosterEquipmentName];
    } forEach [["Primary", 0], ["Secondary", 2], ["Launcher", 1]];

    private _cargo = ((_kit select 9) select {_x != ""}) apply {[_x, 1]};
    {_cargo append (_x param [1, []])} forEach (_kit select [3, 3]);
    private _nightVision = false;
    private _explosives = createHashMap;
    private _radios = createHashMap;
    {
        _x params ["_class", "_quantity"];
        // Packed weapons and spare containers use different record types.
        if (_class isEqualType "" && {_quantity isEqualType 0} && {_quantity > 0}) then {
            private _type = (_class call BIS_fnc_itemType) param [1, ""];
            if (_type == "NVGoggles" || {_class isKindOf ["NVGoggles", configFile >> "CfgWeapons"]}) then {_nightVision = true};
            if (_class in VOID_roster_putMagazines || {_type in ["Mine", "MineBounding", "MineDirectional"]}) then {
                private _model = toUpper _class;
                _explosives set [_model, (_explosives getOrDefault [_model, 0]) + _quantity];
            } else {
                if !(toLower _class in ["itemradio", "itemradioacreflagged"]) then {
                    private _base = "";
                    if (!isNil "acre_api_fnc_isRadio" && {!isNil "acre_api_fnc_getBaseRadio"} && {[_class] call acre_api_fnc_isRadio}) then {
                        _base = [_class] call acre_api_fnc_getBaseRadio;
                    };
                    if (_base == "" && {!isNil "acre_api_fnc_isBaseRadio"} && {[_class] call acre_api_fnc_isBaseRadio}) then {_base = _class};
                    if (_base != "") then {
                        private _model = toUpper _base;
                        _radios set [_model, (_radios getOrDefault [_model, 0]) + _quantity];
                    };
                };
            };
        };
    } forEach _cargo;
    // Command handsets can be issued just after the initial loadout was captured.
    if (_issued148s > 0) then {
        _radios set ["ACRE_PRC148", _issued148s max (_radios getOrDefault ["ACRE_PRC148", 0])];
    };
    _lines pushBack format ["Night vision: %1<br/>", if (_nightVision) then {"Yes"} else {"No"}];
    {
        _x params ["_label", "_counts", "_root"];
        private _models = keys _counts;
        _models sort true;
        private _names = _models apply {
            private _name = [_x, _root] call VOID_fnc_rosterEquipmentName;
            private _count = _counts get _x;
            if (_count > 1) then {format ["%1 (x%2)", _name, _count]} else {_name}
        };
        _lines pushBack format ["%1: %2<br/>", _label, if (_names isEqualTo []) then {"None"} else {_names joinString ", "}];
    } forEach [["Explosives", _explosives, "CfgMagazines"], ["ACRE radios", _radios, "CfgWeapons"]];
    _lines joinString ""
};

// Read the authored group and member Item numbers once per machine. Slot names
// are stable across joins and respawns, even when earlier slots are empty.
VOID_roster_lobbyRanks = createHashMap;
VMF_signalsAuthored = [];
VOID_roster_nextRow = 0;
call {
    private _walk = {
        params ["_entities"];
        for "_i" from 0 to (getNumber (_entities >> "items") - 1) do {
            private _entry = _entities >> format ["Item%1", _i];
            switch (getText (_entry >> "dataType")) do {
                case "Layer": {[_entry >> "Entities"] call _walk};
                case "Group": {
                    private _members = _entry >> "Entities";
                    private _hasRadioSlot = false;
                    for "_j" from 0 to (getNumber (_members >> "items") - 1) do {
                        private _member = _members >> format ["Item%1", _j];
                        private _attributes = _member >> "Attributes";
                        private _name = getText (_attributes >> "name");
                        private _isSlot = getNumber (_attributes >> "isPlayable") == 1 || {getNumber (_attributes >> "isPlayer") == 1};
                        if (hasInterface && {_isSlot} && {!_hasRadioSlot}) then {
                            private _class = getText (_member >> "type");
                            _hasRadioSlot = _class isKindOf "CAManBase" && {!(_class isKindOf "VirtualMan_F")} &&
                                {!(_class isKindOf "VirtualSpectator_F")} && {!(_class isKindOf "HeadlessClient_F")};
                        };
                        if (_name != "" && {_isSlot}) then {
                            // The second bit in Eden's flags marks the authored group leader.
                            VOID_roster_lobbyRanks set ["eden_" + toLower _name, [
                                VOID_roster_nextRow, _j, getText (_attributes >> "description"),
                                (floor (getNumber (_member >> "flags") / 2) mod 2) == 1
                            ]];
                        };
                    };
                    if (_hasRadioSlot) then {
                        private _side = switch (toUpper getText (_entry >> "side")) do {
                            case "WEST": {west};
                            case "EAST": {east};
                            case "GUER"; case "INDEPENDENT"; case "RESISTANCE": {independent};
                            case "CIV"; case "CIVILIAN": {civilian};
                            default {sideUnknown};
                        };
                        private _plan = [_entry, _side] call VMF_fnc_radioPlanForSlotGroup;
                        if (_plan isNotEqualTo []) then {
                            VMF_signalsAuthored pushBack [_side, VOID_roster_nextRow, _plan];
                        };
                    };
                    VOID_roster_nextRow = VOID_roster_nextRow + 1;
                };
            };
        };
    };
    private _sqm = loadConfig "mission.sqm";
    [_sqm >> "Mission" >> "Entities"] call _walk;
};
// The callsign index is complete, including slots whose runtime role omits the @Group suffix.
VMF_radioRosterReady = true;

// Playable AI keep their original issue even if a late joiner takes over the slot.
if (isServer) then {
    addMissionEventHandler ["EntityRespawned", {
        params ["_new", "_old"];
        private _slot = _old getVariable ["VOID_roster_slotKey", ""];
        if (_slot != "") then {_new setVariable ["VOID_roster_slotKey", _slot, true]};
    }];
    // Capture every initial AI kit before formatting any of the summaries.
    private _aiKits = [];
    isNil {
        {
            if ([_x] call VOID_fnc_rosterEligible) then {
                private _slot = [_x] call VOID_fnc_rosterSlot;
                if (!isPlayer _x && {_x != player}) then {
                    if (local _x) then {[_x] call VMF_fnc_issueCommandRadios};
                    _aiKits pushBack [_slot, getUnitLoadout _x, _x getVariable ["VMF_commandIssueCount", 0]];
                };
            };
        } forEach (if (isMultiplayer) then {playableUnits} else {switchableUnits});
    };
    private _issued = createHashMap;
    {
        _x params ["_slot", "_kit", "_issued148s"];
        _issued set [_slot, [_kit, _issued148s] call VOID_fnc_rosterEquipment];
    } forEach _aiKits;
    missionNamespace setVariable ["VOID_roster_aiEquipment", _issued, true];
};
if (!hasInterface) exitWith {};

VOID_fnc_rosterIssuedEquipment = {
    params ["_slot"];
    private _issued = missionNamespace getVariable "VOID_roster_aiEquipment";
    if (!isNil "_issued" && {_slot in _issued}) exitWith {_issued get _slot};
    missionNamespace getVariable ["VOID_roster_issued_" + _slot, ""]
};

private _slot = [_initialUnit] call VOID_fnc_rosterSlot;
_initialUnit setVariable ["VOID_roster_slotKey", _slot, true];
[_initialUnit] call VMF_fnc_issueCommandRadios;
if (([_slot] call VOID_fnc_rosterIssuedEquipment) == "") then {
    private _issued148s = _initialUnit getVariable ["VMF_commandIssueCount", 0];
    missionNamespace setVariable ["VOID_roster_issued_" + _slot, [_initialKit, _issued148s] call VOID_fnc_rosterEquipment, true];
};

VOID_roster_owner = objNull;
VOID_roster_records = [];
VOID_roster_registry = []; // [identity, slot, detail fields, row data, active, AI taken over, unit, last known traits].
VOID_roster_medicSymbol = format [" <img image='%1' width='14' height='18'/>", VOID_roster_medicIcon];
VOID_roster_seeded = false;
if (!isNil "VMF_fnc_queueRadioTuning") then {[player] call VMF_fnc_queueRadioTuning};
VOID_roster_selected = -1;
VOID_roster_lastText = "";
VOID_roster_rosterText = "";
VOID_roster_connectionIDs = [];

// Includes dead humans: death, group changes and a new respawn body do not alter presence.
// Check player and slot identity only. Gear is never polled.
VOID_fnc_rosterConnections = {
    if (! isMultiplayer) exitWith {if (isNull player) then {[]} else {[([player] call VOID_fnc_rosterIdentity) select 1]}};
    private _ids = [];
    {
        if (!isNull _x && {isPlayer _x} && {!(_x isKindOf "HeadlessClient_F")}) then {
            private _uid = ([_x] call VOID_fnc_rosterIdentity) select 1;
            if (_uid != "") then {_ids pushBackUnique _uid;};
        };
    } forEach allPlayers;
    _ids sort true;
    _ids
};

VOID_fnc_rosterEnsureRecords = {
    if (VOID_roster_owner isEqualTo player && {count VOID_roster_records == 1} && {
        player diarySubjectExists "roster"
    }) exitWith {};
    // This script owns the roster subject. Clear any respawn-inherited copy once.
    if (player diarySubjectExists "roster") then {player removeDiarySubject "roster";};
    player createDiarySubject ["roster", VOID_roster_title];
    private _roster = player createDiaryRecord [
        "roster", ["Roster", "Building roster..."], taskNull, "NONE", false
    ];
    VOID_roster_records = [_roster];
    VOID_roster_owner = player;
    VOID_roster_lastText = "";
};

// A named lobby slot points to its replacement body after respawn. Keep the
// last displayed qualifications when the original occupant is unavailable.
VOID_fnc_rosterEntryTraits = {
    params ["_entry"];
    private _slot = _entry select 1;
    private _unit = _entry select 6;
    if ((_slot find "eden_") == 0) then {
        _unit = missionNamespace getVariable [_slot select [5], _unit];
    };
    if (!isNull _unit && {alive _unit} && {([_unit] call VOID_fnc_rosterIdentity) isEqualTo (_entry select 0)}) then {
        _entry set [7, [_unit] call VOID_fnc_rosterTraits];
    };
    _entry select 7
};

VOID_fnc_rosterDetails = {
    private _back = "<execute expression='with missionNamespace do {[-1] spawn VOID_fnc_rosterSelect;}'>Back to Roster</execute>";
    private _html = _back + "<br/><br/>";
    if (VOID_roster_selected < 0) exitWith {_html + "Click a player name in the roster."};
    private _entry = VOID_roster_registry param [VOID_roster_selected, []];
    if (_entry isEqualTo []) exitWith {_html};
    private _equipment = [_entry select 1] call VOID_fnc_rosterIssuedEquipment;
    (_entry select 2) params ["_name", "_section", "_callsign", "_role"];
    ([_entry] call VOID_fnc_rosterEntryTraits) params ["_medical", "_engineering", "_eod"];
    private _marker = ["", VOID_roster_medicSymbol] select (_medical != "None");
    _html + format [
        "<font size='18' color='#E0E0E0'>%1</font>%2<br/>%3 / %4<br/><br/><font color='#B0BEC5'>ROLE</font><br/>%5<br/><br/><font color='#B0BEC5'>TRAITS</font><br/>Medical: %6<br/>Engineer: %7<br/>EOD: %8<br/><br/><font color='#B0BEC5'>EQUIPMENT</font><br/>",
        _name, _marker, _section, _callsign, _role, _medical, _engineering, _eod
    ] + (if (_equipment == "") then {"Starting equipment is being synchronized."} else {_equipment})
};

VOID_fnc_rosterRefresh = {
    // Keep registry and diary changes atomic with respect to UI clicks.
    if (canSuspend) exitWith {isNil {call VOID_fnc_rosterRefresh;};};
    if (isNull player) exitWith {};
    call VOID_fnc_rosterEnsureRecords;
    private _filter = VOID_roster_side;
    private _allSides = false;
    if (_filter isEqualType "") then {
        _allSides = toUpper _filter == "ALL";
        _filter = side group player;
    };
    private _candidates = + allPlayers;
    if (! isMultiplayer) then {_candidates pushBackUnique player;};
    if (VOID_roster_includeAI && {!VOID_roster_seeded}) then {
        {_candidates pushBackUnique _x} forEach (if (isMultiplayer) then {playableUnits} else {switchableUnits});
    };

    private _units = _candidates select {
        private _candidate = _x;
        private _identity = [_candidate] call VOID_fnc_rosterIdentity;
        private _human = (_identity select 0) == "UID";
        private _known = VOID_roster_registry findIf {(_x select 0) isEqualTo _identity};
        if (_known >= 0 && {_human}) then {(VOID_roster_registry select _known) set [6, _candidate]};
        _known < 0 && {!_human || {(_identity select 1) != ""}} && {
            ([_candidate] call VOID_fnc_rosterEligible) && {
                VOID_roster_includeAI || {_human}
            } && {
                _human || {!(_candidate getVariable ["VOID_roster_wasPlayer", false])}
            } && {_allSides || {side group _candidate == _filter}}
        }
    };
    private _groups = [];
    private _placements = [];
    // Reconcile human presence only. AI records are permanent once admitted.
    private _connectionIDs = call VOID_fnc_rosterConnections;
    {
        private _identity = _x select 0;
        _x set [4, if ((_identity select 0) == "AI") then {!(_x param [5, false])} else {(_identity select 1) in _connectionIDs}];
    } forEach VOID_roster_registry;
    {
        private _unit = _x;
        private _identity = [_unit] call VOID_fnc_rosterIdentity;
        private _human = (_identity select 0) == "UID";
        private _key = VOID_roster_registry findIf {(_x select 0) isEqualTo _identity};
        // Existing entries are immutable, including on manual Refresh and reconnect.
        if (_key < 0) then {
            private _slot = [_unit] call VOID_fnc_rosterSlot;
            // Taking over an AI slot is a human join, not an extra copy of the AI.
            if (_human) then {
                private _aiKey = VOID_roster_registry findIf {(_x select 0) isEqualTo ["AI", _slot]};
                if (_aiKey >= 0) then {
                    (VOID_roster_registry select _aiKey) set [4, false];
                    (VOID_roster_registry select _aiKey) set [5, true];
                };
            };
            private _group = group _unit;
            private _side = side _group;
            private _rank = VOID_roster_lobbyRanks getOrDefault [_slot, []];
            private _rowID = _rank param [0, _group getVariable ["VOID_roster_localRow", -1]];
            if (_rowID < 0) then {
                // Unslotted additions join their group's row after the authored members.
                {
                    private _sibling = VOID_roster_lobbyRanks getOrDefault [[_x] call VOID_fnc_rosterSlot, []];
                    if (_sibling isNotEqualTo []) exitWith {_rowID = _sibling select 0};
                } forEach units _group;
                if (_rowID < 0) then {
                    _rowID = VOID_roster_nextRow;
                    VOID_roster_nextRow = VOID_roster_nextRow + 1;
                };
                _group setVariable ["VOID_roster_localRow", _rowID];
            };
            // Reuse the frozen row for a late joiner. Classify a group only for a new row.
            private _existing = VOID_roster_registry findIf {((_x select 3) select 2) == _rowID};
            private _placement = [];
            if (_existing >= 0) then {
                private _saved = (VOID_roster_registry select _existing) select 3;
                _side = _saved select 0;
                _placement = _saved select 1;
            } else {
                private _groupIndex = _groups find _group;
                if (_groupIndex < 0) then {
                    _groupIndex = _groups pushBack _group;
                    _placements pushBack ([_group] call VOID_fnc_rosterPlacement);
                };
                _placement = _placements select _groupIndex;
            };
            private _color = _placement select 2;
            _key = count VOID_roster_registry;
            private _name = [name _unit] call VOID_fnc_rosterEscape;
            private _link = format [
                "<font color='%2'><execute expression='with missionNamespace do {[%1] spawn VOID_fnc_rosterSelect;}'>%3</execute></font>",
                _key, _color, _name
            ];
            private _roleSuffix = "";
            if (VOID_roster_showRoleInRow && {isPlayer _unit || {_unit isEqualTo player}}) then {
                _roleSuffix = " (" + ([[_unit] call VOID_fnc_rosterRole] call VOID_fnc_rosterEscape) + ")";
            };
            VOID_roster_registry pushBack [
                _identity, _slot, [_unit, _placement] call VOID_fnc_rosterBuildSnapshot,
                [_side, _placement, _rowID, _link, _rank param [1, 1e9], _roleSuffix], true, false,
                _unit, [_unit] call VOID_fnc_rosterTraits
            ];
            if (_human) then {_unit setVariable ["VOID_roster_wasPlayer", true];};
        };
    } forEach _units;
    VOID_roster_seeded = true;

    // Refresh qualification icons alongside the cached roster rows.
    private _rows = createHashMap;
    private _memberCount = 0;
    {
        if (_x select 4) then {
            _memberCount = _memberCount + 1;
            (_x select 3) params ["_side", "_placement", "_rowID", "_link", "_memberOrder", "_roleSuffix"];
            private _medical = ([_x] call VOID_fnc_rosterEntryTraits) select 0;
            _link = _link + (["", VOID_roster_medicSymbol] select (_medical != "None")) + _roleSuffix;
            private _row = _rows getOrDefault [_rowID, []];
            if (_row isEqualTo []) then {
                _row = [_side, _placement select 0, _placement select 1, []];
                _rows set [_rowID, _row];
            };
            (_row select 3) pushBack [_memberOrder, _forEachIndex, _link];
        };
    } forEach VOID_roster_registry;

    private _scope = if (_allSides) then {"All sides"} else {str _filter};
    private _html = format [
        "<font size='18' face='PuristaBold' color='#FFFFFF'>%1</font><br/><font color='#B0BEC5'>%2 | %3 %4</font><br/>",
        [VOID_roster_title] call VOID_fnc_rosterEscape,
        _scope, _memberCount, if (VOID_roster_includeAI) then {"units"} else {"players"}
    ];
    private _rowIDs = keys _rows;
    _rowIDs sort true;
    private _lastSection = [];
    {
        (_rows get _x) params ["_side", "_heading", "_label", "_members"];
        private _section = [_side, _heading];
        if (_section isNotEqualTo _lastSection) then {
            private _headingText = [_heading] call VOID_fnc_rosterEscape;
            if (_allSides) then {_headingText = _headingText + " / " + str _side;};
            _html = _html + format ["<br/><font size='16' face='PuristaBold' color='#FFFFFF'>%1</font><br/>", _headingText];
            _lastSection = _section;
        };
        _members sort true;
        private _links = _members apply {_x select 2};
        _html = _html + format [
            "<font color='#E0E0E0'>%1 [%2]</font> %3<br/>",
            [_label] call VOID_fnc_rosterEscape, count _links, _links joinString ", "
        ];
    } forEach _rowIDs;
    if (_memberCount == 0) then {_html = _html + "<br/>No matching players yet.<br/>";};
    _html = _html + format [
        "<br/><font color='#B0BEC5'><img image='%1' width='14' height='18'/> Medic</font><br/><execute expression='with missionNamespace do {[-1,true] spawn VOID_fnc_rosterSelect;}'>Refresh</execute>",
        VOID_roster_medicIcon
    ];
    VOID_roster_rosterText = _html;
    VOID_roster_connectionIDs = _connectionIDs;
    call VOID_fnc_rosterRender;
};

VOID_fnc_rosterRender = {
    if (canSuspend) exitWith {isNil {call VOID_fnc_rosterRender;};};
    if (isNull player) exitWith {};
    call VOID_fnc_rosterEnsureRecords;
    private _visible = if (VOID_roster_selected >= 0) then {call VOID_fnc_rosterDetails} else {VOID_roster_rosterText};
    if (_visible != VOID_roster_lastText) then {
        player setDiaryRecordText [["roster", VOID_roster_records select 0], ["Roster", _visible]];
        VOID_roster_lastText = _visible;
    };
};

VOID_fnc_rosterSelect = {
    params ["_key", ["_refresh", false]];
    if (canSuspend) then {uiSleep 0.01;};
    VOID_roster_selected = _key;
    if (_refresh || {_key < 0}) then {call VOID_fnc_rosterRefresh;} else {call VOID_fnc_rosterRender;};
    // Re-select the single entry after the click handler has returned, so its new text displays.
    processDiaryLink (createDiaryLink ["roster", VOID_roster_records select 0, ""]);
};

waitUntil {uiSleep 0.1; !isNull player};
call VOID_fnc_rosterRefresh;
[] call VMF_fnc_signals;
addMissionEventHandler ["Map", {
    if (_this select 0) then {[] call VMF_fnc_signals};
}];
while {VOID_roster_running} do {
    // Stagger checks across clients. Steady state reads only a small list of human UIDs.
    uiSleep ((3 max VOID_roster_connectionCheckSeconds) + random 2);
    if (!isNull player) then {
        private _ids = call VOID_fnc_rosterConnections;
        if !(_ids isEqualTo VOID_roster_connectionIDs) then {
            // Let a newly created JIP body settle into its mission group before rebuilding.
            uiSleep (1 + random 1);
            call VOID_fnc_rosterRefresh;
        } else {
            // A JIP issue may arrive while its page is open. Read the saved summary only.
            if (VOID_roster_selected >= 0 || {!(VOID_roster_owner isEqualTo player)}) then {call VOID_fnc_rosterRender;};
        };
    };
};
