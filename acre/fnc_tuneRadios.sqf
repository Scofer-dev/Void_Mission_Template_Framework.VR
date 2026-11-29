// Return true when the current burst of inventory changes needs no more retries.
private _unit = player;
if (isNull _unit || {!alive _unit} || {!local _unit} || {_unit isKindOf "VirtualMan_F"} ||
    {(call CBA_fnc_currentUnit) != _unit} || {_unit getVariable ["ace_spectator_isSet", false]}) exitWith {true};
if (isNil "VMF_radioRosterReady" || {!([_unit] call acre_api_fnc_isInitialized)}) exitWith {
    VMF_radioSettleFrame = -1;
    false
};
// Eden waits twice on the ACRE ID transition. A copied slot may still have its old group's channel.
if (VMF_radioSettleFrame < 0) then {VMF_radioSettleFrame = diag_frameNo + 3};
if (diag_frameNo < VMF_radioSettleFrame) exitWith {false};
if (!isNull (uiNamespace getVariable ["ace_arsenal_display", displayNull]) ||
    {!isNull (uiNamespace getVariable ["BIS_fnc_arsenal_display", displayNull])}) exitWith {true};

if (_unit getVariable ["VMF_commandIssueCount", -1] < 0) then {
    [_unit] call VMF_fnc_issueCommandRadios;
};

private _group = group _unit;
private _plan = [_group] call VMF_fnc_radioPlan;
_plan params ["_short", "_long"];
private _commandChannels = [_unit, _plan] call VMF_fnc_commandRadioChannels;
if (_commandChannels isEqualTo []) then {_commandChannels = [_long]};
private _primary = _commandChannels select 0;
private _assignment = [_unit, _group, _short, _long, _commandChannels];
if (_assignment isNotEqualTo VMF_radioAssignment) then {
    VMF_radioAssignment = _assignment;
    VMF_radioTuned = createHashMap;
};

// ACRE's list includes racks, spectator sets, and another player's external radio.
private _carriedItems = (items _unit + assignedItems _unit) apply {toLower _x};
private _radios = (([] call acre_api_fnc_getCurrentRadioList) apply {toLower _x}) arrayIntersect _carriedItems;
{if !(_x in _carriedItems) then {VMF_radioTuned deleteAt _x}} forEach keys VMF_radioTuned;

// Newly issued base classes still need IDs. ACRE's list can update a frame later.
private _ready = (_carriedItems findIf {
    toUpper _x in VMF_radioModels || {!(_x in _radios) && {[_x] call acre_api_fnc_isRadio}}
}) < 0;
private _pending = [];
private _new148s = [];
{
    private _id = _x;
    if !(_id in VMF_radioTuned) then {
        private _model = toUpper ([_id] call acre_api_fnc_getBaseRadio);
        if (_model in VMF_radioModels) then {
            private _current = [_id] call acre_api_fnc_getRadioChannel;
            if (_current < 1) then {
                _ready = false;
            } else {
                _pending pushBack [_id, _model, _current];
                if (_model == "ACRE_PRC148") then {_new148s pushBack [_id, _current]};
            };
        };
    };
} forEach _radios;

// Keep each carried radio's original assignment even if the player turned its dial.
// For two fresh sets, prefer the one Eden already placed on the requested channel.
private _newChannels = createHashMap;
private _covered = values VMF_radioTuned;
{
    private _channel = _x;
    if (_new148s isNotEqualTo [] && {!(["ACRE_PRC148", _channel] in _covered)}) then {
        private _index = _new148s findIf {(_x select 1) == _channel};
        if (_index < 0 && {_forEachIndex == 0} && {count _commandChannels == 2}) then {
            private _secondary = _commandChannels select 1;
            _index = _new148s findIf {(_x select 1) != _secondary};
        };
        private _radio = _new148s deleteAt (_index max 0);
        _newChannels set [_radio select 0, _channel];
    };
} forEach _commandChannels;

{
    _x params ["_id", "_model", "_current"];
    private _channel = switch (_model) do {
        case "ACRE_PRC343": {_short};
        case "ACRE_PRC148": {_newChannels getOrDefault [_id, _primary]};
        default {_long};
    };
    if (_current != _channel) then {[_id, _channel] call acre_api_fnc_setRadioChannel};
    if (([_id] call acre_api_fnc_getRadioChannel) == _channel) then {
        VMF_radioTuned set [_id, [_model, _channel]];
    } else {_ready = false};
} forEach _pending;
_ready
