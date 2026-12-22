;==========================================================|
; Parking Lot Ticketing & Fee Calculator (emu8086)         |
; BSCS 3-2 - Computer Organization and Assembly Language   |
;==========================================================|
; Members:                                                 |
;	Boisilio, Jewelle Melody                               |
;	Gatmen, Alliah                                         |
;	Guiang, Stephanie Mae                                  |
;==========================================================|

.MODEL SMALL
.STACK 100h

MAX_SLOTS   EQU 10
PLATE_LEN   EQU 12                  ; 11 chars + '$'
SURCHARGE   EQU 150

.DATA
    ; parallel arrays for slots 0..9 (Slot 1..10)
    TICKET_IDS      DW MAX_SLOTS DUP(0)
    PLATE_STRS      DB MAX_SLOTS * PLATE_LEN DUP('$')
    VEH_TYPE        DB MAX_SLOTS DUP(0)         ; 1=Moto, 2=Sedan, 3=SUV
    ENTRY_HOUR      DB MAX_SLOTS DUP(0)
    HOURLY_RATES    DW 30, 50, 80
    SLOT_MASK       DW 0

    ; counters and revenue
    OCCUPIED_SLOTS  DB 0
    TOTAL_SERVED    DW 0
    COUNT_MOTO      DW 0
    COUNT_SEDAN     DW 0
    COUNT_SUV       DW 0
    TOTAL_REVENUE   DW 0

    ; temp variables
    IN_BUF          DB 12, ?, 12 DUP('$')
    CUR_SLOT        DB 0
    CUR_TICKET      DW 0
    CUR_TYPE        DB 0
    CUR_ENTRY       DB 0
    CUR_EXIT        DB 0
    ELAPSED_HRS     DW 0
    CUR_RATE        DW 0
    BASE_FEE        DW 0
    OVER_FEE        DW 0
    TOTAL_FEE       DW 0
    IS_OVERNIGHT    DB 0

    ; menu and messages
    MSG_MENU    DB 13,10
                DB '=============================================',13,10
                DB '   8086 PARKING TICKETING & FEE SYSTEM',13,10
                DB '=============================================',13,10
                DB '[1] Log Vehicle Entry (Issue Ticket)',13,10
                DB '[2] Process Vehicle Exit & Fee Checkout',13,10
                DB '[3] View Live Parking Slot Map',13,10
                DB '[4] Search Parked Vehicle by Ticket ID',13,10
                DB '[5] View Daily Parking Summary',13,10
                DB '[6] Exit Program',13,10
                DB '---------------------------------------------',13,10
                DB 'Enter Choice: $'

    MSG_INVALID DB 0Dh,0Ah,'[ERR] Invalid choice. Please enter 1 to 6.',0Dh,0Ah,'$'
    MSG_BYE     DB 0Dh,0Ah,'Thank you for using the system. Goodbye!',0Dh,0Ah,'$'
    MSG_NEWLINE DB 0Dh,0Ah,'$'

    MSG_RANGE1  DB '[ERR] Invalid input. Enter a number from $'
    MSG_RANGE2  DB ' to $'
    MSG_DOT_NL  DB '.',0Dh,0Ah,'$'
    PR_ENTRY    DB 'Enter Entry Hour (0-23): $'

    PR_TICKET   DB 'Enter Ticket ID (1001-9999): $'
    PR_PLATE    DB 'Enter Plate Number (Max 11 chars): $'
    PR_TYPE     DB 'Select Vehicle Type [1-Moto, 2-Sedan, 3-SUV]: $'
    MSG_FULL    DB '[ERR] Parking lot is full (10/10 slots occupied).',0Dh,0Ah,'$'
    MSG_DUP     DB '[ERR] Ticket ID is already parked. Use another ID.',0Dh,0Ah,'$'
    MSG_NOPLATE DB '[ERR] Plate number cannot be empty.',0Dh,0Ah,'$'
    MSG_ISSUED1 DB '[OK] Ticket $'
    MSG_ISSUED2 DB ' issued. Assigned to Slot $'

    PR_EXIT      DB 'Enter Exit Hour (0-23): $'
    MSG_NOCARS   DB '[ERR] No vehicles are currently parked.',0Dh,0Ah,'$'
    MSG_NOTFOUND DB '[ERR] Active Ticket ID not found.',0Dh,0Ah,'$'
    MSG_DONE1    DB '[OK] Checkout complete. Slot $'
    MSG_DONE2    DB ' is now VACANT.',0Dh,0Ah,'$'

    ; vehicle line
    VL_SLOT     DB 'Slot: $'
    VL_PLATE    DB ' | Plate: $'
    VL_TYPE     DB ' | Type: $'
    VL_ENTRY    DB ' | Entry: $'

    ; vehicle type names
    T_MOTO      DB 'Moto$'
    T_SEDAN     DB 'Sedan$'
    T_SUV       DB 'SUV$'

    ; receipt
    RC_TOP      DB 0Dh,0Ah,'----------------------------------------',0Dh,0Ah
                DB '            PARKING RECEIPT',0Dh,0Ah
                DB '----------------------------------------',0Dh,0Ah,'$'
    RC_ID       DB 'Ticket ID         : $'
    RC_PLATE    DB 'Plate Number      : $'
    RC_TYPE     DB 'Vehicle Type      : $'
    RC_DUR      DB 'Duration          : $'
    RC_BASE     DB 'Base Parking Fee  : PHP $'
    RC_SUR      DB 'Overnight/Ext Fee : PHP $'
    RC_SEP      DB '----------------------------------------',0Dh,0Ah,'$'
    RC_TOTAL    DB 'TOTAL FEE DUE     : PHP $'
    RC_END      DB '========================================',0Dh,0Ah,'$'
    S_OPEN      DB ' ($'
    S_CLOSE     DB ')$'
    S_RATE_HR   DB '/hr)$'
    S_HR        DB ' hr$'
    S_HRS       DB ' hrs$'
    S_OVN       DB ' (Overnight)$'
    S_TO        DB ' to $'
    S_TIMES     DB ' hrs x PHP $'
    S_GAP       DB '   ($'
    S_RATE_OPEN DB ' (PHP $'

    MAP_HEAD    DB 0Dh,0Ah,'========================================================',0Dh,0Ah
                DB '                LIVE PARKING LOT SLOT MAP',0Dh,0Ah
                DB '========================================================',0Dh,0Ah
                DB 'SLOT  STATUS      TICKET  PLATE         TYPE   ENTRY',0Dh,0Ah
                DB '--------------------------------------------------------',0Dh,0Ah,'$'
    MAP_FOOT    DB '========================================================',0Dh,0Ah,'$'
    MAP_GAP     DB '    $'
    MAP_OCC     DB '[OCCUPIED]  $'
    MAP_VAC     DB '[VACANT]    ----    -----------   -----  -----',0Dh,0Ah,'$'

    SR_FOUND1   DB '[FOUND] Ticket $'
    SR_FOUND2   DB ' is currently parked.',0Dh,0Ah,'$'
    SR_SLOT     DB 'Slot Number       : $'
    SR_ENTRY    DB 'Entry Time        : $'
    SR_STATUS   DB 'Status            : OCCUPIED (not checked out)',0Dh,0Ah,'$'

    SM_HEAD     DB 0Dh,0Ah,'========================================================',0Dh,0Ah
                DB '              DAILY PARKING SUMMARY REPORT',0Dh,0Ah
                DB '========================================================',0Dh,0Ah,'$'
    SM_OCC      DB 'Current Lot Occupancy       : $'
    SM_OCC2     DB ' / 10 Slots Occupied',0Dh,0Ah,'$'
    SM_SERVED   DB 'Total Vehicles Served Today : $'
    SM_MOTO     DB '  - Motorcycles             : $'
    SM_SEDAN    DB '  - Sedans / Cars           : $'
    SM_SUV      DB '  - SUVs / Vans             : $'
    SM_SEP      DB '--------------------------------------------------------',0Dh,0Ah,'$'
    SM_REV      DB 'TOTAL DAILY REVENUE         : PHP $'
    SM_END      DB '========================================================',0Dh,0Ah,'$'


.CODE
    MAIN PROC
        MOV AX, @DATA           ; AX = address of the data segment
        MOV DS, AX              ; DS -> our variables and messages
        MOV ES, AX              ; ES = DS (needed later for copying plates)

    MENU_LOOP:
        LEA DX, MSG_MENU        ; DX = address of the menu text
        MOV AH, 09h             ; print string until '$'
        INT 21h

        MOV AH, 01h             ; read one key -> AL
        INT 21h
        CALL PRINT_NEWLINE      ; AL is kept (PRINT_STR saves AX)

        CMP AL, '1'             ; compare the key with each choice
        JE  OPT_ENTRY
        CMP AL, '2'
        JE  OPT_CHECKOUT
        CMP AL, '3'
        JE  OPT_MAP
        CMP AL, '4'
        JE  OPT_SEARCH
        CMP AL, '5'
        JE  OPT_SUMMARY
        CMP AL, '6'
        JE  OPT_EXIT

        LEA DX, MSG_INVALID     ; none matched, show invalid choice
        MOV AH, 09h
        INT 21h
        JMP MENU_LOOP           ; loop the menu again

    OPT_ENTRY:                  
        CALL LOG_ENTRY           ; call the entry logging procedure
        JMP MENU_LOOP
    OPT_CHECKOUT: 
        CALL PROCESS_EXIT
        JMP  MENU_LOOP            
    OPT_MAP:
        CALL VIEW_MAP
        JMP  MENU_LOOP
    OPT_SEARCH:
        CALL SEARCH_VEHICLE
        JMP  MENU_LOOP
    OPT_SUMMARY:
        CALL VIEW_SUMMARY
        JMP  MENU_LOOP

    OPT_EXIT:
        LEA DX, MSG_BYE
        MOV AH, 09h
        INT 21h
        MOV AX, 4C00h         ; terminate program and return 0 
        INT 21h
    MAIN ENDP
    ;----------------------------------------------------------
    ; PRINT_STR - print the '$'
    ;----------------------------------------------------------
    PRINT_STR PROC
        PUSH AX                 ; save AX 
        MOV  AH, 09h            ; print string until '$'
        INT  21h
        POP  AX                 ; restore AX for the caller
        RET
    PRINT_STR ENDP

    ;----------------------------------------------------------
    ; PRINT_NEWLINE - move the cursor to the start of the next line
    ;----------------------------------------------------------
    PRINT_NEWLINE PROC
        PUSH DX                 ; save DX 
        LEA  DX, MSG_NEWLINE
        CALL PRINT_STR
        POP  DX
        RET
    PRINT_NEWLINE ENDP

    ;----------------------------------------------------------
    ; PRINT_NUM - print AX as an unsigned decimal number (0-65535)
    ; Method: We will use division and stack. First, divide by 10 again and again, 
    ; each remainder is one digit. Digits come out backwards, so we will use stack to PUSH them, 
    ; then POP in order to print them in the right order.
    ;----------------------------------------------------------
    PRINT_NUM PROC
        PUSH AX
        PUSH BX
        PUSH CX
        PUSH DX
        MOV  BX, 10             ; BX = divisor
        XOR  CX, CX             ; CX = digit counter = 0
    PN_DIVIDE:
        XOR  DX, DX             ; clear DX: DIV divides DX:AX
        DIV  BX                 ; AX = AX / 10, DX = remainder (0-9)
        PUSH DX                 ; save the digit on the stack
        INC  CX                 ; one more digit
        CMP  AX, 0
        JNE  PN_DIVIDE          ; keep going until AX = 0
    PN_PRINT:
        POP  DX                 ; take the digits back, first digit first (reversed order)
        ADD  DL, '0'            ; number 0-9 -> character '0'-'9'
        MOV  AH, 02h            ; print the character in DL
        INT  21h
        LOOP PN_PRINT           ; CX = CX - 1, repeat while CX != 0
        POP  DX
        POP  CX
        POP  BX
        POP  AX
        RET
    PRINT_NUM ENDP
    ;----------------------------------------------------------
    ; READ_NUM - lets the user type a number and press Enter.
    ;
    ; Every key we get is a character, not a number, so we
    ; build the real value ourselves, one digit at a time:
    ;       value = value * 10 + new digit
    ; (typing 4, 0, 0, 1 gives 4 -> 40 -> 400 -> 4001)
    ;
    ; When it's done:
    ;   AX = the number the user typed
    ;   CF = 0 if the input was okay
    ;   CF = 1 if it was empty, had a non-digit, or was too big
    ;          (over 65535, the most a 16-bit register can hold)
    ;----------------------------------------------------------
    READ_NUM PROC
        PUSH BX                 ; save the registers we're about to use
        PUSH CX                 ; so the caller gets them back unchanged
        PUSH DX
        PUSH SI
        PUSH DI
        XOR  BX, BX             ; BX holds the number we're building, start at 0
        XOR  CX, CX             ; CX counts how many digits were typed
        XOR  DI, DI             ; DI becomes 1 if anything wrong was typed
        MOV  SI, 10             ; SI = 10, we multiply by this for each new digit

    RN_NEXT_KEY:
        MOV  AH, 01h            ; wait for a key
        INT  21h
        CMP  AL, 0Dh            ; did they press Enter? then we're finished
        JE   RN_END
        CMP  AL, 08h            ; did they press Backspace?
        JE   RN_BACKSPACE
        CMP  AL, '0'            ; n < 0 is not a digit
        JB   RN_BAD
        CMP  AL, '9'            ; n > 9 is not a digit either
        JA   RN_BAD

        SUB  AL, '0'            ; turn the character into its value ('5' -> 5)
        XOR  AH, AH             ; clear AH
        PUSH AX                 ; park the digit on the stack, MUL will overwrite AX and DX
        MOV  AX, BX             ; take the number
        MUL  SI                 ; multiply it by 10 (answer goes to DX:AX)
        POP  DX                 ; get the digit back in DX 
        JC   RN_BAD             ; carry set means the answer didn't fit in 16 bits
        ADD  AX, DX             ; now add the new digit on the end
        JC   RN_BAD             ; carry again means we passed 65535
        MOV  BX, AX             ; save the updated number
        INC  CX                 ; count one more digit
        JMP  RN_NEXT_KEY        ; go get the next key
    RN_BAD:
        MOV  DI, 1              ; mark the input as bad, but keep reading until Enter is pressed
        JMP  RN_NEXT_KEY        ; keep reading until Enter 
    RN_BACKSPACE:
        CMP  CX, 0              ; if nothing has been typed, nothing to delete
        JE   RN_BACK_NONE
        MOV  AX, BX             ; drop the last digit by dividing by 10
        XOR  DX, DX            
        DIV  SI                
        MOV  BX, AX
        DEC  CX                 ; one less digit now
        MOV  DL, ' '            ; the cursor already moved back
        MOV  AH, 02h            ; print a space to wipe the old character off the screen
        INT  21h
        MOV  DL, 08h            ;  move the cursor back
        INT  21h                
        JMP  RN_NEXT_KEY
    RN_BACK_NONE:
        MOV  DL, ' '            ; nothing to delete, so just push the cursor
        MOV  AH, 02h            
        INT  21h
        JMP  RN_NEXT_KEY

    RN_END:
        CALL PRINT_NEWLINE      ; Enter only goes back to the start of the line, so move down
        MOV  AX, BX             ; BX -> AX
        CMP  CX, 0              ; no input, error
        JE   RN_FAIL
        CMP  DI, 0              ; unreadable input, error
        JNE  RN_FAIL
        CLC                     ; input is valid, so clear the carry flag (CF = 0)
        JMP  RN_DONE
    RN_FAIL:
        STC                     ; something was wrong, set the carry flag
    RN_DONE:
        POP  DI                 ; put back the registers we saved, in reverse order
        POP  SI                
        POP  DX
        POP  CX
        POP  BX
        RET
    READ_NUM ENDP

    ;----------------------------------------------------------
    ; READ_RANGE - keeps asking until the user types a number
    ; that's inside the allowed range.
    ;
    ; Before calling, set up:
    ;   DX = the question to show (a '$' string)
    ;   BX = the smallest allowed number
    ;   CX = the biggest allowed number
    ;
    ; When it returns:
    ;   AX = a number that is guaranteed to be valid
    ;
    ; If the input is wrong, it tells the user the allowed range
    ; (e.g. "Enter a number from 0 to 23.") and asks again.
    ;----------------------------------------------------------
    READ_RANGE PROC
    RR_ASK:
        CALL PRINT_STR          ; show the question
        CALL READ_NUM           ; type a number 
        JC   RR_BAD             ; empty, letters or too big -> call (RR_BAD)
        CMP  AX, BX             ; smaller than the minimum? if yes,
        JB   RR_BAD             ; call (RR_BAD)
        CMP  AX, CX             ; is it bigger than the maximum? if yes,
        JA   RR_BAD             ; call (RR_BAD)
        RET                     ; passed every check, hand AX back

    RR_BAD:
        PUSH DX                 ; keep the question's address safe,
                                ; we need DX for the error message
        LEA  DX, MSG_RANGE1     ; "[ERR] Invalid input. Enter a number from "
        CALL PRINT_STR
        MOV  AX, BX             ; show the minimum
        CALL PRINT_NUM
        LEA  DX, MSG_RANGE2     ; " to "
        CALL PRINT_STR
        MOV  AX, CX             ; show the maximum
        CALL PRINT_NUM
        LEA  DX, MSG_DOT_NL     ; "." and a new line
        CALL PRINT_STR
        POP  DX                 ; get the question back
        JMP  RR_ASK             ; and ask again
    READ_RANGE ENDP

    ;----------------------------------------------------------
    ; FIND_TICKET - look for a ticket ID in TICKET_IDS
    ; In : AX = ticket ID
    ; Out: CF = 0 found -> BX = slot index (0-9), SI = BX * 2
    ;      CF = 1 not found
    ;----------------------------------------------------------
    FIND_TICKET PROC
        XOR  BX, BX             ; start at slot 0
    FT_LOOP:
        MOV  SI, BX
        SHL  SI, 1              ; SI = BX * 2 (each ID is a word)
        CMP  TICKET_IDS[SI], AX
        JE   FT_FOUND
        INC  BX
        CMP  BX, MAX_SLOTS
        JB   FT_LOOP            ; keep going until slot 9
        STC                     ; not found
        RET
    FT_FOUND:
        CLC                     ; found
        RET
    FIND_TICKET ENDP

    ;----------------------------------------------------------
    ; FIND_EMPTY - find the first vacant slot (ticket ID = 0)
    ; Out: CF = 0 found -> BX = slot index, SI = BX * 2
    ;      CF = 1 lot is full
    ;----------------------------------------------------------
    FIND_EMPTY PROC
        XOR  BX, BX
    FE_LOOP:
        MOV  SI, BX
        SHL  SI, 1
        CMP  WORD PTR TICKET_IDS[SI], 0
        JE   FE_FOUND
        INC  BX
        CMP  BX, MAX_SLOTS
        JB   FE_LOOP
        STC
        RET
    FE_FOUND:
        CLC
        RET
    FIND_EMPTY ENDP

    ;----------------------------------------------------------
    ; GET_PLATE_PTR - DI = address of slot BX's plate
    ; Formula: DI = PLATE_STRS + BX * 12
    ;----------------------------------------------------------
    GET_PLATE_PTR PROC
        PUSH AX
        PUSH DX
        MOV  AL, BL
        MOV  DL, PLATE_LEN
        MUL  DL                 ; AX = BX * 12
        LEA  DI, PLATE_STRS
        ADD  DI, AX
        POP  DX
        POP  AX
        RET
    GET_PLATE_PTR ENDP

    ;----------------------------------------------------------
    ; LOG_ENTRY - issue a ticket and park a vehicle
    ;----------------------------------------------------------
    LOG_ENTRY PROC
        CMP  BYTE PTR OCCUPIED_SLOTS, MAX_SLOTS
        JB   LE_ASK_ID          ; still has space
        LEA  DX, MSG_FULL
        CALL PRINT_STR
        RET

    LE_ASK_ID:
        LEA  DX, PR_TICKET
        MOV  BX, 1001
        MOV  CX, 9999
        CALL READ_RANGE         ; AX = ticket ID
        MOV  CUR_TICKET, AX
        CALL FIND_TICKET
        JC   LE_ASK_PLATE       ; not found = ID is free to use
        LEA  DX, MSG_DUP
        CALL PRINT_STR
        JMP  LE_ASK_ID

    LE_ASK_PLATE:
        LEA  DX, PR_PLATE
        CALL PRINT_STR
        LEA  DX, IN_BUF
        MOV  AH, 0Ah            ; DOS buffered input (reads a whole line)
        INT  21h
        CALL PRINT_NEWLINE
        CMP  BYTE PTR IN_BUF+1, 0
        JNE  LE_ASK_TYPE        ; at least 1 character typed
        LEA  DX, MSG_NOPLATE
        CALL PRINT_STR
        JMP  LE_ASK_PLATE

    LE_ASK_TYPE:
        LEA  DX, PR_TYPE
        MOV  BX, 1
        MOV  CX, 3
        CALL READ_RANGE
        MOV  CUR_TYPE, AL

        LEA  DX, PR_ENTRY
        MOV  BX, 0
        MOV  CX, 23
        CALL READ_RANGE
        MOV  CUR_ENTRY, AL

        ; save the record in the first empty slot
        CALL FIND_EMPTY         ; BX = slot index, SI = BX * 2
        MOV  AX, CUR_TICKET
        MOV  TICKET_IDS[SI], AX
        MOV  AL, CUR_TYPE
        MOV  VEH_TYPE[BX], AL
        MOV  AL, CUR_ENTRY
        MOV  ENTRY_HOUR[BX], AL

        ; copy the typed plate into the slot
        CALL GET_PLATE_PTR      ; DI = where to copy to
        LEA  SI, IN_BUF+2       ; SI = the typed characters
        MOV  CL, IN_BUF+1
        XOR  CH, CH             ; CX = how many characters
        CLD
        REP  MOVSB              ; copy CX bytes from DS:SI to ES:DI
        MOV  BYTE PTR [DI], '$' ; end the plate string

        ; update the counters
        INC  BYTE PTR OCCUPIED_SLOTS
        INC  TOTAL_SERVED
        CMP  CUR_TYPE, 1
        JNE  LE_NOT_MOTO
        INC  COUNT_MOTO
        JMP  LE_MASK

    LE_NOT_MOTO:
        CMP  CUR_TYPE, 2
        JNE  LE_SUV
        INC  COUNT_SEDAN
        JMP  LE_MASK

    LE_SUV:
        INC  COUNT_SUV

    LE_MASK:
        MOV  CX, BX
        MOV  AX, 1
        SHL  AX, CL             ; AX = 1 shifted to the slot's bit
        OR   SLOT_MASK, AX      ; mark that bit as occupied

        ; "[OK] Ticket 4001 issued. Assigned to Slot 1."
        LEA  DX, MSG_ISSUED1
        CALL PRINT_STR
        MOV  AX, CUR_TICKET
        CALL PRINT_NUM
        LEA  DX, MSG_ISSUED2
        CALL PRINT_STR
        MOV  AX, BX
        INC  AX                 ; slot number = index + 1
        CALL PRINT_NUM
        LEA  DX, MSG_DOT_NL
        CALL PRINT_STR
        RET
    LOG_ENTRY ENDP

    ;----------------------------------------------------------
    ; PROCESS_EXIT - checkout, compute hours and fee, free the slot
    ;----------------------------------------------------------
    PROCESS_EXIT PROC
        CMP  BYTE PTR OCCUPIED_SLOTS, 0
        JNE  PX_ASK_ID
        LEA  DX, MSG_NOCARS
        CALL PRINT_STR
        RET

    PX_ASK_ID:
        LEA  DX, PR_TICKET
        MOV  BX, 1001
        MOV  CX, 9999
        CALL READ_RANGE
        CALL FIND_TICKET        ; BX = slot index if found
        JNC  PX_FOUND
        LEA  DX, MSG_NOTFOUND
        CALL PRINT_STR
        RET

    PX_FOUND:
        MOV  CUR_SLOT, BL       ; save the slot, READ_RANGE uses BX
        CALL PRINT_VEH_LINE 
        LEA  DX, PR_EXIT
        MOV  BX, 0
        MOV  CX, 23
        CALL READ_RANGE
        MOV  CUR_EXIT, AL
        MOV  BL, CUR_SLOT
        XOR  BH, BH             ; BX = slot index again

        ; ---- elapsed hours ----
        MOV  IS_OVERNIGHT, 0
        MOV  AL, CUR_EXIT
        XOR  AH, AH             ; AX = exit hour
        MOV  DL, ENTRY_HOUR[BX]
        XOR  DH, DH             ; DX = entry hour
        CMP  AX, DX
        JB   PX_OVERNIGHT       ; exit < entry: stayed past midnight
        SUB  AX, DX             ; same day: exit - entry
        JNZ  PX_HOURS_OK
        MOV  AX, 1              ; 0 hours is charged as 1 hour
        JMP  PX_HOURS_OK
    PX_OVERNIGHT:
        MOV  CX, 24
        SUB  CX, DX             ; CX = 24 - entry
        ADD  AX, CX             ; hours = (24 - entry) + exit
        MOV  IS_OVERNIGHT, 1
    PX_HOURS_OK:
        MOV  ELAPSED_HRS, AX

        ; hourly rate: HOURLY_RATES[(type - 1) * 2]
        MOV  AL, VEH_TYPE[BX]
        XOR  AH, AH
        DEC  AX                 ; type 1-3 -> index 0-2
        SHL  AX, 1              ; x2, each rate is a word
        MOV  DI, AX
        MOV  AX, HOURLY_RATES[DI]
        MOV  CUR_RATE, AX

        ; fees
        MUL  ELAPSED_HRS        ; DX:AX = rate * hours
        MOV  BASE_FEE, AX

        MOV  OVER_FEE, 0
        CMP  IS_OVERNIGHT, 1
        JE   PX_ADD_SUR
        CMP  ELAPSED_HRS, 8
        JBE  PX_TOTAL           ; 8 hours or less: no surcharge
    PX_ADD_SUR:
        MOV  OVER_FEE, SURCHARGE
    PX_TOTAL:
        MOV  AX, BASE_FEE
        ADD  AX, OVER_FEE
        MOV  TOTAL_FEE, AX
        ADD  TOTAL_REVENUE, AX

        CALL PRINT_RECEIPT

        ; free the slot 
        MOV  SI, BX
        SHL  SI, 1
        MOV  WORD PTR TICKET_IDS[SI], 0   ; 0 = vacant
        MOV  BYTE PTR VEH_TYPE[BX], 0
        MOV  BYTE PTR ENTRY_HOUR[BX], 0
        CALL GET_PLATE_PTR
        MOV  BYTE PTR [DI], '$'           ; empty plate
        DEC  BYTE PTR OCCUPIED_SLOTS

        MOV  CX, BX
        MOV  AX, 1
        SHL  AX, CL
        NOT  AX                 ; every bit 1 except this slot's
        AND  SLOT_MASK, AX      ; clear only this slot's bit

        LEA  DX, MSG_DONE1
        CALL PRINT_STR
        MOV  AX, BX
        INC  AX
        CALL PRINT_NUM
        LEA  DX, MSG_DONE2
        CALL PRINT_STR
        RET
    PROCESS_EXIT ENDP

    ;----------------------------------------------------------
    ; PRINT_2DIG - print AL (0-99) as two digits
    ;----------------------------------------------------------
    PRINT_2DIG PROC
        PUSH AX
        PUSH BX
        PUSH DX
        XOR  AH, AH
        MOV  BL, 10
        DIV  BL                 ; AL = tens, AH = ones
        MOV  BH, AH
        MOV  DL, AL
        ADD  DL, '0'
        MOV  AH, 02h
        INT  21h
        MOV  DL, BH
        ADD  DL, '0'
        INT  21h
        POP  DX
        POP  BX
        POP  AX
        RET
    PRINT_2DIG ENDP

    ;----------------------------------------------------------
    ; PRINT_HOUR - print AL as a time
    ;----------------------------------------------------------
    PRINT_HOUR PROC
        PUSH AX
        PUSH DX
        CALL PRINT_2DIG
        MOV  AH, 02h
        MOV  DL, ':'
        INT  21h
        MOV  DL, '0'
        INT  21h
        INT  21h                ; second '0'
        POP  DX
        POP  AX
        RET
    PRINT_HOUR ENDP

    ;----------------------------------------------------------
    ; PRINT_TYPE - print the name of vehicle type AL (1-3)
    ; Out: CX = length of the name (used later for the slot map)
    ;----------------------------------------------------------
    PRINT_TYPE PROC
        PUSH DX
        CMP  AL, 1
        JNE  PT_NOT_MOTO
        LEA  DX, T_MOTO
        MOV  CX, 4
        JMP  PT_PRINT
    PT_NOT_MOTO:
        CMP  AL, 2
        JNE  PT_SUV
        LEA  DX, T_SEDAN
        MOV  CX, 5
        JMP  PT_PRINT
    PT_SUV:
        LEA  DX, T_SUV
        MOV  CX, 3
    PT_PRINT:
        CALL PRINT_STR
        POP  DX
        RET
    PRINT_TYPE ENDP

    ;----------------------------------------------------------
    ; PRINT_PLATE - print the plate at DI, character by character
    ; Out: CX = number of characters printed
    ;----------------------------------------------------------
    PRINT_PLATE PROC
        PUSH AX
        PUSH DX
        PUSH DI
        XOR  CX, CX
    PP_LOOP:
        MOV  DL, [DI]
        CMP  DL, '$'            ; end of the plate?
        JE   PP_DONE
        MOV  AH, 02h
        INT  21h
        INC  DI
        INC  CX
        JMP  PP_LOOP
    PP_DONE:
        POP  DI
        POP  DX
        POP  AX
        RET
    PRINT_PLATE ENDP

    ;----------------------------------------------------------
    ; PRINT_VEH_LINE - "Slot: 1 | Plate: ... | Type: ... | Entry: 09:00"
    ; In: BX = slot index
    ;----------------------------------------------------------
    PRINT_VEH_LINE PROC
        LEA  DX, VL_SLOT
        CALL PRINT_STR
        MOV  AX, BX
        INC  AX
        CALL PRINT_NUM
        LEA  DX, VL_PLATE
        CALL PRINT_STR
        CALL GET_PLATE_PTR
        CALL PRINT_PLATE
        LEA  DX, VL_TYPE
        CALL PRINT_STR
        MOV  AL, VEH_TYPE[BX]
        CALL PRINT_TYPE
        LEA  DX, VL_ENTRY
        CALL PRINT_STR
        MOV  AL, ENTRY_HOUR[BX]
        CALL PRINT_HOUR
        CALL PRINT_NEWLINE
        RET
    PRINT_VEH_LINE ENDP

    ;----------------------------------------------------------
    ; PRINT_RECEIPT - print the receipt for the slot in CUR_SLOT
    ;----------------------------------------------------------
    PRINT_RECEIPT PROC
        MOV  BL, CUR_SLOT
        XOR  BH, BH
        LEA  DX, RC_TOP
        CALL PRINT_STR

        LEA  DX, RC_ID
        CALL PRINT_STR
        MOV  SI, BX
        SHL  SI, 1
        MOV  AX, TICKET_IDS[SI]
        CALL PRINT_NUM
        CALL PRINT_NEWLINE

        LEA  DX, RC_PLATE
        CALL PRINT_STR
        CALL GET_PLATE_PTR
        CALL PRINT_PLATE
        CALL PRINT_NEWLINE

        LEA  DX, RC_TYPE        ; e.g. "Sedan (50/hr)"
        CALL PRINT_STR
        MOV  AL, VEH_TYPE[BX]
        CALL PRINT_TYPE
        LEA  DX, S_RATE_OPEN
        CALL PRINT_STR
        MOV  AX, CUR_RATE
        CALL PRINT_NUM
        LEA  DX, S_RATE_HR
        CALL PRINT_STR
        CALL PRINT_NEWLINE

        LEA  DX, RC_DUR         ; e.g. "5 hrs (09:00 to 14:00)"
        CALL PRINT_STR
        MOV  AX, ELAPSED_HRS
        CALL PRINT_NUM
        LEA  DX, S_HRS
        CMP  AX, 1
        JNE  RC_UNIT
        LEA  DX, S_HR           ; "1 hr", not "1 hrs"
    RC_UNIT:
        CALL PRINT_STR
        CMP  IS_OVERNIGHT, 1
        JNE  RC_SAMEDAY
        LEA  DX, S_OVN
        CALL PRINT_STR
        JMP  RC_DUR_DONE
    RC_SAMEDAY:
        LEA  DX, S_OPEN
        CALL PRINT_STR
        MOV  AL, ENTRY_HOUR[BX]
        CALL PRINT_HOUR
        LEA  DX, S_TO
        CALL PRINT_STR
        MOV  AL, CUR_EXIT
        CALL PRINT_HOUR
        LEA  DX, S_CLOSE
        CALL PRINT_STR
    RC_DUR_DONE:
        CALL PRINT_NEWLINE

        LEA  DX, RC_BASE        ; e.g. "250   (5 hrs x 50)"
        CALL PRINT_STR
        MOV  AX, BASE_FEE
        CALL PRINT_NUM
        LEA  DX, S_GAP
        CALL PRINT_STR
        MOV  AX, ELAPSED_HRS
        CALL PRINT_NUM
        LEA  DX, S_TIMES
        CALL PRINT_STR
        MOV  AX, CUR_RATE
        CALL PRINT_NUM
        LEA  DX, S_CLOSE
        CALL PRINT_STR
        CALL PRINT_NEWLINE

        LEA  DX, RC_SUR
        CALL PRINT_STR
        MOV  AX, OVER_FEE
        CALL PRINT_NUM
        CALL PRINT_NEWLINE

        LEA  DX, RC_SEP
        CALL PRINT_STR
        LEA  DX, RC_TOTAL
        CALL PRINT_STR
        MOV  AX, TOTAL_FEE
        CALL PRINT_NUM
        CALL PRINT_NEWLINE
        LEA  DX, RC_END
        CALL PRINT_STR
        RET
    PRINT_RECEIPT ENDP

    ;----------------------------------------------------------
    ; PRINT_SPACES - print CX spaces (nothing if CX = 0)
    ;----------------------------------------------------------
    PRINT_SPACES PROC
        PUSH AX
        PUSH CX
        PUSH DX
        CMP  CX, 0
        JE   PS_DONE
        MOV  AH, 02h
        MOV  DL, ' '
    PS_LOOP:
        INT  21h
        LOOP PS_LOOP
    PS_DONE:
        POP  DX
        POP  CX
        POP  AX
        RET
    PRINT_SPACES ENDP

    ;----------------------------------------------------------
    ; VIEW_MAP - show all 10 slots as [OCCUPIED] or [VACANT]
    ; Column widths: SLOT 6, STATUS 12, TICKET 8, PLATE 14, TYPE 7
    ;----------------------------------------------------------
    VIEW_MAP PROC
        LEA  DX, MAP_HEAD
        CALL PRINT_STR
        XOR  BX, BX             ; BX = slot index 0-9

    VM_LOOP:
        MOV  AL, BL
        INC  AL
        CALL PRINT_2DIG         ; slot number "01".."10"
        LEA  DX, MAP_GAP
        CALL PRINT_STR

        MOV  SI, BX
        SHL  SI, 1
        CMP  WORD PTR TICKET_IDS[SI], 0
        JNE  VM_OCCUPIED
        LEA  DX, MAP_VAC        ; vacant: the whole row is fixed text
        CALL PRINT_STR
        JMP  VM_NEXT

    VM_OCCUPIED:
        LEA  DX, MAP_OCC
        CALL PRINT_STR
        MOV  AX, TICKET_IDS[SI]
        CALL PRINT_NUM          ; always 4 digits (1001-9999)
        LEA  DX, MAP_GAP
        CALL PRINT_STR

        CALL GET_PLATE_PTR
        CALL PRINT_PLATE        ; CX = plate length
        MOV  AX, 14
        SUB  AX, CX
        MOV  CX, AX
        CALL PRINT_SPACES       ; pad the plate to 14 columns

        MOV  AL, VEH_TYPE[BX]
        CALL PRINT_TYPE         ; CX = name length
        MOV  AX, 7
        SUB  AX, CX
        MOV  CX, AX
        CALL PRINT_SPACES       ; pad the type to 7 columns

        MOV  AL, ENTRY_HOUR[BX]
        CALL PRINT_HOUR
        CALL PRINT_NEWLINE

    VM_NEXT:
        INC  BX
        CMP  BX, MAX_SLOTS
        JAE  VM_DONE
        JMP  VM_LOOP            ; loop is too long for a conditional jump
    VM_DONE:
        LEA  DX, MAP_FOOT
        CALL PRINT_STR
        RET
    VIEW_MAP ENDP
    
    ;----------------------------------------------------------
    ; SEARCH_VEHICLE - show a parked vehicle without checking it out
    ;----------------------------------------------------------
    SEARCH_VEHICLE PROC
        LEA  DX, PR_TICKET
        MOV  BX, 1001
        MOV  CX, 9999
        CALL READ_RANGE         ; AX = ticket ID
        PUSH AX                 ; keep the ID to print later
        CALL FIND_TICKET        ; BX = slot if found
        POP  AX                 ; POP doesn't change CF
        JNC  SV_FOUND
        LEA  DX, MSG_NOTFOUND
        CALL PRINT_STR
        RET

    SV_FOUND:
        LEA  DX, SR_FOUND1
        CALL PRINT_STR
        CALL PRINT_NUM          ; the ticket ID
        LEA  DX, SR_FOUND2
        CALL PRINT_STR

        LEA  DX, SR_SLOT
        CALL PRINT_STR
        MOV  AX, BX
        INC  AX                 ; slot number = index + 1
        CALL PRINT_NUM
        CALL PRINT_NEWLINE

        LEA  DX, RC_PLATE
        CALL PRINT_STR
        CALL GET_PLATE_PTR
        CALL PRINT_PLATE
        CALL PRINT_NEWLINE

        LEA  DX, RC_TYPE
        CALL PRINT_STR
        MOV  AL, VEH_TYPE[BX]
        CALL PRINT_TYPE
        CALL PRINT_NEWLINE

        LEA  DX, SR_ENTRY
        CALL PRINT_STR
        MOV  AL, ENTRY_HOUR[BX]
        CALL PRINT_HOUR
        CALL PRINT_NEWLINE

        LEA  DX, SR_STATUS
        CALL PRINT_STR
        RET
    SEARCH_VEHICLE ENDP

    ;----------------------------------------------------------
    ; VIEW_SUMMARY - occupancy, vehicles served, per type, revenue
    ;----------------------------------------------------------
    VIEW_SUMMARY PROC
        LEA  DX, SM_HEAD
        CALL PRINT_STR

        LEA  DX, SM_OCC
        CALL PRINT_STR
        MOV  AL, OCCUPIED_SLOTS
        XOR  AH, AH             ; OCCUPIED_SLOTS is a byte -> make AX
        CALL PRINT_NUM
        LEA  DX, SM_OCC2
        CALL PRINT_STR

        LEA  DX, SM_SERVED
        CALL PRINT_STR
        MOV  AX, TOTAL_SERVED
        CALL PRINT_NUM
        CALL PRINT_NEWLINE

        LEA  DX, SM_MOTO
        CALL PRINT_STR
        MOV  AX, COUNT_MOTO
        CALL PRINT_NUM
        CALL PRINT_NEWLINE

        LEA  DX, SM_SEDAN
        CALL PRINT_STR
        MOV  AX, COUNT_SEDAN
        CALL PRINT_NUM
        CALL PRINT_NEWLINE

        LEA  DX, SM_SUV
        CALL PRINT_STR
        MOV  AX, COUNT_SUV
        CALL PRINT_NUM
        CALL PRINT_NEWLINE

        LEA  DX, SM_SEP
        CALL PRINT_STR
        LEA  DX, SM_REV
        CALL PRINT_STR
        MOV  AX, TOTAL_REVENUE
        CALL PRINT_NUM
        CALL PRINT_NEWLINE
        LEA  DX, SM_END
        CALL PRINT_STR
        RET
    VIEW_SUMMARY ENDP

    END MAIN
