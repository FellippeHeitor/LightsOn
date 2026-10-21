#!/bin/sh
# Checks the BASIC SolveBoard in lightson.bas against the Python reference solver.
# Usage: tools/check_solver.sh [path/to/qb64pe] [number of cases]
set -e
cd "$(dirname "$0")/.."
QB64="${1:-qb64pe}"
COUNT="${2:-48}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

python3 tools/solver.py --cases "$COUNT" > "$WORK/cases.txt"

{
    cat <<'BAS'
$CONSOLE:ONLY
OPTION _EXPLICIT
CONST true = -1, false = NOT true
TYPE obj
    i AS INTEGER
    j AS INTEGER
    x AS INTEGER
    y AS INTEGER
    w AS INTEGER
    h AS INTEGER
    IsOn AS _BYTE
    lastSwitch AS SINGLE
    lastHint AS SINGLE
END TYPE
DIM SHARED lights(1 TO 20, 1 TO 20) AS obj, maxGridW AS INTEGER, maxGridH AS INTEGER
DIM SHARED solution(1 TO 20, 1 TO 20) AS _BYTE
DIM SHARED PopCount16(0 TO 65535) AS _UNSIGNED _BYTE
DIM W AS INTEGER, H AS INTEGER, bits AS STRING, expected AS INTEGER, got AS INTEGER
DIM i AS INTEGER, j AS INTEGER, failures AS INTEGER, total AS INTEGER, t0 AS DOUBLE
ON ERROR GOTO Failed 'report runtime errors on the console instead of a dialog
OPEN COMMAND$(1) FOR INPUT AS #1
DO UNTIL EOF(1)
    INPUT #1, W, H, bits, expected
    maxGridW = W: maxGridH = H
    FOR j = 1 TO H: FOR i = 1 TO W
        lights(i, j).IsOn = (MID$(bits, (j - 1) * W + i, 1) = "1")
    NEXT: NEXT
    t0 = TIMER(.001)
    got = SolveBoard
    'apply the solution and make sure every bulb ends up on
    FOR j = 1 TO H: FOR i = 1 TO W
        IF solution(i, j) THEN
            IF i > 1 THEN lights(i - 1, j).IsOn = NOT lights(i - 1, j).IsOn
            IF i < W THEN lights(i + 1, j).IsOn = NOT lights(i + 1, j).IsOn
            IF j > 1 THEN lights(i, j - 1).IsOn = NOT lights(i, j - 1).IsOn
            IF j < H THEN lights(i, j + 1).IsOn = NOT lights(i, j + 1).IsOn
        END IF
    NEXT: NEXT
    DIM allOn AS _BYTE: allOn = true
    FOR j = 1 TO H: FOR i = 1 TO W
        IF lights(i, j).IsOn = false THEN allOn = false
    NEXT: NEXT
    total = total + 1
    IF got <> expected OR (got >= 0 AND allOn = false) THEN
        failures = failures + 1
        PRINT "FAIL"; W; "x"; H; " expected"; expected; " got"; got; " all on:"; allOn
    ELSE
        PRINT USING "ok   ##x## min ### (#.### s)"; W; H; got; TIMER(.001) - t0
    END IF
LOOP
CLOSE #1
PRINT failures; "failures out of"; total
IF failures THEN SYSTEM 1
SYSTEM 0
Failed:
PRINT "Runtime error"; ERR; "on line"; _ERRORLINE
SYSTEM 2
BAS
    sed -n "/^'--- solver begin/,/^'--- solver end/p" lightson.bas
} > "$WORK/check.bas"

"$QB64" -x "$WORK/check.bas" -o "$WORK/check" > "$WORK/build.log" 2>&1 || { cat "$WORK/build.log"; exit 1; }
"$WORK/check" "$WORK/cases.txt"
