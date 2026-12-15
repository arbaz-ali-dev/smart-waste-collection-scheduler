; ============================================================
;  Smart Waste Collection Scheduler
;  8086 Assembly Language Project (EMU8086 / MASM)
;
;  Description:
;    Manages waste collection for residential areas.
;    Registers areas, tracks waste quantity + pending days,
;    calculates a priority score, sorts areas so the most
;    urgent area is collected first, marks areas Collected,
;    and prints a collection report.
;
;  CONFIRMED DESIGN (user approved):
;    - Maximum 10 areas (easy to manage, impressive for viva)
;    - Priority basis: Waste Quantity + Pending Days (BOTH)
;
;  Priority Score formula:
;      Score = Waste (kg) + Pending Days * 10
;    1 pending day = 10 kg equivalent. So an old, pending
;    area can overtake a fresh, heavy area - exactly how a
;    real scheduler should behave.
;
;  Priority levels (on Score):
;      Score >= 80   -> High
;      Score >= 50   -> Medium
;      Score <  50   -> Low
;
;  Example (Days = 0):
;      Area A  80 kg -> Score 80 -> High
;      Area C  60 kg -> Score 60 -> Medium
;      Area B  25 kg -> Score 25 -> Low
;      Collection order: A, C, B
;
;  With pending days:
;      Area D  50 kg, 4 days -> Score 50 + 40 = 90 -> High
;      So D jumps ahead of A - pending time matters.
;
;  Concepts Demonstrated:
;    - Arrays          (AREA_NAMES, WASTE_QTY, PENDING_DAYS,
;                       STATUS, SCORE - 5 parallel arrays)
;    - Registers       (AX/BX/CX/DX/SI/DI/BP for calculations)
;    - Loops           (LOOP, display / total / sort)
;    - CMP             (waste / score comparison)
;    - Conditional Jumps (JE / JAE / JB / JA / JBE)
;    - Bubble Sort     (descending by Priority Score)
;    - Procedures      (ADD_AREA, UPDATE, DISPLAY, SORT,
;                       MARK_COLLECTED, REPORT, CALC_SCORES,
;                       PRINT_NUM, READ_NUM, NEWLINE, etc.)
;    - DOS Interrupts  (INT 21H - AH=09H, 01H, 02H, 4CH)
;
;  How to Run (EMU8086):
;    1. Open EMU8086 -> File -> Open -> SmartWasteScheduler.asm
;    2. Click "Emulate" (or Compile -> Emulate)
;    3. Use the menu: 1 to add, 3 to view, 4 to sort,
;       5 to mark collected, 6 for the report.
;
;  Limits:
;    - Maximum 10 areas (change MAX_AREAS to increase)
;    - Area name: max 14 characters
;    - Waste quantity: 0 to 65535 kg (word-sized)
;    - Pending days: 0 to 65535 (normally 0-30)
;
;  Author: Arbaz Ali - BSCS, Riphah International University
; ============================================================

.MODEL SMALL
.STACK 100H

.DATA
    MAX_AREAS EQU 10
    NAME_LEN  EQU 16          ; 14 chars + '$' + spare

    ; ---------- Messages ----------
    MSG_TITLE   DB 0DH,0AH,'========================================','$'
    MSG_TITLE2  DB 0DH,0AH,'   Smart Waste Collection Scheduler','$'
    MSG_TITLE3  DB 0DH,0AH,'========================================','$'
    MSG_FORMULA DB 0DH,0AH,'Priority Score = Waste (kg) + Pending Days x 10','$'

    MSG_MENU    DB 0DH,0AH,'--- MAIN MENU ---',0DH,0AH
                DB '1. Add Area',0DH,0AH
                DB '2. Update Waste & Pending Days',0DH,0AH
                DB '3. View All Areas',0DH,0AH
                DB '4. Sort by Priority (High to Low)',0DH,0AH
                DB '5. Mark Area as Collected',0DH,0AH
                DB '6. Show Collection Report',0DH,0AH
                DB '7. Exit',0DH,0AH
                DB 'Enter your choice (1-7): ','$'

    MSG_INVALID DB 0DH,0AH,'Invalid choice! Please enter 1 to 7.','$'
    MSG_FULL    DB 0DH,0AH,'List is full! Maximum 10 areas allowed.','$'
    MSG_NO_DATA DB 0DH,0AH,'No areas registered yet. Add an area first.','$'
    MSG_ADDED   DB 0DH,0AH,'Area added successfully!','$'
    MSG_UPDATED DB 0DH,0AH,'Waste and pending days updated successfully!','$'
    MSG_SORTED  DB 0DH,0AH,'Areas sorted by priority (High to Low).','$'
    MSG_SORT_SMALL DB 0DH,0AH,'Need at least 2 areas to sort.','$'
    MSG_BYE     DB 0DH,0AH,'Thank you for using Smart Waste Collection Scheduler. Goodbye!','$'
    MSG_COLLECTED_OK DB 0DH,0AH,'Area marked as Collected. Waste cleared (0 kg).','$'
    MSG_ALREADY DB 0DH,0AH,'This area is already Collected.','$'
    MSG_ALL_DONE DB 0DH,0AH,'All areas collected! No pending work.','$'

    MSG_ENTER_NAME DB 0DH,0AH,'Enter area name (max 14 chars): ','$'
    MSG_ENTER_WASTE DB 0DH,0AH,'Enter waste quantity in kg: ','$'
    MSG_ENTER_DAYS DB 0DH,0AH,'Enter pending days (0 = collected today): ','$'
    MSG_ENTER_NO   DB 0DH,0AH,'Enter area number: ','$'
    MSG_NEW_WASTE  DB 0DH,0AH,'Enter new waste quantity in kg: ','$'
    MSG_NEW_DAYS   DB 0DH,0AH,'Enter new pending days: ','$'
    MSG_EMPTY_NAME DB 0DH,0AH,'Name cannot be empty. Area not added.','$'
    MSG_BAD_NO     DB 0DH,0AH,'Invalid area number!','$'

    MSG_LIST_HEAD DB 0DH,0AH,'--- Registered Areas ---',0DH,0AH,'$'
    MSG_DOT     DB '. ','$'
    MSG_DASH    DB ' - ','$'
    MSG_KG      DB ' kg','$'
    MSG_DAYS_TXT DB ' days','$'
    MSG_SCORE_TXT DB ' - Score: ','$'
    MSG_HIGH    DB 'High','$'
    MSG_MEDIUM  DB 'Medium','$'
    MSG_LOW     DB 'Low','$'
    MSG_PENDING DB 'Pending','$'
    MSG_DONE_TXT DB 'Collected','$'

    MSG_REP_HEAD DB 0DH,0AH,'--- Collection Report ---',0DH,0AH,'$'
    MSG_TOT_AREAS DB 0DH,0AH,'Total areas: ','$'
    MSG_PEND_AREAS DB 0DH,0AH,'Pending areas: ','$'
    MSG_COLL_AREAS DB 0DH,0AH,'Collected areas: ','$'
    MSG_TOT_WASTE DB 0DH,0AH,'Total pending waste: ','$'
    MSG_NEXT    DB 0DH,0AH,'*** NEXT COLLECTION - HIGHEST PRIORITY ***',0DH,0AH,'Area: ','$'
    MSG_ORDER   DB 0DH,0AH,'Collection order = sorted list (option 4, then option 3).','$'

    ; ---------- Data / Arrays (all parallel, same index) ----------
    AREA_COUNT  DB 0
    ; AREA_NAMES: 10 slots x 16 bytes = 160 bytes.
    AREA_NAMES  DB MAX_AREAS * NAME_LEN DUP('$')
    ; WASTE_QTY: 10 words. WASTE_QTY[i] belongs to AREA_NAMES[i].
    WASTE_QTY   DW MAX_AREAS DUP(0)
    ; PENDING_DAYS: 10 words. Days since last collection.
    PENDING_DAYS DW MAX_AREAS DUP(0)
    ; STATUS: 10 bytes. 0 = Pending, 1 = Collected.
    STATUS      DB MAX_AREAS DUP(0)
    ; SCORE: 10 words. SCORE[i] = WASTE_QTY[i] + PENDING_DAYS[i]*10
    ; Collected areas always have SCORE = 0.
    SCORE       DW MAX_AREAS DUP(0)

.CODE
MAIN PROC
    MOV AX, @DATA
    MOV DS, AX

    LEA DX, MSG_TITLE
    MOV AH, 09H
    INT 21H
    LEA DX, MSG_TITLE2
    MOV AH, 09H
    INT 21H
    LEA DX, MSG_TITLE3
    MOV AH, 09H
    INT 21H
    LEA DX, MSG_FORMULA
    MOV AH, 09H
    INT 21H

MENU_LOOP:
    LEA DX, MSG_MENU
    MOV AH, 09H
    INT 21H

    MOV AH, 01H              ; read single character, echo on screen
    INT 21H

    CMP AL, '1'
    JE DO_ADD
    CMP AL, '2'
    JE DO_UPDATE
    CMP AL, '3'
    JE DO_DISPLAY
    CMP AL, '4'
    JE DO_SORT
    CMP AL, '5'
    JE DO_COLLECT
    CMP AL, '6'
    JE DO_REPORT
    CMP AL, '7'
    JE DO_EXIT

    LEA DX, MSG_INVALID
    MOV AH, 09H
    INT 21H
    JMP MENU_LOOP

DO_ADD:
    CALL ADD_AREA
    JMP MENU_LOOP

DO_UPDATE:
    CALL UPDATE_AREA
    JMP MENU_LOOP

DO_DISPLAY:
    CALL DISPLAY_AREAS
    JMP MENU_LOOP

DO_SORT:
    CALL SORT_AREAS
    JMP MENU_LOOP

DO_COLLECT:
    CALL MARK_COLLECTED
    JMP MENU_LOOP

DO_REPORT:
    CALL COLLECTION_REPORT
    JMP MENU_LOOP

DO_EXIT:
    CALL NEWLINE
    LEA DX, MSG_BYE
    MOV AH, 09H
    INT 21H
    MOV AH, 4CH              ; exit to DOS
    INT 21H
MAIN ENDP

; ------------------------------------------------------------
; ADD_AREA - Register a new area + waste + pending days
; Status = Pending (0). Score is calculated from the arrays
; after storing, so the stored values are the source of truth.
; ------------------------------------------------------------
ADD_AREA PROC
    MOV AL, AREA_COUNT
    CMP AL, MAX_AREAS
    JB ADD_OK
    LEA DX, MSG_FULL
    MOV AH, 09H
    INT 21H
    RET

ADD_OK:
    LEA DX, MSG_ENTER_NAME
    MOV AH, 09H
    INT 21H

    ; DI = AREA_NAMES + AREA_COUNT * 16
    MOV AL, AREA_COUNT
    XOR AH, AH
    MOV BL, NAME_LEN
    MUL BL                   ; AX = COUNT * 16
    LEA DI, AREA_NAMES
    ADD DI, AX

    XOR CX, CX               ; CX = characters typed
ADD_NAME_LOOP:
    CMP CX, 14
    JAE ADD_NAME_FLUSH       ; name full, discard rest till Enter
    MOV AH, 01H
    INT 21H
    CMP AL, 0DH              ; Enter pressed?
    JE ADD_NAME_DONE
    MOV [DI], AL
    INC DI
    INC CX
    JMP ADD_NAME_LOOP

ADD_NAME_FLUSH:
    MOV AH, 01H
    INT 21H
    CMP AL, 0DH
    JNE ADD_NAME_FLUSH

ADD_NAME_DONE:
    MOV BYTE PTR [DI], '$'   ; terminate name for INT 21H AH=09H
    CALL NEWLINE

    CMP CX, 0
    JE ADD_EMPTY             ; empty name -> do not add

    ; Waste quantity
    LEA DX, MSG_ENTER_WASTE
    MOV AH, 09H
    INT 21H
    CALL READ_NUM            ; AX = waste in kg
    MOV DX, AX               ; save waste in DX

    ; Pending days
    LEA DX, MSG_ENTER_DAYS
    MOV AH, 09H
    INT 21H
    CALL READ_NUM            ; AX = pending days
    MOV CX, AX               ; save pending days in CX (AX is reused below)

    ; Store in parallel arrays at index = AREA_COUNT
    MOV AL, AREA_COUNT
    XOR AH, AH
    SHL AX, 1                ; AX = COUNT * 2 (word index)
    MOV SI, AX
    MOV WASTE_QTY[SI], DX
    MOV PENDING_DAYS[SI], CX

    ; STATUS[COUNT] = 0 (Pending)
    MOV AL, AREA_COUNT
    XOR AH, AH
    MOV BX, AX
    MOV STATUS[BX], 0

    ; Score = Waste + Days * 10
    MOV AX, PENDING_DAYS[SI]
    MOV BX, 10
    MUL BX                   ; DX:AX = Days * 10
    ADD AX, WASTE_QTY[SI]
    MOV SCORE[SI], AX

    INC AREA_COUNT

    LEA DX, MSG_ADDED
    MOV AH, 09H
    INT 21H
    RET

ADD_EMPTY:
    LEA DX, MSG_EMPTY_NAME
    MOV AH, 09H
    INT 21H
    RET
ADD_AREA ENDP

; ------------------------------------------------------------
; UPDATE_AREA - Change waste + pending days of an existing area.
; Updating puts the area back to Pending (it needs collection
; again) and recalculates its score.
; ------------------------------------------------------------
UPDATE_AREA PROC
    CMP AREA_COUNT, 0
    JE UPD_EMPTY

    CALL DISPLAY_AREAS

    LEA DX, MSG_ENTER_NO
    MOV AH, 09H
    INT 21H
    CALL READ_NUM            ; AX = area number (1-based)
    CALL NEWLINE

    CMP AX, 1
    JB UPD_BAD
    XOR BX, BX
    MOV BL, AREA_COUNT
    CMP AX, BX
    JA UPD_BAD

    DEC AX                   ; to 0-based index
    SHL AX, 1                ; to word offset
    MOV SI, AX

    LEA DX, MSG_NEW_WASTE
    MOV AH, 09H
    INT 21H
    CALL READ_NUM            ; AX = new quantity
    MOV WASTE_QTY[SI], AX

    LEA DX, MSG_NEW_DAYS
    MOV AH, 09H
    INT 21H
    CALL READ_NUM            ; AX = new pending days
    MOV PENDING_DAYS[SI], AX

    ; Back to Pending, then recalculate this area's score
    MOV BX, SI
    SHR BX, 1                ; BX = byte index
    MOV STATUS[BX], 0
    MOV AX, PENDING_DAYS[SI]
    MOV BX, 10
    MUL BX
    ADD AX, WASTE_QTY[SI]
    MOV SCORE[SI], AX
    CALL NEWLINE

    LEA DX, MSG_UPDATED
    MOV AH, 09H
    INT 21H
    RET

UPD_EMPTY:
    LEA DX, MSG_NO_DATA
    MOV AH, 09H
    INT 21H
    RET

UPD_BAD:
    LEA DX, MSG_BAD_NO
    MOV AH, 09H
    INT 21H
    RET
UPDATE_AREA ENDP

; ------------------------------------------------------------
; CALC_ALL_SCORES - Recompute SCORE for every area.
;   Pending:   Score = Waste + Days * 10
;   Collected: Score = 0 (so it sinks to the bottom on sort)
; Called before Display / Sort / Report, so scores are
; never stale even after an update or a collection.
; ------------------------------------------------------------
CALC_ALL_SCORES PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH BP

    CMP AREA_COUNT, 0
    JE CALC_DONE

    XOR SI, SI               ; word offset: 0, 2, 4...
    XOR BP, BP               ; byte index for STATUS: 0, 1, 2...
    XOR CH, CH
    MOV CL, AREA_COUNT

CALC_LOOP:
    CMP STATUS[BP], 1
    JE CALC_ZERO
    MOV AX, PENDING_DAYS[SI]
    MOV BX, 10
    MUL BX                   ; DX:AX = Days * 10
    ADD AX, WASTE_QTY[SI]
    MOV SCORE[SI], AX
    JMP CALC_NEXT
CALC_ZERO:
    MOV SCORE[SI], 0
CALC_NEXT:
    ADD SI, 2
    INC BP
    LOOP CALC_LOOP

CALC_DONE:
    POP BP
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
CALC_ALL_SCORES ENDP

; ------------------------------------------------------------
; PRINT_PRIORITY - Print High / Medium / Low for a score in AX
;   AX >= 80 -> High | AX >= 50 -> Medium | else Low
; ------------------------------------------------------------
PRINT_PRIORITY PROC
    PUSH AX
    PUSH DX
    CMP AX, 80
    JAE PR_HIGH
    CMP AX, 50
    JAE PR_MEDIUM
    LEA DX, MSG_LOW
    MOV AH, 09H
    INT 21H
    JMP PR_DONE
PR_HIGH:
    LEA DX, MSG_HIGH
    MOV AH, 09H
    INT 21H
    JMP PR_DONE
PR_MEDIUM:
    LEA DX, MSG_MEDIUM
    MOV AH, 09H
    INT 21H
PR_DONE:
    POP DX
    POP AX
    RET
PRINT_PRIORITY ENDP

; ------------------------------------------------------------
; DISPLAY_AREAS - Print all areas with waste, days, score,
; priority and status (loop over the parallel arrays).
; Format:
;   1. Area A - 80 kg - 0 days - Score: 80 - High - Pending
; ------------------------------------------------------------
DISPLAY_AREAS PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP

    CALL CALC_ALL_SCORES

    CMP AREA_COUNT, 0
    JE DISP_EMPTY

    LEA DX, MSG_LIST_HEAD
    MOV AH, 09H
    INT 21H

    XOR CH, CH
    MOV CL, AREA_COUNT       ; CX = number of areas
    XOR SI, SI               ; word offset: 0, 2, 4...
    XOR DI, DI               ; name offset: 0, 16, 32...
    XOR BP, BP               ; byte index for STATUS
    MOV BX, 1                ; serial number

DISP_LOOP:
    MOV AX, BX
    CALL PRINT_NUM           ; print serial number

    LEA DX, MSG_DOT
    MOV AH, 09H
    INT 21H

    LEA DX, AREA_NAMES
    ADD DX, DI
    MOV AH, 09H
    INT 21H                  ; print area name

    LEA DX, MSG_DASH
    MOV AH, 09H
    INT 21H

    MOV AX, WASTE_QTY[SI]
    CALL PRINT_NUM           ; print waste quantity

    LEA DX, MSG_KG
    MOV AH, 09H
    INT 21H

    LEA DX, MSG_DASH
    MOV AH, 09H
    INT 21H

    MOV AX, PENDING_DAYS[SI]
    CALL PRINT_NUM           ; print pending days

    LEA DX, MSG_DAYS_TXT
    MOV AH, 09H
    INT 21H

    LEA DX, MSG_SCORE_TXT
    MOV AH, 09H
    INT 21H

    MOV AX, SCORE[SI]
    CALL PRINT_NUM           ; print priority score

    LEA DX, MSG_DASH
    MOV AH, 09H
    INT 21H

    MOV AX, SCORE[SI]
    CALL PRINT_PRIORITY      ; print High / Medium / Low

    LEA DX, MSG_DASH
    MOV AH, 09H
    INT 21H

    CMP STATUS[BP], 1
    JE DISP_IS_DONE
    LEA DX, MSG_PENDING
    MOV AH, 09H
    INT 21H
    JMP DISP_LINE_END
DISP_IS_DONE:
    LEA DX, MSG_DONE_TXT
    MOV AH, 09H
    INT 21H

DISP_LINE_END:
    CALL NEWLINE

    ADD SI, 2
    ADD DI, NAME_LEN
    INC BP
    INC BX
    LOOP DISP_LOOP
    JMP DISP_DONE

DISP_EMPTY:
    LEA DX, MSG_NO_DATA
    MOV AH, 09H
    INT 21H

DISP_DONE:
    POP BP
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
DISPLAY_AREAS ENDP

; ------------------------------------------------------------
; SORT_AREAS - Bubble Sort, descending by Priority Score.
; Swaps ALL FIVE parallel arrays together so a name never
; gets separated from its waste / days / status / score.
; Outer passes = COUNT-1, inner comparisons shrink each pass.
; ------------------------------------------------------------
SORT_AREAS PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP

    CALL CALC_ALL_SCORES

    MOV AL, AREA_COUNT
    CMP AL, 2
    JB SORT_SMALL

    XOR CH, CH
    MOV CL, AL
    DEC CX                   ; CX = outer passes

SORT_OUTER:
    PUSH CX                  ; save outer passes left
    XOR BX, BX               ; BX = j = 0

SORT_INNER:
    CMP BX, CX
    JAE SORT_INNER_DONE

    ; SI = j * 2 (word offset)
    MOV AX, BX
    SHL AX, 1
    MOV SI, AX

    MOV AX, SCORE[SI]        ; score[j]
    MOV DX, SCORE[SI+2]      ; score[j+1]
    CMP AX, DX
    JAE SORT_NO_SWAP         ; already in order, no swap

    ; --- Swap scores ---
    MOV SCORE[SI], DX
    MOV SCORE[SI+2], AX

    ; --- Swap waste quantities ---
    MOV AX, WASTE_QTY[SI]
    MOV DX, WASTE_QTY[SI+2]
    MOV WASTE_QTY[SI], DX
    MOV WASTE_QTY[SI+2], AX

    ; --- Swap pending days ---
    MOV AX, PENDING_DAYS[SI]
    MOV DX, PENDING_DAYS[SI+2]
    MOV PENDING_DAYS[SI], DX
    MOV PENDING_DAYS[SI+2], AX

    ; --- Swap status bytes (BX = j, byte index) ---
    MOV AL, STATUS[BX]
    MOV AH, STATUS[BX+1]
    MOV STATUS[BX], AH
    MOV STATUS[BX+1], AL

    ; --- Swap names (16 bytes) ---
    ; DI = j * 16 (name offset)
    MOV AX, BX
    SHL AX, 1                ; *2
    SHL AX, 1                ; *4
    SHL AX, 1                ; *8
    SHL AX, 1                ; *16
    MOV DI, AX

    PUSH BX
    PUSH CX
    PUSH SI
    PUSH DI
    MOV BP, DI               ; BP = name offset
    LEA SI, AREA_NAMES
    ADD SI, BP               ; SI = &name[j]
    LEA DI, AREA_NAMES
    ADD DI, BP
    ADD DI, NAME_LEN         ; DI = &name[j+1]
    MOV CX, NAME_LEN
SORT_SWAP_LOOP:
    MOV AL, [SI]
    MOV AH, [DI]
    MOV [SI], AH
    MOV [DI], AL
    INC SI
    INC DI
    LOOP SORT_SWAP_LOOP
    POP DI
    POP SI
    POP CX
    POP BX

SORT_NO_SWAP:
    INC BX
    JMP SORT_INNER

SORT_INNER_DONE:
    POP CX                   ; restore outer passes
    LOOP SORT_OUTER          ; CX--, repeat while CX != 0

    LEA DX, MSG_SORTED
    MOV AH, 09H
    INT 21H
    JMP SORT_END

SORT_SMALL:
    LEA DX, MSG_SORT_SMALL
    MOV AH, 09H
    INT 21H

SORT_END:
    POP BP
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
SORT_AREAS ENDP

; ------------------------------------------------------------
; MARK_COLLECTED - Mark an area as Collected.
; Waste and days are cleared to 0 (the area is clean now),
; score becomes 0, status becomes 1. Updating the area
; later (option 2) puts it back to Pending.
; ------------------------------------------------------------
MARK_COLLECTED PROC
    CMP AREA_COUNT, 0
    JE MC_EMPTY

    CALL DISPLAY_AREAS

    LEA DX, MSG_ENTER_NO
    MOV AH, 09H
    INT 21H
    CALL READ_NUM            ; AX = area number (1-based)
    CALL NEWLINE

    CMP AX, 1
    JB MC_BAD
    XOR BX, BX
    MOV BL, AREA_COUNT
    CMP AX, BX
    JA MC_BAD

    DEC AX                   ; to 0-based index
    MOV BX, AX               ; BX = byte index for STATUS
    SHL AX, 1                ; AX = word offset
    MOV SI, AX

    CMP STATUS[BX], 1
    JE MC_ALREADY

    MOV STATUS[BX], 1
    MOV WASTE_QTY[SI], 0
    MOV PENDING_DAYS[SI], 0
    MOV SCORE[SI], 0

    LEA DX, MSG_COLLECTED_OK
    MOV AH, 09H
    INT 21H
    RET

MC_ALREADY:
    LEA DX, MSG_ALREADY
    MOV AH, 09H
    INT 21H
    RET

MC_EMPTY:
    LEA DX, MSG_NO_DATA
    MOV AH, 09H
    INT 21H
    RET

MC_BAD:
    LEA DX, MSG_BAD_NO
    MOV AH, 09H
    INT 21H
    RET
MARK_COLLECTED ENDP

; ------------------------------------------------------------
; COLLECTION_REPORT - Summary + next collection.
;   Total areas, Pending count, Collected count,
;   Total pending waste, and the highest-score pending
;   area (NEXT COLLECTION). If nothing is pending, it
;   says all areas are collected.
; ------------------------------------------------------------
COLLECTION_REPORT PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP

    CALL CALC_ALL_SCORES

    CMP AREA_COUNT, 0
    JE REP_EMPTY

    LEA DX, MSG_REP_HEAD
    MOV AH, 09H
    INT 21H

    ; Count pending areas and sum their waste.
    ; BX = pending count, DI = total pending waste
    XOR BX, BX
    XOR DI, DI
    XOR SI, SI               ; word offset
    XOR BP, BP               ; byte index
    XOR CH, CH
    MOV CL, AREA_COUNT
REP_COUNT_LOOP:
    CMP STATUS[BP], 1
    JE REP_COUNT_NEXT        ; collected: skip waste, skip count
    INC BX
    MOV AX, WASTE_QTY[SI]
    ADD DI, AX
REP_COUNT_NEXT:
    ADD SI, 2
    INC BP
    LOOP REP_COUNT_LOOP

    ; BX = pending count, DI = total pending waste.
    ; PRINT_NUM preserves AX/BX/CX/DX and does not touch DI,
    ; so both values stay valid across the prints below.
    ; No extra PUSH/POP is needed here.

    LEA DX, MSG_TOT_AREAS
    MOV AH, 09H
    INT 21H
    XOR AH, AH
    MOV AL, AREA_COUNT
    CALL PRINT_NUM
    CALL NEWLINE

    LEA DX, MSG_PEND_AREAS
    MOV AH, 09H
    INT 21H
    MOV AX, BX               ; AX = pending count
    CALL PRINT_NUM
    CALL NEWLINE

    LEA DX, MSG_COLL_AREAS
    MOV AH, 09H
    INT 21H
    XOR AH, AH
    MOV AL, AREA_COUNT
    SUB AL, BL               ; collected = total - pending
    CALL PRINT_NUM
    CALL NEWLINE

    LEA DX, MSG_TOT_WASTE
    MOV AH, 09H
    INT 21H
    MOV AX, DI               ; AX = total pending waste
    CALL PRINT_NUM
    LEA DX, MSG_KG
    MOV AH, 09H
    INT 21H
    CALL NEWLINE

    CMP BX, 0
    JE REP_ALL_DONE

    ; --- Find max score (linear scan, first wins on a tie) ---
    MOV AX, SCORE[0]         ; AX = current max score
    XOR DI, DI               ; DI = name offset of max (0)
    MOV BX, 2                ; word offset of next area
    XOR CH, CH
    MOV CL, AREA_COUNT
    DEC CX                   ; CX = COUNT-1 comparisons
    CMP CX, 0
    JE REP_SHOW_NEXT

REP_MAX_LOOP:
    MOV DX, SCORE[BX]
    CMP DX, AX
    JBE REP_MAX_NEXT         ; not greater, keep current max
    MOV AX, DX               ; new max found
    MOV DI, BX               ; DI = word offset -> convert to name offset
    SHL DI, 1                ; *2
    SHL DI, 1                ; *4
    SHL DI, 1                ; *8  (word offset * 8 = name offset)
REP_MAX_NEXT:
    ADD BX, 2
    LOOP REP_MAX_LOOP

REP_SHOW_NEXT:
    ; AX = max score, DI = name offset of that area.
    ; PRINT_NUM preserves AX, so the score survives it
    ; and can then be passed to PRINT_PRIORITY.
    PUSH AX                  ; save max score across the string prints
    LEA DX, MSG_NEXT
    MOV AH, 09H
    INT 21H
    LEA DX, AREA_NAMES
    ADD DX, DI
    MOV AH, 09H
    INT 21H                  ; print winning area name
    LEA DX, MSG_SCORE_TXT
    MOV AH, 09H
    INT 21H
    POP AX                   ; restore max score
    CALL PRINT_NUM           ; print "Score: <number>"
    LEA DX, MSG_DASH
    MOV AH, 09H
    INT 21H
    CALL PRINT_PRIORITY      ; print High / Medium / Low
    CALL NEWLINE
    LEA DX, MSG_ORDER
    MOV AH, 09H
    INT 21H
    JMP REP_DONE

REP_ALL_DONE:
    LEA DX, MSG_ALL_DONE
    MOV AH, 09H
    INT 21H
    JMP REP_DONE

REP_EMPTY:
    LEA DX, MSG_NO_DATA
    MOV AH, 09H
    INT 21H

REP_DONE:
    POP BP
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
COLLECTION_REPORT ENDP

; ------------------------------------------------------------
; NEWLINE - Print CR + LF
; ------------------------------------------------------------
NEWLINE PROC
    PUSH AX
    PUSH DX
    MOV AH, 02H
    MOV DL, 0DH
    INT 21H
    MOV DL, 0AH
    INT 21H
    POP DX
    POP AX
    RET
NEWLINE ENDP

; ------------------------------------------------------------
; PRINT_NUM - Print unsigned AX as decimal
; Input: AX = number. Uses divide-by-10, stack reversal.
; Preserves AX, BX, CX, DX (so callers can rely on them).
; ------------------------------------------------------------
PRINT_NUM PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    CMP AX, 0
    JNE PN_DIVIDE
    MOV DL, '0'
    MOV AH, 02H
    INT 21H
    JMP PN_DONE

PN_DIVIDE:
    XOR CX, CX               ; digit count
    MOV BX, 10
PN_DIV_LOOP:
    XOR DX, DX
    DIV BX                   ; AX = AX/10, DX = remainder
    PUSH DX                  ; save digit
    INC CX
    CMP AX, 0
    JNE PN_DIV_LOOP

PN_PRINT_LOOP:
    POP DX
    ADD DL, '0'
    MOV AH, 02H
    INT 21H
    LOOP PN_PRINT_LOOP

PN_DONE:
    POP DX
    POP CX
    POP BX
    POP AX
    RET
PRINT_NUM ENDP

; ------------------------------------------------------------
; READ_NUM - Read decimal number from keyboard until Enter
; Output: AX = number. Non-digits are ignored.
; ------------------------------------------------------------
READ_NUM PROC
    PUSH BX
    PUSH CX
    PUSH DX
    XOR BX, BX               ; BX = result = 0
RN_READ:
    MOV AH, 01H
    INT 21H                  ; AL = key pressed (echoed)
    CMP AL, 0DH              ; Enter?
    JE RN_END
    CMP AL, '0'
    JB RN_READ
    CMP AL, '9'
    JA RN_READ
    SUB AL, '0'
    MOV CL, AL               ; CL = digit
    MOV AX, BX
    MOV DX, 10
    MUL DX                   ; AX = AX * 10
    XOR CH, CH
    ADD AX, CX               ; AX = AX*10 + digit
    MOV BX, AX
    JMP RN_READ
RN_END:
    MOV AX, BX
    POP DX
    POP CX
    POP BX
    RET
READ_NUM ENDP

END MAIN
