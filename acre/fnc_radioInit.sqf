// Register presets on all machines. Only the owning client selects channels on carried radios.
if (isNil "acre_api_fnc_setRadioChannel" || {isNil "CBA_fnc_addPlayerEventHandler"}) exitWith {};
if !(call VMF_fnc_radioPresets) exitWith {diag_log "[VMF Radios] ACRE did not register the required presets."};
if (!hasInterface) exitWith {};

VMF_radioSideIndex = -1;
VMF_radioWorker = -1;
VMF_radioAssignment = [];
VMF_radioTuned = createHashMap;

VMF_fnc_queueRadioTuning = {
    params ["_unit"];
    if (isNull _unit || {_unit != player} || {!local _unit} || {!alive _unit} || {_unit isKindOf "VirtualMan_F"}) exitWith {};

    private _sideIndex = VMF_radioSides find (side group _unit);
    if (_sideIndex < 0) exitWith {};
    if (_sideIndex != VMF_radioSideIndex) then {
        private _preset = VMF_radioPresetNames select _sideIndex;
        {[_x, _preset] call acre_api_fnc_setPreset} forEach VMF_radioModels;
        VMF_radioSideIndex = _sideIndex;
    };

    // Allow the native Eden setup to finish after the last pending ID arrives.
    VMF_radioSettleFrame = -1;
    VMF_radioSetupDeadline = diag_tickTime + 30;
    if (VMF_radioWorker >= 0) exitWith {};
    VMF_radioWorker = [{
        params ["", "_handler"];
        if (diag_tickTime >= VMF_radioSetupDeadline || {call VMF_fnc_tuneRadios}) then {
            [_handler] call CBA_fnc_removePerFrameHandler;
            VMF_radioWorker = -1;
        };
    }, 0.35] call CBA_fnc_addPerFrameHandler;
};

{[_x, VMF_fnc_queueRadioTuning] call CBA_fnc_addPlayerEventHandler} forEach ["unit", "group", "loadout"];
["ace_arsenal_displayClosed", {[player] call VMF_fnc_queueRadioTuning}] call CBA_fnc_addEventHandler;
[missionNamespace, "arsenalClosed", {[player] call VMF_fnc_queueRadioTuning}] call BIS_fnc_addScriptedEventHandler;
[player] call VMF_fnc_queueRadioTuning;
