// Drop the listed players from an AI aircraft on the server using the specified altitude and heading.
// Author: Scofer
// ["LIB_C47_Skytrain", [1500, 3050, 300], 90, [playerOne, playerTwo]] call VMF_fnc_playerParadrop;

if !(isServer) exitWith {};

params [
    ["_aircraftClass", "", [""]],
    ["_dropPos", [0, 0, 0], [[]]],
    ["_direction", -1, [0]],
    ["_players", [], [[]]],
    ["_side", west, [west]],
    ["_parachute", "B_Parachute", [""]]
];

if (_aircraftClass isEqualTo "") exitWith {};
if (_dropPos isEqualTo [0, 0, 0]) exitWith {};
if (_direction isEqualTo -1) exitWith {};
if (_players isEqualTo []) exitWith {};

private _dropHeight = _dropPos select 2;

_dropPos params [
    "_dropPosX",
    "_dropPosY",
    "_dropPosZ"
];

// Start the aircraft 3 km behind the drop point.
private _startPosX = (3000 * (sin(_direction - 180))) + _dropPosX;
private _startPosY = (3000 * (cos(_direction - 180))) + _dropPosY;

private _runUpStartPos = [
    _startPosX,
    _startPosY,
    _dropHeight
];

private _runExitPos = [
    (3000 * (sin(_direction))) + _dropPosX,
    (3000 * (cos(_direction))) + _dropPosY,
    _dropHeight
];

private _runDistance = _runUpStartPos distance _runExitPos;

private _positionArray = [];
for "_i" from 0 to _runDistance step 1000 do {
    private _xPos = (_i * (sin _direction)) + _startPosX;
    private _yPos = (_i * (cos _direction)) + _startPosY;

    _positionArray pushBack [_xPos, _yPos, _dropHeight];
};

[_runUpStartPos, _direction, _aircraftClass, _side] call BIS_fnc_spawnVehicle params [
    "_plane",
    "_crew",
    "_group"
];

_plane enableSimulationGlobal false;
_plane allowDamage false;
_plane disableAI "TARGET";
_plane disableAI "AUTOTARGET";

_plane flyInHeightASL [_dropHeight, _dropHeight, _dropHeight];
_plane lock true;
_plane setVariable ["VMF_paradropParams", [_players, _parachute], true];

_group allowFleeing 0;
_group setBehaviour "CARELESS";
_group setSpeedMode "LIMITED";
_group setCombatMode "WHITE";

{
    private _waypoint = _group addWaypoint [_x, -1];
    _waypoint setWaypointType "MOVE";
    _waypoint setWaypointForceBehaviour true;

    switch (_forEachIndex) do {
        case 3: { // Drop waypoint
            _waypoint setWaypointStatements [
                "true",
                toString {
                    private _plane = vehicle leader this;

                    [_plane] spawn {
                        if (isServer) then {
                            _this params [
                                "_plane"
                            ];

                            _plane getVariable "VMF_paradropParams" params [
                                ["_paratroopers", [], [[]]],
                                ["_parachute", "B_Parachute", [""]]
                            ];

                            {
                                private _unit = _x;

                                [_parachute] remoteExec ["VMF_fnc_playerParadropLocal", _unit];
                                [_unit] remoteExec ["unassignVehicle", 0];

                                sleep 1;
                            } forEach _paratroopers;
                        };
                    };
                }
            ];
        };
        case 6: { // Cleanup waypoint
            _waypoint setWaypointStatements [
                "true",
                toString {
                    if (isServer) then {
                        [this] call VMF_fnc_deleteVehicle;
                    };
                }
            ];
            _waypoint setWaypointCompletionRadius 500;
        };
    };
} forEach _positionArray;

{
    [_x, _plane] remoteExec ["moveInCargo", _x];
    [_x, _plane] remoteExec ["assignAsCargo", 0];
    _x assignAsCargo _plane; // Keep the AI pilot from diverting to collect cargo.
} forEach _players;

_group setGroupOwner 2;
_plane engineOn true;

_plane enableSimulationGlobal true;
_plane setVelocityModelSpace [0, 100, 0];
