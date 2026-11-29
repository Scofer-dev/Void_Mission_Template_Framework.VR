// Resolve a unit's kit role from its override, slot description, or default role.
// Author: Solskii
// Eden unit init: this setVariable ["VMF_invSwapRole", "medic", true];

params [["_unit", objNull, [objNull]]];

private _roles = missionNamespace getVariable ["VMF_invSwapRoles", []];
private _defaultRole = missionNamespace getVariable ["VMF_invSwapDefaultRole", "rifleman"];
private _override = _unit getVariable ["VMF_invSwapRole", ""];

if (_override isNotEqualTo "") exitWith {_override};

// Ignore group name after @ when matching the Eden slot description.
private _description = toLower ((roleDescription _unit splitString "@") param [0, ""]);
private _index = _roles findIf {(_x select 0) isEqualTo _description};

if (_index < 0) exitWith {_defaultRole};

(_roles select _index) select 1
