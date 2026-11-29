enableEnvironment [false, true];
enableSentences false;
// Initialize FDZ on every machine, including dedicated servers and headless clients.
call compile preprocessFileLineNumbers "custom\fdz\fdz_config.sqf";
if (FDZ_systemEnabled) then {
    [] execVM "custom\fdz\fdz.sqf";
};

player setSpeaker "NoVoice";

// JIP-able Briefing and Platoon Roster
if (!isDedicated) then {
      waitUntil {!isNull player}; // waitUntil the player variable exists

      // Briefing	  
      [] execVM "briefing.sqf";
                                          
      // Platoon Roster Creater
      [0,false,false,"ColorWEST","'#0066CC'"] execVM "roster.sqf";
};
