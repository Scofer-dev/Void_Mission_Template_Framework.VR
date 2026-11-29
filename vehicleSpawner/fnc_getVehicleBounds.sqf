// Return model-space line segments for vehicle clearance checks and the placement preview.
// Author: Scofer

params [
    ["_vehicle", objNull, [objNull]]
];

if (isNull _vehicle) exitWith {
    ["Null vehicle passed to VMF_fnc_getVehicleBounds"] call BIS_fnc_error;
};

private _vehicleBB = 0 boundingBoxReal _vehicle;

_vehicleBB params ["_point1", "_point2"];

_point1 params ["_left", "_back", "_top"];
_point2 params ["_right", "_front", "_bottom"];

private _xAxis = abs (_right - _left) / 1.5;
private _yAxis = abs (_front - _back) / 1.5;

_vehicle setVariable ["VMF_spawnVehicle_areaAxis", [_xAxis, _yAxis]];

[
    // The preview draws these 12 box edges.
    [[_left, _front, _bottom], [_left, _front, _top]],
    [[_left, _back, _bottom], [_left, _back, _top]],
    [[_right, _front, _bottom], [_right, _front, _top]],
    [[_right, _back, _bottom], [_right, _back, _top]],
    [[_left, _front, _bottom], [_right, _front, _bottom]],
    [[_left, _front, _top], [_right, _front, _top]],
    [[_left, _back, _bottom], [_right, _back, _bottom]],
    [[_left, _back, _top], [_right, _back, _top]],
    [[_left, _front, _bottom], [_left, _back, _bottom]],
    [[_left, _front, _top], [_left, _back, _top]],
    [[_right, _front, _bottom], [_right, _back, _bottom]],
    [[_right, _front, _top], [_right, _back, _top]],

    // Face diagonals catch obstacles between the edges.
    [[_left, _front, _bottom], [_right, _front, _top]],
    [[_right, _front, _bottom], [_left, _front, _top]],
    [[_left, _back, _bottom], [_right, _back, _top]],
    [[_right, _back, _bottom], [_left, _back, _top]],
    [[_left, _front, _bottom], [_left, _back, _top]],
    [[_left, _front, _top], [_left, _back, _bottom]],
    [[_right, _front, _bottom], [_right, _back, _top]],
    [[_right, _front, _top], [_right, _back, _bottom]],
    [[_left, _front, _top], [_right, _back, _top]],
    [[_right, _front, _top], [_left, _back, _top]],
    [[_left, _front, _bottom], [_right, _back, _bottom]],
    [[_right, _front, _bottom], [_left, _back, _bottom]],

    // Interior diagonals and center lines.
    [[_left, _front, _bottom], [_right, _back, _top]],
    [[_left, _front, _top], [_right, _back, _bottom]],
    [[_left, _back, _bottom], [_right, _front, _top]],
    [[_left, _back, _top], [_right, _front, _bottom]],
    [[0, _front, _bottom], [0, _back, _top]],
    [[0, _front, _top], [0, _back, _bottom]],
    [[_left, _front, 0], [_right, _back, 0]],
    [[_left, _back, 0], [_right, _front, 0]],
    [[_left, 0, 0], [_right, 0, 0]],
    [[0, _back, 0], [0, _front, 0]],
    [[0, 0, _bottom], [0, 0, _top]]
];
