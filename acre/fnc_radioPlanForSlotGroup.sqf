// A playable Eden group can have no runtime group if every slot is vacant with AI disabled.
// Read its callsign as data. A slot description such as "Squad Leader@Alpha" is a fallback.
params ["_entry", "_side"];
private _label = "";
{
    if (toLower getText (_x >> "property") == "groupid") exitWith {
        _label = getText (_x >> "Value" >> "data" >> "value");
    };
} forEach ("true" configClasses (_entry >> "CustomAttributes"));

private _roles = [];
private _slotLabel = "";
{
    private _role = getText (_x >> "Attributes" >> "description");
    private _at = _role find "@";
    if (_at >= 0) then {
        if (_slotLabel == "") then {_slotLabel = _role select [_at + 1]};
        _role = _role select [0, _at];
    };
    _roles pushBack _role;
} forEach ("getText (_x >> 'dataType') == 'Object'" configClasses (_entry >> "Entities"));
_label = [grpNull, _label, _roles, _slotLabel] call VOID_fnc_rosterGroupLabel;
if (_label == "") then {_label = format ["Group %1", getNumber (_entry >> "id")]};
[grpNull, _label, _side, _roles] call VMF_fnc_radioPlan
