// Configure inventory kits and match them to Eden slot descriptions.
// Author: Solskii

// Each kit uses a role key, a named template unit or getUnitLoadout array, and an optional display name.
missionNamespace setVariable ["VMF_invSwapKits", [
    ["rifleman", "kit_rifleman", "Rifleman"],
    ["team_leader", "kit_team_leader", "Team Leader"],
    ["squad_leader", "kit_squad_leader", "Squad Leader"],
    ["medic", "kit_medic", "Medic"],
    ["autorifleman", "kit_autorifleman", "Autorifleman"],
    ["assistant", "kit_assistant", "Assistant Autorifleman"],
    ["antitank", "kit_antitank", "AT Rifleman"]
]];

// Map lowercase slot descriptions to kit roles. The matcher ignores the @group suffix.
missionNamespace setVariable ["VMF_invSwapRoles", [
    ["rifleman", "rifleman"],
    ["team leader", "team_leader"], ["fireteam leader", "team_leader"], ["ftl", "team_leader"],
    ["squad leader", "squad_leader"], ["sl", "squad_leader"],
    ["medic", "medic"], ["plt medic", "medic"],
    ["autorifleman", "autorifleman"], ["ar", "autorifleman"],
    ["assistant autorifleman", "assistant"], ["asst. autorifleman", "assistant"], ["aar", "assistant"],
    ["at rifleman", "antitank"], ["rifleman (at)", "antitank"]
]];

// Choose a configured kit for unmatched slots.
missionNamespace setVariable ["VMF_invSwapDefaultRole", "rifleman"];
