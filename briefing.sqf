// Use single quotes in diary tags, for example <img image='overview.jpg'/>.
// https://community.bistudio.com/wiki/createDiaryRecord

// Summarize the mission background, weather, and known forces.
private _situation = ["diary", ["Situation", "
*** Insert general information per the above description.***
<br/><br/>

<font size='18'>WEATHER</font><br/>
*** Some details of weather conditions, can be removed if unwanted ***
<br/><br/>

<font size='18' color='#004C99'>FRIENDLY FORCES</font>
<br/>
*** Detail friendly forces that are external to the playable force. ***
<br/><br/>

<font size='18' color='#800000'>ENEMY FORCES</font>
<br/>
*** Provide information on enemy forces.***
"]];

// Link map objectives with <marker name='MARKERNAME'>objective text</marker>.
private _mission = ["diary", ["Mission", "
*** Provide a short summary of the mission objectives here. ***
<br/><br/>
<font size='18' color='#C7A84A'>PRIMARY OBJECTIVES</font>
<br/>
- Primary Objective #1<br/>
- Primary Objective #2
<br/><br/>

<font size='18' color='#8FA3B8'>SECONDARY OBJECTIVES</font>
<br/>
- N/A
"]];

private _execution = ["diary", ["Execution", "
<font size='18'>COMMANDER'S INTENT</font>
<br/>
*** Insert very short summary of plan here. ***
<br/><br/>

<font size='18'>MOVEMENT PLAN</font>
<br/>
*** Insert movement instructions here. ***
<br/><br/>

<font size='18'>FIRE SUPPORT PLAN</font>
<br/>
*** Provide details on any available fire support. ***
<br/><br/>

<font size='18'>SPECIAL TASKS</font>
<br/>
*** Insert instructions for specific units here. ***
"]];

// Include equipment, vehicle capacities, and mission-specific instructions.
private _administration = ["diary", ["Administration", "
<font size='18'>RESPAWN</font><br/>
Respawn may be available by admin discretion, however it is not to be expected.
<br/><br/>

<font size='18'>RESUPPLY</font><br/>
*** Insert resupply details here ***
<br/><br/>

<font size='18'>RADIOS</font><br/>
See <log subject='VMF_signals' record='Record0'>Signals</log> for radio channels and spare radios.
<br/><br/>

<font size='18'>VEHICLES</font><br/>
*** Insert player vehicle details here ***
<br/><br/>

<font size='18'>AREA OF OPERATIONS</font><br/>
*** Insert AO details here ***
<br/><br/>

<font size='18'>MUSIC - REMOVE IF NOT NEEDED</font><br/>
Background music will play at certain parts of the mission. If you wish to hear it ensure your music volume is set to a sensible level so you can still hear player communications.
"]];

private _credits = ["diary", ["Credits", "
<br/>
<font size='18'>SPECIAL THANKS</font>
<br/>
*** Credit yourself or others who made this scenario. ***
<br/><br/>

"]];

private _notes = ["diary", ["Admin Notes", "
<font size='18'>HOST NOTES</font>
*** Insert any additional notes for session Zeus or admin. ***
<br/><br/>
<font size='18'>WIN CONDITIONS</font><br/>
*** Insert the potential outcomes and how this mission ends in win or fail. ***
"]];

if (playerSide == sideLogic || {!isMultiplayer || (call BIS_fnc_admin) > 0}) then {
    player createDiaryRecord _notes;
};

player createDiaryRecord _credits;
player createDiaryRecord _administration;
player createDiaryRecord _execution;
player createDiaryRecord _mission;
player createDiaryRecord _situation;
