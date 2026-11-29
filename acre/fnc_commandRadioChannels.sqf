// Return the ordered PRC-148 nets for this slot. An empty list opts out of command issue.
// Eden unit Init: this setVariable ["VMF_commandRadioChannels", [2, 1], true];
// To opt out: this setVariable ["VMF_commandRadioChannels", [], true];
params ["_unit", "_plan"];
if (isNull _unit) exitWith {[]};

private _channels = _unit getVariable "VMF_commandRadioChannels";
if (isNil "_channels") then {
    // Default PRC-148 channels in handset order. Use [] for none or [n] for one.
    // 1 = Platoon, 2 = Air, 3 = Armor, 4 = Company, 5 = Logistics.
    private _weaponsLead = [1];
    private _platoonHQ = [1, 2];
    private _armorCommander = [3, 1];
    private _flightLead = [2, 1];

    // VOID_fnc_rosterRole checks the slot override, roleDescription, and the Eden
    // description retained by the roster for JIP/respawn. It also strips @Group.
    private _role = [_unit] call VOID_fnc_rosterRole;
    private _rank = [];
    if (!isNil "VOID_roster_lobbyRanks") then {
        private _slot = [_unit] call VOID_fnc_rosterSlot;
        if (_slot in VOID_roster_lobbyRanks) then {_rank = VOID_roster_lobbyRanks get _slot};
        if (_unit getVariable ["VOID_rosterRole", ""] == "") then {
            // Some mods expose the class title after respawn. Retain the authored assignment.
            private _authored = _rank param [2, ""];
            if (_authored != "") then {
                private _at = _authored find "@";
                _role = if (_at < 0) then {_authored} else {_authored select [0, _at]};
            };
            // A blank description can still identify a named slot, e.g. b_plt_sergeant.
            if (_role == "" && {(_slot find "eden_") == 0}) then {_role = _slot select [5]};
        };
    };
    private _words = (toUpper _role) splitString " -_:|/()[],.";
    private _last = _words param [(count _words - 1) max 0, ""];
    private _callsign = ((toUpper (_plan select 2)) splitString " -_") joinString "";
    private _section = ((toUpper (_plan select 4)) splitString " -_") joinString "";
    private _isWeapons = _section == "WEAPONSSQUAD";
    private _isPlatoon = _section in ["PLATOON", "PLATOON2", "PLATOONHQ"];
    private _isArmor = _section in ["ARMOREDDETACHMENT", "ARMOR", "ARMOUR"];
    private _firstAircraft = _callsign in ["PHANTOM1", "REAPER1", "UGLY1"];

    // A copilot, assistant, or deputy can share the same vehicle class and become
    // the engine's group leader. Only the assigned command role qualifies.
    private _nonCommand = _words findIf {
        _x in ["COPILOT", "ASSISTANT", "ASST", "AG", "DEPUTY", "AMMO", "AMMUNITION", "BEARER", "LOADER", "MEDIC", "CORPSMAN", "DRIVER", "CREWCHIEF"]
    } >= 0 || {!_isWeapons && {"GUNNER" in _words}} || {"CO" in _words && {"PILOT" in _words}} || {"CREW" in _words && {"CHIEF" in _words}};
    _channels = [];
    if (!_nonCommand) then {
        private _lead = _last in ["LEAD", "LEADER", "COMMANDER"];
        private _explicitFlightLead = "FLIGHT" in _words && {_lead || {"LEAD" in _words && {_last == "PILOT"}}};
        _channels = switch (true) do {
            // A gunner commonly leads a weapons team. Prefer the Eden leader flag so a vacant
            // slot or temporary promotion cannot give a second gunner command equipment.
            case (_isWeapons && {_lead || {_last == "TL"} || {_rank param [3, _unit == leader group _unit]}}): {_weaponsLead};
            case (_isPlatoon && {_words findIf {_x in ["SQUAD", "FIRETEAM", "TEAM", "FLIGHT"]} < 0} && {
                _last in ["SERGEANT", "SGT", "PSG", "PL"] || {_lead}
            }): {_platoonHQ};
            case (_isArmor && {_last in ["COMMANDER", "TC", "VC"]}): {_armorCommander};
            case (_explicitFlightLead || {_firstAircraft && {_last == "PILOT"}}): {_flightLead};
            default {[]};
        };
    };
};

// [] disables automatic command radios. [n] requests one, [primary, secondary] two.
// Duplicate channels require only one set. Reject malformed overrides as a whole.
if !(_channels isEqualType []) exitWith {[]};
if (count _channels > 2 || {_channels findIf {
    !(_x isEqualType 0) || {_x != floor _x} || {_x < 1} || {_x > 5}
} >= 0}) exitWith {[]};
_channels arrayIntersect _channels
