// Returns [short channel, long channel, callsign, text color, roster section].
// VMF_radio343 and VMF_radio148 override the group defaults.
params ["_group"];
private _placement = _this call VMF_fnc_rosterPlacement;
_placement params ["_section", "_label", "_textColor"];
private _channels = [_section] call VMF_fnc_radioPlanChannels;
if (!isNull _group) then {
    {
        _x params ["_variable", "_limit"];
        private _value = _group getVariable [_variable, -1];
        if (_value isEqualType 0 && {_value >= 1} && {_value <= _limit} && {_value == floor _value}) then {
            _channels set [_forEachIndex, _value];
        };
    } forEach [["VMF_radio343", 16], ["VMF_radio148", 5]];
};
_channels + [_label, _textColor, _section]
