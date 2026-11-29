// Populate the garage menu and handle fixed-pad or free-placement requests.
// Author: Scofer

params [
    ["_display", displayNull, [displayNull]],
    ["_spawnPos", objNull, [objNull]],
    ["_vehicleData", [], [[]]]
];

if (isNull _display) exitWith {};
if (_vehicleData isEqualTo []) exitWith {};

uiNamespace setVariable ["VMF_spawnVehicle_display", _display];

uiNamespace setVariable ["VMF_spawnVehicle_spawnPos", _spawnPos];
if (!isNull _spawnPos) then {
    // Show pad availability while the server retains authority over replacement.
    private _updatePad = {
        params ["_display", "_pad"];
        if (isNull _display) exitWith {};
        private _button = uiNamespace getVariable ["VMF_spawnVehicle_spawnButton", controlNull];
        private _label = uiNamespace getVariable ["VMF_spawnVehicle_currentVehicle", controlNull];
        if (isNull _pad) exitWith {_button ctrlEnable false};
        (_pad getVariable ["VMF_spawnerPadState", [objNull, 0]]) params ["_previous", "_revision"];
        private _near = nearestObjects [_pad, ["LandVehicle", "Air", "Ship"], 12];
        private _blocked = _near findIf {_x isNotEqualTo _previous || {crew _x isNotEqualTo []}} >= 0;
        private _message = "Spawn pad clear";
        if (_blocked) then {_message = "Clear the occupied or unrelated vehicle from the pad"};
        if (!_blocked && {_previous in _near}) then {_message = "The empty vehicle from this pad will be replaced"};
        _label ctrlSetStructuredText parseText _message;
        _button ctrlSetTooltip _message;
        _button ctrlEnable !_blocked;
        _display setVariable ["VMF_padRevision", _revision];
    };
    [_display, _spawnPos] call _updatePad;
    [{
        params ["_args", "_handler"];
        _args params ["_display", "_pad", "_update"];
        if (isNull _display) exitWith {[_handler] call CBA_fnc_removePerFrameHandler};
        [_display, _pad] call _update;
    }, 0.5, [_display, _spawnPos, _updatePad]] call CBA_fnc_addPerFrameHandler;
};

_display displayAddEventHandler ["Unload", {
    params ["_display", "_exitCode"];

    [_exitCode] call VMF_fnc_deInitSpawner;
}];

private _vehicleList = uiNamespace getVariable ["VMF_spawnVehicle_vehicleList", controlNull];
{
    private _listIndex = _vehicleList lbAdd (_x select 1);
} forEach _vehicleData;

private _lbSelChangedEH = _vehicleList ctrlAddEventHandler ["lbSelChanged", {
    params ["_control", "_lbCurSel"];

    private _lbLastSel = uiNamespace getVariable ["VMF_spawnVehicle_lbLastSel", -1];
    if (_lbCurSel == _lbLastSel) exitWith {};
    uiNamespace setVariable ["VMF_spawnVehicle_lbLastSel", _lbCurSel];

    private _vehicleData = (uiNamespace getVariable "VMF_spawnVehicle_vehicleData") select _lbCurSel;

    _vehicleData params [
        ["_vehicleClass", "", [""]],
        ["_vehicleName", "", [""]],
        ["_vehicleSeats", [0, 0, 0, 0, 0], [[]]],
        ["_components", [[], []], [[]]],
        ["_pylons", [], [[]]],
        ["_disableNVG", false, [false]],
        ["_disableThermals", false, [false]],
        ["_aceParams", [], [[]]],
        ["_aceCargo", [], [[]]],
        ["_vehicleCargo", [], [[]]],
        "",
        ["_camoSelection", [], [[]]]
    ];

    private _vehicleNameBox = uiNamespace getVariable ["VMF_spawnVehicle_vehicleName", controlNull];
    _vehicleNameBox ctrlSetText _vehicleName;

    private _vehicleImageBox = uiNamespace getVariable ["VMF_spawnVehicle_vehicleImage", controlNull];
    private _vehicleImage = getText (configFile >> "CfgVehicles" >> _vehicleClass >> "editorPreview");
    _vehicleImageBox ctrlSetText _vehicleImage;

    private _camoList = uiNamespace getVariable ["VMF_spawnVehicle_camoList", controlNull];
    lbClear _camoList;

    if (_camoSelection isEqualTo []) then {
        _camoList ctrlShow false;
    } else {
        _camoList ctrlShow true;
    };

    {
        private _camoClass = _x;
        private _camoName = getText (configFile >> "CfgVehicles" >> _vehicleClass >> "TextureSources" >> _camoClass >> "displayName");

        if (_camoName isEqualTo "") then { continue };

        private _comboIndex = _camoList lbAdd _camoName;
        _camoList lbSetData [_comboIndex, _camoClass];
    } forEach _camoSelection;
    _camoList lbSetCurSel 0;

    private _specTreeLeft = uiNamespace getVariable ["VMF_spawnVehicle_specTreeLeft", controlNull];
    tvClear _specTreeLeft;
    {
        _x params [
            ["_text", "", [""]],
            ["_image", "", [""]]
        ];
        private _itemIndex = _specTreeLeft tvAdd [[], _text];
        _specTreeLeft tvSetPicture [[_itemIndex], _image];
    } forEach _vehicleSeats;

    private _specTreeRight = uiNamespace getVariable ["VMF_spawnVehicle_specTreeRight", controlNull];
    tvClear _specTreeRight;
    {
        _x params [
            ["_text", "", [""]],
            ["_state", false, [false]]
        ];

        private _itemIndex = _specTreeRight tvAdd [[], _text];
        if (_state) then {
            _specTreeRight tvSetPicture [[_itemIndex], "#(rgb,8,8,3)color(0.2,0.4,0.2,1)"];
        } else {
            _specTreeRight tvSetPicture [[_itemIndex], "#(rgb,8,8,3)color(0.902,0.302,0.302,1)"];
        };
    } forEach _aceParams;

    _aceCargo params [
        ["_cargoWheels", 0, [-1]],
        ["_cargoTracks", 0, [-1]]
    ];

    if (_cargoWheels > 0) then {
        private _itemIndex = _specTreeRight tvAdd [[], format ["%1x Wheels", _cargoWheels]];
    };
    if (_cargoTracks > 0) then {
        private _itemIndex = _specTreeRight tvAdd [[], format ["%1x Tracks", _cargoTracks]];
    };

    private _inventoryList = uiNamespace getVariable ["VMF_spawnVehicle_inventoryList", controlNull];
    lbClear _inventoryList;

    {
        _x params [
            ["_item", "", [""]],
            ["_amount", 0, [-1]],
            ["_name", "", [""]],
            ["_image", "", [""]]
        ];

        private _itemIndex = _inventoryList lbAdd format ["%1x %2", _amount, _name];
        _inventoryList lbSetPicture [_itemIndex, _image];
    } forEach _vehicleCargo;
}];

private _spawnButton = uiNamespace getVariable ["VMF_spawnVehicle_spawnButton", controlNull];
private _spawnButtonEH = _spawnButton ctrlAddEventHandler ["buttonClick", {
    private _vehicleList = uiNamespace getVariable ["VMF_spawnVehicle_vehicleList", controlNull];
    private _listSelection = lbCurSel _vehicleList;
    private _vehicleData = (uiNamespace getVariable "VMF_spawnVehicle_vehicleData") select _listSelection;

    uiNamespace setVariable ["VMF_spawnVehicle_selectedIndex", _listSelection];

    _vehicleData params [
        ["_vehicleClass", "", [""]],
        ["_vehicleName", "", [""]],
        ["_vehicleSeats", [0, 0, 0, 0, 0], [[]]],
        ["_components", [[], []], [[]]],
        ["_pylons", [], [[]]],
        ["_disableNVG", false, [false]],
        ["_disableThermals", false, [false]],
        ["_aceParams", [], [[]]],
        ["_aceCargo", [], [[]]],
        ["_vehicleCargo", [], [[]]],
        "",
        ["_camoSelection", [], [[]]]
    ];

    _components params [
        "_vehicleTextures",
        "_vehicleAnimations"
    ];

    private _camoList = uiNamespace getVariable ["VMF_spawnVehicle_camoList", controlNull];
    private _selectedCamo = _camoList lbData (lbCurSel _camoList);
    if (_selectedCamo != "") then {_vehicleTextures = [_selectedCamo, 1]};
    uiNamespace setVariable ["VMF_spawnVehicle_selectedCamo", _selectedCamo];

    private _spawnPos = uiNamespace getVariable ["VMF_spawnVehicle_spawnPos", objNull];

    if (isNull _spawnPos) then {
        uiNamespace setVariable ["VMF_spawnVehicle_canSpawn", false];
        uiNamespace setVariable ["VMF_spawnVehicle_nextScan", 0];
        uiNamespace setVariable ["VMF_spawnVehicle_messageType", ""];
        private _displayVehicle = createVehicleLocal [_vehicleClass, [0, 0, 1000], [], 0, "NONE"];
        uiNamespace setVariable ["VMF_spawnVehicle_displayVehicle", _displayVehicle];
        _displayVehicle enableSimulation false;
        _displayVehicle allowDamage false;
        _displayVehicle lock true;
        _displayVehicle lockInventory true;
        _displayVehicle disableCollisionWith player;
        _displayVehicle hideObject true;
        _displayVehicle setPhysicsCollisionFlag false;

        [_displayVehicle, _vehicleTextures, _vehicleAnimations] call BIS_fnc_initVehicle;

        {
            _x params ["_index", "_name", "_turret", "_magazine", ["_ammo", -1]];
            _displayVehicle setPylonLoadout [_index, _magazine, true, _turret];
            if (_magazine != "" && {_ammo >= 0}) then {_displayVehicle setAmmoOnPylon [_index, _ammo]};
        } forEach _pylons;
        private _notice = findDisplay 46 ctrlCreate ["RscStructuredText", -1];
        _notice ctrlSetPosition [safeZoneX + safeZoneW * 0.3, safeZoneY + safeZoneH * 0.75, safeZoneW * 0.4, safeZoneH * 0.12];
        _notice ctrlCommit 0;
        uiNamespace setVariable ["VMF_spawnVehicle_notice", _notice];

        private _vehicleBoundaries = [_displayVehicle] call VMF_fnc_getVehicleBounds;

        private _keydownEH = findDisplay 46 displayAddEventHandler ["KeyDown", {
            params ["_display", "_key", "_shift", "_ctrl", "_alt"];
            private _return = false;

            if (_key isEqualTo 16) then { // Q
                uiNamespace setVariable ["VMF_spawnVehicle_keyQ", true];
                _return = true;
            };

            if (_key isEqualTo 18) then { // E
                uiNamespace setVariable ["VMF_spawnVehicle_keyE", true];
                _return = true;
            };

            if (_shift) then {
                uiNamespace setVariable ["VMF_spawnVehicle_keyShift", true];
            } else {
                uiNamespace setVariable ["VMF_spawnVehicle_keyShift", false];
            };

            if (_key in [28, 57]) then { // Enter or Space
                if !(uiNamespace getVariable ["VMF_spawnVehicle_canSpawn", false]) exitWith {};

                private _displayVehicle = uiNamespace getVariable ["VMF_spawnVehicle_displayVehicle", objNull];

                private _spawnPos = getPosATL _displayVehicle;
                private _spawnDir = getDir _displayVehicle;

                [3] call VMF_fnc_deInitSpawner;

                [player, uiNamespace getVariable "VMF_spawnVehicle_terminal",
                    uiNamespace getVariable "VMF_spawnVehicle_selectedIndex",
                    uiNamespace getVariable "VMF_spawnVehicle_selectedCamo", _spawnPos, _spawnDir, -1
                ] remoteExecCall ["VMF_fnc_spawnVehicle", 2];

                _return = true;
            };

            if (_key isEqualTo 1) then { // Escape
                [3] call VMF_fnc_deInitSpawner;
                _return = true;
            };

            _return
        }];
        uiNamespace setVariable ["VMF_spawnVehicle_keyDownEH", _keydownEH];

        private _keyUpEH = findDisplay 46 displayAddEventHandler ["KeyUp", {
            params ["_display", "_key", "_shift", "_ctrl", "_alt"];

            if (_key isEqualTo 16) then { // Q
                uiNamespace setVariable ["VMF_spawnVehicle_keyQ", false];
            };

            if (_key isEqualTo 18) then { // E
                uiNamespace setVariable ["VMF_spawnVehicle_keyE", false];
            };
        }];
        uiNamespace setVariable ["VMF_spawnVehicle_keyUpEH", _keyUpEH];

        private _fireActionEH = [
            player,
            "DefaultAction",
            "true",
            {}
        ] call ace_common_fnc_addActionEventHandler;
        uiNamespace setVariable ["VMF_spawnVehicle_fireActionEH", _fireActionEH];

        private _eachFrameEH = addMissionEventHandler ["EachFrame", {
            _thisArgs params [
                "_displayVehicle",
                "_vehicleBoundaries"
            ];

            private _messageType = uiNamespace getVariable ["VMF_spawnVehicle_messageType", "valid"];
            private _updateVehicle = false;

            if (!alive player || {isNull _displayVehicle} || {isNull findDisplay 46}) exitWith {
                [3] call VMF_fnc_deInitSpawner;
            };
            private _curPos = screenToWorld [0.5, 0.5];

            // Lift the preview slightly to give the spawned vehicle ground clearance.
            private _zPos = _curPos select 2;
            _zPos = _zPos + 0.3;
            _curPos set [2, _zPos];

            if (_curPos distance (getPos _displayVehicle) > 0.1) then {
                _updateVehicle = true;
            };

            private _vehicleDir = getDir _displayVehicle;
            if (uiNamespace getVariable ["VMF_spawnVehicle_keyQ", false]) then {
                if (uiNamespace getVariable ["VMF_spawnVehicle_keyShift", false]) then {
                    _vehicleDir = _vehicleDir - 5;
                } else {
                    _vehicleDir = _vehicleDir - 1;
                };
                _updateVehicle = true;
            };

            if (uiNamespace getVariable ["VMF_spawnVehicle_keyE", false]) then {
                if (uiNamespace getVariable ["VMF_spawnVehicle_keyShift", false]) then {
                    _vehicleDir = _vehicleDir + 5;
                } else {
                    _vehicleDir = _vehicleDir + 1;
                };
                _updateVehicle = true;
            };

            if (_updateVehicle) then {
                _displayVehicle setPos _curPos;
                _displayVehicle setDir _vehicleDir;
                _displayVehicle setVectorUp (surfaceNormal _curPos);
            };

            if (diag_tickTime >= (uiNamespace getVariable ["VMF_spawnVehicle_nextScan", 0])) then {
                uiNamespace setVariable ["VMF_spawnVehicle_nextScan", diag_tickTime + 0.2];
                private _terminal = uiNamespace getVariable ["VMF_spawnVehicle_terminal", objNull];
                if (isNull _terminal || {player distance _terminal >= 5}) exitWith {
                    _displayVehicle hideObject true;
                    _messageType = "terminalRange";
                    uiNamespace setVariable ["VMF_spawnVehicle_canSpawn", false];
                };
                if (_curPos distance player > 50) exitWith {
                    _displayVehicle hideObject true;
                    _messageType = "tooFar";
                    uiNamespace setVariable ["VMF_spawnVehicle_canSpawn", false];
                };

                private _collision = false;

                _displayVehicle getVariable "VMF_spawnVehicle_areaAxis" params [
                    "_xAxis",
                    "_yAxis"
                ];

                private _nearUnits = [getPosATL _displayVehicle, _xAxis, _yAxis, _vehicleDir, true] nearEntities [["CAManBase"], false, false];
                if (_nearUnits isNotEqualTo []) then {
                    _collision = true;
                    _displayVehicle hideObject true;
                    _messageType = "collisionUnit";
                    uiNamespace setVariable ["VMF_spawnVehicle_canSpawn", false];
                };

                if !(_collision) then {
                    {
                        _x params [
                            "_startPos",
                            "_endPos"
                        ];

                        if (lineIntersects [
                            _displayVehicle modelToWorldVisualWorld _startPos,
                            _displayVehicle modelToWorldVisualWorld _endPos,
                            _displayVehicle
                        ]) exitWith {
                            _collision = true;
                        };
                    } forEach _vehicleBoundaries;

                    if (_collision) then {
                        _displayVehicle hideObject true;
                        _messageType = "collisionObject";
                        uiNamespace setVariable ["VMF_spawnVehicle_canSpawn", false];
                    } else {
                        _displayVehicle hideObject false;
                        _messageType = "valid";
                        uiNamespace setVariable ["VMF_spawnVehicle_canSpawn", true];
                    };
                };
            };

            private _text = "";
            switch _messageType do {
                case "valid": {
                    _text = "<t size='.5'>Rotate: Q/E (Shift to speed up)<br/>Spawn: Space/Enter<br/>Quit: Esc</t>";
                };
                case "collisionObject": {
                    _text = "<t size='.5'>Rotate: Q/E (Shift to speed up)</t><br/><t color='#FF0000' size='.5'>Object Collision</t><br/><t size='.5'>Quit: Esc</t>";
                };
                case "collisionUnit": {
                    _text = "<t size='.5'>Rotate: Q/E (Shift to speed up)</t><br/><t color='#FF0000' size='.5'>Unit Collision</t><br/><t size='.5'>Quit: Esc</t>";
                };
                case "terminalRange": {
                    _text = "<t size='.5'>Move closer to the vehicle terminal<br/>Quit: Esc</t>";
                };
                case "tooFar": {
                    _text = "<t size='.5'>Rotate: Q/E (Shift to speed up)</t><br/><t color='#FF0000' size='.5'>Too far away</t><br/><t size='.5'>Quit: Esc</t>";
                };
            };

            if (_messageType != (uiNamespace getVariable ["VMF_spawnVehicle_messageType", ""])) then {
                private _notice = uiNamespace getVariable ["VMF_spawnVehicle_notice", controlNull];
                _notice ctrlSetStructuredText parseText _text;
                uiNamespace setVariable ["VMF_spawnVehicle_messageType", _messageType];
            };

            {
                if (_forEachIndex < 12) then {
                    _x params [
                        "_startPos",
                        "_endPos"
                    ];
                    drawLine3D [_displayVehicle modelToWorldVisual _startPos, _displayVehicle modelToWorldVisual _endPos, [1, 0, 0, 1]];
                };
            } forEach _vehicleBoundaries;
        },
        [
            _displayVehicle,
            _vehicleBoundaries
        ]];
        uiNamespace setVariable ["VMF_spawnVehicle_eachFrameEH", _eachFrameEH];
    } else {
        private _display = uiNamespace getVariable ["VMF_spawnVehicle_display", displayNull];
        [player, uiNamespace getVariable "VMF_spawnVehicle_terminal", _listSelection,
            _selectedCamo, [], 0, _display getVariable ["VMF_padRevision", -1]
        ] remoteExecCall ["VMF_fnc_spawnVehicle", 2];
    };

    private _display = uiNamespace getVariable ["VMF_spawnVehicle_display", displayNull];
    _display closeDisplay 1;
}];

private _closeButton = uiNamespace getVariable ["VMF_spawnVehicle_closeButton", controlNull];
private _closeButtonEH = _closeButton ctrlAddEventHandler ["buttonClick", {
    private _display = uiNamespace getVariable ["VMF_spawnVehicle_display", displayNull];
    _display closeDisplay 2;
}];

_vehicleList lbSetCurSel 0;
