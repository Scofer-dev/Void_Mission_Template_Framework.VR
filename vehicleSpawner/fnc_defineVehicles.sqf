// Save synchronized Eden vehicle templates to a server-side pool before registering a terminal.
// [playerVehicles, "playerVehicles"] call VMF_fnc_defineVehicles;
// Author: Scofer

if (!isServer || {isRemoteExecuted && {remoteExecutedOwner != 2}}) exitWith {};

params [
    ["_syncObject", objNull, [objNull]],
    ["_poolName", "Vehicles", [""]],
    ["_disableNVG", false, [false]],
    ["_disableThermals", false, [false]],
    ["_defineInit", {}, [{}]],
    ["_deleteVehicles", true, [true]]
];

if (isNull _syncObject) exitWith {
    ["No object synchronised to vehicles passed to VMF_fnc_defineVehicles"] call BIS_fnc_error;
};

private _vehicleSync = synchronizedObjects _syncObject;
if (_vehicleSync isEqualTo []) exitWith {
    ["No vehicles synchronised to object passed to VMF_fnc_defineVehicles"] call BIS_fnc_error;
};

private _poolName = "VMF_vehiclePool_" + _poolName;

private _vehicleArray = localNamespace getVariable [_poolName, []];
{
    private _vehicle = _x;
    private _vehicleClass = typeOf _x;

    private _simulation = toLower getText (configFile >> "CfgVehicles" >> _vehicleClass >> "simulation");
    if !(_simulation in ["car", "carx", "tank", "tankx", "helicopter", "helicopterx", "helicopterrtd", "airplane", "airplanex", "ship", "shipx", "submarinex"]) then {
        ["Invalid object: %1 passed to VMF_fnc_defineVehicles", _x] call BIS_fnc_error;
        continue;
    };

    private _vehicleName = _vehicle getVariable ["VMF_vehicleName", getText (configFile >> "CfgVehicles" >> _vehicleClass >> "displayName")];

    private _vehicleSeats = [
        [format ["Driver Seats: %1", count (fullCrew [_vehicle, "driver", true])], "a3\ui_f\data\igui\cfg\commandbar\imagedriver_ca.paa"],
        [format ["Commander Seats: %1", count (fullCrew [_vehicle, "commander", true])], "a3\ui_f\data\igui\cfg\commandbar\imagecommander_ca.paa"],
        [format ["Gunner Seats: %1", count (fullCrew [_vehicle, "gunner", true])], "a3\ui_f\data\igui\cfg\commandbar\imagegunner_ca.paa"],
        [format ["FFV Seats: %1", count (fullCrew [_vehicle, "turret", true])], "a3\ui_f\data\igui\cfg\actions\obsolete\ui_action_manualfire_ca.paa"],
        [format ["Cargo Seats: %1", count (fullCrew [_vehicle, "cargo", true])], "a3\ui_f\data\igui\cfg\commandbar\imagecargo_ca.paa"]
    ];

    private _components = [_vehicle] call BIS_fnc_getVehicleCustomization;
    private _baseCamo = (_components param [0, []]) param [0, ""];
    private _camoSelection = [_baseCamo] + (_vehicle getVariable ["VMF_camoSelection", []]);
    _camoSelection = (_camoSelection arrayIntersect _camoSelection) select {
        _x isEqualType "" && {_x != ""} && {isClass (configOf _vehicle >> "TextureSources" >> _x)}
    };
    // Omit engine-only pod object handles and retain the authored ammo count.
    private _pylons = (getAllPylonsInfo _vehicle) apply {_x select [0, 5]};

    private _repairParams = ["Repair Vehicle", _vehicle call ace_repair_fnc_isRepairVehicle];

    private _isRearm = false;
    private _rearmSupply = -1;
    if (isNil {_vehicle getVariable "ace_rearm_issupplyvehicle"}) then {
        if (isNumber (configOf _vehicle >> "ace_rearm_defaultSupply")) then {
            _isRearm = true;
            _rearmSupply = getNumber (configOf _vehicle >> "ace_rearm_defaultSupply");
        };
    } else {
        if (_vehicle getVariable "ace_rearm_currentSupply" != -1) then {
            _isRearm = true;
            _rearmSupply = _vehicle getVariable "ace_rearm_currentsupply";
        };
    };
    private _rearmParams = ["Rearm Vehicle", _isRearm, _rearmSupply];

    private _isRefuel = false;
    private _fuelCapacity = _vehicle call ace_refuel_fnc_getCapacity;
    if (_fuelCapacity > -1 || {_fuelCapacity == -10}) then {
        _isRefuel = true;
    };
    private _refuelParams = ["Refuel Vehicle", _isRefuel, _fuelCapacity];

    private _isMedical = false;
    if (isNil {_vehicle getVariable "ace_medical_isMedicalVehicle"}) then {
        if (getNumber (configOf _vehicle >> "attendant") == 1) then {
            _isMedical = true
        };
    } else {
        _isMedical = _vehicle getVariable "ace_medical_isMedicalVehicle";
    };
    private _medicalParams = ["Medical Vehicle", _isMedical];

    private _aceParams = [
        _repairParams,
        _rearmParams,
        _refuelParams,
        _medicalParams
    ];

    private _loadedWheels = _vehicle getVariable ["ace_repair_editorLoadedWheels", -1];
    if (_loadedWheels isEqualTo -1) then {
        _loadedWheels = parseNumber (_vehicle isKindOf "Car");
    };

    private _loadedTracks = _vehicle getVariable ["ace_repair_editorLoadedTracks", -1];
    if (_loadedTracks isEqualTo -1) then {
        _loadedTracks = parseNumber (_vehicle isKindOf "Tank");
    };

    private _aceCargo = [
        _loadedWheels,
        _loadedTracks,
        _vehicle getVariable ["ace_cargo_space", -1]
    ];

    private _vehicleCargo = [];
    {
        private _item = _x;

        private _arrayIndex = _vehicleCargo findIf {_x select 0 == _item};

        if (_arrayIndex == -1) then {
            private _itemName = "";
            private _itemImage = "";

            {
                private _configPath = (configFile >> _x >> _item);
                if (isClass (_configPath)) exitWith {
                    _itemName = getText (_configPath >> "displayName");
                    _itemImage = getText (_configPath >> "picture");
                };
            } forEach ["CfgWeapons", "CfgMagazines", "CfgVehicles"];

            _vehicleCargo pushBackUnique [_item, 1, _itemName, _itemImage];
        } else {
            private _itemAmount = (_vehicleCargo select _arrayIndex) select 1;
            _itemAmount = _itemAmount + 1;
            [_vehicleCargo, [_arrayIndex, 1], _itemAmount] call BIS_fnc_setNestedElement;
        };
    } forEach (weaponCargo _vehicle + magazineCargo _vehicle + itemCargo _vehicle + backpackCargo _vehicle);

    private _vehicleInit = [
        _defineInit,
        _vehicle getVariable ["VMF_vehicleInit", {}]
    ];

    _vehicleArray pushBack [
        _vehicleClass,
        _vehicleName,
        _vehicleSeats,
        _components,
        _pylons,
        _disableNVG,
        _disableThermals,
        _aceParams,
        _aceCargo,
        _vehicleCargo,
        _vehicleInit,
        _camoSelection
    ];

    if (_deleteVehicles) then {
        deleteVehicle _x;
    };
} forEach _vehicleSync;

localNamespace setVariable [_poolName, _vehicleArray];

_vehicleArray
