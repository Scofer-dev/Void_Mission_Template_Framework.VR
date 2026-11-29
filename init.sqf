enableEnvironment [false, true];
enableSentences false;
// Initialize FDZ on every machine, including dedicated servers and headless clients.
call compile preprocessFileLineNumbers "custom\fdz\fdz_config.sqf";
if (FDZ_systemEnabled) then {
    [] execVM "custom\fdz\fdz.sqf";
};

// Players launch the roster with their initial kit in initPlayerLocal.sqf.
if (isDedicated) then {[] execVM "roster.sqf";};
if (hasInterface) then {
    waitUntil {!isNull player};
    player setSpeaker "NoVoice";
    [] execVM "briefing.sqf";
};
