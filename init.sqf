enableEnvironment [false, true];
enableSentences false;

call compile preprocessFileLineNumbers "custom\fdz\fdz_config.sqf";
if (FDZ_systemEnabled) then {
    [] execVM "custom\fdz\fdz.sqf";
};

// Clients start the roster in initPlayerLocal.sqf after capturing their kit.
if (isDedicated) then {[] execVM "roster.sqf";};
if (hasInterface) then {
    waitUntil {!isNull player};
    player setSpeaker "NoVoice";
    [] execVM "briefing.sqf";
};
