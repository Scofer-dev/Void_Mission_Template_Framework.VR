// Protect the local player and restrict weapons until Safe Start ends.
// Author: Scofer

if !(hasInterface) exitWith {};

waitUntil {!isNull player};

if !(missionNamespace getVariable ["VMF_safeStartEnabled", true]) exitWith {};

if (missionNamespace getVariable ["VMF_safeStartRunning", false]) exitWith {systemChat "Safe Start already running"};
missionNamespace setVariable ["VMF_safeStartRunning", true];

[
    "Void Mission Framework",
    "Mission Start",
    {
        call VMF_fnc_missionStartDialog;
    }
] call zen_custom_modules_fnc_register;

player allowDamage false;

private _fireAction = [
    player,
    "DefaultAction",
    "true",
    {
        hintSilent "Safe Start is Active!";
    }
] call ace_common_fnc_addActionEventHandler;

// Catch projectiles that bypass the fire action, including thrown grenades.
private _firedEH = player addEventHandler ["Fired", {
    params ["_unit", "_weapon", "_muzzle", "_mode", "_ammo", "_magazine", "_projectile", "_gunner"];

    deleteVehicle _projectile;

    if (_weapon == "Throw") then {
        _unit addMagazine _magazine;
    };
}];

private _aceThrowing = ace_advanced_throwing_enabled;
ace_advanced_throwing_enabled = false;

// WBK melee uses a separate immunity flag.
player setVariable ['IMS_IsUnitInvicibleScripted', 1, true];

private _explosiveSetupEH = ["ace_explosives_setup", {
    _this params ["_explosive", "_magClassname", "_unit"];
    // ACE broadcasts placement to every client. Only the placer processes the refund.
    if (_unit isNotEqualTo player) exitWith {};

    deleteVehicle _explosive;
    _unit addMagazine _magClassname;
    hintSilent "Safe Start is Active!";
}] call CBA_fnc_addEventHandler;

"VMF_safeStart" cutRsc ["VMF_safeStart", "PLAIN", 0];

waitUntil {sleep 0.5; !(missionNamespace getVariable ["VMF_safeStartRunning", false])};

if (playerSide != sideLogic) then {
    player allowDamage true;
};

[player, "DefaultAction", _fireAction] call ace_common_fnc_removeActionEventHandler;
player removeEventHandler ["Fired", _firedEH];
ace_advanced_throwing_enabled = _aceThrowing;
player setVariable ['IMS_IsUnitInvicibleScripted', nil, true];
["ace_explosives_setup", _explosiveSetupEH] call CBA_fnc_removeEventHandler;

private _ctrl = uiNamespace getVariable "VMF_safeStart";
_ctrl ctrlSetText "Safe Start Disabled";
_ctrl ctrlSetBackgroundColor [0.8, 0.2, 0.2, 1];

"VMF_safeStart" cutFadeOut 5;
