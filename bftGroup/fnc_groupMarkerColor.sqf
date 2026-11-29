// Convert the roster's #RRGGBB into a local marker color. Cached per color/client.
// Arma 3 2.20+ supports exact RGB; older clients use the closest configured color.
params ["_hex", ["_fallback", "ColorWhite"]];
if !(_hex isEqualType "") exitWith {_fallback};
_hex = toUpper _hex;
private _chars = toArray _hex;
if (count _chars != 7 || {_chars select 0 != 35}) exitWith {_fallback};
private _digits = toArray "0123456789ABCDEF";
if ((_chars select [1, 6]) findIf {!(_x in _digits)} >= 0) exitWith {_fallback};

if (isNil "VMF_groupBFT_colorCache") then {VMF_groupBFT_colorCache = createHashMap;};
private _cached = VMF_groupBFT_colorCache getOrDefault [_hex, ""];
if (_cached != "") exitWith {_cached};

private _rgb = [];
for "_i" from 1 to 5 step 2 do {
    _rgb pushBack (((_digits find (_chars select _i)) * 16 +
        (_digits find (_chars select (_i + 1)))) / 255);
};
private _color = _fallback;
if ((productVersion select 2) >= 220) then {
    _color = format ["#(%1,%2,%3,1)", _rgb select 0, _rgb select 1, _rgb select 2];
} else {
    private _closest = 1e10;
    {
        private _rgba = getArray (_x >> "color");
        if (count _rgba >= 4 && {(_rgba findIf {!(_x isEqualType 0)}) < 0} && {_rgba select 3 > 0}) then {
            private _distance = ((_rgb select 0) - (_rgba select 0)) ^ 2 +
                ((_rgb select 1) - (_rgba select 1)) ^ 2 +
                ((_rgb select 2) - (_rgba select 2)) ^ 2;
            if (_distance < _closest) then {
                _closest = _distance;
                _color = configName _x;
            };
        };
    } forEach ("true" configClasses (configFile >> "CfgMarkerColors"));
};
VMF_groupBFT_colorCache set [_hex, _color];
_color
