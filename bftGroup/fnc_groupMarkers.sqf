/* ----------------------------------------------------------------------------
Function: VMF_fnc_groupMarkers

Description:
    Tracks friendly groups containing playable units

Execution:
	- Local: Yes
	- Server: No
	- Global: Yes

Parameters:
    0: Update Delay <Number>			Default: 3
	1: Max Unit Distance <Number>		Default: 100
	2: Friendly Side Markers <Bool>		Default: false

Example:
	Enable Group BFT for the local player with default parameters
	[] call VMF_fnc_groupMarkers;

	Enable Group BFT for all players with custom parameters
	[5,50,false] remoteExec ["VMF_fnc_groupMarkers",[0,-2] select isDedicated,true];

Returns:
    Nothing

Author:
    Scofer
---------------------------------------------------------------------------- */
if (!hasInterface || {playerSide == sideLogic}) exitWith {};

// Start a dedicated worker, even when called from another scheduled script.
if (canSuspend) exitWith {isNil {_this call VMF_fnc_groupMarkers};};
if (missionNamespace getVariable ["VMF_groupBFT_active", false]) exitWith {};
VMF_groupBFT_active = true;
VMF_groupBFT_tracked = [];
VMF_groupBFT_removeMarker = {
    params ["_group", "_marker", "_renameHandler", "_emptyHandler"];
    deleteMarkerLocal _marker;
    if (!isNull _group) then {
        _group removeEventHandler ["GroupIdChanged", _renameHandler];
        _group removeEventHandler ["Empty", _emptyHandler];
        _group setVariable ["VMF_bftGroupMarker", nil];
    };
};

VMF_groupBFT_worker = _this spawn {
    params [
        ["_updateTimer", 3, [0]],
        ["_maxDistance", 100, [0]],
        ["_friendSideMarkers", false, [false]]
    ];

    while {VMF_groupBFT_active} do {
        private _eligible = [];
        private _playerSide = side player;
        private _slots = if (isMultiplayer) then {playableUnits} else {switchableUnits};
        {_eligible pushBackUnique (group _x)} forEach _slots;
        _eligible = _eligible select {
            !isNull _x && {side _x == _playerSide || {_friendSideMarkers && {_playerSide getFriend (side _x) > 0.6}}}
        };

        // Keep marker names in the registry so even a deleted group can be cleaned up.
        for "_index" from (count VMF_groupBFT_tracked - 1) to 0 step -1 do {
            private _entry = VMF_groupBFT_tracked select _index;
            if !((_entry select 0) in _eligible) then {
                _entry call VMF_groupBFT_removeMarker;
                VMF_groupBFT_tracked deleteAt _index;
            };
        };

        {
            private _group = _x;
            private _leader = leader _group;
            if (isNull _leader) then {continue};
            private _marker = _group getVariable ["VMF_bftGroupMarker", ""];
            if (_marker == "") then {
                // Register the marker and its handlers together, so disabling can always remove them.
                isNil {
                    VMF_groupBFT_nextMarker = (missionNamespace getVariable ["VMF_groupBFT_nextMarker", 0]) + 1;
                    _marker = createMarkerLocal [format ["VMF_groupBFT_%1", VMF_groupBFT_nextMarker], getPos _leader];
                    _marker setMarkerShapeLocal "ICON";
                    _marker setMarkerShadowLocal false;
                    _group setVariable ["VMF_bftGroupMarker", _marker];
                    private _renameHandler = _group addEventHandler ["GroupIdChanged", {
                        params ["_group"];
                        private _marker = _group getVariable ["VMF_bftGroupMarker", ""];
                        _marker setMarkerTextLocal (([_group] call VMF_fnc_groupMarkerStyle) select 2);
                    }];
                    private _emptyHandler = _group addEventHandler ["Empty", {
                        params ["_group"];
                        (_group getVariable ["VMF_bftGroupMarker", ""]) setMarkerAlphaLocal 0;
                    }];
                    VMF_groupBFT_tracked pushBack [_group, _marker, _renameHandler, _emptyHandler];
                };
            };

            ([_group] call VMF_fnc_groupMarkerStyle) params ["_markerType", "_markerColor", "_markerLabel"];
            _marker setMarkerTypeLocal _markerType;
            _marker setMarkerColorLocal _markerColor;
            _marker setMarkerTextLocal _markerLabel;

            private _positions = [];
            {
                if (_leader distance _x <= _maxDistance) then {
                    _positions pushBackUnique ((getPos _x) select [0, 2]);
                };
            } forEach units _group;
            if (_positions isNotEqualTo []) then {
                private _sum = [0, 0];
                {_sum = _sum vectorAdd _x} forEach _positions;
                _marker setMarkerPosLocal (_sum vectorMultiply (1 / count _positions));
                _marker setMarkerAlphaLocal 1;
            };
        } forEach _eligible;

        sleep _updateTimer;
    };
};
