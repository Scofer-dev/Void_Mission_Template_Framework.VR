/*
    Forward Deployment Zone (FDZ) v0.6.1, Arma 3 2.14+
    Run on EVERY machine from init.sqf:
        [] execVM "custom\fdz\fdz.sqf";
    For a custom function whitelist, merge custom\fdz\fdz_remoteExec.hpp into its CfgRemoteExec/Functions.
    Close deployment ON THE SERVER:
        missionNamespace setVariable ["FDZ_enabled", false, true];
    Restart the mission after updating. Do not hot-reload an older FDZ version.

    VMF integration: configuration is in custom\fdz\fdz_config.sqf. Deployment also
    requires VMF Safe Start to be active, the mission not to be live, and at
    least one valid configured area. Set FDZ_systemEnabled = false in the
    configuration before mission startup to skip the entire FDZ system.
    Outside VMF, the phase-variable defaults preserve standalone behavior.
*/
if (!(missionNamespace getVariable ["FDZ_systemEnabled", true])) exitWith {};
if (missionNamespace getVariable ["FDZ_initialized", false]) exitWith {};
FDZ_initialized = true;
FDZ_version = "0.6.1";
if (isServer) then {
    FDZ_allowedAreas = missionNamespace getVariable ["FDZ_allowedAreas", []];
    FDZ_spacing = (missionNamespace getVariable ["FDZ_spacing", 5]) max 3;
    FDZ_clearance = 1;
    FDZ_vehicleGap = (missionNamespace getVariable ["FDZ_vehicleGap", 3]) max 1;
    FDZ_vehicleMaxGradient = ((missionNamespace getVariable ["FDZ_vehicleMaxGradient", 0.25]) max 0.01) min 0.5;
    FDZ_boatMinDepth = (missionNamespace getVariable ["FDZ_boatMinDepth", 2]) max 0.5;
    FDZ_cooldown = (missionNamespace getVariable ["FDZ_cooldown", 5]) max 0;
    FDZ_confirmTimeout = ((missionNamespace getVariable ["FDZ_confirmTimeout", 12]) max 5) min 30;
    FDZ_positionTolerance = 3;
    FDZ_retryInterval = 0.75;
    FDZ_maxAttempts = ceil (FDZ_confirmTimeout / FDZ_retryInterval) + 1;
    FDZ_serial = 0;
    FDZ_jobs = [];
    FDZ_reserved = [];
    FDZ_readyOwners = [2];
    FDZ_nextTick = 0;
};

FDZ_fnc_fromServer = compileFinal {
    // remoteExecutedOwner is 0 in singleplayer; direct server calls are trusted.
    if (!isMultiplayer) exitWith {isServer};
    if (!isRemoteExecuted) exitWith {isServer};
    remoteExecutedOwner == 2
};
FDZ_fnc_isHeadlessOwner = compileFinal {
    params ["_owner"];
    (allPlayers findIf {_x isKindOf "HeadlessClient_F" && {owner _x == _owner}}) >= 0
};
FDZ_fnc_validSender = compileFinal {
    params ["_claimedOwner"];
    if (!isServer || {!finite _claimedOwner} || {_claimedOwner < 2}) exitWith {false};
    if (!isRemoteExecuted) exitWith {_claimedOwner == 2};
    private _sender = remoteExecutedOwner;
    if (_sender == _claimedOwner) exitWith {true};
    // The engine can report 0 for HC senders. Match only a connected HC owner.
    _sender == 0 && {[_claimedOwner] call FDZ_fnc_isHeadlessOwner}
};
FDZ_fnc_deploymentOpen = compileFinal {
    (missionNamespace getVariable ["FDZ_systemEnabled", true])
    && {missionNamespace getVariable ["FDZ_enabled", false]}
    && {missionNamespace getVariable ["VMF_safeStartEnabled", true]}
    && {!(missionNamespace getVariable ["VMF_missionLive", false])}
};
FDZ_fnc_entityKind = compileFinal {
    params ["_entity"];
    if (isNull _entity || {_entity isKindOf "Air"}) exitWith {""};
    if (_entity isKindOf "CAManBase") exitWith {"FOOT"};
    if (_entity isKindOf "Ship") exitWith {"BOAT"};
    if (_entity isKindOf "LandVehicle") exitWith {"LAND"};
    ""
};
FDZ_fnc_canDeploy = compileFinal {
    params ["_unit"];
    !isNull _unit && {alive _unit}
    && {_unit isEqualTo leader (group _unit)}
    && {([vehicle _unit] call FDZ_fnc_entityKind) != ""}
    && {lifeState _unit != "INCAPACITATED"}
    && {!(_unit getVariable ["ACE_isUnconscious", false])}
    && {call FDZ_fnc_deploymentOpen}
    && {(str (side (group _unit))) in (missionNamespace getVariable ["FDZ_sidesWithAreas", []])}
};
FDZ_fnc_actionAvailable = compileFinal {
    params ["_unit"];
    [_unit] call FDZ_fnc_canDeploy
    && {((group _unit) getVariable ["FDZ_activeTicket", -1]) < 0}
    && {serverTime >= ((group _unit) getVariable ["FDZ_nextAllowedAt", 0])}
    && {(_unit getVariable ["FDZ_activeTicket", -1]) < 0}
    && {((vehicle _unit) getVariable ["FDZ_activeTicket", -1]) < 0}
    && {serverTime >= (_unit getVariable ["FDZ_nextAllowedAt", 0])}
    && {serverTime >= ((vehicle _unit) getVariable ["FDZ_nextAllowedAt", 0])}
};
// Resolve names on the server. Trigger activation conditions do not matter.
FDZ_fnc_resolveAreas = compileFinal {
    private _areas = [];
    params ["_groupSide"];
    private _shared = missionNamespace getVariable ["FDZ_allowedAreas", []];
    private _configured = if (_shared isEqualType []) then {+_shared} else {[]};
    {
        if (_x isEqualType [] && {count _x == 2}) then {
            _x params ["_side", "_names"];
            if (_side isEqualTo _groupSide && {_names isEqualType []}) then {
                _configured append _names;
            };
        };
    } forEach (missionNamespace getVariable ["FDZ_allowedAreasBySide", []]);

    {
        if (_x isEqualType "" && {_x != ""}) then {
            if ((markerShape _x) in ["RECTANGLE", "ELLIPSE"]) then {
                private _size = markerSize _x;
                if ((_size select 0) > 0 && {(_size select 1) > 0}) then {
                    _areas pushBack _x;
                };
            } else {
                private _trigger = missionNamespace getVariable [_x, objNull];
                if (_trigger isEqualType objNull) then {
                    if (!isNull _trigger) then {
                        private _type = typeOf _trigger;
                        private _simulation = toLower (getText (configFile >> "CfgNonAIVehicles" >> _type >> "simulation"));
                        if (_simulation == "") then {
                            _simulation = toLower (getText (configFile >> "CfgVehicles" >> _type >> "simulation"));
                        };
                        if (_simulation == "detector") then {
                            private _size = triggerArea _trigger;
                            if ((_size select 0) > 0 && {(_size select 1) > 0}) then {
                                // Explicit 2D area: discard any configured trigger height.
                                _areas pushBack [getPosATL _trigger, _size select 0, _size select 1, _size select 2, _size select 3];
                            };
                        };
                    };
                };
            };
        };
    } forEach _configured;
    _areas
};

// Publish the server's area check for player clients, headless clients and JIP.
// Use side-name strings so even server-only triggers govern JIP action visibility.
FDZ_fnc_refreshAreaAvailability = compileFinal {
    if (!isServer) exitWith {};
    private _sides = [west, east, independent, civilian] select {
        !(([_x] call FDZ_fnc_resolveAreas) isEqualTo [])
    };
    private _keys = _sides apply {str _x};
    if (isNil "FDZ_sidesWithAreas" || {!(FDZ_sidesWithAreas isEqualTo _keys)}) then {
        missionNamespace setVariable ["FDZ_sidesWithAreas", _keys, true];
    };
};

FDZ_fnc_inAllowedArea = compileFinal {
    params ["_pos", "_areas"];
    // Two coordinates intentionally ignore trigger height.
    private _xy = [_pos select 0, _pos select 1];
    ({_xy inArea _x} count _areas) > 0
};

// Validate the same manifest before planning, before each owner move and at
// server confirmation. Seat changes within one vehicle are allowed; boarding,
// disembarking, deaths or group changes invalidate that placement.
FDZ_fnc_entityProblem = compileFinal {
    params ["_entity", "_group", "_members", "_occupants"];
    if (isNull _entity) exitWith {"REMOVED"};
    if (!alive _entity) exitWith {"DEAD"};
    private _kind = [_entity] call FDZ_fnc_entityKind;
    if (_kind == "") exitWith {"AIRCRAFT_OR_UNSUPPORTED_VEHICLE"};
    if (!isNull attachedTo _entity) exitWith {"ATTACHED_OBJECT"};
    if ((_members findIf {isNull _x || {!alive _x} || {group _x != _group}}) >= 0) exitWith {"GROUP_CHANGED"};
    if ((_members findIf {vehicle _x != _entity}) >= 0) exitWith {"MOUNT_CHANGED"};
    if (_kind == "FOOT") exitWith {""};
    if (!isNull isVehicleCargo _entity || {!isNull ropeAttachedTo _entity}
        || {!(getVehicleCargo _entity isEqualTo [])}
        || {!(ropeAttachedObjects _entity isEqualTo [])}
        || {((attachedObjects _entity) findIf {_x isKindOf "AllVehicles"}) >= 0}) exitWith {"TRANSPORT_ATTACHMENT"};
    private _currentCrew = (crew _entity) select {alive _x};
    if (count _currentCrew != count _occupants
        || {(_occupants findIf {!(_x in _currentCrew)}) >= 0}) exitWith {"CREW_CHANGED"};
    ""
};

FDZ_fnc_atDestination = compileFinal {
    params ["_entity", "_pos", "_tolerance"];
    if (isNull _entity || {_entity distance2D _pos > _tolerance}) exitWith {false};
    if (_entity isKindOf "Ship") exitWith {
        // Boats float at sea level, not at ATL zero on the seabed.
        surfaceIsWater (getPosASL _entity) && {abs (getPosASL _entity select 2) < 3}
    };
    abs ((getPosATL _entity select 2) - (_pos select 2)) < 2
};

// Server-only placement geometry. Padded bounds also account for long hulls
// and off-centre model origins, instead of using infantry-sized clearance.
FDZ_fnc_footprint = compileFinal {
    params ["_entity"];
    if (_entity isKindOf "CAManBase") exitWith {[0, 0, FDZ_clearance, 0]};
    private _box = boundingBoxReal _entity;
    private _lo = _box select 0;
    private _hi = _box select 1;
    private _width = ((abs (_lo select 0)) max (abs (_hi select 0))) + FDZ_clearance;
    private _length = ((abs (_lo select 1)) max (abs (_hi select 1))) + FDZ_clearance;
    [_width, _length, sqrt (_width * _width + _length * _length), FDZ_boatMinDepth max (abs (_lo select 2))]
};

FDZ_fnc_positionProblem = compileFinal {
    params ["_entity", "_pos", "_direction", "_footprint", "_areas", "_group", "_occupants", ["_ticket", -1]];
    _footprint params ["_halfWidth", "_halfLength", "_radius", "_minDepth"];
    private _kind = [_entity] call FDZ_fnc_entityKind;
    private _boat = _kind == "BOAT";
    private _samples = [+_pos];
    if (_kind != "FOOT") then {
        // Sample the padded hull at no more than three-metre intervals,
        // including every corner, to reject shores and zone-edge overlaps.
        private _nx = ceil (2 * _halfWidth / 3) max 1;
        private _ny = ceil (2 * _halfLength / 3) max 1;
        for "_ix" from 0 to _nx do {
            for "_iy" from 0 to _ny do {
                private _right = -_halfWidth + 2 * _halfWidth * _ix / _nx;
                private _forward = -_halfLength + 2 * _halfLength * _iy / _ny;
                _samples pushBack [
                    (_pos select 0) + _right * cos _direction + _forward * sin _direction,
                    (_pos select 1) - _right * sin _direction + _forward * cos _direction,
                    0
                ];
            };
        };
    };
    if ((_samples findIf {(_x select 0) < 0 || {(_x select 1) < 0}
        || {(_x select 0) > worldSize} || {(_x select 1) > worldSize}}) >= 0) exitWith {
        "FDZ: The whole formation must fit inside the map."
    };
    if ((_samples findIf {!([_x, _areas] call FDZ_fnc_inAllowedArea)}) >= 0) exitWith {
        "FDZ: Part of your formation or a vehicle would be outside the deployment zone. Click farther inside the zone."
    };
    // A shared vehicle may bring another group's passengers. Its full footprint
    // must also fit a permitted zone for every other side aboard.
    private _otherSides = [];
    { _otherSides pushBackUnique (side (group _x)); } forEach _occupants;
    if (((_otherSides - [side _group]) findIf {
        private _passengerAreas = [_x] call FDZ_fnc_resolveAreas;
        (_samples findIf {!([_x, _passengerAreas] call FDZ_fnc_inAllowedArea)}) >= 0
    }) >= 0) exitWith {
        "FDZ: Choose an area permitted for every side aboard this vehicle."
    };
    if (_boat && {(_samples findIf {!surfaceIsWater _x || {getTerrainHeightASL _x > -_minDepth}}) >= 0}) exitWith {
        "FDZ: Boats need open water deep enough for the entire hull. Click farther from shore inside an allowed zone."
    };
    if (!_boat && {(_samples findIf {surfaceIsWater _x}) >= 0}) exitWith {
        "FDZ: Infantry and ground vehicles need dry land. Only boats can deploy into water."
    };
    private _gradient = if (_boat) then {-1} else {
        if (_kind == "FOOT") then {0.5} else {FDZ_vehicleMaxGradient}
    };
    // isFlatEmpty's returned height is not a placement target.
    private _flat = _pos isFlatEmpty [_radius min 50, -1, _gradient, _radius, if (_boat) then {2} else {0}, false, _entity];
    if (_flat isEqualTo []) exitWith {
        "FDZ: The formation is blocked or the ground is too steep. Choose a larger clear area."
    };
    private _ignore = [_entity] + (crew _entity);
    private _near = nearestObjects [_pos, ["Man", "LandVehicle", "Air", "Ship"], _radius + 100, true];
    if ((_near findIf {
        private _other = _x;
        !(_other in _ignore) && {
            private _otherRadius = ([_other] call FDZ_fnc_footprint) select 2;
            _other distance2D _pos < _radius + _otherRadius
        }
    }) >= 0) exitWith {
        "FDZ: Other units or vehicles are too close to the formation. Choose another spot."
    };
    if ((FDZ_reserved findIf {
        (_x select 0) != _ticket && {(_x select 1) > diag_tickTime}
        && {_pos distance2D (_x select 2) < _radius + (_x select 3)}
    }) >= 0) exitWith {
        "FDZ: Another squad is deploying there. Choose another spot."
    };
    ""
};


FDZ_fnc_ready = compileFinal {
    if (!isServer) exitWith {};
    params [["_machine", -1, [0]], ["_version", "", [""]]];
    if (_machine <= 2 || {_version != FDZ_version} || {!([_machine] call FDZ_fnc_validSender)}) exitWith {};
    FDZ_readyOwners pushBackUnique _machine;
    // A repeated registration may mean the previous acknowledgment never arrived.
    [FDZ_version] remoteExecCall ["FDZ_fnc_confirmReady", _machine, false];
};
FDZ_fnc_confirmReady = compileFinal {
    if (isServer || {!(call FDZ_fnc_fromServer)}) exitWith {};
    params [["_version", "", [""]]];
    if (_version == FDZ_version) then {FDZ_readyConfirmed = true;};
};
FDZ_fnc_result = compileFinal {
    if (!(call FDZ_fnc_fromServer) || {!hasInterface}) exitWith {};
    params ["_recipient", "_message", "_request", ["_final", true]];
    if (isNull _recipient || {_recipient != player} || {!local _recipient}) exitWith {};
    // A late reply from an older click must not unlock a newer request.
    if (_request != FDZ_pendingRequest) exitWith {};
    if (_final) then {FDZ_pending = false;} else {FDZ_pendingUntil = diag_tickTime + 35;};
    // Empty replies still update pending state, without a progress/success popup.
    if (_message != "") then {systemChat _message;};
};
FDZ_fnc_reply = compileFinal {
    params ["_caller", "_message", "_request", ["_final", true]];
    if (!isServer) exitWith {};
    if (isNull _caller || {!isPlayer _caller}) exitWith {};
    if (isRemoteExecuted && {remoteExecutedOwner != 2}
        && {remoteExecutedOwner != owner _caller}) exitWith {};
    private _payload = [_caller, _message, _request, _final];
    if (local _caller) then {_payload call FDZ_fnc_result;} else {
        _payload remoteExecCall ["FDZ_fnc_result", _caller, false];
    };
};
FDZ_fnc_ack = compileFinal {
    if (!isServer) exitWith {};
    params [["_ticket", -1, [0]], ["_machine", -1, [0]], ["_reports", [], [[]]]];
    if (!([_machine] call FDZ_fnc_validSender)) exitWith {};
    private _index = FDZ_jobs findIf {(_x select 0) == _ticket && {!(_x select 6)}};
    if (_index < 0) exitWith {};
    private _entries = (FDZ_jobs select _index) select 4;
    {
        _x params ["_unit", "_ok", "_reason"];
        private _entryIndex = _entries findIf {(_x select 0) isEqualTo _unit};
        if (_entryIndex >= 0) then {
            private _entry = _entries select _entryIndex;
            // Only the machine this entry was sent to may acknowledge it.
            if ((_entry select 6) == _machine && {(_entry select 3) < 2}) then {
                if (_ok) then {
                    _entry set [3, 1];
                    _entry set [8, diag_tickTime];
                } else {
                    _entry set [3, 0];
                    _entry set [7, _reason];
                    // Respect the existing retry interval; do not create an ack loop.
                };
            };
        };
    } forEach _reports;
};
FDZ_fnc_close = compileFinal {
    if (!(call FDZ_fnc_fromServer)) exitWith {};
    params ["_ticket", "_units"];
    {
        if (!isNull _x) then {
            // This local stamp persists even if the object later becomes local here.
            _x setVariable ["FDZ_closedTicket", (_x getVariable ["FDZ_closedTicket", -1]) max _ticket];
        };
    } forEach _units;
};
FDZ_fnc_placeBatch = compileFinal {
    if (!(call FDZ_fnc_fromServer)) exitWith {};
    params ["_ticket", "_group", "_deadline", "_moves", "_tolerance"];
    private _reports = [];
    private _followers = [];
    private _formationSet = false;
    {
        _x params ["_unit", "_pos", "_direction", "_members", "_occupants"];
        private _reason = [_unit, _group, _members, _occupants] call FDZ_fnc_entityProblem;
        if (_reason == "") then {
            if (!local _unit) then {_reason = "LOCALITY_CHANGED";};
            if (serverTime > _deadline || {!(call FDZ_fnc_deploymentOpen)}) then {_reason = "DEPLOYMENT_CLOSED";};
            if ((_unit getVariable ["FDZ_closedTicket", -1]) >= _ticket
                || {(_unit getVariable ["FDZ_appliedTicket", -1]) > _ticket}) then {_reason = "STALE_TICKET";};
            if ((_unit getVariable ["FDZ_activeTicket", _ticket]) != _ticket) then {_reason = "TICKET_NOT_CURRENT";};
        };
        if (_reason == "") then {
            private _onFoot = _unit isKindOf "CAManBase";
            if (_onFoot && {!_formationSet} && {local _group}) then {
                _group setFormation "WEDGE";
                _group setFormDir _direction;
                _formationSet = true;
            };
            private _atPosition = [_unit, _pos, _tolerance] call FDZ_fnc_atDestination;
            private _placed = true;
            // Repeated delivery is harmless if the same placement already arrived.
            if ((_unit getVariable ["FDZ_appliedTicket", -1]) != _ticket || {!_atPosition}) then {
                if (_onFoot && {!isPlayer _unit}) then {
                    doStop _unit;
                    _followers pushBack _unit;
                };
                _unit setVelocity [0, 0, 0];
                _unit setDir _direction;
                if (_onFoot) then {
                    _unit setPosATL _pos;
                } else {
                    // Move the vehicle on its current owner. Occupants keep their
                    // seats; never setPos a mounted soldier separately.
                    // The server checked this exact footprint. CAN_COLLIDE avoids
                    // silently searching for a different, possibly out-of-zone spot.
                    _unit setAngularVelocity [0, 0, 0];
                    _placed = _unit setVehiclePosition [_pos, [], 0, "CAN_COLLIDE"];
                };
                _unit setVelocity [0, 0, 0];
                if (_placed) then {_unit setVariable ["FDZ_appliedTicket", _ticket];};
            };
            private _arrived = _placed && {[_unit, _pos, _tolerance] call FDZ_fnc_atDestination};
            _reports pushBack [_unit, _arrived, if (_arrived) then {""} else {"LOCAL_POSITION_FAILED"}];
        } else {
            _reports pushBack [_unit, false, _reason];
        };
    } forEach _moves;
    // Restore AI formation after the whole local batch moves, not between units.
    {if (local _x && {alive _x}) then {_x doFollow leader (group _x);};} forEach _followers;
    private _machine = if (isMultiplayer) then {clientOwner} else {2};
    if (isServer) then {[_ticket, _machine, _reports] call FDZ_fnc_ack;} else {
        [_ticket, _machine, _reports] remoteExecCall ["FDZ_fnc_ack", 2, false];
    };
};

FDZ_fnc_requestDeploy = compileFinal {
    if (!isServer) exitWith {};
    params [["_caller", objNull, [objNull]], ["_clicked", [], [[]]], ["_request", -1, [0]]];
    if (isNull _caller || {!isPlayer _caller} || {!(_caller isKindOf "CAManBase")}) exitWith {};
    if (isMultiplayer && {isRemoteExecuted} && {remoteExecutedOwner != owner _caller}) exitWith {};
    private _reject = {params ["_message"]; [_caller, _message, _request, true] call FDZ_fnc_reply;};
    if (!([_caller] call FDZ_fnc_canDeploy)) exitWith {
        ["FDZ: Deployment is closed, or you are no longer an eligible group leader."] call _reject;
    };
    if (count _clicked < 2 || {count _clicked > 3} || {(_clicked findIf {!(_x isEqualType 0)}) >= 0}) exitWith {
        ["FDZ: Invalid map position."] call _reject;
    };
    private _anchor = [_clicked select 0, _clicked select 1, 0];
    if ((_anchor findIf {!finite _x || {_x < 0} || {_x > worldSize}}) >= 0) exitWith {
        ["Incorrect area selected. Please click inside the designated deployment zone on the map."] call _reject;
    };
    private _group = group _caller;
    private _areas = [side _group] call FDZ_fnc_resolveAreas;
    if (_areas isEqualTo []) exitWith {["FDZ: No valid deployment areas are configured."] call _reject;};
    if (!([_anchor, _areas] call FDZ_fnc_inAllowedArea)) exitWith {
        ["Incorrect area selected. Please click inside the designated deployment zone."] call _reject;
    };
    if ((_group getVariable ["FDZ_activeTicket", -1]) >= 0) exitWith {
        ["FDZ: Your previous deployment is still being confirmed. Wait until the FDZ action is available again."] call _reject;
    };
    if (serverTime < (_group getVariable ["FDZ_nextAllowedAt", 0])) exitWith {
        ["FDZ: Wait a few seconds before deploying again."] call _reject;
    };
    private _members = (units _group) select {alive _x};
    if ((_members findIf {!(_x isKindOf "CAManBase") || {([vehicle _x] call FDZ_fnc_entityKind) == ""}}) >= 0) exitWith {
        ["FDZ: Aircraft cannot deploy. Every squad member must be on foot, in a ground vehicle, or in a boat. Disembark from aircraft before trying again."] call _reject;
    };
    _members = [_caller] + (_members - [_caller]);
    private _entities = [];
    { _entities pushBackUnique (vehicle _x); } forEach _members;
    // Deduplicate occupied vehicles, but keep the squad members and all other
    // occupants in the manifest. Shared transports are locked across groups.
    private _manifests = [];
    private _subjects = +_entities;
    private _failure = "";
    {
        private _entity = _x;
        private _entityMembers = _members select {vehicle _x == _entity};
        private _occupants = if (_entity isKindOf "CAManBase") then {[]} else {(crew _entity) select {alive _x}};
        private _problem = [_entity, _group, _entityMembers, _occupants] call FDZ_fnc_entityProblem;
        if (_problem != "") exitWith {
            _failure = "FDZ: A member or vehicle is no longer ready. Detach towed/sling-loaded vehicles, unload vehicle cargo, and remain in your seats during deployment.";
        };
        {_subjects pushBackUnique _x;} forEach (_entityMembers + _occupants);
        _manifests pushBack [_entityMembers, _occupants, [_entity] call FDZ_fnc_footprint];
    } forEach _entities;
    if (_failure != "") exitWith {[_failure] call _reject;};
    if ((_subjects findIf {(_x getVariable ["FDZ_activeTicket", -1]) >= 0}) >= 0) exitWith {
        ["FDZ: A squad member or shared vehicle is already deploying. Wait for that deployment to finish."] call _reject;
    };
    if ((_subjects findIf {serverTime < (_x getVariable ["FDZ_nextAllowedAt", 0])}) >= 0) exitWith {
        ["FDZ: A squad member or shared vehicle is still on deployment cooldown."] call _reject;
    };
    private _notReady = _entities select {
        private _machine = if (isMultiplayer) then {owner _x} else {2};
        !(_machine in FDZ_readyOwners)
    };
    if (!(_notReady isEqualTo [])) exitWith {
        ["FDZ: A unit or vehicle's machine is not ready. Wait for it to load. Ensure the updated fdz.sqf runs on the server, every player, and every headless client."] call _reject;
    };
    private _direction = getDir (vehicle _caller);
    private _spacing = FDZ_spacing;
    if ((_entities findIf {!(_x isKindOf "CAManBase")}) >= 0) then {
        private _largest = 0;
        {_largest = _largest max ((_x select 2) select 2);} forEach _manifests;
        _spacing = _spacing max (2 * _largest + FDZ_vehicleGap);
    };
    private _plan = [];
    // Hold fresh destinations briefly so near-simultaneous squads cannot stack.
    FDZ_reserved = FDZ_reserved select {(_x select 1) > diag_tickTime};

    {
        private _unit = _x;
        (_manifests select _forEachIndex) params ["_entityMembers", "_occupants", "_footprint"];
        private _right = 0;
        private _forward = 0;
        if (_forEachIndex > 0) then {
            private _row = ceil (_forEachIndex / 2);
            private _side = if ((_forEachIndex mod 2) == 1) then {-1} else {1};
            _right = _side * _row * _spacing;
            _forward = -_row * _spacing;
        };
        private _pos = [
            (_anchor select 0) + _right * cos _direction + _forward * sin _direction,
            (_anchor select 1) - _right * sin _direction + _forward * cos _direction,
            0
        ];
        _failure = [_unit, _pos, _direction, _footprint, _areas, _group, _occupants] call FDZ_fnc_positionProblem;
        if (_failure != "") exitWith {};
        _plan pushBack [_unit, _pos, _direction, 0, 0, 0, -1, "", -1, _entityMembers, _occupants, _footprint];
    } forEach _entities;


    if (_failure != "") exitWith {[_failure] call _reject;};
    if (!([_caller] call FDZ_fnc_canDeploy)) exitWith {["FDZ: Deployment is now closed."] call _reject;};
    FDZ_serial = FDZ_serial + 1;
    private _ticket = FDZ_serial;
    private _deadline = serverTime + FDZ_confirmTimeout;
    _group setVariable ["FDZ_activeTicket", _ticket, true];
    {
        FDZ_reserved pushBack [_ticket, diag_tickTime + FDZ_confirmTimeout + 2, _x select 1, (_x select 11) select 2];
    } forEach _plan;
    {_x setVariable ["FDZ_activeTicket", _ticket, true];} forEach _subjects;
    // Job: ticket, caller, group, request ID, entries, deadline, finished, locked objects.
    // Entry: entity, target (ATL on land, water surface for boats), direction,
    // state, attempts, next-send, sent-owner, reason, ack-time, squad members,
    // living occupants, footprint. Vehicles appear only once, regardless of crew size.
    // State: 0 waiting, 1 owner acknowledged, 2 server confirmed, 3 failed.
    FDZ_jobs pushBack [_ticket, _caller, _group, _request, _plan, _deadline, false, _subjects];
    [_caller, "", _request, false] call FDZ_fnc_reply;
};
FDZ_fnc_finishJob = compileFinal {
    if (!isServer || {isRemoteExecuted && {remoteExecutedOwner != 2}}) exitWith {};
    params ["_job"];
    _job params ["_ticket", "_caller", "_group", "_request", "_entries"];
    private _confirmed = 0;
    private _total = 0;
    {
        private _count = count (_x select 9);
        _total = _total + _count;
        if ((_x select 3) == 2) then {_confirmed = _confirmed + _count;};
    } forEach _entries;
    private _failed = _entries select {(_x select 3) != 2};
    private _units = _entries apply {_x select 0};
    private _subjects = _job select 7;
    {
        if (!isNull _x && {(_x getVariable ["FDZ_activeTicket", -1]) == _ticket}) then {
            _x setVariable ["FDZ_nextAllowedAt", serverTime + FDZ_cooldown, true];
            _x setVariable ["FDZ_activeTicket", -1, true];
        };
    } forEach _subjects;
    // Ordered, non-JIP close stamps reject delayed duplicates on every machine.
    [_ticket, _units] call FDZ_fnc_close;
    if (isMultiplayer) then {[_ticket, _units] remoteExecCall ["FDZ_fnc_close", 0, false];};
    if (!isNull _group && {(_group getVariable ["FDZ_activeTicket", -1]) == _ticket}) then {
        _group setVariable ["FDZ_nextAllowedAt", serverTime + FDZ_cooldown, true];
        _group setVariable ["FDZ_activeTicket", -1, true];
    };
    FDZ_reserved = FDZ_reserved select {(_x select 0) != _ticket};
    _job set [6, true];
    if (_failed isEqualTo []) then {
        // Complete the request silently so the action can return after cooldown.
        [_caller, "", _request, true] call FDZ_fnc_reply;
    } else {
        private _names = _failed apply {
            private _unit = _x select 0;
            if (isNull _unit) then {"removed unit/vehicle"} else {
                if (_unit isKindOf "CAManBase") then {name _unit} else {getText (configFile >> "CfgVehicles" >> typeOf _unit >> "displayName")}
            }
        };
        [_caller, format ["FDZ: Deployment incomplete. Not confirmed: %1. See the server RPT for details.", _names joinString ", "], _request, true] call FDZ_fnc_reply;
    };
    diag_log format ["[FDZ] Ticket %1 finished: %2/%3 squad members confirmed; group %4.", _ticket, _confirmed, _total, _group];
    {
        private _unit = _x select 0;
        diag_log format ["[FDZ] Ticket %1 failure: entity=%2 type=%3 owner=%4 attempts=%5 reason=%6 target=%7 actualAGL=%8", _ticket, _unit, typeOf _unit, if (isNull _unit) then {-1} else {owner _unit}, _x select 4, _x select 7, _x select 1, if (isNull _unit) then {[]} else {getPos _unit}];
    } forEach _failed;
};
FDZ_fnc_serverTick = compileFinal {
    if (!isServer || {isRemoteExecuted && {remoteExecutedOwner != 2}}) exitWith {};
    {
        private _job = _x;
        _job params ["_ticket", "_caller", "_group", "_request", "_entries", "_deadline"];
        private _areas = [side _group] call FDZ_fnc_resolveAreas;
        private _batches = [];
        {
            private _entry = _x;
            _entry params ["_unit", "_pos", "_direction", "_state", "_attempts", "_nextSend", "_sentOwner", "_reason", "_ackAt", "_members", "_occupants", "_footprint"];
            if (_state < 2) then {
                private _fatal = [_unit, _group, _members, _occupants] call FDZ_fnc_entityProblem;
                if (!(call FDZ_fnc_deploymentOpen)) then {_fatal = "DEPLOYMENT_CLOSED";};
                if (serverTime > _deadline) then {_fatal = format ["CONFIRMATION_TIMEOUT (%1)", _reason];};
                if (_fatal != "") then {
                    _entry set [3, 3]; _entry set [7, _fatal];
                } else {
                    private _machine = if (isMultiplayer) then {owner _unit} else {2};
                    // A previous owner's reply cannot finish a transferred unit.
                    if (_state == 1 && {_machine != _sentOwner}) then {
                        _state = 0; _entry set [3, 0]; _entry set [5, 0];
                        _entry set [7, "LOCALITY_CHANGED"];
                    };
                    if (_state == 1) then {
                        if ([_unit, _pos, FDZ_positionTolerance] call FDZ_fnc_atDestination) then {
                            _entry set [3, 2];
                        } else {
                            // Give replicated position data time to follow its ack.
                            if (diag_tickTime - _ackAt >= 0.75) then {
                                _state = 0; _entry set [3, 0];
                                _entry set [7, "SERVER_POSITION_NOT_CONFIRMED"];
                            };
                        };
                    };
                    if (_state == 0 && {diag_tickTime >= (_entry select 5)}) then {
                        if (_attempts >= FDZ_maxAttempts) then {
                            _entry set [3, 3]; _entry set [7, format ["RETRIES_EXHAUSTED (%1)", _entry select 7]];
                        } else {
                            if (_machine >= 2 && {_machine in FDZ_readyOwners}) then {
                                private _problem = [_unit, _pos, _direction, _footprint, _areas, _group, _occupants, _ticket] call FDZ_fnc_positionProblem;
                                if (_problem != "") then {
                                    _entry set [3, 3]; _entry set [7, _problem];
                                } else {
                                    _entry set [4, _attempts + 1];
                                    _entry set [5, diag_tickTime + FDZ_retryInterval];
                                    _entry set [6, _machine];
                                    private _move = [_unit, _pos, _direction, _members, _occupants];
                                    private _batchIndex = _batches findIf {(_x select 0) == _machine};
                                    if (_batchIndex < 0) then {
                                        _batches pushBack [_machine, [_move]];
                                    } else {
                                        ((_batches select _batchIndex) select 1) pushBack _move;
                                    };
                                };
                            } else {
                                _entry set [7, "OWNER_NOT_READY"];
                            };
                        };
                    };
                };
            };
        } forEach _entries;
        if ((_entries findIf {(_x select 3) < 2}) < 0) then {
            [_job] call FDZ_fnc_finishJob;
        } else {
            {
                _x params ["_machine", "_moves"];
                private _payload = [_ticket, _group, _deadline, _moves, FDZ_positionTolerance];
                // Route each unique infantry/vehicle entity to its current owner.
                if (_machine == 2) then {_payload call FDZ_fnc_placeBatch;} else {
                    _payload remoteExecCall ["FDZ_fnc_placeBatch", _machine, false];
                };
            } forEach _batches;
        };
    } forEach FDZ_jobs;
    FDZ_jobs = FDZ_jobs select {!(_x select 6)};
};

if (isServer) then {
    addMissionEventHandler ["PlayerDisconnected", {
        private _owner = _this select 4;
        if (_owner > 2) then {FDZ_readyOwners = FDZ_readyOwners - [_owner];};
    }];
    call FDZ_fnc_refreshAreaAvailability;
    FDZ_nextAreaCheck = diag_tickTime + 1;
    addMissionEventHandler ["EachFrame", {
        // Let closing tickets release their locks, then retire the server loop.
        if ((missionNamespace getVariable ["VMF_missionLive", false]) && {FDZ_jobs isEqualTo []}) exitWith {
            removeMissionEventHandler ["EachFrame", _thisEventHandler];
        };
        // Recheck occasionally so late-created or removed areas update the action.
        if (diag_tickTime >= FDZ_nextAreaCheck) then {
            FDZ_nextAreaCheck = diag_tickTime + 1;
            call FDZ_fnc_refreshAreaAvailability;
        };
        if (diag_tickTime >= FDZ_nextTick) then {
            FDZ_nextTick = diag_tickTime + 0.1;
            call FDZ_fnc_serverTick;
        };
    }];
    missionNamespace setVariable ["FDZ_enabled", missionNamespace getVariable ["FDZ_enabled", true], true];
} else {
    // Joining players and headless clients retry until this server confirms registration.
    FDZ_readyConfirmed = false;
    [] spawn {
        while {!FDZ_readyConfirmed && {!(missionNamespace getVariable ["VMF_missionLive", false])}} do {
            [clientOwner, FDZ_version] remoteExecCall ["FDZ_fnc_ready", 2, false];
            uiSleep 2;
        };
    };
};

if (!hasInterface) exitWith {};
FDZ_selecting = false;
FDZ_pending = false;
FDZ_pendingUntil = 0;
FDZ_pendingRequest = -1;
FDZ_pendingUnit = objNull;
FDZ_requestSerial = 0;
FDZ_clickEH = -1;
FDZ_mapEH = -1;
FDZ_selectingUnit = objNull;
FDZ_fnc_cancelSelection = compileFinal {
    FDZ_selecting = false;
    if (FDZ_clickEH >= 0) then {
        removeMissionEventHandler ["MapSingleClick", FDZ_clickEH];
    };
    if (FDZ_mapEH >= 0) then {
        removeMissionEventHandler ["Map", FDZ_mapEH];
    };
    FDZ_clickEH = -1;
    FDZ_mapEH = -1;
    FDZ_selectingUnit = objNull;
};

FDZ_fnc_openDeploymentMap = compileFinal {
    if (FDZ_selecting || {FDZ_pending} || {!([player] call FDZ_fnc_actionAvailable)}) exitWith {};
    FDZ_selecting = true;
    FDZ_selectingUnit = player;
    FDZ_clickEH = addMissionEventHandler ["MapSingleClick", {
        params ["_selectedUnits", "_pos", "_alt", "_shift"];
        if (!FDZ_selecting || {_alt} || {_shift}) exitWith {};
        if (player != FDZ_selectingUnit || {!([player] call FDZ_fnc_canDeploy)}) exitWith {
            call FDZ_fnc_cancelSelection;
            openMap false;
        };
        call FDZ_fnc_cancelSelection;
        openMap false;
        FDZ_pending = true;
        FDZ_pendingUntil = diag_tickTime + 35;
        FDZ_requestSerial = FDZ_requestSerial + 1;
        FDZ_pendingRequest = FDZ_requestSerial;
        FDZ_pendingUnit = player;
        if (isServer) then {
            // Keep hosted/singleplayer validation in the unscheduled environment.
            isNil {[player, _pos, FDZ_pendingRequest] call FDZ_fnc_requestDeploy;};
        } else {
            [player, _pos, FDZ_pendingRequest] remoteExecCall ["FDZ_fnc_requestDeploy", 2, false];
        };
    }];
    FDZ_mapEH = addMissionEventHandler ["Map", {
        params ["_opened", "_forced"];
        if (!_opened && {FDZ_selecting}) then {
            call FDZ_fnc_cancelSelection;
        };
    }];
    openMap true;
    systemChat "Click inside an allowed area. Close the map to cancel.";
};

// Follows leadership changes, phase changes, respawn, and players joining late.
[] spawn {
    waitUntil {uiSleep 0.25; !isNull player};
    private _actionUnit = objNull;
    private _actionID = -1;
    while {!(missionNamespace getVariable ["VMF_missionLive", false])} do {
        private _eligible = [player] call FDZ_fnc_canDeploy;
        if (FDZ_pending && {FDZ_pendingUnit != player}) then {
            // Respawn/team switch cannot leave the new player object waiting on an old reply.
            FDZ_pending = false;
            FDZ_pendingRequest = -1;
        };
        if (FDZ_selecting && {!_eligible || {player != FDZ_selectingUnit}}) then {
            call FDZ_fnc_cancelSelection;
            openMap false;
        };
        if (FDZ_pending && {diag_tickTime > FDZ_pendingUntil}) then {
            FDZ_pending = false;
            systemChat "FDZ: No final server reply. Check the FDZ remote-execution entries and server RPT before retrying.";
        };
        private _showAction = ([player] call FDZ_fnc_actionAvailable) && {!FDZ_selecting} && {!FDZ_pending};
        if (_actionID >= 0 && {!_showAction || {_actionUnit != player}}) then {
            if (!isNull _actionUnit) then {_actionUnit removeAction _actionID;};
            _actionID = -1;
            _actionUnit = objNull;
        };
        if (_showAction && {_actionID < 0}) then {
            _actionUnit = player;
            _actionID = player addAction [
                "<t color='#FFAA00'>FDZ</t>",
                {call FDZ_fnc_openDeploymentMap;},
                nil, 1000, false, true, "",
                // _target becomes the vehicle when mounted; _this is still the player.
                "_this == player && {[_this] call FDZ_fnc_actionAvailable} && {!FDZ_selecting} && {!FDZ_pending}",
                50, false
            ];
        };
        uiSleep 0.25;
    };
    if (_actionID >= 0 && {!isNull _actionUnit}) then {_actionUnit removeAction _actionID;};
    if (FDZ_selecting) then {
        call FDZ_fnc_cancelSelection;
        openMap false;
    };
};
