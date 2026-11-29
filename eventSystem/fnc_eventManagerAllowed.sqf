// Registration/removal runs on the server. Remote clients must own an assigned curator.
if (!isServer || {isRemoteExecutedJIP}) exitWith {false};
if (!isRemoteExecuted || {remoteExecutedOwner == 2}) exitWith {true};
private _sender = remoteExecutedOwner;
_sender > 2 && {
    allCurators findIf {
        private _unit = getAssignedCuratorUnit _x;
        !isNull _unit && {isPlayer _unit} && {owner _unit == _sender}
    } >= 0
}
