// Diary text sits on a dark panel. Map markers keep the original color passed to this function.
params ["_base"];
switch (toUpper _base) do {
    case "#F2BD29": {"#F9CF6C"};  // Company and instructors
    case "#E60000": {"#FF9999"};  // Alpha
    case "#0000FF": {"#A9B8FF"};  // Bravo
    case "#00CC00": {"#94E598"};  // Charlie
    case "#FF4C66": {"#FFA6B5"};  // Delta
    case "#004C99": {"#8EC7FF"};  // Air
    case "#F08231": {"#FFC18A"};  // Weapons
    case "#D96600": {"#FFAD66"};  // Armor
    case "#90AA86": {"#B8D1AF"};
    case "#C3A487": {"#DEC1A6"};
    case "#800000": {"#E4A2A2"};
    case "#008000": {"#9FCDA3"};
    case "#660080": {"#DBABE7"};
    default {_base};
}
