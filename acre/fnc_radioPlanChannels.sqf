// Group defaults: [PRC-343 block 1 channel, PRC-148/152/117F channel].
// Roster placement has already resolved aliases such as A1, Rp2, Ph2, and H2.
params ["_section"];
if ([_section] call VOID_fnc_rosterDefaultID) exitWith {[14, 1]};
private _key = ((toUpper _section) splitString " -_") joinString "";
// Numbered generic callsigns (e.g. "Weapons 2") can also share a net.
private _end = (count _key) - 1;
private _chars = toArray _key;
while {_end >= 0 && {(_chars select _end) in [48,49,50,51,52,53,54,55,56,57]}} do {
    _end = _end - 1;
};
_key = _key select [0, _end + 1];

switch (_key) do {
    case "ALPHA": {[1, 1]};
    case "BRAVO": {[2, 1]};
    case "CHARLIE": {[3, 1]};
    case "DELTA": {[4, 1]};
    case "WEAPONS";
    case "WEAPONSTEAM";
    case "WEAPONSSQUAD";
    case "MMG";
    case "HMG";
    case "MAT";
    case "HAT";
    case "MORTAR": {[5, 1]};
    case "PLATOON";
    case "PLATOONHQ": {[6, 1]};
    case "COMPANYHQ": {[7, 4]};
    case "LOGISTICS": {[8, 5]};
    case "ARMOR";
    case "ARMOUR";
    case "ARMOREDDETACHMENT": {[9, 3]};
    case "AIR";
    case "AVIATION";
    case "AIRSUPPORT": {[10, 2]};
    // Channel 11 is reserved. Unrecognized infantry remains on channel 14.
    default {[14, 1]};
}
