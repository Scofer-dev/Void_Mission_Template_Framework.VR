/*
    Clients request a server-registered selection:
      [caller, terminal, index, camo, freePosition, freeDirection, padRevision]
    Trusted server scripts may still call [position, direction, definition] locally.
*/
if (!isServer) exitWith {};
private _vehicle = objNull;
private _vehicleData = [];
private _camo = "";
private _caller = objNull;
private _request = _this;
private _sender = if (isRemoteExecuted) then {remoteExecutedOwner} else {2};

private _reserve = {
    private _spawnPos = [];
    private _spawnDir = 0;
    private _pad = objNull;
    private _padState = [];
    private _previous = objNull;
    private _isRequest = (_request param [0, objNull]) isEqualType objNull;
    private _error = "";
    if (_isRequest) then {
        _request params ["_requester", ["_target", objNull, [objNull]], ["_index", -1, [0]],
            ["_selectedCamo", "", [""]], ["_position", [], [[]]], ["_direction", 0, [0]],
            ["_revision", -1, [0]]];
        if (isNull _requester || {!isPlayer _requester} || {!alive _requester} ||
            {isMultiplayer && {owner _requester != _sender}}) exitWith {_error = "Invalid requester."};
        _caller = _requester;
        private _registry = localNamespace getVariable ["VMF_vehicleTerminals", []];
        private _entryIndex = _registry findIf {!isNull _target && {(_x select 0) isEqualTo _target}};
        if (_entryIndex < 0 || {_caller distance _target >= 5}) exitWith {_error = "Move closer to the vehicle terminal."};
        (_registry select _entryIndex) params ["", "_poolKey", "_registeredPad", "_fixed", "_condition", "_state"];
        if !((_caller call _condition) isEqualTo true) exitWith {_error = "Vehicle terminal access denied."};
        private _pool = localNamespace getVariable [_poolKey, []];
        if (!finite _index || {_index < 0} || {_index >= count _pool} || {_index != floor _index}) exitWith {_error = "Invalid vehicle selection."};
        _vehicleData = _pool select _index;
        if (_selectedCamo != "" && {!(_selectedCamo in (_vehicleData select 11))}) exitWith {_error = "Invalid camouflage selection."};
        _camo = _selectedCamo;
        if (_fixed) then {
            if (isNull _registeredPad) exitWith {_error = "The spawn pad is unavailable."};
            _pad = _registeredPad;
            _padState = _state;
            if (_revision != (_state select 1)) exitWith {_error = "The pad changed. Open the terminal and try again."};
            _spawnPos = getPosATL _pad;
            _spawnDir = getDir _pad;
            private _near = nearestObjects [_pad, ["LandVehicle","Air","Ship"], 12];
            _previous = _state select 0;
            if !(_previous in _near) then {_previous = objNull};
            if (_near findIf {_x isNotEqualTo _previous || {crew _x isNotEqualTo []}} >= 0) exitWith {
                _error = "Clear the spawn pad. An occupied or unrelated vehicle is nearby.";
            };
        } else {
            if (count _position != 3 || {!(_position isEqualTypeAll 0)} ||
                {_position findIf {!finite _x} >= 0} || {!finite _direction} ||
                {_caller distance _position > 50}) exitWith {_error = "Choose a position within 50 meters."};
            _spawnPos = +_position;
            _spawnDir = _direction;
        };
    } else {
        if (_sender != 2) exitWith {_error = "Invalid vehicle request."};
        _request params [["_position", [], [[]]], ["_direction", 0, [0]], ["_definition", [], [[]]]];
        if (count _position != 3 || {_definition isEqualTo []}) exitWith {_error = "Invalid server vehicle definition."};
        _spawnPos = +_position;
        _spawnDir = _direction;
        _vehicleData = _definition;
    };
    if (_error != "") exitWith {_error};

    // Reserve and check the actual footprint without yielding to another request.
    _vehicle = createVehicle [_vehicleData select 0, [0,0,1000], [], 0, "CAN_COLLIDE"];
    if (isNull _vehicle) exitWith {"Could not create the selected vehicle."};
    _vehicle allowDamage false;
    _vehicle enableSimulationGlobal false;
    _vehicle setDir _spawnDir;
    _vehicle setVectorUp (surfaceNormal _spawnPos);
    _vehicle setPosATL _spawnPos;
    if (_isRequest) then {
        private _bounds = [_vehicle] call VMF_fnc_getVehicleBounds;
        (_vehicle getVariable "VMF_spawnVehicle_areaAxis") params ["_width", "_length"];
        private _footprint = [getPosATL _vehicle, _width, _length, _spawnDir, true];
        if ((_footprint nearEntities [["CAManBase"], false, true, false]) isNotEqualTo []) then {
            _error = "A person is inside the vehicle footprint.";
        };
        if (_error == "" && {_bounds findIf {
            private _hits = lineIntersectsSurfaces [
                _vehicle modelToWorldWorld (_x select 0), _vehicle modelToWorldWorld (_x select 1),
                _vehicle, _previous, true, -1, "GEOM", "NONE"
            ];
            // Terrain has no object. A fixed pad may have its own physical mesh.
            _hits findIf {
                _x params ["", "", "_hitObject", "_parentObject"];
                !isNull _hitObject && {_hitObject isNotEqualTo _pad} && {_parentObject isNotEqualTo _pad || {isNull _pad}}
            } >= 0
        } >= 0}) then {_error = "The spawn position is obstructed."};
    };
    if (_error != "") exitWith {deleteVehicle _vehicle; _vehicle = objNull; _error};

    if (!isNull _pad) then {
        if (!isNull _previous) then {deleteVehicle _previous};
        _padState set [0, _vehicle];
        _padState set [1, (_padState select 1) + 1];
        _pad setVariable ["VMF_spawnerPadState", +_padState, true];
    };
    ""
};
private _error = "";
isNil {_error = call _reserve};
if (_error != "" || {isNull _vehicle}) exitWith {
    if (!isNull _caller) then {_error remoteExecCall ["systemChat", _caller]};
};

_vehicleData params [
    ["_vehicleClass","",[""]],
    ["_vehicleName","",[""]],
    ["_vehicleSeats",[0,0,0,0,0],[[]]],
    ["_components",[[],[]],[[]]],
    ["_pylons",[],[[]]],
    ["_disableNVG",false,[false]],
    ["_disableThermals",false,[false]],
    ["_aceParams",[],[[]]],
    ["_aceCargo",[],[[]]],
    ["_vehicleCargo",[],[[]]],
    ["_vehicleInit",[{},{}],[[]]]
];

_components params [
    "_vehicleTextures",
    "_vehicleAnimations"
];

if (_camo != "") then {_vehicleTextures = [_camo, 1]};
[_vehicle,_vehicleTextures,_vehicleAnimations] call BIS_fnc_initVehicle;

_vehicle disableNVGEquipment _disableNVG;
_vehicle disableTIEquipment _disableThermals;

{
    _x params ["_index", "_name", "_turret", "_magazine", ["_ammo", -1]];
    _vehicle setPylonLoadout [_index, _magazine, true, _turret];
    if (_magazine != "" && {_ammo >= 0}) then {_vehicle setAmmoOnPylon [_index, _ammo]};
} forEach _pylons;


_aceParams params [
    "_repairParams",
    "_rearmParams",
    "_refuelParams",
    "_medicalParams"
];

if (_repairParams select 1) then {
    _vehicle setVariable ["ACE_isRepairVehicle",1,true];
};

if (_rearmParams select 1) then {
    [_vehicle,_rearmParams select 2,true] call ace_rearm_fnc_makeSource;
};

if (_refuelParams select 1) then {
    [_vehicle,_refuelParams select 2] call ace_refuel_fnc_makeSource;
};

if (_medicalParams select 1) then {
    _vehicle setVariable ["ace_medical_isMedicalVehicle",true,true];
};

_aceCargo params [
    ["_cargoWheels",0,[0]],
    ["_cargoTracks",0,[0]],
    ["_cargoSpace",-1,[-1]]
];

if (_cargoSpace > -1) then {
    [_vehicle,_cargoSpace] call ace_cargo_fnc_setSpace;
};

private _loadedCargo = [];
if (_cargoWheels > 0) then {
    for "_i" from 1 to _cargoWheels do {
        _loadedCargo pushBack "ACE_Wheel";
        //["ACE_Wheel",_vehicle] call ace_cargo_fnc_loadItem;
    };
};
if (_cargoTracks > 0) then {
    for "_i" from 1 to _cargoTracks do {
        _loadedCargo pushBack "ACE_Track";
        //["ACE_Track",_vehicle] call ace_cargo_fnc_loadItem;
    };
};
_vehicle setVariable ["ace_cargo_loaded",_loadedCargo,true];


clearWeaponCargoGlobal _vehicle;
clearMagazineCargoGlobal _vehicle;
clearItemCargoGlobal _vehicle;
clearBackpackCargoGlobal _vehicle;

{
    _x params [
        "_item",
        "_amount"
    ];

    if (isClass (configFile >> "CfgVehicles" >> _item)) then {
        _vehicle addBackPackCargoGlobal [_item,_amount];
    } else {
        _vehicle addItemCargoGlobal [_item,_amount];
    };
} forEach _vehicleCargo;


{
    _x addCuratorEditableObjects [[_vehicle], true];
} forEach allCurators;

// Mission authors can suspend inside their init callbacks.
[_vehicle, _vehicleInit] spawn {
    params ["_vehicle", "_callbacks"];
    { _vehicle call _x } forEach _callbacks;
    sleep 0.5;
    if (!isNull _vehicle) then {
        _vehicle allowDamage true;
        _vehicle enableSimulationGlobal true;
    };
};
_vehicle
