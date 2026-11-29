// Build the local briefing from authored playable groups, including vacant lobby slots.
// Live group assignments take precedence and also add playable groups created after startup.
if (!hasInterface || {isNull player} || {isNil "VMF_signalsAuthored"}) exitWith {};
private _side = side group player;
private _rows = createHashMap;
{
    _x params ["_rowSide", "_rowID", "_plan"];
    if (_rowSide isEqualTo _side) then {_rows set [_rowID, _plan]};
} forEach VMF_signalsAuthored;

private _units = if (isMultiplayer) then {playableUnits + allPlayers} else {switchableUnits + [player]};
private _groups = [];
{
    if (side group _x isEqualTo _side && {[_x] call VOID_fnc_rosterEligible}) then {
        _groups pushBackUnique (group _x);
    };
} forEach _units;
private _liveRows = createHashMap;
private _nextRow = VOID_roster_nextRow;
{
    private _group = _x;
    private _rowID = -1;
    {
        private _rank = VOID_roster_lobbyRanks getOrDefault [[_x] call VOID_fnc_rosterSlot, []];
        if (_rank isNotEqualTo [] && {(_rank select 0) in _rows}) exitWith {_rowID = _rank select 0};
    } forEach units _group;
    private _plan = [_group] call VMF_fnc_radioPlan;
    if (_rowID < 0) then {
        _rows set [_nextRow, _plan];
        _nextRow = _nextRow + 1;
    } else {
        // A player can split off into a new group while their original group still exists.
        if (_rowID in _liveRows) then {
            _rows set [_nextRow, _plan];
            _nextRow = _nextRow + 1;
        } else {
            _rows set [_rowID, _plan];
            _liveRows set [_rowID, true];
        };
    };
} forEach _groups;

private _shortRows = createHashMap;
private _longRows = createHashMap;
private _rowIDs = keys _rows;
_rowIDs sort true;
{
    (_rows get _x) params ["_short", "_long", "_label", "_color", "_section"];
    // Display each shared section once per channel, using its roster color.
    private _name = switch (_section) do {
        case "Armored Detachment": {"Armor"};
        case "Air Support": {"Air"};
        case "Weapons Squad": {"Weapons"};
        default {_section};
    };
    if !(_short in _shortRows) then {_shortRows set [_short, []]};
    private _names = _shortRows get _short;
    if (_names findIf {(_x select 0) == _name} < 0) then {_names pushBack [_name, _color]};

    // On PLATOON, prefer the HQ's roster color over that of the first rifle squad.
    if (!(_long in _longRows) || {_long == 1 && {_section == "Platoon"}}) then {
        _longRows set [_long, _color];
    };
} forEach _rowIDs;

private _shortLines = [];
private _channels = keys _shortRows;
_channels sort true;
{
    private _names = (_shortRows get _x) apply {
        _x params ["_name", "_color"];
        format ["<font color='%1'>%2</font>", _color, [_name] call VOID_fnc_rosterEscape]
    };
    _shortLines pushBack format ["CH %1    %2", _x, _names joinString ", "];
} forEach _channels;

private _longLines = [];
_channels = keys _longRows;
_channels sort true;
{
    _longLines pushBack format ["CH %1    <font color='%2'>%3</font>", _x, _longRows get _x,
        VMF_radioNetNames param [_x - 1, ""]];
} forEach _channels;
private _page = [];
if (_shortLines isNotEqualTo []) then {
    private _shortTitle = [getMissionConfigValue ["VMF_shortRadioTitle", "PRC-343"]] call VOID_fnc_rosterEscape;
    private _longTitle = [getMissionConfigValue ["VMF_longRadioTitle", "PRC-148"]] call VOID_fnc_rosterEscape;
    _page pushBack format ["<font size='18' face='PuristaBold'>%1</font><br/>%2", _shortTitle, _shortLines joinString "<br/>"];
    _page pushBack format ["<font size='18' face='PuristaBold'>%1</font><br/>%2", _longTitle, _longLines joinString "<br/>"];
} else {
    _page pushBack "No playable groups on this side.";
};
if ([player] call VOID_fnc_rosterEligible) then {
    private _remaining = player getVariable ["VMF_diaryRadiosLeft", floor (getMissionConfigValue ["VMF_spareRadioLimit", -1])];
    private _actions = ["<font size='18' face='PuristaBold'>ADDITIONAL RADIOS</font>"];
    if (_remaining != 0) then {
        _actions pushBack "Taking a radio notifies the session admin.";
        _actions pushBack "<execute expression='with missionNamespace do {[""ACRE_PRC343"", [], true] call VMF_fnc_addRadio;}'>Take a PRC-343</execute>";
        _actions pushBack "<execute expression='with missionNamespace do {[""ACRE_PRC148"", [], true] call VMF_fnc_addRadio;}'>Take a PRC-148</execute>";
    };
    if (_remaining >= 0) then {_actions pushBack format ["Spare radios remaining this life: %1", _remaining]};
    _page pushBack (_actions joinString "<br/>");
};
private _html = _page joinString "<br/><br/>";
private _subject = "VMF_signals";
private _title = "Channels and Radios";
if (player isNotEqualTo (missionNamespace getVariable ["VMF_signalsOwner", objNull]) || {!(player diarySubjectExists _subject)}) exitWith {
    if (player diarySubjectExists _subject) then {player removeDiarySubject _subject};
    player createDiarySubject [_subject, "Signals"];
    VMF_signalsRecord = player createDiaryRecord [_subject, [_title, _html], taskNull, "NONE", false];
    VMF_signalsOwner = player;
    VMF_signalsText = _html;
};
if (_html != VMF_signalsText) then {
    player setDiaryRecordText [[_subject, VMF_signalsRecord], [_title, _html]];
    VMF_signalsText = _html;
};
