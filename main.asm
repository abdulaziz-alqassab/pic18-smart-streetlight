;-------------------------------------------------------------------------------
;   PIC18F4580 - SMART STREETLIGHT WITH LCD (Final Timing Fix)
;   
;   CONNECTIONS:
;   LDR Input   -> RA0 (Pin 2)
;   Button In   -> RB0 (Pin 33) <--- NEW CONNECTION
;   Relay Out   -> RB1 (Pin 34)
;   LCD RS      -> RC0 (Pin 15)
;   LCD E       -> RC1 (Pin 16)
;   LCD D4-D7   -> RC4-RC7 (Pins 23-26)
;-------------------------------------------------------------------------------

    LIST P=18F4580
    #include <p18f4580.inc>

;-- Configuration Bits ---------------------------------------------------------
    CONFIG  OSC = HS
    CONFIG  WDT = OFF
    CONFIG  LVP = OFF
    CONFIG  MCLRE = OFF
    CONFIG  PBADEN = OFF

;-- Constants ------------------------------------------------------------------
THRESHOLD_VAL EQU 140   ; Adjust sensitivity here (0-255)

;-- Variables ------------------------------------------------------------------
    CBLOCK  0x20
    D1                  ; Delay counter 1
    D2                  ; Delay counter 2
    TEMP                ; Temp storage for LCD data
    MASK_VAR            ; Variable to preserve RS/E bits
    ENDC

;-- Reset Vector ---------------------------------------------------------------
    ORG 0x0000
    GOTO main

;-- Main Program ---------------------------------------------------------------
main:
    ; 1. Initialization
    CLRF    LATB
    CLRF    LATC
    
    BCF     TRISB, 1       ; RB1 = Output (Relay)
    BSF     TRISB, 0       ; RB0 = Input (Button) <-- NEW
    BSF     TRISA, 0       ; RA0 = Input (LDR)
    CLRF    TRISC          ; PORTC = Output (LCD)

    ; 2. ADC Setup
    MOVLW   0x0E           ; RA0 Analog, others Digital
    MOVWF   ADCON1
    MOVLW   b'00110010'    ; Fosc/32, Left Justified
    MOVWF   ADCON2
    MOVLW   b'00000001'    ; Turn ON ADC
    MOVWF   ADCON0

    ; 3. LCD Setup
    CALL    lcd_init

loop:
    ; --- PRIORITY CHECK: BUTTON ---
    BTFSC   PORTB, 0       ; Check RB0. If 0 (Not Pressed), Skip next line.
    GOTO    dark_mode      ; If 1 (Pressed), Force Lamp ON immediately.

    ; --- SECONDARY CHECK: LDR SENSOR ---
    BSF     ADCON0, GO     ; Start Reading LDR
wait_adc:
    BTFSC   ADCON0, GO     ; Wait for conversion
    GOTO    wait_adc

    MOVF    ADRESH, W      ; Read Result
    SUBLW   THRESHOLD_VAL  ; Compare with Threshold
    BC      light_mode     ; If Threshold >= ADRESH, it is Light
    GOTO    dark_mode      ; Else, it is Dark

;================ DARK MODE (LAMP ON) =================
dark_mode:
    BSF     LATB, 1        ; Relay ON
    
    CALL    lcd_clear
    MOVLW   'O'
    CALL    lcd_char
    MOVLW   'N'
    CALL    lcd_char
    
    CALL    delay_long
    GOTO    loop

;================ LIGHT MODE (LAMP OFF) ===============
light_mode:
    BCF     LATB, 1        ; Relay OFF
    
    CALL    lcd_clear
    MOVLW   'O'
    CALL    lcd_char
    MOVLW   'F'
    CALL    lcd_char
    MOVLW   'F'
    CALL    lcd_char
    
    CALL    delay_long
    GOTO    loop

;================ LCD DRIVER ROUTINES =================
lcd_init:
    CALL    delay_long     ; Wait for LCD power up
    
    ; Special Initialization Sequence for 4-bit mode
    BCF     LATC, 0        ; RS = 0 (Command)
    
    MOVLW   0x03           ; Reset 1
    CALL    lcd_send_nibble_direct
    CALL    delay_short
    
    MOVLW   0x03           ; Reset 2
    CALL    lcd_send_nibble_direct
    CALL    delay_short
    
    MOVLW   0x03           ; Reset 3
    CALL    lcd_send_nibble_direct
    CALL    delay_short
    
    MOVLW   0x02           ; Set 4-bit mode
    CALL    lcd_send_nibble_direct
    
    ; Standard Commands
    MOVLW   0x28           ; 2 lines, 5x7 matrix
    CALL    lcd_cmd
    MOVLW   0x0C           ; Display ON, Cursor OFF
    CALL    lcd_cmd
    MOVLW   0x01           ; Clear Display
    CALL    lcd_cmd
    MOVLW   0x06           ; Entry Mode (Auto-increment)
    CALL    lcd_cmd
    RETURN

lcd_clear:
    MOVLW   0x01
    CALL    lcd_cmd
    ; --- FIX: INCREASED DELAY HERE ---
    ; The LCD takes about 2ms to clear. The previous delay was too short.
    CALL    delay_long     
    RETURN

lcd_cmd:
    BCF     LATC, 0        ; RS = 0 (Command Mode)
    CALL    lcd_send_byte
    RETURN

lcd_char:
    BSF     LATC, 0        ; RS = 1 (Data Mode)
    CALL    lcd_send_byte
    RETURN

;--- Helper: Send Lower 4 bits of W to Upper 4 bits of Port ---
; Used only during initialization
lcd_send_nibble_direct:
    MOVWF   TEMP           ; Save W
    MOVF    LATC, W        ; Read current Port state
    ANDLW   0x0F           ; Preserve RS/E bits (Lower 4)
    MOVWF   MASK_VAR
    
    MOVF    TEMP, W
    ANDLW   0x0F           ; Keep only low 4 bits of data
    SWAPF   WREG, W        ; Swap to move them to high position
    IORWF   MASK_VAR, W    ; Combine with old RS/E
    MOVWF   LATC           ; Write to Port
    CALL    lcd_pulse
    RETURN

;--- Helper: Send Full Byte (High Nibble then Low Nibble) ---
lcd_send_byte:
    MOVWF   TEMP           ; Save Data

    ; 1. Send HIGH Nibble
    MOVF    LATC, W        ; Read current Port
    ANDLW   0x0F           ; Preserve RS/E
    MOVWF   MASK_VAR

    MOVF    TEMP, W        ; Get Data
    ANDLW   0xF0           ; Keep only Top 4 bits
    IORWF   MASK_VAR, W    ; Combine
    MOVWF   LATC           ; Write
    CALL    lcd_pulse

    ; 2. Send LOW Nibble
    MOVF    LATC, W        ; Read current Port
    ANDLW   0x0F           ; Preserve RS/E
    MOVWF   MASK_VAR

    SWAPF   TEMP, W        ; Move Low nibble to High position
    ANDLW   0xF0           ; Mask it
    IORWF   MASK_VAR, W    ; Combine
    MOVWF   LATC           ; Write
    CALL    lcd_pulse
    RETURN

lcd_pulse:
    BSF     LATC, 1        ; E = 1
    NOP
    BCF     LATC, 1        ; E = 0
    CALL    delay_short
    RETURN

;================ DELAY ROUTINES ======================
delay_short:
    MOVLW   d'50'
    MOVWF   D1
d1_s:
    DECFSZ  D1, F
    GOTO    d1_s
    RETURN

delay_long:
    MOVLW   d'100'
    MOVWF   D1
d1_l:
    MOVLW   d'200'
    MOVWF   D2
d2_l:
    DECFSZ  D2, F
    GOTO    d2_l
    DECFSZ  D1, F
    GOTO    d1_l
    RETURN

    END