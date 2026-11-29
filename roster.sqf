// Platoon roster and issued equipment for players and playable AI.
// Original roster by Skippy, adapted for The Void by Nillers.

if (!isServer && {!hasInterface}) exitWith {};

if (missionNamespace getVariable ["VMF_roster_running", false]) exitWith {};
VMF_roster_running = true;

params [["_initialUnit", objNull, [objNull]], ["_initialKit", [], [[]]]];
if (hasInterface && {_initialKit isEqualTo []}) then {
    waitUntil {!isNull player};
    _initialUnit = player;
    _initialKit = _initialUnit getVariable ["VMF_LoadoutStart", getUnitLoadout _initialUnit];
};

// Roster settings
VMF_roster_connectionCheckSeconds = missionNamespace getVariable ["VMF_roster_connectionCheckSeconds", 10];
VMF_roster_side = "PLAYER";          // "PLAYER", "ALL", west, east, independent, civilian.
VMF_roster_includeAI = true;
VMF_roster_colorMode = "CATEGORY";   // "CATEGORY" (or "SQUAD"): palette below. "SIDE": side colors.
VMF_roster_useRolePrefixes = true;   // Infer callsigns from slot descriptions.
VMF_roster_showRoleInRow = false;    // Role always appears when a name is selected.
VMF_roster_title = "Platoon Roster";
VMF_roster_medicIcon = "\A3\ui_f\data\map\vehicleicons\iconManMedic_ca.paa";

// Callsign categories are shared with standalone group tracking.
if (isNil "VMF_fnc_rosterDisplayLabel") then {
#include "bftGroup\rosterCallsigns.hpp"
};

// Shared roster headings and their map colors
VMF_roster_sectionGroups = [
    ["Weapons Squad",      "#F08231", ["MMG", "HMG", "MAT", "HAT", "Mortar", "Weapons"]],
    ["Armored Detachment", "#D96600", ["Sierra", "Mike", "Hammer"]],
    ["Air Support",        "#004C99", ["Phantom", "Reaper", "Ugly"]]
];
// Order the headings here. Groups and members within each heading follow the lobby.
VMF_roster_categoryOrder = missionNamespace getVariable ["VMF_roster_categoryOrder", [
    "Company HQ", "Platoon", "Alpha", "Bravo", "Charlie",
    "Platoon 2", "Delta", "Echo", "Foxtrot", "Weapons Squad",
    "Recon", "Logistics", "Medical", "Armored Detachment", "Air Support"
]];
// Fallback colors for custom group names
VMF_roster_customColors = ["#80ACD4", "#BA91CA", "#80BFB3", "#E9B079", "#E69BA7", "#BBC7CB", "#C4D9A9", "#E4DCA2"];

// Text never enters executable link expressions. Only stable numeric IDs do.
VMF_fnc_rosterEscape = {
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

VMF_fnc_rosterSideColor = {
    params ["_side"];
    switch (_side) do {
        case west: {"#004C99"};
        case east: {"#800000"};
        case independent: {"#008000"};
        case civilian: {"#660080"};
        default {"#B0BEC5"};
    }
};

VMF_fnc_rosterColor = {
    params ["_value", "_fallback"];
    if !(_value isEqualType "") exitWith {_fallback};
    // Supports the original group's color variable containing '#RRGGBB' in quotes.
    private _color = (_value splitString "'""") joinString "";
    private _chars = toArray (toUpper _color);
    if (count _chars != 7) exitWith {_fallback};
    if ((_chars select 0) != 35) exitWith {_fallback};
    private _valid = true;
    {
        if !(_x in [48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 65, 66, 67, 68, 69, 70]) then {
            _valid = false;
        };
    } forEach (_chars select [1, 6]);
    if (_valid) then {_color} else {_fallback}
};

VMF_fnc_rosterRole = {
    params ["_unit"];
    private _role = _unit getVariable ["VMF_rosterRole", ""];
    if (_role == "") then {_role = roleDescription _unit;};
    if (_role == "" && {!isNil "VMF_roster_lobbyRanks"}) then {
        private _entry = VMF_roster_lobbyRanks getOrDefault [[_unit] call VMF_fnc_rosterSlot, []];
        _role = _entry param [2, ""];
    };
    // Strip Eden's @Group suffix from the individual role.
    private _at = _role find "@";
    if (_at >= 0) then {_role = _role select [0, _at];};
    _role
};

// Assigned qualification, independent of temporary medical and repair facility bonuses.
VMF_fnc_rosterTraits = {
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

VMF_fnc_rosterKeywordCategory = {
    params ["_text"];
    private _words = " " + (((toUpper _text) splitString " -_:|@/()[],.") joinString " ") + " ";
    private _category = -1;
    private _matchedWords = 0;
    // Prefer "PLATOON 2" to "PLATOON", keeping category order for equally specific matches.
    {
        private _index = _forEachIndex;
        {
            if ((_words find (" " + _x + " ")) >= 0) then {
                private _length = count (_x splitString " ");
                if (_length > _matchedWords) then {
                    _matchedWords = _length;
                    _category = _index;
                };
            };
        } forEach (_x select 3);
    } forEach VMF_roster_categories;
    _category
};

VMF_fnc_rosterCustomColor = {
    params ["_heading", "_fallback"];
    if (VMF_roster_customColors isEqualTo []) exitWith {_fallback};
    private _hash = 0;
    {_hash = (_hash * 31 + _x) mod 65521;} forEach (toArray (toUpper _heading));
    VMF_roster_customColors select (_hash mod count VMF_roster_customColors)
};

// Extract a recognized group tag from a slot description without assigning that unit a row.
VMF_fnc_rosterRolePrefix = {
    params ["_role"];
    private _tokens = _role splitString " -:|@";
    private _prefix = _tokens param [0, ""];
    private _separator = _role find " - ";
    if (_separator >= 0) then {_prefix = _role select [0, _separator];};
    private _info = [_prefix] call VMF_fnc_rosterCategory;
    if ((_info select 0) < 0) then {
        _prefix = _tokens param [0, ""];
        _info = [_prefix] call VMF_fnc_rosterCategory;
    };
    // Accept a callsign split over two words, such as "Rp 1 Pilot".
    if (_separator < 0 && {count _tokens > 1}) then {
        private _candidate = _prefix + " " + (_tokens select 1);
        private _candidateInfo = [_candidate] call VMF_fnc_rosterCategory;
        if ((_candidateInfo select 0) >= 0) then {
            _prefix = _candidate;
            _info = _candidateInfo;
        };
    };
    [_prefix, _info select 0]
};

VMF_fnc_rosterSpecificLabel = {
    params ["_label", "_categoryIndex"];
    if (_categoryIndex < 0) exitWith {false};
    private _upper = toUpper _label;
    _upper != toUpper ((VMF_roster_categories select _categoryIndex) select 0) && {
        !(_upper in ["A", "B", "C", "D", "PILOT", "CREW"])
    }
};

// Resolve the callsign from the group ID, authored slot, or role prefix.
VMF_fnc_rosterGroupLabel = {
    params ["_group", ["_nativeLabel", ""], ["_roles", []], ["_slotLabel", ""]];
    private _live = !isNull _group;
    private _explicit = "";
    if (_live) then {
        _explicit = _group getVariable ["VMF_rosterLabel", ""];
        _nativeLabel = groupID _group;
    };
    if (_explicit != "") exitWith {_explicit};
    private _nativeIndex = ([_nativeLabel] call VMF_fnc_rosterCategory) select 0;
    if ([_nativeLabel, _nativeIndex] call VMF_fnc_rosterSpecificLabel) exitWith {_nativeLabel};
    private _defaultID = _nativeLabel == "" || {[_nativeLabel] call VMF_fnc_rosterDefaultID};
    if (!VMF_roster_useRolePrefixes && {!_defaultID}) exitWith {_nativeLabel};

    if (_live) then {
        private _members = units _group;
        private _leader = leader _group;
        if (!isNull _leader) then {_members = [_leader] + (_members - [_leader])};
        if (_defaultID) then {
            // Some clients expose only the individual role. The roster's authored slot index retains @Group.
            {
                private _raw = roleDescription _x;
                if ((_raw find "@") < 0 && {!isNil "VMF_roster_lobbyRanks"}) then {
                    private _rank = VMF_roster_lobbyRanks getOrDefault [[_x] call VMF_fnc_rosterSlot, []];
                    _raw = _rank param [2, _raw];
                };
                private _at = _raw find "@";
                if (_at >= 0 && {_at + 1 < count _raw}) exitWith {_slotLabel = _raw select [_at + 1]};
            } forEach _members;
        };
        if (_slotLabel == "") then {_roles = _members apply {[_x] call VMF_fnc_rosterRole}};
    };
    if (_defaultID && {_slotLabel != ""}) exitWith {_slotLabel};
    if (!VMF_roster_useRolePrefixes) exitWith {_nativeLabel};
    private _prefixes = _roles apply {[_x] call VMF_fnc_rosterRolePrefix};
    private _specific = _prefixes findIf {
        ([_x select 0, _x select 1] call VMF_fnc_rosterSpecificLabel) && {
            _nativeIndex < 0 || {(_x select 1) == _nativeIndex}
        }
    };
    if (_specific >= 0) exitWith {(_prefixes select _specific) select 0};
    if (_nativeIndex >= 0 || {!_defaultID}) exitWith {_nativeLabel};
    private _broad = _prefixes findIf {(_x select 1) >= 0};
    if (_broad >= 0) then {(_prefixes select _broad) select 0} else {_nativeLabel}
};

VMF_fnc_rosterPlacement = {
    // A vacant Eden group has no runtime object. Signals passes its authored label, side, and roles.
    params ["_group", ["_label", ""], ["_groupSide", sideUnknown], ["_slotRoles", []], ["_forMap", false]];
    private _nativeLabel = _label;
    private _categoryOverride = "";
    private _sectionOverride = "";
    private _overrideColor = "";
    if (!isNull _group) then {
        _label = [_group] call VMF_fnc_rosterGroupLabel;
        _nativeLabel = groupID _group;
        if (_nativeLabel == "" || {[_nativeLabel] call VMF_fnc_rosterDefaultID}) then {_nativeLabel = _label};
        _groupSide = side _group;
        _categoryOverride = _group getVariable ["VMF_rosterCategory", ""];
        _sectionOverride = _group getVariable ["VMF_rosterSquad", ""];
        _overrideColor = _group getVariable ["VMF_rosterColor", _group getVariable ["color", ""]];
    };
    if (_label == "") then {_label = "Ungrouped";};
    ([_label] call VMF_fnc_rosterCategory) params ["_categoryIndex", "_rowOrder"];
    _label = [_label, _categoryIndex, _forMap] call VMF_fnc_rosterDisplayLabel;
    // A broad squad name identifies its heading; the command group row is ASL/BSL/etc.
    if (_categoryIndex >= 0) then {
        private _category = VMF_roster_categories select _categoryIndex;
        private _heading = toUpper (_category select 0);
        if (_heading in ["COMPANY HQ", "PLATOON", "ALPHA", "BRAVO", "CHARLIE", "DELTA", "PLATOON 2", "ECHO", "FOXTROT"] && {toUpper _label == _heading}) then {
            _label = (_category select 2) select 0;
            _rowOrder = 0;
        };
    };
    if (_categoryOverride != "") then {
        _categoryIndex = ([_categoryOverride] call VMF_fnc_rosterCategory) select 0;
    } else {
        if (_categoryIndex < 0) then {_categoryIndex = [_label] call VMF_fnc_rosterKeywordCategory;};
        if (_categoryIndex < 0) then {
            if (!isNull _group) then {_slotRoles = (units _group) apply {[_x] call VMF_fnc_rosterRole};};
            private _assetCategories = _slotRoles apply {[_x] call VMF_fnc_rosterKeywordCategory};
            private _assetCategory = _assetCategories param [0, -1];
            if (_assetCategory >= 0 && {(_assetCategories findIf {_x != _assetCategory}) < 0}) then {
                _categoryIndex = _assetCategory;
            };
        };
    };
    private _section = _nativeLabel;
    private _color = [_groupSide] call VMF_fnc_rosterSideColor;
    if (_categoryOverride != "" && {_categoryIndex < 0}) then {_section = _categoryOverride;};
    if (_categoryIndex >= 0) then {
        private _category = VMF_roster_categories select _categoryIndex;
        _section = _category select 0;
        if (toUpper VMF_roster_colorMode != "SIDE") then {_color = _category select 1;};
    };
    if (_sectionOverride != "") then {
        _section = _sectionOverride;
        private _index = VMF_roster_categories findIf {toUpper (_x select 0) == toUpper _section};
        if (_index >= 0) then {
            _section = (VMF_roster_categories select _index) select 0;
            if (toUpper VMF_roster_colorMode != "SIDE") then {_color = (VMF_roster_categories select _index) select 1;};
        };
    };
    if (_section == "") then {_section = "Ungrouped";};
    if (toUpper _section == "WEAPONS") then {_section = "Weapons Squad";};

    // Apply the shared heading after any group overrides.
    private _sectionGroupIndex = VMF_roster_sectionGroups findIf {
        toUpper _section == toUpper (_x select 0) || {
            ((_x select 2) findIf {toUpper _x == toUpper _section}) >= 0
        }
    };
    private _categoryOrder = 0;
    if (_sectionGroupIndex >= 0) then {
        private _sectionGroup = VMF_roster_sectionGroups select _sectionGroupIndex;
        private _categories = _sectionGroup select 2;
        _categoryOrder = _categories findIf {toUpper _x == toUpper _section};
        if (_categoryOrder < 0 && {_categoryIndex >= 0}) then {
            private _categoryName = (VMF_roster_categories select _categoryIndex) select 0;
            _categoryOrder = _categories findIf {toUpper _x == toUpper _categoryName};
        };
        if (_categoryOrder < 0) then {_categoryOrder = count _categories;};
        _section = _sectionGroup select 0;
    };
    private _sectionOrder = VMF_roster_categoryOrder findIf {toUpper _x == toUpper _section};
    if (_sectionOrder < 0) then {_sectionOrder = 100;};
    if (_categoryIndex < 0 && {_sectionOrder == 100} && {toUpper VMF_roster_colorMode != "SIDE"}) then {
        _color = [_section, _color] call VMF_fnc_rosterCustomColor;
    };
    if (!isNull _group) then {_rowOrder = _group getVariable ["VMF_rosterOrder", _rowOrder];};
    _color = [_overrideColor, _color] call VMF_fnc_rosterColor;
    if (_sectionGroupIndex >= 0 && {toUpper VMF_roster_colorMode != "SIDE"}) then {
        _color = (VMF_roster_sectionGroups select _sectionGroupIndex) select 1;
    };
    private _textColor = if (isNil "VMF_fnc_rosterTextColor") then {_color} else {[_color] call VMF_fnc_rosterTextColor};
    private _categoryName = if (_categoryIndex >= 0) then {(VMF_roster_categories select _categoryIndex) select 0} else {""};
    if (_sectionGroupIndex >= 0) then {
        private _categories = (VMF_roster_sectionGroups select _sectionGroupIndex) select 2;
        _categoryName = _categories param [_categoryOrder, _categoryName];
    };
    [_section, _label, _textColor, _sectionOrder, _rowOrder, _categoryOrder, "#FFFFFF", _color, _categoryName]
};

VMF_fnc_rosterEquipmentName = {
    params ["_class", ["_root", "CfgWeapons"]];
    if (_class == "") exitWith {"None"};
    private _displayName = getText (configFile >> _root >> _class >> "displayName");
    if (_displayName == "") then {_displayName = _class;};
    [_displayName] call VMF_fnc_rosterEscape
};

// Corpses, virtual spectators/curators and headless clients never appear.
VMF_fnc_rosterEligible = {
    params ["_unit"];
    !isNull _unit && {alive _unit} && {_unit isKindOf "CAManBase"} && {
        !(_unit isKindOf "HeadlessClient_F")
    } && {!(_unit isKindOf "VirtualMan_F")} && {
        !(_unit isKindOf "VirtualSpectator_F")
    }
};

// Prefer the Eden variable name. Unnamed slots use an object identifier.
VMF_fnc_rosterSlot = {
    params ["_unit"];
    private _slot = _unit getVariable ["VMF_roster_slotKey", ""];
    if (_slot != "") exitWith {_slot};
    _slot = vehicleVarName _unit;
    if (_slot == "") then {
        private _id = if (isMultiplayer) then {netId _unit} else {str _unit};
        _slot = "object_" + (((toArray _id) apply {str _x}) joinString "_");
    } else {
        _slot = "eden_" + toLower _slot;
    };
    _unit setVariable ["VMF_roster_slotKey", _slot];
    _slot
};

VMF_fnc_rosterIdentity = {
    params ["_unit"];
    private _slot = [_unit] call VMF_fnc_rosterSlot;
    if (!isPlayer _unit && {isMultiplayer || {_unit != player}}) exitWith {["AI", _slot]};
    private _uid = if (isMultiplayer) then {getPlayerUID _unit} else {"LOCAL"};
    ["UID", if (_uid == "") then {""} else {_uid + "/" + _slot}]
};

// The Put magazine classes are fixed for the loaded mod set.
VMF_roster_putMagazines = [];
private _put = configFile >> "CfgWeapons" >> "Put";
{
    private _muzzle = if (_x == "this") then {_put} else {_put >> _x};
    {VMF_roster_putMagazines pushBackUnique _x;} forEach getArray (_muzzle >> "magazines");
} forEach getArray (_put >> "muzzles");

VMF_fnc_rosterBuildSnapshot = {
    params ["_unit", ["_placement", []]];
    if (_placement isEqualTo []) then {_placement = [group _unit] call VMF_fnc_rosterPlacement};
    private _role = [_unit] call VMF_fnc_rosterRole;
    if (_role == "") then {_role = "Role description unavailable";};
    private _title = name _unit;
    [
        [_title] call VMF_fnc_rosterEscape,
        [_placement select 0] call VMF_fnc_rosterEscape,
        [_placement select 1] call VMF_fnc_rosterEscape,
        [_role] call VMF_fnc_rosterEscape
    ]
};

// Read the issued Unit Loadout Array once. Containers identify cargo locations only.
VMF_fnc_rosterEquipment = {
    params ["_kit", ["_issued148s", 0]];
    private _lines = [];
    {
        _x params ["_label", "_index"];
        private _class = (_kit select _index) param [0, ""];
        _lines pushBack format ["%1: %2<br/>", _label, [_class] call VMF_fnc_rosterEquipmentName];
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
            if (_class in VMF_roster_putMagazines || {_type in ["Mine", "MineBounding", "MineDirectional"]}) then {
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
            private _name = [_x, _root] call VMF_fnc_rosterEquipmentName;
            private _count = _counts get _x;
            if (_count > 1) then {format ["%1 (x%2)", _name, _count]} else {_name}
        };
        _lines pushBack format ["%1: %2<br/>", _label, if (_names isEqualTo []) then {"None"} else {_names joinString ", "}];
    } forEach [["Explosives", _explosives, "CfgMagazines"], ["ACRE radios", _radios, "CfgWeapons"]];
    _lines joinString ""
};

// Index the Eden slots once to preserve lobby order across joins and respawns.
VMF_roster_lobbyRanks = createHashMap;
VMF_signalsAuthored = [];
VMF_roster_nextRow = 0;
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
                            VMF_roster_lobbyRanks set ["eden_" + toLower _name, [
                                VMF_roster_nextRow, _j, getText (_attributes >> "description"),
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
                            VMF_signalsAuthored pushBack [_side, VMF_roster_nextRow, _plan];
                        };
                    };
                    VMF_roster_nextRow = VMF_roster_nextRow + 1;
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
        private _slot = _old getVariable ["VMF_roster_slotKey", ""];
        if (_slot != "") then {_new setVariable ["VMF_roster_slotKey", _slot, true]};
    }];
    // Capture every initial AI kit before formatting any of the summaries.
    private _aiKits = [];
    isNil {
        {
            if ([_x] call VMF_fnc_rosterEligible) then {
                private _slot = [_x] call VMF_fnc_rosterSlot;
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
        _issued set [_slot, [_kit, _issued148s] call VMF_fnc_rosterEquipment];
    } forEach _aiKits;
    missionNamespace setVariable ["VMF_roster_aiEquipment", _issued, true];
};
if (!hasInterface) exitWith {};

VMF_fnc_rosterIssuedEquipment = {
    params ["_slot"];
    private _issued = missionNamespace getVariable "VMF_roster_aiEquipment";
    if (!isNil "_issued" && {_slot in _issued}) exitWith {_issued get _slot};
    missionNamespace getVariable ["VMF_roster_issued_" + _slot, ""]
};

private _slot = [_initialUnit] call VMF_fnc_rosterSlot;
_initialUnit setVariable ["VMF_roster_slotKey", _slot, true];
[_initialUnit] call VMF_fnc_issueCommandRadios;
if (([_slot] call VMF_fnc_rosterIssuedEquipment) == "") then {
    private _issued148s = _initialUnit getVariable ["VMF_commandIssueCount", 0];
    missionNamespace setVariable ["VMF_roster_issued_" + _slot, [_initialKit, _issued148s] call VMF_fnc_rosterEquipment, true];
};

VMF_roster_owner = objNull;
VMF_roster_records = [];
VMF_roster_registry = []; // [identity, slot, detail fields, row data, active, AI taken over, unit, last known traits].
VMF_roster_medicSymbol = format [" <img image='%1' width='14' height='18'/>", VMF_roster_medicIcon];
VMF_roster_seeded = false;
if (!isNil "VMF_fnc_queueRadioTuning") then {[player] call VMF_fnc_queueRadioTuning};
VMF_roster_selected = -1;
VMF_roster_lastText = "";
VMF_roster_rosterText = "";
VMF_roster_connectionIDs = [];

// Presence follows connected player IDs, including dead players.
VMF_fnc_rosterConnections = {
    if (! isMultiplayer) exitWith {if (isNull player) then {[]} else {[([player] call VMF_fnc_rosterIdentity) select 1]}};
    private _ids = [];
    {
        if (!isNull _x && {isPlayer _x} && {!(_x isKindOf "HeadlessClient_F")}) then {
            private _uid = ([_x] call VMF_fnc_rosterIdentity) select 1;
            if (_uid != "") then {_ids pushBackUnique _uid;};
        };
    } forEach allPlayers;
    _ids sort true;
    _ids
};

VMF_fnc_rosterEnsureRecords = {
    if (VMF_roster_owner isEqualTo player && {count VMF_roster_records == 1} && {
        player diarySubjectExists "roster"
    }) exitWith {};
    // This script owns the roster subject. Clear any respawn-inherited copy once.
    if (player diarySubjectExists "roster") then {player removeDiarySubject "roster";};
    player createDiarySubject ["roster", VMF_roster_title];
    private _roster = player createDiaryRecord [
        "roster", ["Roster", "Building roster..."], taskNull, "NONE", false
    ];
    VMF_roster_records = [_roster];
    VMF_roster_owner = player;
    VMF_roster_lastText = "";
};

// Follow the slot after respawn and keep its last known traits between bodies.
VMF_fnc_rosterEntryTraits = {
    params ["_entry"];
    private _slot = _entry select 1;
    private _unit = _entry select 6;
    if ((_slot find "eden_") == 0) then {
        _unit = missionNamespace getVariable [_slot select [5], _unit];
    };
    if (!isNull _unit && {alive _unit} && {([_unit] call VMF_fnc_rosterIdentity) isEqualTo (_entry select 0)}) then {
        _entry set [7, [_unit] call VMF_fnc_rosterTraits];
    };
    _entry select 7
};

VMF_fnc_rosterDetails = {
    private _back = "<execute expression='with missionNamespace do {[-1] spawn VMF_fnc_rosterSelect;}'>Back to Roster</execute>";
    private _html = _back + "<br/><br/>";
    if (VMF_roster_selected < 0) exitWith {_html + "Click a player name in the roster."};
    private _entry = VMF_roster_registry param [VMF_roster_selected, []];
    if (_entry isEqualTo []) exitWith {_html};
    private _equipment = [_entry select 1] call VMF_fnc_rosterIssuedEquipment;
    (_entry select 2) params ["_name", "_section", "_callsign", "_role"];
    ([_entry] call VMF_fnc_rosterEntryTraits) params ["_medical", "_engineering", "_eod"];
    private _marker = ["", VMF_roster_medicSymbol] select (_medical != "None");
    _html + format [
        "<font size='18' color='#E0E0E0'>%1</font>%2<br/>%3 / %4<br/><br/><font color='#B0BEC5'>ROLE</font><br/>%5<br/><br/><font color='#B0BEC5'>TRAITS</font><br/>Medical: %6<br/>Engineer: %7<br/>EOD: %8<br/><br/><font color='#B0BEC5'>EQUIPMENT</font><br/>",
        _name, _marker, _section, _callsign, _role, _medical, _engineering, _eod
    ] + (if (_equipment == "") then {"Starting equipment is being synchronized."} else {_equipment})
};

VMF_fnc_rosterRefresh = {
    // Keep the registry and diary in sync during UI clicks.
    if (canSuspend) exitWith {isNil {call VMF_fnc_rosterRefresh;};};
    if (isNull player) exitWith {};
    call VMF_fnc_rosterEnsureRecords;
    private _filter = VMF_roster_side;
    private _allSides = false;
    if (_filter isEqualType "") then {
        _allSides = toUpper _filter == "ALL";
        _filter = side group player;
    };
    private _candidates = + allPlayers;
    if (! isMultiplayer) then {_candidates pushBackUnique player;};
    if (VMF_roster_includeAI && {!VMF_roster_seeded}) then {
        {_candidates pushBackUnique _x} forEach (if (isMultiplayer) then {playableUnits} else {switchableUnits});
    };

    private _units = _candidates select {
        private _candidate = _x;
        private _identity = [_candidate] call VMF_fnc_rosterIdentity;
        private _human = (_identity select 0) == "UID";
        private _known = VMF_roster_registry findIf {(_x select 0) isEqualTo _identity};
        if (_known >= 0 && {_human}) then {(VMF_roster_registry select _known) set [6, _candidate]};
        _known < 0 && {!_human || {(_identity select 1) != ""}} && {
            ([_candidate] call VMF_fnc_rosterEligible) && {
                VMF_roster_includeAI || {_human}
            } && {
                _human || {!(_candidate getVariable ["VMF_roster_wasPlayer", false])}
            } && {_allSides || {side group _candidate == _filter}}
        }
    };
    private _groups = [];
    private _placements = [];
    // Reconcile human presence only. AI records are permanent once admitted.
    private _connectionIDs = call VMF_fnc_rosterConnections;
    {
        private _identity = _x select 0;
        _x set [4, if ((_identity select 0) == "AI") then {!(_x param [5, false])} else {(_identity select 1) in _connectionIDs}];
    } forEach VMF_roster_registry;
    {
        private _unit = _x;
        private _identity = [_unit] call VMF_fnc_rosterIdentity;
        private _human = (_identity select 0) == "UID";
        private _key = VMF_roster_registry findIf {(_x select 0) isEqualTo _identity};
        // Preserve original details across refreshes and reconnects.
        if (_key < 0) then {
            private _slot = [_unit] call VMF_fnc_rosterSlot;
            // Replace the AI entry when a player takes its slot.
            if (_human) then {
                private _aiKey = VMF_roster_registry findIf {(_x select 0) isEqualTo ["AI", _slot]};
                if (_aiKey >= 0) then {
                    (VMF_roster_registry select _aiKey) set [4, false];
                    (VMF_roster_registry select _aiKey) set [5, true];
                };
            };
            private _group = group _unit;
            private _side = side _group;
            private _rank = VMF_roster_lobbyRanks getOrDefault [_slot, []];
            private _rowID = _rank param [0, _group getVariable ["VMF_roster_localRow", -1]];
            if (_rowID < 0) then {
                // Unslotted additions join their group's row after the authored members.
                {
                    private _sibling = VMF_roster_lobbyRanks getOrDefault [[_x] call VMF_fnc_rosterSlot, []];
                    if (_sibling isNotEqualTo []) exitWith {_rowID = _sibling select 0};
                } forEach units _group;
                if (_rowID < 0) then {
                    _rowID = VMF_roster_nextRow;
                    VMF_roster_nextRow = VMF_roster_nextRow + 1;
                };
                _group setVariable ["VMF_roster_localRow", _rowID];
            };
            // Reuse the frozen row for a late joiner. Classify a group only for a new row.
            private _existing = VMF_roster_registry findIf {((_x select 3) select 2) == _rowID};
            private _placement = [];
            if (_existing >= 0) then {
                private _saved = (VMF_roster_registry select _existing) select 3;
                _side = _saved select 0;
                _placement = _saved select 1;
            } else {
                private _groupIndex = _groups find _group;
                if (_groupIndex < 0) then {
                    _groupIndex = _groups pushBack _group;
                    _placements pushBack ([_group] call VMF_fnc_rosterPlacement);
                };
                _placement = _placements select _groupIndex;
            };
            private _color = _placement select 2;
            _key = count VMF_roster_registry;
            private _name = [name _unit] call VMF_fnc_rosterEscape;
            private _link = format [
                "<font color='%2'><execute expression='with missionNamespace do {[%1] spawn VMF_fnc_rosterSelect;}'>%3</execute></font>",
                _key, _color, _name
            ];
            private _roleSuffix = "";
            if (VMF_roster_showRoleInRow && {isPlayer _unit || {_unit isEqualTo player}}) then {
                _roleSuffix = " (" + ([[_unit] call VMF_fnc_rosterRole] call VMF_fnc_rosterEscape) + ")";
            };
            VMF_roster_registry pushBack [
                _identity, _slot, [_unit, _placement] call VMF_fnc_rosterBuildSnapshot,
                [_side, _placement, _rowID, _link, _rank param [1, 1e9], _roleSuffix], true, false,
                _unit, [_unit] call VMF_fnc_rosterTraits
            ];
            if (_human) then {_unit setVariable ["VMF_roster_wasPlayer", true];};
        };
    } forEach _units;
    VMF_roster_seeded = true;

    // Refresh qualification icons alongside the cached roster rows.
    private _rows = createHashMap;
    private _memberCount = 0;
    {
        if (_x select 4) then {
            _memberCount = _memberCount + 1;
            (_x select 3) params ["_side", "_placement", "_rowID", "_link", "_memberOrder", "_roleSuffix"];
            private _medical = ([_x] call VMF_fnc_rosterEntryTraits) select 0;
            _link = _link + (["", VMF_roster_medicSymbol] select (_medical != "None")) + _roleSuffix;
            private _row = _rows getOrDefault [_rowID, []];
            if (_row isEqualTo []) then {
                _row = [_side, _placement select 0, _placement select 1, [], _placement select 3];
                _rows set [_rowID, _row];
            };
            (_row select 3) pushBack [_memberOrder, _forEachIndex, _link];
        };
    } forEach VMF_roster_registry;

    private _scope = if (_allSides) then {"All sides"} else {str _filter};
    private _html = format [
        "<font size='18' face='PuristaBold' color='#FFFFFF'>%1</font><br/><font color='#B0BEC5'>%2 | %3 %4</font><br/>",
        [VMF_roster_title] call VMF_fnc_rosterEscape,
        _scope, _memberCount, if (VMF_roster_includeAI) then {"units"} else {"players"}
    ];
    private _rowIDs = keys _rows;
    _rowIDs sort true;
    private _sides = [];
    private _sections = [];
    private _displayOrder = _rowIDs apply {
        (_rows get _x) params ["_side", "_heading", "", "", "_headingOrder"];
        private _section = [_side, _heading];
        _sides pushBackUnique _side;
        _sections pushBackUnique _section;
        [_sides find _side, _headingOrder, _sections find _section, _x]
    };
    _displayOrder sort true;
    private _lastSection = [];
    {
        (_rows get (_x select 3)) params ["_side", "_heading", "_label", "_members"];
        private _section = [_side, _heading];
        if (_section isNotEqualTo _lastSection) then {
            private _headingText = [_heading] call VMF_fnc_rosterEscape;
            if (_allSides) then {_headingText = _headingText + " / " + str _side;};
            _html = _html + format ["<br/><font size='16' face='PuristaBold' color='#FFFFFF'>%1</font><br/>", _headingText];
            _lastSection = _section;
        };
        _members sort true;
        private _links = _members apply {_x select 2};
        _html = _html + format [
            "<font color='#E0E0E0'>%1 [%2]</font> %3<br/>",
            [_label] call VMF_fnc_rosterEscape, count _links, _links joinString ", "
        ];
    } forEach _displayOrder;
    if (_memberCount == 0) then {_html = _html + "<br/>No matching players yet.<br/>";};
    _html = _html + format [
        "<br/><font color='#B0BEC5'><img image='%1' width='14' height='18'/> Medic</font><br/><execute expression='with missionNamespace do {[-1,true] spawn VMF_fnc_rosterSelect;}'>Refresh</execute>",
        VMF_roster_medicIcon
    ];
    VMF_roster_rosterText = _html;
    VMF_roster_connectionIDs = _connectionIDs;
    call VMF_fnc_rosterRender;
};

VMF_fnc_rosterRender = {
    if (canSuspend) exitWith {isNil {call VMF_fnc_rosterRender;};};
    if (isNull player) exitWith {};
    call VMF_fnc_rosterEnsureRecords;
    private _visible = if (VMF_roster_selected >= 0) then {call VMF_fnc_rosterDetails} else {VMF_roster_rosterText};
    if (_visible != VMF_roster_lastText) then {
        player setDiaryRecordText [["roster", VMF_roster_records select 0], ["Roster", _visible]];
        VMF_roster_lastText = _visible;
    };
};

VMF_fnc_rosterSelect = {
    params ["_key", ["_refresh", false]];
    if (canSuspend) then {uiSleep 0.01;};
    VMF_roster_selected = _key;
    if (_refresh || {_key < 0}) then {call VMF_fnc_rosterRefresh;} else {call VMF_fnc_rosterRender;};
    // Reopen the entry once the click handler has returned.
    processDiaryLink (createDiaryLink ["roster", VMF_roster_records select 0, ""]);
};

waitUntil {uiSleep 0.1; !isNull player};
call VMF_fnc_rosterRefresh;
[] call VMF_fnc_signals;
addMissionEventHandler ["Map", {
    if (_this select 0) then {[] call VMF_fnc_signals};
}];
while {VMF_roster_running} do {
    // Stagger connection checks across clients.
    uiSleep ((3 max VMF_roster_connectionCheckSeconds) + random 2);
    if (!isNull player) then {
        private _ids = call VMF_fnc_rosterConnections;
        if !(_ids isEqualTo VMF_roster_connectionIDs) then {
            // Let a joining player enter their group before rebuilding.
            uiSleep (1 + random 1);
            call VMF_fnc_rosterRefresh;
        } else {
            // A joining player may receive their equipment summary while this page is open.
            if (VMF_roster_selected >= 0 || {!(VMF_roster_owner isEqualTo player)}) then {call VMF_fnc_rosterRender;};
        };
    };
};
