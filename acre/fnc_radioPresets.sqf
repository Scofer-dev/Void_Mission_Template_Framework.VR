// Each machine defines identical presets. ACRE copies one into a radio when it issues its ID.
if (missionNamespace getVariable ["VMF_radioPresetsReady", false]) exitWith {true};
VMF_radioNetNames = ["PLATOON", "AIR", "ARMOR", "COMPANY", "LOGISTICS"];
VMF_radioSides = [west, east, independent, civilian];
VMF_radioCommandBases = [30, 40, 50, 60];
VMF_radioPresetNames = ["VMF_WEST", "VMF_EAST", "VMF_INDEPENDENT", "VMF_CIVILIAN"];
VMF_radioModels = ["ACRE_PRC343", "ACRE_PRC148", "ACRE_PRC152", "ACRE_PRC117F"];

// Mission preInit can precede ACRE's own preset registration. postInit retries this function.
if (isNil "acre_api_fnc_copyPreset" || {isNil "acre_sys_data_radioPresets"}) exitWith {false};
private _ready = true;
{
    private _model = _x;
    if (!isNil {[_model, "default"] call acre_api_fnc_getPresetData}) then {
        {
            private _preset = _x;
            private _sideIndex = _forEachIndex;
            if ([_model, "default", _preset] call acre_api_fnc_copyPreset) then {
                private _is343 = _model == "ACRE_PRC343";
                private _count = if (_is343) then {16} else {count VMF_radioNetNames};
                // Older ACRE builds derive the 343 receive frequency from its transmit field.
                private _hasRX = !_is343 || {!isNil {[_model, _preset, 1, "frequencyRX"] call acre_api_fnc_getPresetChannelField}};
                for "_channel" from 1 to _count do {
                    private _offset = _channel - 1;
                    private _frequency = if (_is343) then {
                        2400 + 0.8 * _sideIndex + 0.01 * _offset
                    } else {
                        (VMF_radioCommandBases select _sideIndex) + _offset
                    };
                    if !([_model, _preset, _channel, "frequencyTX", _frequency] call acre_api_fnc_setPresetChannelField) then {_ready = false};
                    if (_hasRX && {!([_model, _preset, _channel, "frequencyRX", _frequency] call acre_api_fnc_setPresetChannelField)}) then {_ready = false};
                    if (!_is343 && {!([_model, _preset, _channel, "label", VMF_radioNetNames select _offset] call acre_api_fnc_setPresetChannelField)}) then {_ready = false};
                };
            } else {_ready = false};
        } forEach VMF_radioPresetNames;
    } else {_ready = false};
} forEach VMF_radioModels;

VMF_radioPresetsReady = _ready;
_ready
