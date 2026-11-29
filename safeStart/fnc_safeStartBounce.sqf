// Animate the active Safe Start indicator on a player client.
// Author: Scofer

if !(hasInterface) exitWith {};

if !(missionNamespace getVariable ["VMF_safeStartEnabled", false]) exitWith {};
if !(missionNamespace getVariable ["VMF_safeStartRunning", false]) exitWith {};

private _ctrl = uiNamespace getVariable "VMF_safeStart";

private _xPos = safeZoneX;
private _yPos = safeZoneY + safeZoneH - (safeZoneH * 0.03819445);

private _speedX = 0.006;
private _speedY = 0.003;

// Keep the entire indicator inside the safe zone.
private _minX = safeZoneX;
private _maxX = safeZoneX + safeZoneW - (safeZoneW * 0.11914063);
private _minY = safeZoneY;
private _maxY = safeZoneY + safeZoneH - (safeZoneH * 0.03819445);

while {missionNamespace getVariable ["VMF_safeStartRunning", false]} do {
    _xPos = _xPos + _speedX;
    _yPos = _yPos + _speedY;

    if (_xPos <= _minX) then {
        _xPos = _minX;
        _speedX = -_speedX;
    };

    if (_xPos >= _maxX) then {
        _xPos = _maxX;
        _speedX = -_speedX;
    };

    if (_yPos <= _minY) then {
        _yPos = _minY;
        _speedY = -_speedY;
    };

    if (_yPos >= _maxY) then {
        _yPos = _maxY;
        _speedY = -_speedY;
    };

    _ctrl ctrlSetPosition [_xPos, _yPos];
    _ctrl ctrlCommit 0;

    sleep 0.01;
};
