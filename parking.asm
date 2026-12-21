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
    MSG_SOON    DB 0Dh,0Ah,'[INFO] This feature is not built yet.',0Dh,0Ah,'$'
    MSG_BYE     DB 0Dh,0Ah,'Thank you for using the system. Goodbye!',0Dh,0Ah,'$'
    MSG_NEWLINE DB 0Dh,0Ah,'$'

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

    OPT_ENTRY:                  ; temporary: options 1-5 all land here
    OPT_CHECKOUT:               ; until we build each feature
    OPT_MAP:
    OPT_SEARCH:
    OPT_SUMMARY:
        LEA DX, MSG_SOON
        MOV AH, 09h
        INT 21h
        JMP MENU_LOOP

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

    END MAIN
