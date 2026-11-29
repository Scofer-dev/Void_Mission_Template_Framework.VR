// Configure FDZ on each machine before init.sqf starts the deployment script.
// Set FDZ_systemEnabled to false and restart the mission to disable FDZ.

FDZ_systemEnabled = true;

if (!isServer) exitWith {};

// Assign rectangle markers, ellipse markers, or named Eden triggers to each side.
FDZ_allowedAreasBySide = [
    [west, ["fdz_zone_west"]],
    [east, ["fdz_zone_east"]],
    [independent, ["fdz_zone_independent"]]
];
// Markers and triggers shared by all sides.
FDZ_allowedAreas = [];
FDZ_spacing = 5;               // Meters to each side and rear per wedge row (minimum 3).
FDZ_vehicleGap = 3;            // Extra meters between vehicle clearance circles (minimum 1).
FDZ_vehicleMaxGradient = 0.25; // Maximum ground vehicle slope (0.25 is about 14 degrees).
FDZ_boatMinDepth = 2;          // Minimum water depth in meters. Larger hulls can require more.
FDZ_cooldown = 5;              // Seconds after a deployment completes or fails.
FDZ_confirmTimeout = 12;       // Seconds to confirm the whole group (range 5 to 30).

// Mission Start publishes the closure to joining players.
FDZ_enabled = FDZ_systemEnabled
    && {missionNamespace getVariable ["VMF_safeStartEnabled", true]}
    && {!(missionNamespace getVariable ["VMF_missionLive", false])};
