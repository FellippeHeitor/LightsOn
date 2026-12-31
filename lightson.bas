'Lights On
'A game by Fellippe Heitor - @FellippeHeitor - fellippe@qb64.org
'
'Original concept by Avi Olti, Gyora Benedek, Zvi Herman, Revital Bloomberg, Avi Weiner and Michael Ganor
'https://en.wikipedia.org/wiki/Lights_Out_(game)
'
'Asset credits are in README.md

OPTION _EXPLICIT

$EXEICON:'./assets/lightson.ico'
$RESIZE:SMOOTH
_ICON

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

RANDOMIZE TIMER

CONST BulbSizeCount = 8
DIM SHARED Arena AS LONG, OverlayScreen AS LONG, Bg AS LONG
DIM SHARED IntroOn AS LONG, IntroOff AS LONG 'full-size bulbs for the intro
DIM SHARED BulbOn(1 TO BulbSizeCount) AS LONG, BulbOff(1 TO BulbSizeCount) AS LONG, BulbSize(1 TO BulbSizeCount) AS INTEGER
DIM SHARED GridOn AS LONG, GridOff AS LONG 'bulb images sized for the current grid
DIM SHARED LampOn AS LONG, LampOff AS LONG 'rating lamps on the end screen
DIM SHARED RestartIcon AS LONG, MouseCursor AS LONG
DIM SHARED Ding AS LONG, Piano AS LONG, Switch AS LONG, Bonus AS LONG
DIM SHARED Arial AS LONG, FontHeight AS INTEGER
DIM SHARED maxGridW AS INTEGER, maxGridH AS INTEGER
DIM SHARED lights(1 TO 20, 1 TO 20) AS obj
DIM SHARED start!, moves AS INTEGER, Level AS INTEGER
DIM SHARED MinMoves AS INTEGER, LevelScore AS LONG
REDIM SHARED BestLevelScore(1 TO 1) AS LONG 'total score = sum of the best score per level
DIM SHARED initialState(1 TO 20, 1 TO 20) AS _BYTE 'starting board, restored on restart
DIM SHARED solution(1 TO 20, 1 TO 20) AS _BYTE 'filled by SolveBoard: bulbs to press
DIM SHARED PopCount16(0 TO 65535) AS _UNSIGNED _BYTE 'bit counts, filled on first SolveBoard call
DIM SHARED TryAgain AS _BYTE, TutorialMode AS _BYTE
DIM SHARED MouseX AS INTEGER, MouseY AS INTEGER
DIM SHARED MouseDown AS _BYTE, MouseClicked AS _BYTE 'clicked = released this frame
DIM SHARED RightClicked AS _BYTE
REDIM SHARED UndoI(1 TO 256) AS INTEGER, UndoJ(1 TO 256) AS INTEGER 'pressed cells, most recent last
DIM SHARED UndoCount AS INTEGER
DIM SHARED HintUsed AS _BYTE 'a hint this attempt forfeits the bonus
DIM SHARED SaveFile AS STRING
DIM SHARED TutorialSeen AS _BYTE, HighestLevel AS INTEGER, SaveFailed AS _BYTE
DIM SHARED CursorI AS INTEGER, CursorJ AS INTEGER, KeyboardActive AS _BYTE 'keyboard cursor cell
REDIM SHARED Button(1 TO 1) AS obj, Caption(1 TO UBOUND(Button)) AS STRING

CONST LevelCount = 15
CONST PauseResume = 0, PauseRestart = 1, PauseQuit = 2
DIM SHARED LevelGridW(1 TO LevelCount) AS INTEGER, LevelGridH(1 TO LevelCount) AS INTEGER

'from p5js.bas - sound system
TYPE new_SoundHandle
    handle AS LONG
    sync AS _BYTE
END TYPE
REDIM SHARED loadedSounds(0) AS new_SoundHandle

DIM n AS INTEGER, k AS LONG
RESTORE LevelData
FOR n = 1 TO LevelCount
    READ LevelGridW(n), LevelGridH(n)
NEXT
RESTORE BulbSizeData
FOR n = 1 TO BulbSizeCount
    READ BulbSize(n)
NEXT

SaveFile = "lightson.dat"
$IF MAC THEN
    'in the .app bundle, assets are in Contents/Resources and the bundle may be read-only,
    'so progress goes to the user's Library
    IF _DIREXISTS("../Resources/assets") THEN
        CHDIR "../Resources"
        IF _DIREXISTS(ENVIRON$("HOME") + "/Library/Application Support") THEN
            SaveFile = ENVIRON$("HOME") + "/Library/Application Support/LightsOn"
            IF _DIREXISTS(SaveFile) = false THEN MKDIR SaveFile
            SaveFile = SaveFile + "/lightson.dat"
        END IF
    END IF
$END IF

GameSetup
LoadProgress
Intro

DO
    IF TryAgain THEN
        ResetLevel
    ELSE
        Level = Level + 1
        GenerateLevel
    END IF
    DO
        PollMouse
        UpdateScore
        HandleBoardClick
        IF RightClicked THEN UndoPress
        UpdateArena

        _DISPLAY

        k = ReadKey

        SELECT CASE k
            CASE 27 'ESC
                SELECT CASE PauseMenu
                    CASE PauseRestart: ResetLevel
                    CASE PauseQuit: SYSTEM
                END SELECT
            CASE 82, 114 'R
                ResetLevel
            CASE 18432: MoveCursor 0, -1 'up
            CASE 20480: MoveCursor 0, 1 'down
            CASE 19200: MoveCursor -1, 0 'left
            CASE 19712: MoveCursor 1, 0 'right
            CASE 90, 122 'Z
                UndoPress
            CASE 72, 104 'H
                ShowHint
            CASE 32, 13 'Space / Enter
                IF KeyboardActive THEN PressBulb CursorI, CursorJ ELSE MoveCursor 0, 0
        END SELECT

        _LIMIT 30
    LOOP UNTIL Victory

    'Give time for the last set of bulbs to light up
    DIM LastBulbs AS SINGLE
    LastBulbs = TIMER
    DO
        UpdateArena
        _DISPLAY
    LOOP UNTIL SecondsSince(LastBulbs) > .3

    EndScreen
    IF Level + 1 > HighestLevel THEN HighestLevel = Level + 1
    SaveProgress
LOOP

SaveError: 'save file couldn't be written (e.g. read-only folder): keep playing without saving
SaveFailed = true
RESUME NEXT

'Grid size (width, height) for each level, easiest first.
'Levels after the last one reuse a random entry from level 3 on.
LevelData:
DATA 1,2
DATA 2,2
DATA 4,5,4,5
DATA 5,7
DATA 7,9,7,9
DATA 7,11,7,11
DATA 10,10
DATA 9,11,9,11
DATA 11,17,11,17
DATA 20,20

'Pre-scaled bulb images in assets/ (lightonNN.png / lightoffNN.png), largest first.
'Runtime downscaling of the full-size image looks jagged, so these are kept.
BulbSizeData:
DATA 300,120,86,67,60,55,35,30

SUB Intro
    DIM Alpha AS INTEGER

    IF isLoaded(IntroOn) AND isLoaded(IntroOff) THEN
        _DEST OverlayScreen
        CLS , 0
        COLOR _RGB32(255, 255, 255), 0
        _PRINTSTRING (_WIDTH / 2 - _PRINTWIDTH("Lights On!") / 2, _HEIGHT - FontHeight * 2), "Lights On!"
        _DEST 0

        _PUTIMAGE (_WIDTH / 2 - _WIDTH(IntroOff) / 2, 0), IntroOff
        _DELAY .5
        p5play Piano
        _FONT 8
        DO
            IF Alpha < 255 THEN Alpha = Alpha + 5 ELSE EXIT DO
            _SETALPHA Alpha, , OverlayScreen
            _CLEARCOLOR _RGB32(0, 0, 0), OverlayScreen
            _SETALPHA Alpha, , IntroOn

            _PUTIMAGE (_WIDTH / 2 - _WIDTH(IntroOn) / 2, 0), IntroOn
            _PUTIMAGE , OverlayScreen
            COLOR _RGBA32(255, 255, 255, Alpha), 0
            _PRINTSTRING (_WIDTH / 2 - _PRINTWIDTH("Fellippe Heitor, 2017") / 2, _HEIGHT - FontHeight * 1.5), "Fellippe Heitor, 2017"

            _DISPLAY
            _LIMIT 20
        LOOP

        _FONT 16
    END IF

    DIM introScreen AS LONG
    introScreen = _COPYIMAGE(0) 'redrawn every frame so button shadows don't leave marks

    IF TutorialSeen = false AND isLoaded(MouseCursor) THEN
        'offer tutorial on the first run
        IF AskChoice("Show instructions?", 4, 5, introScreen) THEN
            TutorialMode = true
            ShowTutorial
            TutorialMode = false
        END IF
        'remember the choice either way, so the prompt isn't shown again
        TutorialSeen = true
        SaveProgress
    ELSEIF HighestLevel > 1 THEN
        IF AskChoice("Continue from level" + STR$(HighestLevel) + "?", 9, 10, introScreen) THEN Level = HighestLevel - 1
    END IF

    _FREEIMAGE introScreen
END SUB

FUNCTION AskChoice%% (question$, leftButton AS INTEGER, rightButton AS INTEGER, background AS LONG)
    'Show a question with two buttons over the background image.
    'Returns true for the left button (or Enter), false for the right one (or ESC).
    DIM k AS LONG

    _DEST OverlayScreen
    CLS , 0
    CenteredShadowText _HEIGHT / 2 - FontHeight * 2, question$
    _DEST 0

    DO
        PollMouse
        k = ReadKey
        _PUTIMAGE (0, 0), background
        _PUTIMAGE , OverlayScreen
        DrawButton leftButton, 170
        DrawButton rightButton, 170

        IF k = 13 OR (MouseClicked AND Hovering(Button(leftButton))) THEN AskChoice%% = true: EXIT DO
        IF k = 27 OR (MouseClicked AND Hovering(Button(rightButton))) THEN AskChoice%% = false: EXIT DO

        _DISPLAY
        _LIMIT 30
    LOOP
END FUNCTION

SUB LoadProgress
    'Save file: one key=value per line (version, tutorialSeen, highestLevel, totalScore, best.<level>)
    DIM f AS INTEGER, l$, p AS INTEGER, key$, value AS LONG, lv AS LONG

    IF _FILEEXISTS(SaveFile) = false THEN EXIT SUB
    TutorialSeen = true 'any save file, even the empty one older versions wrote, means the prompt was answered

    f = FREEFILE
    OPEN SaveFile FOR INPUT AS #f
    DO UNTIL EOF(f)
        LINE INPUT #f, l$
        p = INSTR(l$, "=")
        IF p > 0 THEN
            key$ = LCASE$(_TRIM$(LEFT$(l$, p - 1)))
            value = VAL(MID$(l$, p + 1))
            SELECT CASE key$
                CASE "tutorialseen": TutorialSeen = (value <> 0)
                CASE "highestlevel": HighestLevel = constrain(value, 0, 32000)
                CASE ELSE
                    IF LEFT$(key$, 5) = "best." THEN
                        lv = VAL(MID$(key$, 6))
                        IF lv >= 1 AND lv <= 32000 THEN
                            IF lv > UBOUND(BestLevelScore) THEN REDIM _PRESERVE BestLevelScore(1 TO lv) AS LONG
                            BestLevelScore(lv) = value
                        END IF
                    END IF
            END SELECT
        END IF
    LOOP
    CLOSE #f
END SUB

SUB SaveProgress
    DIM f AS INTEGER, i AS INTEGER

    SaveFailed = false
    ON ERROR GOTO SaveError
    f = FREEFILE
    OPEN SaveFile FOR OUTPUT AS #f
    IF SaveFailed THEN ON ERROR GOTO 0: EXIT SUB

    PRINT #f, "version=1"
    PRINT #f, "tutorialSeen=" + LTRIM$(STR$(-TutorialSeen))
    PRINT #f, "highestLevel=" + LTRIM$(STR$(HighestLevel))
    PRINT #f, "totalScore=" + LTRIM$(STR$(TotalScore))
    FOR i = 1 TO UBOUND(BestLevelScore)
        IF BestLevelScore(i) > 0 THEN PRINT #f, "best." + LTRIM$(STR$(i)) + "=" + LTRIM$(STR$(BestLevelScore(i)))
    NEXT
    CLOSE #f
    ON ERROR GOTO 0
END SUB

FUNCTION PauseMenu%
    'Darken the current frame and offer Resume / Restart / Quit.
    'ESC resumes, R restarts, Q quits. Time spent paused isn't counted.
    DIM snapshot AS LONG, pausedAt AS SINGLE, k AS LONG, b AS INTEGER, choice AS INTEGER

    snapshot = _COPYIMAGE(0)
    pausedAt = TIMER
    choice = -1
    DO
        PollMouse
        k = ReadKey

        _PUTIMAGE (0, 0), snapshot
        LINE (0, 0)-(_WIDTH - 1, _HEIGHT - 1), _RGBA32(0, 0, 0, 170), BF
        CenteredShadowText Button(6).y - FontHeight * 3, "Paused"
        FOR b = 6 TO 8
            DrawButton b, 170
            IF MouseClicked AND Hovering(Button(b)) THEN choice = b - 6
        NEXT

        SELECT CASE k
            CASE 27: choice = PauseResume
            CASE 82, 114: choice = PauseRestart
            CASE 81, 113: choice = PauseQuit
        END SELECT

        _DISPLAY
        _LIMIT 30
    LOOP UNTIL choice >= 0

    _FREEIMAGE snapshot
    start! = start! + SecondsSince(pausedAt)
    PauseMenu% = choice
END FUNCTION

FUNCTION ClickPause%%
    'Wait for a click, Enter or ESC. Returns true if ESC was pressed.
    DIM k AS LONG
    DO
        k = ReadKey

        PollMouse
        IF MouseClicked THEN EXIT DO

        _DISPLAY
        _LIMIT 30
    LOOP UNTIL k = 27 OR k = 13
    ClickPause%% = (k = 27)
END FUNCTION

SUB CenteredText (Text$)
    DIM tWidth AS INTEGER, tHeight AS INTEGER

    tWidth = _PRINTWIDTH(Text$) + 20
    tHeight = FontHeight * 3

    LINE (_WIDTH / 2 - tWidth / 2, _HEIGHT / 2 - tHeight / 2)-STEP(tWidth - 1, tHeight - 1), _RGBA32(255, 255, 255, 200), BF
    COLOR _RGB32(255, 255, 255), 0
    _PRINTSTRING (_WIDTH / 2 - _PRINTWIDTH(Text$) / 2 + 1, _HEIGHT / 2 - FontHeight / 2 + 1), Text$
    COLOR _RGB32(0, 0, 0), 0
    _PRINTSTRING (_WIDTH / 2 - _PRINTWIDTH(Text$) / 2, _HEIGHT / 2 - FontHeight / 2), Text$
END SUB

SUB ShadowText (x AS INTEGER, y AS INTEGER, Text$)
    'White text with a 1px black shadow
    COLOR _RGB32(0, 0, 0), 0
    _PRINTSTRING (x + 1, y + 1), Text$
    COLOR _RGB32(255, 255, 255), 0
    _PRINTSTRING (x, y), Text$
END SUB

SUB CenteredShadowText (y AS INTEGER, Text$)
    ShadowText _WIDTH / 2 - _PRINTWIDTH(Text$) / 2, y, Text$
END SUB

SUB DrawButton (idx AS INTEGER, idleAlpha AS INTEGER)
    'Hovered buttons are solid white with a drop shadow; idle ones are translucent
    IF Hovering(Button(idx)) THEN
        LINE (Button(idx).x + 5, Button(idx).y + 5)-STEP(Button(idx).w, Button(idx).h), _RGB32(0, 0, 0), BF
        LINE (Button(idx).x, Button(idx).y)-STEP(Button(idx).w, Button(idx).h), _RGB32(255, 255, 255), BF
    ELSE
        LINE (Button(idx).x, Button(idx).y)-STEP(Button(idx).w, Button(idx).h), _RGBA32(255, 255, 255, idleAlpha), BF
    END IF
    COLOR _RGB32(0, 0, 0), 0
    _PRINTSTRING (Button(idx).x + Button(idx).w / 2 - _PRINTWIDTH(Caption(idx)) / 2, Button(idx).y + Button(idx).h / 2 - FontHeight / 2), Caption(idx)
END SUB

SUB StatusText (Text$)
    COLOR _RGB32(0, 0, 0), _RGB32(255, 255, 255)
    CLS

    _PRINTSTRING (_WIDTH / 2 - _PRINTWIDTH(Text$) / 2, _HEIGHT - FontHeight * 1.5), Text$
END SUB

SUB GameSetup
    DIM n AS INTEGER, sz$

    'Load assets:
    Arena = _NEWIMAGE(600, 600, 32)

    'Arial = _LOADFONT("arial.ttf", 24)
    IntroOn = loadImage("assets/lighton.png")
    IntroOff = loadImage("assets/lightoff.png")
    FOR n = 1 TO BulbSizeCount
        sz$ = LTRIM$(STR$(BulbSize(n)))
        BulbOn(n) = loadImage("assets/lighton" + sz$ + ".png")
        BulbOff(n) = loadImage("assets/lightoff" + sz$ + ".png")
    NEXT
    n = PickBulbSize(120)
    LampOn = BulbOn(n): LampOff = BulbOff(n)

    Bg = loadImage("assets/bg.jpg")
    RestartIcon = loadImage("assets/restart.png")
    MouseCursor = loadImage("assets/mouse.png")

    Ding = loadSound("assets/ding.wav")
    Piano = loadSound("assets/piano.ogg")
    Switch = loadSound("assets/switch.wav")
    Bonus = loadSound("assets/bonus.wav")

    IF isLoaded(Bg) THEN _SETALPHA 30, , Bg
    IF Arial > 0 THEN FontHeight = _FONTHEIGHT(Arial) ELSE FontHeight = 16

    'Screen setup:
    SCREEN _NEWIMAGE(600, 600 + FontHeight * 2, 32)
    DO UNTIL _SCREENEXISTS: _LIMIT 30: LOOP
    _TITLE "Lights On"

    OverlayScreen = _NEWIMAGE(_WIDTH / 2, _HEIGHT / 2, 32)

    'Fonts can only be applied once the screen and overlay exist
    IF Arial > 0 THEN
        _FONT Arial
        _DEST OverlayScreen
        _FONT Arial
        _DEST 0
    END IF

    'Set buttons:
    REDIM Button(1 TO 10) AS obj, Caption(1 TO UBOUND(Button)) AS STRING

    DIM b AS INTEGER
    b = b + 1: Caption(b) = "Try again"
    Button(b).y = _HEIGHT / 2 + FontHeight * 11.5
    Button(b).w = _PRINTWIDTH(Caption(b)) + 40
    Button(b).x = _WIDTH / 2 - 10 - Button(b).w
    Button(b).h = 40

    b = b + 1: Caption(b) = "Next level"
    Button(b).y = _HEIGHT / 2 + FontHeight * 11.5
    Button(b).w = _PRINTWIDTH(Caption(b)) + 40
    Button(b).x = _WIDTH / 2 + 10
    Button(b).h = 40

    b = b + 1: Caption(b) = "Restart level"
    IF isLoaded(RestartIcon) THEN
        Button(b).w = _WIDTH(RestartIcon) + 20
        Button(b).h = FontHeight * 2
        Button(b).x = _WIDTH - Button(b).w - 10
        Button(b).y = _HEIGHT - FontHeight - Button(b).h / 2
    ELSE
        Button(b).h = FontHeight * 2
        Button(b).w = _PRINTWIDTH(Caption(b)) + 20
        Button(b).x = _WIDTH - 10 - Button(b).w
        Button(b).y = _HEIGHT - Button(b).h
    END IF

    b = b + 1: Caption(b) = "Yes"
    Button(b).y = _HEIGHT / 2 - FontHeight / 2
    Button(b).w = _PRINTWIDTH(Caption(b)) + 40
    Button(b).x = _WIDTH / 2 - 10 - Button(b).w
    Button(b).h = 40

    b = b + 1: Caption(b) = "No"
    Button(b).y = _HEIGHT / 2 - FontHeight / 2
    Button(b).w = _PRINTWIDTH(Caption(b)) + 40
    Button(b).x = _WIDTH / 2 + 10
    Button(b).h = 40

    'Pause menu (buttons 6 to 8), stacked in the middle of the screen
    DIM p AS INTEGER
    FOR p = 0 TO 2
        b = b + 1
        SELECT CASE p
            CASE 0: Caption(b) = "Resume"
            CASE 1: Caption(b) = "Restart"
            CASE 2: Caption(b) = "Quit"
        END SELECT
        Button(b).w = 160
        Button(b).h = 40
        Button(b).x = _WIDTH / 2 - Button(b).w / 2
        Button(b).y = _HEIGHT / 2 - 60 + p * 55
    NEXT

    'Continue prompt (buttons 9 and 10), in the same spots as Yes / No
    b = b + 1: Caption(b) = "Continue"
    Button(b) = Button(4)
    Button(b).w = _PRINTWIDTH(Caption(b)) + 40
    Button(b).x = _WIDTH / 2 - 10 - Button(b).w

    b = b + 1: Caption(b) = "Level 1"
    Button(b) = Button(5)
    Button(b).w = _PRINTWIDTH(Caption(b)) + 40
END SUB

FUNCTION PickBulbSize% (cellSize AS INTEGER)
    'Index of the largest pre-scaled bulb that fits in the cell (the smallest one if none fit)
    DIM n AS INTEGER
    FOR n = 1 TO BulbSizeCount
        IF BulbSize(n) <= cellSize + 1 THEN PickBulbSize% = n: EXIT FUNCTION
    NEXT
    PickBulbSize% = BulbSizeCount
END FUNCTION

FUNCTION loadImage& (file$)
    DIM tempHandle&

    IF _FILEEXISTS(file$) = 0 THEN EXIT FUNCTION

    tempHandle& = _LOADIMAGE(file$, 32)
    IF tempHandle& = -1 THEN 'load failed
        tempHandle& = 0
    END IF

    loadImage& = tempHandle&
END FUNCTION

FUNCTION isLoaded%% (imgHandle&)
    isLoaded%% = imgHandle& < -1
END FUNCTION

SUB GenerateLevel
    'Pick the grid for the current level, scramble it and save the starting state
    DIM i AS INTEGER, j AS INTEGER, n AS INTEGER
    DIM cellW AS INTEGER, cellH AS INTEGER

    IF Level <= LevelCount THEN n = Level ELSE n = _CEIL(RND * (LevelCount - 2)) + 2
    maxGridW = LevelGridW(n)
    maxGridH = LevelGridH(n)

    cellW = _WIDTH(Arena) / maxGridW
    cellH = _HEIGHT(Arena) / maxGridH
    n = PickBulbSize(cellH - 1)
    GridOn = BulbOn(n): GridOff = BulbOff(n)

    FOR i = 1 TO maxGridW
        FOR j = 1 TO maxGridH
            lights(i, j).x = i * cellW - cellW
            lights(i, j).y = j * cellH - cellH
            lights(i, j).w = cellW - 1
            lights(i, j).h = cellH - 1
            lights(i, j).i = i
            lights(i, j).j = j
        NEXT
    NEXT

    'Scramble with random presses from all-off, so the board is always solvable.
    'Re-roll boards that are too easy for their size (e.g. already all on).
    DIM attempt AS INTEGER, minimumTarget AS INTEGER
    minimumTarget = _MAX(1, (maxGridW * maxGridH) \ 6)
    DO
        FOR i = 1 TO maxGridW
            FOR j = 1 TO maxGridH
                lights(i, j).IsOn = false
            NEXT
        NEXT

        FOR n = 1 TO _MAX(1, (maxGridW * maxGridH) \ 2)
            i = _CEIL(RND * maxGridW)
            j = _CEIL(RND * maxGridH)
            SetState lights(i, j)
        NEXT

        MinMoves = SolveBoard
        attempt = attempt + 1
    LOOP UNTIL MinMoves >= minimumTarget OR (attempt >= 50 AND MinMoves > 0)

    FOR i = 1 TO maxGridW
        FOR j = 1 TO maxGridH
            initialState(i, j) = lights(i, j).IsOn
        NEXT
    NEXT

    ResetLevel
END SUB

SUB ResetLevel
    'Restore the level's starting board
    DIM i AS INTEGER, j AS INTEGER
    FOR i = 1 TO maxGridW
        FOR j = 1 TO maxGridH
            lights(i, j).IsOn = initialState(i, j)
            IF lights(i, j).IsOn THEN lights(i, j).lastSwitch = TIMER ELSE lights(i, j).lastSwitch = -1000 'no fade-out
            lights(i, j).lastHint = -1000
        NEXT
    NEXT

    start! = TIMER
    moves = 0
    UndoCount = 0
    HintUsed = false
END SUB

SUB RecordLevelScore
    IF Level > UBOUND(BestLevelScore) THEN REDIM _PRESERVE BestLevelScore(1 TO Level) AS LONG
    IF LevelScore > BestLevelScore(Level) THEN BestLevelScore(Level) = LevelScore
END SUB

FUNCTION TotalScore&
    DIM i AS INTEGER, total AS LONG
    FOR i = 1 TO UBOUND(BestLevelScore)
        total = total + BestLevelScore(i)
    NEXT
    TotalScore& = total
END FUNCTION

SUB EndScreen
    UpdateArena
    _DEST 0
    _PUTIMAGE (0, 0), Arena

    DIM EndAnimationStep AS INTEGER, FinalBonus AS _BYTE
    DIM SlideOpen AS INTEGER, SlideVelocity AS SINGLE
    DIM Snd1 AS _BYTE, Snd2 AS _BYTE, Snd3 AS _BYTE
    DIM FinalLamp1!, FinalLamp2!, FinalLamp3!
    DIM SkipEndAnimation AS _BYTE
    DIM BgXOffset AS SINGLE, BgYOffset AS SINGLE
    DIM BgXSpeed AS SINGLE, BgYSpeed AS SINGLE
    DIM Alpha AS INTEGER, b AS INTEGER, ii AS INTEGER, k AS LONG
    DIM lampX AS INTEGER, lampY AS INTEGER, lampSize AS INTEGER

    TryAgain = false
    LevelScore = 0
    EndAnimationStep = 1

    BgXSpeed = .5
    BgYSpeed = .3
    IF isLoaded(Bg) THEN
        BgXOffset = _WIDTH(Bg) - _WIDTH * 1.5
        BgYOffset = _HEIGHT(Bg) - _HEIGHT * 1.5
    END IF

    p5play Piano
    DO
        PollMouse

        IF EndAnimationStep < 70 THEN
            _DEST OverlayScreen
            CLS , 0
            CenteredShadowText _HEIGHT / 2 - 80 - FontHeight, "Level" + STR$(Level) + " - All Lights On!"
            CenteredShadowText _HEIGHT / 2 + FontHeight * 2.5, "Moves used:" + STR$(moves)
            RecordLevelScore
            CenteredShadowText _HEIGHT / 2 + FontHeight * 3.5, "Score:" + STR$(LevelScore) + " (best" + STR$(BestLevelScore(Level)) + ") Total:" + STR$(TotalScore) 'fits the 300px overlay up to 5-digit totals
        END IF

        _DEST 0

        BgXOffset = BgXOffset + BgXSpeed
        BgYOffset = BgYOffset + BgYSpeed
        IF isLoaded(Bg) THEN
            IF BgXOffset < 0 OR BgXOffset + _WIDTH - 1 > _WIDTH(Bg) THEN BgXSpeed = BgXSpeed * -1
            IF BgYOffset < 0 OR BgYOffset + _HEIGHT - 1 > _HEIGHT(Bg) THEN BgYSpeed = BgYSpeed * -1
            _PUTIMAGE (0, 0)-STEP(_WIDTH - 1, _HEIGHT - 1), Bg, , (BgXOffset, BgYOffset)-STEP(_WIDTH - 1, _HEIGHT - 1)
        END IF
        SELECT CASE EndAnimationStep
            CASE 1
                IF Alpha < 255 THEN Alpha = Alpha + 10 ELSE EndAnimationStep = 2: SlideOpen = 0: SlideVelocity = 30: Alpha = 0
                IF NOT isLoaded(Bg) THEN
                    LINE (0, 0)-(_WIDTH, _HEIGHT), _RGBA32(255, 255, 0, Alpha), BF
                    LINE (0, 0)-(_WIDTH, _HEIGHT), _RGBA32(255, 255, 255, Alpha), BF
                END IF
                _PUTIMAGE , OverlayScreen
            CASE 2
                IF NOT isLoaded(Bg) THEN LINE (0, 0)-(_WIDTH, _HEIGHT), _RGBA32(255, 255, 255, 30), BF
                SlideVelocity = SlideVelocity - .2
                IF SlideVelocity < 1 THEN SlideVelocity = 1
                IF SlideOpen < 600 THEN
                    SlideOpen = SlideOpen + SlideVelocity
                ELSE
                    SlideOpen = 600
                    EndAnimationStep = 3
                    lampSize = SlideOpen / 5
                    lampX = _WIDTH / 2 - (SlideOpen / 3.5)
                    lampY = _HEIGHT / 2 - lampSize + FontHeight * 1.5
                END IF

                _PUTIMAGE , OverlayScreen
                b = map(SlideOpen, 0, 600, 255, 0)
                LINE (0, _HEIGHT / 2 - 125 + FontHeight * 1.5)-STEP(SlideOpen, 130), _RGB32(255, 255, 255), BF
                LINE (0, _HEIGHT / 2 - 120 + FontHeight * 1.5)-STEP(SlideOpen, 120), _RGB32(b * 1.5, b * 1.5 - 50, 0), BF
            CASE IS >= 3
                EndAnimationStep = EndAnimationStep + 1
                IF NOT isLoaded(Bg) THEN LINE (0, 0)-(_WIDTH, _HEIGHT), _RGBA32(255, 255, 255, 40), BF
                _PUTIMAGE , OverlayScreen
                LINE (0, _HEIGHT / 2 - 125 + FontHeight * 1.5)-STEP(SlideOpen, 130), _RGB32(255, 255, 255), BF
                LINE (0, _HEIGHT / 2 - 120 + FontHeight * 1.5)-STEP(SlideOpen, 120), _RGB32(b, b - 20, 0), BF

                IF isLoaded(LampOff) THEN
                    FOR ii = 0 TO 2
                        _PUTIMAGE (lampX + lampSize * ii, lampY), LampOff
                    NEXT
                END IF

                DrawRatingLamp 0, MinMoves * 2, 4, 20, EndAnimationStep, FinalLamp1!, Snd1, lampX, lampY, lampSize, SkipEndAnimation
                DrawRatingLamp 1, MinMoves * 1.5, 21, 40, EndAnimationStep, FinalLamp2!, Snd2, lampX, lampY, lampSize, SkipEndAnimation
                DrawRatingLamp 2, MinMoves, 41, 60, EndAnimationStep, FinalLamp3!, Snd3, lampX, lampY, lampSize, SkipEndAnimation

                IF EndAnimationStep > 60 THEN
                    IF FinalBonus = false THEN
                        FinalBonus = true
                        IF moves <= MinMoves AND HintUsed = false THEN
                            LevelScore = LevelScore + 50
                            p5play Bonus
                        END IF
                    ELSEIF moves <= MinMoves THEN
                        IF HintUsed THEN
                            CenteredShadowText _HEIGHT / 2 + FontHeight * 9.5, "Perfect, but a hint was used: no bonus."
                        ELSE
                            CenteredShadowText _HEIGHT / 2 + FontHeight * 9.5, "Strategy master! +50 bonus points!"
                        END IF
                    END IF
                END IF
        END SELECT

        'Buttons
        IF EndAnimationStep > 60 THEN
            FOR ii = 1 TO 2
                DrawButton ii, 20
            NEXT
        END IF

        _DISPLAY

        k = ReadKey

        IF k = 13 AND EndAnimationStep > 60 THEN EXIT DO
        IF k = 27 THEN
            SELECT CASE PauseMenu
                CASE PauseRestart: TryAgain = true: EXIT DO
                CASE PauseQuit: SYSTEM
            END SELECT
        END IF

        IF MouseClicked AND EndAnimationStep > 60 THEN
            IF Hovering(Button(1)) THEN
                TryAgain = true
                EXIT DO
            ELSEIF Hovering(Button(2)) THEN
                EXIT DO
            END IF
        ELSEIF MouseClicked THEN
            SkipEndAnimation = true
        END IF

        IF NOT SkipEndAnimation THEN _LIMIT 30
    LOOP
    RecordLevelScore
END SUB

SUB DrawRatingLamp (index AS INTEGER, threshold AS SINGLE, firstStep AS INTEGER, lastStep AS INTEGER, animStep AS INTEGER, lampTimer AS SINGLE, soundPlayed AS _BYTE, lampX AS INTEGER, lampY AS INTEGER, lampSize AS INTEGER, skipAnim AS _BYTE)
    'One of the three end-screen rating lamps. It lights up from firstStep if the moves used
    'are within threshold, adding points every frame until lastStep.
    DIM x AS INTEGER

    IF animStep < firstStep OR moves > threshold THEN EXIT SUB
    x = lampX + lampSize * index

    IF soundPlayed = false THEN p5play Ding: soundPlayed = true
    IF animStep = firstStep THEN lampTimer = TIMER: LevelScore = LevelScore + 20

    IF animStep <= lastStep THEN
        LevelScore = LevelScore + 10
        IF NOT skipAnim THEN p5play Switch
    END IF

    IF isLoaded(LampOn) THEN
        _SETALPHA constrain(map(SecondsSince(lampTimer), 0, .3, 0, 255), 0, 255), , LampOn
        _PUTIMAGE (x, lampY), LampOn
    ELSE
        LINE (x, lampY)-STEP(lampSize, lampSize), _RGB32(111, 227, 39), BF
        LINE (x, lampY)-STEP(lampSize, lampSize), _RGB32(0, 0, 0), B
    END IF
END SUB

SUB UpdateArena
    DIM i AS INTEGER, j AS INTEGER
    DIM imgWidth AS INTEGER, imgHeight AS INTEGER
    DIM FoundHover AS _BYTE, since AS SINGLE

    imgHeight = lights(1, 1).h
    imgWidth = imgHeight

    _DEST Arena
    CLS
    FOR i = 1 TO maxGridW
        FOR j = 1 TO maxGridH
            IF isLoaded(GridOff) THEN
                _PUTIMAGE (lights(i, j).x + lights(i, j).w / 2 - imgWidth / 2, lights(i, j).y), GridOff
            END IF
            since = SecondsSince(lights(i, j).lastSwitch)
            IF lights(i, j).IsOn THEN
                IF isLoaded(GridOn) THEN
                    _SETALPHA constrain(map(since, 0, .3, 0, 255), 0, 255), , GridOn 'fade in
                    _PUTIMAGE (lights(i, j).x + lights(i, j).w / 2 - imgWidth / 2, lights(i, j).y), GridOn
                ELSE
                    LINE (lights(i, j).x, lights(i, j).y)-STEP(lights(i, j).w, lights(i, j).h), _RGB32(111, 227, 39), BF
                END IF
            ELSEIF since < .3 AND isLoaded(GridOn) THEN
                _SETALPHA constrain(map(since, 0, .3, 255, 0), 0, 255), , GridOn 'fade out
                _PUTIMAGE (lights(i, j).x + lights(i, j).w / 2 - imgWidth / 2, lights(i, j).y), GridOn
            END IF
            IF FoundHover = false AND TutorialMode = false THEN
                IF (KeyboardActive AND i = CursorI AND j = CursorJ) OR (KeyboardActive = false AND Hovering(lights(i, j))) THEN
                    FoundHover = true
                    LINE (lights(i, j).x, lights(i, j).y)-STEP(lights(i, j).w, lights(i, j).h), _RGBA32(255, 255, 255, 100), BF
                END IF
            END IF
            since = SecondsSince(lights(i, j).lastHint)
            IF since < 2.5 THEN 'hint pulse
                LINE (lights(i, j).x, lights(i, j).y)-STEP(lights(i, j).w, lights(i, j).h), _RGBA32(255, 210, 0, 90 + 70 * SIN(since * 8)), BF
                LINE (lights(i, j).x + 1, lights(i, j).y + 1)-STEP(lights(i, j).w - 2, lights(i, j).h - 2), _RGB32(255, 210, 0), B
            END IF
            LINE (lights(i, j).x, lights(i, j).y)-STEP(lights(i, j).w, lights(i, j).h), , B
        NEXT
    NEXT
    _DEST 0
    _PUTIMAGE (0, 0), Arena
END SUB

SUB UpdateScore
    DIM seconds AS LONG, elapsed AS SINGLE
    COLOR _RGB32(0, 0, 0), _RGB32(255, 255, 255)
    CLS

    elapsed = TIMER - start!
    IF elapsed < 0 THEN elapsed = elapsed + 86400 'midnight rollover
    seconds = INT(elapsed)

    _PRINTSTRING (10, _HEIGHT - FontHeight * 1.5), "Level" + STR$(Level) + " (" + LTRIM$(STR$(maxGridW)) + "x" + LTRIM$(STR$(maxGridH)) + ")   Moves:" + STR$(moves) + " /" + STR$(MinMoves) + "   Time:" + STR$(seconds) + "s   Score:" + STR$(TotalScore)

    IF Hovering(Button(3)) THEN
        LINE (Button(3).x, Button(3).y)-STEP(Button(3).w - 1, Button(3).h - 1), _RGB32(127, 127, 127), BF
        IF MouseClicked THEN ResetLevel
    END IF

    IF isLoaded(RestartIcon) THEN
        _PUTIMAGE (Button(3).x + Button(3).w / 2 - _WIDTH(RestartIcon) / 2, Button(3).y + Button(3).h / 2 - _HEIGHT(RestartIcon) / 2), RestartIcon
    ELSE
        COLOR _RGB32(0, 0, 0), 0
        _PRINTSTRING (Button(3).x + Button(3).w / 2 - _PRINTWIDTH(Caption(3)) / 2, Button(3).y + Button(3).h / 2 - FontHeight / 2), Caption(3)
    END IF
END SUB

FUNCTION Victory%%
    DIM i AS INTEGER, j AS INTEGER
    FOR i = 1 TO maxGridW
        FOR j = 1 TO maxGridH
            IF lights(i, j).IsOn = false THEN EXIT FUNCTION
        NEXT
    NEXT

    Victory%% = true
END FUNCTION

SUB HandleBoardClick
    DIM i AS INTEGER, j AS INTEGER

    IF NOT MouseClicked THEN EXIT SUB
    KeyboardActive = false
    FOR i = 1 TO maxGridW
        FOR j = 1 TO maxGridH
            IF Hovering(lights(i, j)) THEN
                PressBulb i, j
                EXIT SUB
            END IF
        NEXT
    NEXT
END SUB

FUNCTION SecondsSince! (t AS SINGLE)
    'TIMER difference that survives midnight, when TIMER wraps back to 0
    DIM d AS SINGLE
    d = TIMER - t
    IF d < -43200 THEN d = d + 86400
    SecondsSince! = d
END FUNCTION

FUNCTION ReadKey&
    'Like _KEYHIT, but handles the fullscreen toggle (F11 or Alt+Enter) wherever keys are read
    DIM k AS LONG
    k = _KEYHIT
    IF k = 34048 OR (k = 13 AND (_KEYDOWN(100307) OR _KEYDOWN(100308))) THEN
        IF _FULLSCREEN THEN _FULLSCREEN _OFF ELSE _FULLSCREEN _SQUAREPIXELS , _SMOOTH
        k = 0
    END IF
    ReadKey& = k
END FUNCTION

SUB PressBulb (i AS INTEGER, j AS INTEGER)
    p5play Switch
    moves = moves + 1
    SetState lights(i, j)
    lights(i, j).lastHint = -1000 'stop pulsing once the hinted bulb is pressed

    UndoCount = UndoCount + 1
    IF UndoCount > UBOUND(UndoI) THEN
        REDIM _PRESERVE UndoI(1 TO UndoCount * 2) AS INTEGER
        REDIM _PRESERVE UndoJ(1 TO UndoCount * 2) AS INTEGER
    END IF
    UndoI(UndoCount) = i
    UndoJ(UndoCount) = j
END SUB

SUB ShowHint
    'Pulse one bulb from an optimal solution of the current board
    DIM i AS INTEGER, j AS INTEGER, count AS INTEGER, pick AS INTEGER

    IF SolveBoard <= 0 THEN EXIT SUB
    FOR i = 1 TO maxGridW
        FOR j = 1 TO maxGridH
            IF solution(i, j) THEN count = count + 1
        NEXT
    NEXT

    pick = _CEIL(RND * count)
    FOR i = 1 TO maxGridW
        FOR j = 1 TO maxGridH
            IF solution(i, j) THEN
                pick = pick - 1
                IF pick = 0 THEN
                    lights(i, j).lastHint = TIMER
                    HintUsed = true
                    EXIT SUB
                END IF
            END IF
        NEXT
    NEXT
END SUB

SUB UndoPress
    'Undo = press the last pressed bulb again (pressing twice cancels out).
    'Rule: an undo still counts as a move, so it can't be used to dodge the move count.
    IF UndoCount = 0 THEN EXIT SUB
    p5play Switch
    moves = moves + 1
    SetState lights(UndoI(UndoCount), UndoJ(UndoCount))
    UndoCount = UndoCount - 1
END SUB

SUB MoveCursor (di AS INTEGER, dj AS INTEGER)
    'The first arrow key press only shows the cursor; later ones move it
    IF KeyboardActive THEN
        CursorI = CursorI + di
        CursorJ = CursorJ + dj
    END IF
    KeyboardActive = true
    CursorI = constrain(CursorI, 1, maxGridW)
    CursorJ = constrain(CursorJ, 1, maxGridH)
END SUB

SUB PollMouse
    'Read the mouse once per frame. MouseClicked is true only on the frame the button is released.
    STATIC wasDown AS _BYTE, wasRightDown AS _BYTE
    STATIC rawX AS DOUBLE, rawY AS DOUBLE 'unrounded: _MOUSEX/_MOUSEY can be fractional on scaled/Retina windows
    WHILE _MOUSEINPUT: WEND
    IF _MOUSEX <> rawX OR _MOUSEY <> rawY THEN KeyboardActive = false 'mouse moved: hide keyboard cursor
    rawX = _MOUSEX: rawY = _MOUSEY
    MouseX = rawX: MouseY = rawY
    MouseDown = _MOUSEBUTTON(1)
    MouseClicked = wasDown AND NOT MouseDown
    wasDown = MouseDown
    RightClicked = wasRightDown AND NOT _MOUSEBUTTON(2)
    wasRightDown = _MOUSEBUTTON(2)
END SUB

SUB SetState (object AS obj)
    'Pressing a bulb toggles its four neighbours (not itself)
    DIM d AS INTEGER, ni AS INTEGER, nj AS INTEGER
    FOR d = 0 TO 3
        'true = -1 in QB64, so these give the offsets (-1,0) (1,0) (0,-1) (0,1)
        ni = object.i + (d = 0) - (d = 1)
        nj = object.j + (d = 2) - (d = 3)
        IF ni >= 1 AND ni <= maxGridW AND nj >= 1 AND nj <= maxGridH THEN
            lights(ni, nj).IsOn = NOT lights(ni, nj).IsOn
            lights(ni, nj).lastSwitch = TIMER
        END IF
    NEXT
END SUB

FUNCTION Hovering%% (object AS obj)
    Hovering%% = MouseX > object.x AND MouseX < object.x + object.w AND MouseY > object.y AND MouseY < object.y + object.h
END FUNCTION

SUB MoveMouse (sx AS INTEGER, sy AS INTEGER, dx AS INTEGER, dy AS INTEGER)
    DIM stepX AS SINGLE, stepY AS SINGLE
    DIM i AS _BYTE

    CONST maxSteps = 30

    stepX = (dx - sx) / maxSteps
    stepY = (dy - sy) / maxSteps

    FOR i = 1 TO maxSteps
        sx = sx + stepX
        sy = sy + stepY
        UpdateArena
        _PUTIMAGE (sx, sy), MouseCursor
        _DISPLAY
        _LIMIT 30
    NEXT
END SUB

SUB ShowTutorial
    DIM mx AS INTEGER, my AS INTEGER
    DIM i AS INTEGER, j AS INTEGER
    DIM StepNumber AS INTEGER, TotalSteps AS INTEGER

    Level = 3
    GenerateLevel
    TotalSteps = 5

    StatusText "Tutorial Mode - Click to proceed"
    UpdateArena
    StepNumber = StepNumber + 1
    CenteredText "(" + LTRIM$(STR$(StepNumber)) + "/" + LTRIM$(STR$(TotalSteps)) + ") Your goal is to turn all light bulbs on."

    mx = 400
    my = 400
    _PUTIMAGE (mx, my), MouseCursor

    _DISPLAY
    IF ClickPause THEN Level = 0: EXIT SUB

    FOR i = 1 TO maxGridW
        FOR j = 1 TO maxGridH
            lights(i, j).IsOn = false
        NEXT
    NEXT

    UpdateArena
    StepNumber = StepNumber + 1
    CenteredText "(" + LTRIM$(STR$(StepNumber)) + "/" + LTRIM$(STR$(TotalSteps)) + ") However, you can't simply switch a light bulb on or off directly."

    _PUTIMAGE (mx, my), MouseCursor
    _DISPLAY
    IF ClickPause THEN Level = 0: EXIT SUB

    UpdateArena
    StepNumber = StepNumber + 1
    CenteredText "(" + LTRIM$(STR$(StepNumber)) + "/" + LTRIM$(STR$(TotalSteps)) + ") You click a light bulb to turn the surrounding ones on/off."
    _PUTIMAGE (mx, my), MouseCursor
    _DISPLAY
    IF ClickPause THEN Level = 0: EXIT SUB

    MoveMouse mx, my, lights(2, 2).x + lights(2, 2).w / 2, lights(2, 2).y + lights(2, 2).h / 2
    SetState lights(2, 2)
    p5play Switch
    DO
        UpdateArena
        _PUTIMAGE (mx, my), MouseCursor
        _DISPLAY
    LOOP UNTIL SecondsSince(lights(2, 1).lastSwitch) > .3

    UpdateArena
    _PUTIMAGE (mx, my), MouseCursor
    StepNumber = StepNumber + 1
    CenteredText "(" + LTRIM$(STR$(StepNumber)) + "/" + LTRIM$(STR$(TotalSteps)) + ") Continue until all light bulbs are on."
    _DISPLAY
    IF ClickPause THEN Level = 0: EXIT SUB

    MoveMouse mx, my, lights(3, 2).x + lights(3, 2).w / 2, lights(3, 2).y + lights(3, 2).h / 2
    SetState lights(3, 2)
    p5play Switch
    DO
        UpdateArena
        _PUTIMAGE (mx, my), MouseCursor
        _DISPLAY
    LOOP UNTIL SecondsSince(lights(3, 1).lastSwitch) > .3

    UpdateArena
    StepNumber = StepNumber + 1
    _PUTIMAGE (mx, my), MouseCursor
    CenteredText "(" + LTRIM$(STR$(StepNumber)) + "/" + LTRIM$(STR$(TotalSteps)) + ") Simple right? Click to start."
    _DISPLAY
    IF ClickPause THEN Level = 0: EXIT SUB

    Level = 0
END SUB

'--- solver begin (tools/check_solver.sh extracts this block)
FUNCTION SolveBoard% ()
    'Finds the fewest presses that turn every bulb on, starting from the current board.
    'Fills SHARED solution() and returns the number of presses (-1 if unsolvable).
    '
    'Pressing bulb p toggles its 4 neighbours (not itself). Unknown x(p) = 1 if p is pressed.
    'For every cell c: XOR of x over c's neighbours = 1 XOR IsOn(c). Solved with Gauss-Jordan
    'elimination over GF(2); then every combination of the free variables is tried (in Gray-code
    'order, so each step is one vector XOR) and the solution with the fewest presses is kept.
    DIM W AS INTEGER, H AS INTEGER, n AS INTEGER, NW AS INTEGER
    DIM i AS INTEGER, j AS INTEGER, d AS INTEGER, ni AS INTEGER, nj AS INTEGER
    DIM c AS INTEGER, col AS INTEGER, k AS INTEGER, p AS INTEGER, t AS INTEGER, wd AS INTEGER
    DIM r AS INTEGER, nFree AS INTEGER, bit AS INTEGER
    DIM mask AS _UNSIGNED LONG, tmp AS _UNSIGNED LONG, tb AS _BYTE
    DIM g AS LONG, combos AS LONG, weight AS INTEGER, bestWeight AS INTEGER
    STATIC tableReady AS _BYTE

    IF NOT tableReady THEN
        DIM v AS LONG
        FOR v = 1 TO 65535
            PopCount16(v) = PopCount16(v \ 2) + (v AND 1)
        NEXT
        tableReady = true
    END IF

    W = maxGridW: H = maxGridH: n = W * H: NW = (n + 31) \ 32
    REDIM A(0 TO n - 1, 0 TO NW - 1) AS _UNSIGNED LONG, b(0 TO n - 1) AS _BYTE
    REDIM pivCol(0 TO n - 1) AS INTEGER, freeCol(0 TO n - 1) AS INTEGER

    'Build the system: row c has a 1 for every bulb whose press toggles cell c
    FOR j = 1 TO H
        FOR i = 1 TO W
            c = (j - 1) * W + (i - 1)
            IF lights(i, j).IsOn = false THEN b(c) = 1
            FOR d = 0 TO 3
                ni = i: nj = j
                SELECT CASE d
                    CASE 0: ni = i - 1
                    CASE 1: ni = i + 1
                    CASE 2: nj = j - 1
                    CASE 3: nj = j + 1
                END SELECT
                IF ni >= 1 AND ni <= W AND nj >= 1 AND nj <= H THEN
                    p = (nj - 1) * W + (ni - 1)
                    A(c, p \ 32) = A(c, p \ 32) OR _SHL(1~&, p MOD 32)
                END IF
            NEXT
        NEXT
    NEXT

    'Gauss-Jordan elimination
    r = 0
    FOR col = 0 TO n - 1
        wd = col \ 32: mask = _SHL(1~&, col MOD 32)
        p = -1
        FOR k = r TO n - 1
            IF A(k, wd) AND mask THEN p = k: EXIT FOR
        NEXT
        IF p = -1 THEN
            freeCol(nFree) = col: nFree = nFree + 1
        ELSE
            IF p <> r THEN
                FOR t = 0 TO NW - 1
                    tmp = A(r, t): A(r, t) = A(p, t): A(p, t) = tmp
                NEXT
                tb = b(r): b(r) = b(p): b(p) = tb
            END IF
            FOR k = 0 TO n - 1
                IF k <> r THEN
                    IF A(k, wd) AND mask THEN
                        FOR t = 0 TO NW - 1
                            A(k, t) = A(k, t) XOR A(r, t)
                        NEXT
                        b(k) = b(k) XOR b(r)
                    END IF
                END IF
            NEXT
            pivCol(r) = col
            r = r + 1
        END IF
    NEXT

    'Rows left without a pivot must read 0 = 0, otherwise there's no solution
    FOR k = r TO n - 1
        IF b(k) THEN SolveBoard% = -1: EXIT FUNCTION
    NEXT

    'Particular solution (all free variables = 0) and one null-space vector per free variable
    REDIM cur(0 TO NW - 1) AS _UNSIGNED LONG, best(0 TO NW - 1) AS _UNSIGNED LONG
    REDIM nullVec(0 TO _MAX(nFree, 1) - 1, 0 TO NW - 1) AS _UNSIGNED LONG
    FOR k = 0 TO r - 1
        IF b(k) THEN cur(pivCol(k) \ 32) = cur(pivCol(k) \ 32) OR _SHL(1~&, pivCol(k) MOD 32)
    NEXT
    FOR t = 0 TO nFree - 1
        col = freeCol(t)
        nullVec(t, col \ 32) = _SHL(1~&, col MOD 32)
        FOR k = 0 TO r - 1
            IF A(k, col \ 32) AND _SHL(1~&, col MOD 32) THEN
                nullVec(t, pivCol(k) \ 32) = nullVec(t, pivCol(k) \ 32) OR _SHL(1~&, pivCol(k) MOD 32)
            END IF
        NEXT
    NEXT

    FOR t = 0 TO NW - 1
        best(t) = cur(t)
        bestWeight = bestWeight + PopCount16(cur(t) AND &HFFFF~&) + PopCount16(_SHR(cur(t), 16))
    NEXT

    'Gray-code walk over the free variables (capped so huge null spaces can't stall the game)
    IF nFree > 22 THEN combos = _SHL(1&, 22) ELSE combos = _SHL(1&, nFree)
    $CHECKING:OFF
    FOR g = 1 TO combos - 1
        bit = 0
        DO WHILE (g AND _SHL(1&, bit)) = 0: bit = bit + 1: LOOP
        weight = 0
        FOR t = 0 TO NW - 1
            cur(t) = cur(t) XOR nullVec(bit, t)
            weight = weight + PopCount16(cur(t) AND &HFFFF~&) + PopCount16(_SHR(cur(t), 16))
        NEXT
        IF weight < bestWeight THEN
            bestWeight = weight
            FOR t = 0 TO NW - 1: best(t) = cur(t): NEXT
        END IF
    NEXT
    $CHECKING:ON

    FOR j = 1 TO H
        FOR i = 1 TO W
            p = (j - 1) * W + (i - 1)
            solution(i, j) = (best(p \ 32) AND _SHL(1~&, p MOD 32)) <> 0
        NEXT
    NEXT
    SolveBoard% = bestWeight
END FUNCTION
'--- solver end

'functions below are borrowed from p5js.bas:
FUNCTION map! (value!, minRange!, maxRange!, newMinRange!, newMaxRange!)
    map! = ((value! - minRange!) / (maxRange! - minRange!)) * (newMaxRange! - newMinRange!) + newMinRange!
END FUNCTION

FUNCTION min! (a!, b!)
    IF a! < b! THEN min! = a! ELSE min! = b!
END FUNCTION

FUNCTION max! (a!, b!)
    IF a! > b! THEN max! = a! ELSE max! = b!
END FUNCTION

FUNCTION constrain! (n!, low!, high!)
    constrain! = max(min(n!, high!), low!)
END FUNCTION

FUNCTION loadSound& (file$)
    IF _FILEEXISTS(file$) = 0 THEN EXIT FUNCTION
    DIM tempHandle&, setting$
    STATIC totalLoadedSounds AS LONG

    setting$ = "vol"

    SELECT CASE UCASE$(RIGHT$(file$, 4))
        CASE ".WAV", ".OGG", ".AIF", ".RIF", ".VOC"
            setting$ = "vol,sync,len,pause"
        CASE ".MP3"
            setting$ = "vol,pause,setpos"
    END SELECT

    tempHandle& = _SNDOPEN(file$, setting$)
    IF tempHandle& > 0 THEN
        totalLoadedSounds = totalLoadedSounds + 1
        REDIM _PRESERVE loadedSounds(totalLoadedSounds) AS new_SoundHandle
        loadedSounds(totalLoadedSounds).handle = tempHandle&
        loadedSounds(totalLoadedSounds).sync = INSTR(setting$, "sync") > 0
        loadSound& = tempHandle&
    END IF
END FUNCTION

SUB p5play (soundHandle&)
    DIM i AS LONG
    FOR i = 1 TO UBOUND(loadedSounds)
        IF loadedSounds(i).handle = soundHandle& THEN
            IF loadedSounds(i).sync THEN
                _SNDPLAYCOPY soundHandle&
            ELSE
                IF NOT _SNDPLAYING(soundHandle&) THEN _SNDPLAY soundHandle&
            END IF
        END IF
    NEXT
END SUB

