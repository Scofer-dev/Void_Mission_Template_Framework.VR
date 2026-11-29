// Add one radio to the inventory owner's worn gear. Return true only on a confirmed gain.
if (isRemoteExecuted && {remoteExecutedOwner != 2}) exitWith {false};
params [["_unit", objNull, [objNull]], ["_baseClass", "", [""]]];
if (isNull _unit || {!local _unit} || {!alive _unit} ||
    {_baseClass == ""} || {!isClass (configFile >> "CfgWeapons" >> _baseClass)}) exitWith {false};

private _containers = [uniformContainer _unit, vestContainer _unit, backpackContainer _unit] select {!isNull _x};
if (_containers isEqualTo []) exitWith {false};

// Use available space first. If every container is full, prefer the backpack, then the vest.
private _index = _containers findIf {_x canAdd _baseClass};
if (_index < 0) then {_index = count _containers - 1};
private _container = _containers select _index;
private _radioCount = {
    (getItemCargo _container) params ["_classes", "_counts"];
    private _index = _classes findIf {_x == _baseClass};
    if (_index < 0) exitWith {0};
    _counts select _index
};
private _added = false;
isNil {
    // Check the worn container directly before ACRE can swap the base class for its unique ID.
    private _before = call _radioCount;
    _container addItemCargoGlobal [_baseClass, 1];
    _added = (call _radioCount) > _before;
};
_added
