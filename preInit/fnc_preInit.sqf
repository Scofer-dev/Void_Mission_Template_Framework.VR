// Initialize mission state before player and server scripts run.

missionNamespace setVariable ["VMF_missionLive", false];
missionNamespace setVariable ["VMF_safeStartEnabled", true];
missionNamespace setVariable ["VMF_allowTeleport", false];
missionNamespace setVariable ["VMF_teleportPoolArray", []];
