/*
    Forward Deployment Zone settings for the Void Mission Framework.
    Located in custom\fdz with the FDZ script and remote-execution include.
    Loaded on EVERY machine by init.sqf BEFORE custom\fdz\fdz.sqf.
    The master switch below is shared; the remaining settings are server-only.

    In Eden, move or resize the example area markers. To add a zone, draw a
    RECTANGLE or ELLIPSE marker, or name a trigger, and add its variable name
    to the relevant side below. Trigger activation and height are ignored.
    Triggers alone do not draw visible map zones. Use dry land for infantry
    and ground vehicles, or deep water for boats. A side needs at least one
    existing area with nonzero width and height to see the action.
*/
// Set false to disable the entire FDZ system. Restart the mission after editing.
FDZ_systemEnabled = true;

if (!isServer) exitWith {};

FDZ_allowedAreasBySide = [
    [west, ["fdz_zone_west"]],
    [east, ["fdz_zone_east"]],
    [independent, ["fdz_zone_independent"]]
];
// Optional shared marker/trigger names. Every side can use these zones.
FDZ_allowedAreas = [];
FDZ_spacing = 5;          // Metres laterally/rearward per wedge row; minimum 3.
FDZ_vehicleGap = 3;       // Extra metres between vehicle clearance circles; minimum 1.
FDZ_vehicleMaxGradient = 0.25; // Maximum ground-vehicle slope (0.25 is about 14 degrees).
FDZ_boatMinDepth = 2;     // Minimum water depth in metres; large hulls may need more.
FDZ_cooldown = 5;         // Seconds AFTER confirmation finishes, including failure.
FDZ_confirmTimeout = 12; // Seconds to confirm the whole group; clamped to 5..30.

// Runtime state. Mission Start closes FDZ and publishes that state to JIP.
FDZ_enabled = FDZ_systemEnabled
    && {missionNamespace getVariable ["VMF_safeStartEnabled", true]}
    && {!(missionNamespace getVariable ["VMF_missionLive", false])};
