				TTL ASSEMBLY LAB12
;****************************************************************
; Exercise 12 Game
; Name: Kiefer Wong
; Date: 11/30/25
; Class: Assembly and Embedded Programming
; Section: Thursday, 11am
;---------------------------------------------------------------
;Keil Template for KL05
;R. W. Melton
;September 13, 2020
;Assembler directives
    THUMB
    OPT 64
;****************************************************************
; Include files
    GET MKL05Z4.s
    OPT 1
;****************************************************************
;EQUates
IN_PTR          EQU 0
OUT_PTR         EQU 4
BUF_STRT        EQU 8
BUF_PAST        EQU 12
BUF_SIZE        EQU 16
NUM_ENQD        EQU 17
Q_BUF_SZ        EQU 4
Q_REC_SZ        EQU 18
MAX_STRING      EQU 79
CR              EQU 0x0D
LF              EQU 0x0A
NULL            EQU 0x00
BS              EQU 0x08
DEL             EQU 0x7F
TX_Q_BUF_SZ     EQU 80
RX_Q_BUF_SZ     EQU 80

NVIC_ICER_UART0_MASK   EQU UART0_IRQ_MASK
NVIC_ICPR_UART0_MASK   EQU UART0_IRQ_MASK
UART0_IRQ_PRIORITY     EQU 3
NVIC_IPR_UART0_MASK    EQU (3 << UART0_PRI_POS)
NVIC_IPR_UART0_PRI_3   EQU (UART0_IRQ_PRIORITY << UART0_PRI_POS)
NVIC_ISER_UART0_MASK   EQU UART0_IRQ_MASK

NVIC_ICER_PIT_MASK     EQU PIT_IRQ_MASK
NVIC_ICPR_PIT_MASK     EQU PIT_IRQ_MASK
NVIC_ISER_PIT_MASK     EQU PIT_IRQ_MASK
PIT_IRQ_PRIORITY       EQU 0
NVIC_IPR_PIT_MASK      EQU (3 << PIT_PRI_POS)
NVIC_IPR_PIT_PRI_0     EQU (PIT_IRQ_PRIORITY << PIT_PRI_POS)

; Port B
PORT_PCR_SET_PTB2_UART0_RX EQU (PORT_PCR_ISF_MASK :OR: \
                                PORT_PCR_MUX_SELECT_2_MASK)
PORT_PCR_SET_PTB1_UART0_TX EQU (PORT_PCR_ISF_MASK :OR: \
                                PORT_PCR_MUX_SELECT_2_MASK)

;---------------------------------------------------------------
;SIM_SCGC4
;1->10:UART0 clock gate control (enabled)
;Use provided SIM_SCGC4_UART0_MASK
;---------------------------------------------------------------
;SIM_SCGC5
;1->09:Port A clock gate control (enabled)
;Use provided SIM_SCGC5_PORTA_MASK
;---------------------------------------------------------------
;SIM_SOPT2
;01=27-26:UART0SRC=UART0 clock source select (MCGFLLCLK)
SIM_SOPT2_UART0SRC_MCGFLLCLK EQU \
                               (1 << SIM_SOPT2_UART0SRC_SHIFT)
;SIM_SOPT5
; 0-> 16:UART0 open drain enable (disabled)
; 0-> 02:UART0 receive data select (UART0_RX)
;00->01-00:UART0 transmit data select source (UART0_TX)
SIM_SOPT5_UART0_EXTERN_MASK_CLEAR EQU \
                               (SIM_SOPT5_UART0ODE_MASK :OR: \
                                SIM_SOPT5_UART0RXSRC_MASK :OR: \
                                SIM_SOPT5_UART0TXSRC_MASK)

;---------------------------------------------------------------
;UART0_BDH
; 0-> 7:LIN break detect IE (disabled)
; 0-> 6:RxD input active edge IE (disabled)
; 0-> 5:Stop bit number select (1)
;00001->4-0:SBR[12:0] (UART0CLK / [9600 * (OSR + 1)])
;UART0CLK is MCGPLLCLK/2
;MCGPLLCLK is 96 MHz
;MCGPLLCLK/2 is 48 MHz
;SBR = 48 MHz / (9600 * 16) = 312.5 --> 312 = 0x138
UART0_BDH_9600  EQU 0x01
;UART0_BDL
;26->7-0:SBR[7:0] (UART0CLK / [9600 * (OSR + 1)])
;UART0CLK is MCGPLLCLK/2
;MCGPLLCLK is 96 MHz
;MCGPLLCLK/2 is 48 MHz
;SBR = 48 MHz / (9600 * 16) = 312.5 --> 312 = 0x138
UART0_BDL_9600  EQU 0x38
;---------------------------------------------------------------
;UART0_C1
;0-->7:LOOPS=loops select (normal)
;0-->6:DOZEEN=doze enable (disabled)
;0-->5:RSRC=receiver source select (internal--no effect LOOPS=0)
;0-->4:M=9- or 8-bit mode select
; (1 start, 8 data [lsb first], 1 stop)
;0-->3:WAKE=receiver wakeup method select (idle)
;0-->2:IDLE=idle line type select (idle begins after start bit)
;0-->1:PE=parity enable (disabled)
;0-->0:PT=parity type (even parity--no effect PE=0)
UART0_C1_8N1    EQU 0x00
;---------------------------------------------------------------
;UART0_C2
;0-->7:TIE=transmit IE for TDRE (disabled)
;0-->6:TCIE=transmission complete IE for TC (disabled)
;0-->5:RIE=receiver IE for RDRF (disabled)
;0-->4:ILIE=idle line IE for IDLE (disabled)
;1-->3:TE=transmitter enable (enabled)
;1-->2:RE=receiver enable (enabled)
;0-->1:RWU=receiver wakeup control (normal)
;0-->0:SBK=send break (disabled, normal)
UART0_C2_T_R    EQU (UART0_C2_TE_MASK :OR: UART0_C2_RE_MASK)
UART0_C2_T_RI   EQU (UART0_C2_RIE_MASK :OR: UART0_C2_T_R)
UART0_C2_TI_RI  EQU (UART0_C2_TIE_MASK :OR: UART0_C2_T_RI)
;---------------------------------------------------------------
;UART0_C3
;0-->7:R8T9=9th data bit for receiver (not used M=0)
; 10th data bit for transmitter (not used M10=0)
;0-->6:R9T8=9th data bit for transmitter (not used M=0)
; 10th data bit for receiver (not used M10=0)
;0-->5:TXDIR=UART_TX pin direction in single-wire mode
; (no effect LOOPS=0)
;0-->4:TXINV=transmit data inversion (not inverted)
;0-->3:ORIE=overrun IE for OR (disabled)
;0-->2:NEIE=noise error IE for NF (disabled)
;0-->1:FEIE=framing error IE for FE (disabled)
;0-->0:PEIE=parity error IE for PF (disabled)
UART0_C3_NO_TXINV EQU 0x00
;---------------------------------------------------------------
;UART0_C4
; 0--> 7:MAEN1=match address mode enable 1 (disabled)
; 0--> 6:MAEN2=match address mode enable 2 (disabled)
; 0--> 5:M10=10-bit mode select (not selected)
;01111-->4-0:OSR=over sampling ratio (16)
; = 1 + OSR for 3 <= OSR <= 31
; = 16 for 0 <= OSR <= 2 (invalid values)
UART0_C4_OSR_16 EQU 0x0F
UART0_C4_NO_MATCH_OSR_16 EQU UART0_C4_OSR_16
;---------------------------------------------------------------
;UART0_C5
; 0--> 7:TDMAE=transmitter DMA enable (disabled)
; 0--> 6:Reserved; read-only; always 0
; 0--> 5:RDMAE=receiver full DMA enable (disabled)
;000-->4-2:Reserved; read-only; always 0
; 0--> 1:BOTHEDGE=both edge sampling (rising edge only)
; 0--> 0:RESYNCDIS=resynchronization disable (enabled)
UART0_C5_NO_DMA_SSR_SYNC EQU 0x00
;---------------------------------------------------------------
;UART0_S1
;0-->7:TDRE=transmit data register empty flag; read-only
;0-->6:TC=transmission complete flag; read-only
;0-->5:RDRF=receive data register full flag; read-only
;1-->4:IDLE=idle line flag; write 1 to clear (clear)
;1-->3:OR=receiver overrun flag; write 1 to clear (clear)
;1-->2:NF=noise flag; write 1 to clear (clear)
;1-->1:FE=framing error flag; write 1 to clear (clear)
;1-->0:PF=parity error flag; write 1 to clear (clear)
UART0_S1_CLEAR_FLAGS EQU (UART0_S1_IDLE_MASK :OR: \
                          UART0_S1_OR_MASK :OR: \
                          UART0_S1_NF_MASK :OR: \
                          UART0_S1_FE_MASK :OR: \
                          UART0_S1_PF_MASK)
;---------------------------------------------------------------
;UART0_S2
;1-->7:LBKDIF=LIN break detect interrupt flag (clear)
; write 1 to clear
;1-->6:RXEDGIF=RxD pin active edge interrupt flag (clear)
; write 1 to clear
;0-->5:(reserved); read-only; always 0
;0-->4:RXINV=receive data inversion (disabled)
;0-->3:RWUID=receive wake-up idle detect
;0-->2:BRK13=break character generation length (10)
;0-->1:LBKDE=LIN break detect enable (disabled)
;0-->0:RAF=receiver active flag; read-only
UART0_S2_NO_RXINV_BRK10_NO_LBKDETECT_CLEAR_FLAGS EQU \
                               (UART0_S2_LBKDIF_MASK :OR: \
                                UART0_S2_RXEDGIF_MASK)

PIT_LDVAL_10ms  EQU 239861
PIT_TCTRL_CH_IE EQU (PIT_TCTRL_TEN_MASK :OR: PIT_TCTRL_TIE_MASK)
PORT_PCR_SET_PTB_GPIO EQU (PORT_PCR_ISF_MASK :OR: \
                           PORT_PCR_MUX_SELECT_1_MASK)
PIT_MCR_EN_FRZ  EQU PIT_MCR_FRZ_MASK

LED_R_BIT       EQU 8
LED_G_BIT       EQU 9
LED_B_BIT       EQU 10
LED_R_MASK      EQU (1 << LED_R_BIT)
LED_G_MASK      EQU (1 << LED_G_BIT)
LED_B_MASK      EQU (1 << LED_B_BIT)
LED_RGB_MASK    EQU (LED_R_MASK :OR: LED_G_MASK :OR: LED_B_MASK)

NUM_ROUNDS      EQU 10
TIME_BASE       EQU 11
TICKS_PER_SEC   EQU 100
COLOR_RED       EQU 0
COLOR_GREEN     EQU 1
COLOR_BLUE      EQU 2
COLOR_WHITE     EQU 3
COLOR_OFF       EQU 4

;****************************************************************
; Program
; Linker requires Reset_Handler
				AREA MyCode,CODE,READONLY
				IMPORT Startup
				EXPORT Reset_Handler
				EXPORT UART0_ISR
				EXPORT PIT_ISR
				EXPORT __heap_base
				EXPORT __heap_limit
				ENTRY

Reset_Handler   PROC {}
                B   main
                ENDP

main    ;>>>>> begin main program code <<<<<
				CPSID   I
				BL      Startup
				BL      Init_UART0_IRQ     
				BL      Init_PIT_IRQ       
				BL      Init_LEDs          
				CPSIE   I                  

Main_Game_Loop
				BL      Game_Start         
				BL      Run_Full_Game      
				B       Main_Game_Loop     ; Loop forever

;---------------------------------------------------------------
; Game_Start
;---------------------------------------------------------------
Game_Start
        PUSH    {LR}
        BL      Set_LED_Off        ;Ensure LEDs are off
        BL      Show_Intro_And_Wait 
        BL      SeedRandom         
        BL      Reset_Game_State   ;R4=score and R5=round=1
        POP     {PC}

;---------------------------------------------------------------
; Run_Full_Game 
;---------------------------------------------------------------
Run_Full_Game
        PUSH    {LR}

Round_Loop_Entry
        CMP     R5,#NUM_ROUNDS
        BHI     Game_Over         

        MOVS    R0,R5              
        BL      ComputeTimeLimit   
        MOVS    R6,R0              

        BL      GetRandom          
        MOVS    R7,R0             

        BL      Set_LED            ;R0 has color code

        LDR     R0,=MSG_ROUND
        MOVS    R1,#0
        BL      PutStringSB
        MOVS    R0,R5
        BL      PutNumU
        LDR     R0,=MSG_PROMPT
        MOVS    R1,#0
        BL      PutStringSB

        MOVS    R0,#0 ;begin the stopwatch
        LDR     R1,=Count
        STR     R0,[R1,#0]         ; Count = 0
        MOVS    R0,#1
        LDR     R1,=RunStopWatch
        STRB    R0,[R1,#0]         ; RunStopWatch = 1

Poll_Loop
        LDR     R1,=Count
        LDR     R0,[R1,#0]         
        CMP     R0,R6             
        BHS     Handle_Timeout_Round  

        LDR     R1,=RxQRecord
        BL      QueueEmpty        
        BEQ     Poll_Loop         

        BL      GetChar            ;a key was pressed
        BL      PutChar            
        PUSH    {R0}               
        MOVS    R0,#':'           
        BL      PutChar
        POP     {R0}               

        BL      CheckAnswer        
        BEQ     Handle_Correct_Round 

        LDR     R0,=MSG_WRONG
        MOVS    R1,#0
        BL      PutStringSB
        BL      Print_CRLF
        LDR     R0,=MSG_PROMPT
        MOVS    R1,#0
        BL      PutStringSB       
        B       Poll_Loop          

;---------------------------------------------------------------
; Handle_Timeout_Round: 
;---------------------------------------------------------------
Handle_Timeout_Round
        ; Stop Stopwatch
        MOVS    R0,#0
        LDR     R1,=RunStopWatch
        STRB    R0,[R1,#0]

        MOVS    R0,#'X'
        BL      PutChar
        MOVS    R0,#':'
        BL      PutChar
        LDR     R0,=MSG_TIMEOUT
        MOVS    R1,#0
        BL      PutStringSB

        MOVS    R0,R7              ; color code
        BL      PrintColorName
        BL      Print_CRLF

        BL      Set_LED_Off
        ADDS    R5,R5,#1           ; next round
        B       Round_Loop_Entry

;---------------------------------------------------------------
; Handle_Correct_Round
;---------------------------------------------------------------
Handle_Correct_Round
        ; Stop Stopwatch
        MOVS    R0,#0
        LDR     R1,=RunStopWatch
        STRB    R0,[R1,#0]

        LDR     R0,=MSG_CORRECT
        MOVS    R1,#0
        BL      PutStringSB
        MOVS    R0,R7
        BL      PrintColorName
        BL      Print_CRLF

        LDR     R1,=Count
        LDR     R0,[R1,#0]         
        SUBS    R0,R6,R0          
        BL      UpdateScore        ;R4 += TimeRemaining * RoundNumber

        BL      Set_LED_Off			;the end of round
        ADDS    R5,R5,#1           ;next round
        B       Round_Loop_Entry

;---------------------------------------------------------------
; Game_Over
;---------------------------------------------------------------
Game_Over
        BL      Set_LED_Off
        LDR     R0,=MSG_SCORE
        MOVS    R1,#0
        BL      PutStringSB
        MOVS    R0,R4              ;the total score
        BL      PutNumU
        BL      Print_CRLF
        BL      Print_CRLF
        POP     {PC}               ;return to Main_Game_Loop

        ; >>>>> end main program code <<<<<
StopLoop
        B       StopLoop          
        LTORG
        ENDP                       

;>>>>> begin subroutine code <<<<<

DIVU    PROC {}
        PUSH    {R2-R3}
        CMP     R0,#0
        BEQ     Div_zero
        MOVS    R2,#0              ; quotient
Div_loop
        CMP     R1,R0
        BLO     Div_exit
        SUBS    R1,R1,R0           ; R1 -= divisor
        ADDS    R2,R2,#1           ; quotient++
        B       Div_loop
Div_exit
        MOVS    R3,#0
        LSRS    R3,R3,#1           ; clear carry
        MOVS    R0,R2              ; quotient
        POP     {R2-R3}
        BX      LR
Div_zero
        POP     {R2-R3}
        BX      LR
        ENDP

;****************************************************************
; PutChar 
;****************************************************************
PutChar PROC {}
            PUSH    {R0-R3,LR}
PuttingChar
            CPSID   I             ; disable interrupts
            LDR     R1,=TxQRecord 
            BL      Enqueue       ; enqueue char to transmit queue
            CPSIE   I             ; enable interrupts
            BCS     PuttingChar

           LDR     R1,=UART0_BASE
			LDRB    R2,[R1,#UART0_C2_OFFSET]
			LDR     R3,=UART0_C2_TIE_MASK
			ORRS    R2,R2,R3              ; only set TIE = 1
			STRB    R2,[R1,#UART0_C2_OFFSET]

            POP     {R0-R3,PC}
            ENDP

;****************************************************************
; GetChar 
;****************************************************************
GetChar PROC {}
            PUSH    {R1-R3,LR}
GettingChar
            CPSID   I
            LDR     R1,=RxQRecord
            BL      Dequeue       ; dequeue char from receive queue
            CPSIE   I
            BCS     GettingChar
            POP     {R1-R3,PC}
            ENDP


;****************************************************************
; GetStringSB
;****************************************************************
GetStringSB PROC
        PUSH    {R0-R5,LR}
        MOVS    R2,R0              ; buffer pointer
        MOVS    R3,R1              ; length
        MOVS    R4,#0              ; current position
        CMP     R3,#0
        BEQ     GS_Read
        SUBS    R3,R3,#1           ; space for NULL
GS_Read
        BL      GetChar
        CMP     R0,#CR
        BEQ     GS_Finish
        CMP     R0,#BS
        BNE     GS_Check
        CMP     R4,#0
        BEQ     GS_Read
        SUBS    R4,R4,#1
        MOVS    R0,#BS
        BL      PutChar
        MOVS    R0,#' '
        BL      PutChar
        MOVS    R0,#BS
        BL      PutChar
        B       GS_Read
GS_Check
        CMP     R0,#' '
        BLT     GS_Read
        CMP     R0,#DEL
        BEQ     GS_Read
        CMP     R4,R3
        BHS     GS_Read
        STRB    R0,[R2,R4]
        BL      PutChar
        ADDS    R4,R4,#1
        B       GS_Read
GS_Finish
        CMP     R1,#0
        BEQ     GS_NoNull
        MOVS    R0,#0
        STRB    R0,[R2,R4]
GS_NoNull
        MOVS    R0,#CR
        BL      PutChar
        MOVS    R0,#LF
        BL      PutChar
        POP     {R0-R5,PC}
        ENDP

;****************************************************************
; PutStringSB 
;****************************************************************
PutStringSB PROC
        PUSH    {R0-R3,LR}
        MOVS    R2,R0              ; string pointer
        MOVS    R3,R1              ; max length
        CMP     R3,#0
        BNE     PS_HaveLen
        MOVS    R3,#0xFF           ; default large limit
PS_HaveLen
PS_Loop
        CMP     R3,#0
        BEQ     PS_Done
        LDRB    R0,[R2]
        CMP     R0,#0
        BEQ     PS_Done
        BL      PutChar
        ADDS    R2,R2,#1
        SUBS    R3,R3,#1
        B       PS_Loop
PS_Done
        POP     {R0-R3,PC}
        ENDP

;****************************************************************
; PutNumU
;****************************************************************
PutNumU PROC
        PUSH    {R1-R5,LR}
        MOVS    R4,R0
        LDR     R3,=Buffer
        MOVS    R5,#0              ; digit count
        CMP     R4,#0
        BNE     Num_Conversion
        MOVS    R0,#'0'
        BL      PutChar
        B       Num_Done
Num_Conversion
Digit_Loop
        MOVS    R0,#10
        MOVS    R1,R4
        BL      DIVU               ; quotient in R0, remainder in R1
        MOVS    R4,R0
        ADDS    R1,R1,#'0'
        STRB    R1,[R3,R5]
        ADDS    R5,R5,#1
        CMP     R4,#0
        BNE     Digit_Loop
Rev_Output
        SUBS    R5,R5,#1
        LDRB    R0,[R3,R5]
        BL      PutChar
        CMP     R5,#0
        BNE     Rev_Output
Num_Done
        POP     {R1-R5,PC}
        ENDP

PutNumHex PROC
        PUSH    {R1-R6,LR}
        MOVS    R5,R0              ; value
        MOVS    R2,#0
        MOVS    R6,#8
HexLoop
        MOVS    R1,R5
        LSRS    R1,R1,R2           ; shift
        MOVS    R3,#0xF
        ANDS    R1,R1,R3
        CMP     R1,#10
        BGE     Hex_Letter
        ADDS    R1,R1,#48
        B       Store_Hex
Hex_Letter
        ADDS    R1,R1,#55
Store_Hex
        LDR     R3,=Buffer
        SUBS    R4,R6,#1
        STRB    R1,[R3,R4]         ; reversed position
        ADDS    R2,R2,#4
        SUBS    R6,R6,#1
        BNE     HexLoop
        MOVS    R2,#0
Hex_Output_Loop
        LDR     R3,=Buffer
        LDRB    R0,[R3,R2]
        BL      PutChar
        ADDS    R2,R2,#1
        CMP     R2,#8
        BNE     Hex_Output_Loop
        POP     {R1-R6,PC}
        ENDP

PutNumUB PROC
        PUSH    {R1-R2,LR}
        MOVS    R1,R0
        MOVS    R2,#0xFF
        ANDS    R0,R0,R2
        BL      PutNumU
        MOVS    R0,R1
        POP     {R1-R2,PC}
        ENDP

;****************************************************************
; InitQueue 
;****************************************************************
InitQueue   PROC  
            PUSH    {R0-R2}
            STR     R0,[R1,#BUF_STRT]    
            ADDS    R2,R0,R2             
            STR     R2,[R1,#BUF_PAST]    
            STR     R0,[R1,#IN_PTR]      
            STR     R0,[R1,#OUT_PTR]     
            STRB    R2,[R1,#BUF_SIZE]    
            MOVS    R0,#0
            STRB    R0,[R1,#NUM_ENQD]    
            POP     {R0-R2}
            BX      LR
            ENDP

;****************************************************************
; Enqueue 
;****************************************************************
Enqueue     PROC  
            PUSH    {R0,R2-R5}
            LDRB    R3,[R1,#NUM_ENQD]
            LDRB    R4,[R1,#BUF_SIZE]
            CMP     R3,R4
            BEQ     Enqueue_Full
            BHI     Enqueue_Full
            
            LDR     R2,[R1,#IN_PTR]
            STRB    R0,[R2,#0]
            ADDS    R3,R3,#1
            STRB    R3,[R1,#NUM_ENQD]
  
            ADDS    R2,R2,#1
            LDR     R5,[R1,#BUF_PAST]
            CMP     R2,R5
            BNE     NoPointer
            LDR     R2,[R1,#BUF_STRT]
NoPointer
            STR     R2,[R1,#IN_PTR]
            
            MOVS    R5,#0
            LSRS    R5,R5,#1      ; clear carry
            POP     {R0,R2-R5}
            BX      LR
            
Enqueue_Full
            CMP     R0,R0         ; set carry
            POP     {R0,R2-R5}
            BX      LR
            ENDP

Dequeue     PROC  
            PUSH    {R2-R5}
            LDRB    R3,[R1,#NUM_ENQD]
            CMP     R3,#0
            BEQ     Dequeue_Empty
            
            LDR     R2,[R1,#OUT_PTR]
            LDRB    R0,[R2,#0]
            SUBS    R3,R3,#1
            STRB    R3,[R1,#NUM_ENQD]
            
            ADDS    R2,R2,#1
            LDR     R4,[R1,#BUF_PAST]
            CMP     R2,R4
            BNE     NoOutput
            LDR     R2,[R1,#BUF_STRT]
NoOutput
            STR     R2,[R1,#OUT_PTR]
            
            MOVS    R4,#0
            LSRS    R4,R4,#1      ; clear carry
            POP     {R2-R5}
            BX      LR
            
Dequeue_Empty
            CMP     R0,R0         ; set carry
            POP     {R2-R5}
            BX      LR
            ENDP

            LTORG       


;****************************************************************
; PrintCount which pritns unsigned value to R0
;****************************************************************
PrintCount PROC
        PUSH    {R1-R5,LR}
        MOVS    R4, R0             ; R4 = remaining value
        CMP     R4, #0
        BNE     PC_NZ
        MOVS    R0, #'0'
        BL      PutChar
        B       PC_Done
PC_NZ
        MOVS    R5, #0             ; printedFlag = 0 (no digit yet)
        LDR     R3, =10000         ; place value
        MOVS    R1, #0             ; digit for this place
PC_10000_LOOP
        CMP     R4, R3
        BLO     PC_10000_DONE
        SUBS    R4, R4, R3
        ADDS    R1, R1, #1
        B       PC_10000_LOOP
PC_10000_DONE
        CMP     R1, #0
        BEQ     PC_1000            ; still leading zero, skip printing
        MOVS    R0, R1
        ADDS    R0, #'0'
        BL      PutChar
        MOVS    R5, #1             ; printedFlag = 1
PC_1000
        LDR     R3, =1000
        MOVS    R1, #0
PC_1000_LOOP
        CMP     R4, R3
        BLO     PC_1000_DONE
        SUBS    R4, R4, R3
        ADDS    R1, R1, #1
        B       PC_1000_LOOP
PC_1000_DONE
        CMP     R5, #0
        BNE     PC_1000_PRINT
        CMP     R1, #0
        BEQ     PC_100             ; still leading zero
PC_1000_PRINT
        MOVS    R0, R1
        ADDS    R0, #'0'
        BL      PutChar
        MOVS    R5, #1
PC_100
        LDR     R3, =100
        MOVS    R1, #0
PC_100_LOOP
        CMP     R4, R3
        BLO     PC_100_DONE
        SUBS    R4, R4, R3
        ADDS    R1, R1, #1
        B       PC_100_LOOP
PC_100_DONE
        CMP     R5, #0
        BNE     PC_100_PRINT
        CMP     R1, #0
        BEQ     PC_10
PC_100_PRINT
        MOVS    R0, R1
        ADDS    R0, #'0'
        BL      PutChar
        MOVS    R5, #1
PC_10
        LDR     R3, =10
        MOVS    R1, #0
PC_10_LOOP
        CMP     R4, R3
        BLO     PC_10_DONE
        SUBS    R4, R4, R3
        ADDS    R1, R1, #1
        B       PC_10_LOOP
PC_10_DONE
        CMP     R5, #0
        BNE     PC_10_PRINT
        CMP     R1, #0
        BEQ     PC_1
PC_10_PRINT
        MOVS    R0, R1
        ADDS    R0, #'0'
        BL      PutChar
        MOVS    R5, #1
PC_1
        MOVS    R0, R4
        ADDS    R0, #'0'
        BL      PutChar
PC_Done
        POP     {R1-R5,PC}
        ENDP

;****************************************************************
; Init_UART0_IRQ 
;****************************************************************
Init_UART0_IRQ PROC {}
            PUSH {R0-R3,LR}

            LDR     R0,=RxQBuffer ;initialize rx queue
            LDR     R1,=RxQRecord
            MOVS    R2,#80
            BL      InitQueue


            LDR     R0,=TxQBuffer ;tx queue
            LDR     R1,=TxQRecord
            MOVS    R2,#80
            BL      InitQueue

            ;clks
            LDR     R1,=SIM_SCGC4
            LDR     R0,[R1,#0]
            LDR     R2,=SIM_SCGC4_UART0_MASK
            ORRS    R0,R0,R2
            STR     R0,[R1,#0]

            LDR     R1,=SIM_SCGC5
            LDR     R0,[R1,#0]
            LDR     R2,=SIM_SCGC5_PORTB_MASK
            ORRS    R0,R0,R2
            STR     R0,[R1,#0]

            LDR     R1,=SIM_SOPT2
            LDR     R0,[R1,#0]
            LDR     R2,=SIM_SOPT2_UART0SRC_MASK
            BICS    R0,R0,R2
            LDR     R2,=SIM_SOPT2_UART0SRC_MCGFLLCLK
            ORRS    R0,R0,R2
            STR     R0,[R1,#0]

            ;Clearing SIM_SOPT5 bits
            LDR     R1,=SIM_SOPT5
            LDR     R0,[R1,#0]
            LDR     R2,=SIM_SOPT5_UART0_EXTERN_MASK_CLEAR
            BICS    R0,R0,R2
            STR     R0,[R1,#0]

            LDR     R1,=PORTB_PCR1
            LDR     R0,=PORT_PCR_SET_PTB1_UART0_TX
            STR     R0,[R1,#0]
            LDR     R1,=PORTB_PCR2
            LDR     R0,=PORT_PCR_SET_PTB2_UART0_RX
            STR     R0,[R1,#0]

            ;configuring the UART0 registers
            LDR     R1,=UART0_BASE
            MOVS    R0,#0
            STRB    R0,[R1,#UART0_C2_OFFSET]

            MOVS    R0,#UART0_BDH_9600
            STRB    R0,[R1,#UART0_BDH_OFFSET]
            MOVS    R0,#UART0_BDL_9600
            STRB    R0,[R1,#UART0_BDL_OFFSET]
            MOVS    R0,#UART0_C1_8N1
            STRB    R0,[R1,#UART0_C1_OFFSET]
            MOVS    R0,#UART0_C3_NO_TXINV
            STRB    R0,[R1,#UART0_C3_OFFSET]
            MOVS    R0,#UART0_C4_NO_MATCH_OSR_16
            STRB    R0,[R1,#UART0_C4_OFFSET]
            MOVS    R0,#UART0_C5_NO_DMA_SSR_SYNC
            STRB    R0,[R1,#UART0_C5_OFFSET]

            MOVS    R0,#UART0_S1_CLEAR_FLAGS
            STRB    R0,[R1,#UART0_S1_OFFSET]
            MOVS    R0,#UART0_S2_NO_RXINV_BRK10_NO_LBKDETECT_CLEAR_FLAGS
            STRB    R0,[R1,#UART0_S2_OFFSET]

            ;enable UART0 interrupt in NVIC 
            LDR     R2,=NVIC_ISER
            MOVS    R0,#1
            LSLS    R0,R0,#12
            STR     R0,[R2,#0]

            ;enable UART0 TX/RX with RX interrupt
            LDR     R0,=UART0_C2_T_RI 
            STRB    R0,[R1,#UART0_C2_OFFSET]

            POP {R0-R3,PC}
            ENDP

;****************************************************************
; UART0_ISR 
;****************************************************************
UART0_ISR PROC {}
        PUSH    {R1-R3,LR}
        LDR     R1,=UART0_BASE
        LDRB    R2,[R1,#UART0_C2_OFFSET]
        LDR     R3,=UART0_C2_TIE_MASK
        TST     R2,R3
        BEQ     CheckRx
        LDRB    R2,[R1,#UART0_S1_OFFSET]
        LDR     R3,=UART0_S1_TDRE_MASK
        TST     R2,R3
        BEQ     CheckRx
        LDR     R1,=TxQRecord
        BL      Dequeue
        BCS     TxEmpty
        LDR     R1,=UART0_BASE
        STRB    R0,[R1,#UART0_D_OFFSET]
        B       CheckRx
TxEmpty
        LDR     R0,=UART0_C2_T_RI
        LDR     R1,=UART0_BASE
        STRB    R0,[R1,#UART0_C2_OFFSET]
CheckRx
        LDR     R1,=UART0_BASE
        LDRB    R2,[R1,#UART0_S1_OFFSET]
        LDR     R3,=UART0_S1_RDRF_MASK
        TST     R2,R3
        BEQ     DoneISR
        LDRB    R0,[R1,#UART0_D_OFFSET]
        LDR     R1,=RxQRecord
        BL      Enqueue
DoneISR
        POP     {R1-R3,PC}
        ENDP

;****************************************************************
; Init_PIT_IRQ 
;****************************************************************
Init_PIT_IRQ PROC
            PUSH    {R0-R3,LR}

            LDR     R1,=SIM_SCGC6 ;enabling PIT clk
            LDR     R0,[R1,#0]
            LDR     R2,=SIM_SCGC6_PIT_MASK
            ORRS    R0,R0,R2
            STR     R0,[R1,#0]

            LDR     R1,=PIT_MCR
            MOVS    R0,#0
            STR     R0,[R1,#0]

            LDR     R1,=PIT_LDVAL0
            LDR     R0,=PIT_LDVAL_10ms
            STR     R0,[R1,#0]

            LDR     R1,=PIT_TFLG0 
            LDR     R0,=PIT_TFLG_TIF_MASK
            STR     R0,[R1,#0]

            LDR     R1,=NVIC_ICPR ;clearing the PIT interrupt in NVIC
            LDR     R0,=NVIC_ICPR_PIT_MASK
            STR     R0,[R1,#0]

            LDR     R1,=NVIC_IPR5
            LDR     R0,[R1,#0]
            LDR     R2,=NVIC_IPR_PIT_MASK
            BICS    R0,R0,R2
            LDR     R2,=NVIC_IPR_PIT_PRI_0
            ORRS    R0,R0,R2
            STR     R0,[R1,#0]

            LDR     R1,=NVIC_ISER ;enabling PIT interrupt in NVIC
            LDR     R0,=NVIC_ISER_PIT_MASK
            STR     R0,[R1,#0]

            LDR     R1,=PIT_TCTRL0 ;enablign PIT channel 0 which is TEN and TIE
            LDR     R0,=PIT_TCTRL_CH_IE
            STR     R0,[R1,#0]

            POP     {R0-R3,PC}
            ENDP


;****************************************************************
; PIT_ISR 
;****************************************************************
PIT_ISR PROC
			PUSH    {R0-R2,LR}

            LDR     R0,=RunStopWatch ;if the runstopwatch isnt 0 then count++
            LDRB    R1,[R0,#0]
            CMP     R1,#0
            BEQ     PIT_Clear

            LDR     R0,=Count
            LDR     R1,[R0,#0]
            ADDS    R1,R1,#1
            STR     R1,[R0,#0]

PIT_Clear
            LDR     R1,=PIT_TFLG0 ;clearing pit flag
            LDR     R0,=PIT_TFLG_TIF_MASK
            STR     R0,[R1,#0]

            POP     {R0-R2,PC}
            ENDP
Show_Intro_And_Wait PROC
            PUSH {R0-R1,LR}
            LDR R0,=MSG_INSTR
            MOVS R1,#0
            BL PutStringSB
            BL Print_CRLF
            LDR R0,=MSG_START
            MOVS R1,#0
            BL PutStringSB
            BL GetChar                  ; wait for any key
            BL Print_CRLF
            POP {R0-R1,PC}
            ENDP


Reset_Game_State PROC
        ;R4 = TotalScore, R5 = RoundNumber
        MOVS    R4,#0
        MOVS    R5,#1
        BX      LR
        ENDP

ComputeTimeLimit PROC
        PUSH    {R1-R3,LR}
        MOVS    R1,#TIME_BASE      
        SUBS    R1,R1,R0        ;11 - round
        MOVS    R2,#0              
        MOVS    R3,#TICKS_PER_SEC  ;100 ticks per second
CT_Outer
        CMP     R1,#0
        BEQ     CT_Done
        ADDS    R2,R2,R3           
        SUBS    R1,R1,#1
        B       CT_Outer
CT_Done
        MOVS    R0,R2
        POP     {R1-R3,PC}
        ENDP

UpdateScore PROC
        PUSH    {R1,LR}
        MOVS    R1,R5
        CMP     R1,#0
        BEQ     US_Done
US_Loop
        ADDS    R4,R4,R0
        SUBS    R1,R1,#1
        BNE     US_Loop
US_Done
        POP     {R1,PC}
        ENDP

;****************************************************************
; Init_LEDs
;****************************************************************
Init_LEDs PROC {}
        PUSH    {R0-R2,LR}
        LDR     R1,=PORTB_BASE
        LDR     R0,=PORT_PCR_SET_PTB_GPIO
        STR     R0,[R1,#PORTB_PCR8_OFFSET]
        STR     R0,[R1,#PORTB_PCR9_OFFSET]
        STR     R0,[R1,#PORTB_PCR10_OFFSET]
        LDR     R1,=GPIOB_PDDR
        LDR     R0,[R1,#0]
        LDR     R2,=LED_RGB_MASK
        ORRS    R0,R0,R2
        STR     R0,[R1,#0]
        BL      Set_LED_Off ;turning leds off
        POP     {R0-R2,PC}
        ENDP

;****************************************************************
; Set_LED
;****************************************************************
Set_LED PROC {}
        PUSH    {R1-R3}
        LDR     R1,=GPIOB_PDOR     ;Port Data Output
        LDR     R2,[R1,#0]
        LDR     R3,=LED_RGB_MASK
        ORRS    R2,R2,R3           ;all off 
        CMP     R0,#COLOR_RED
        BEQ     Set_R
        CMP     R0,#COLOR_GREEN
        BEQ     Set_G
        CMP     R0,#COLOR_BLUE
        BEQ     Set_B
        CMP     R0,#COLOR_WHITE
        BEQ     Set_W
        B       Set_Done           ;anything else is off
Set_R
        LDR     R3,=LED_R_MASK
        BICS    R2,R2,R3           ;red 
        B       Set_Done
Set_G
        LDR     R3,=LED_G_MASK
        BICS    R2,R2,R3           ; green 
        B       Set_Done
Set_B
        LDR     R3,=LED_B_MASK
        BICS    R2,R2,R3           ; blue 
        B       Set_Done
Set_W
        LDR     R3,=LED_RGB_MASK
        BICS    R2,R2,R3           ; white 
Set_Done
        STR     R2,[R1,#0]
        POP     {R1-R3}
        BX      LR
        ENDP

;****************************************************************
; Set_LED_Off
;****************************************************************
Set_LED_Off PROC {}
        PUSH    {R0-R2}
        LDR     R1,=GPIOB_PDOR
        LDR     R0,[R1,#0]
        LDR     R2,=LED_RGB_MASK
        ORRS    R0,R0,R2           ; all bits high
        STR     R0,[R1,#0]
        POP     {R0-R2}
        BX      LR
        ENDP

;****************************************************************
; QueueEmpty 
;****************************************************************
QueueEmpty PROC {}
        LDRB    R0,[R1,#NUM_ENQD]
        CMP     R0,#0
        BX      LR
        ENDP

;****************************************************************
; SeedRandom 
;****************************************************************
SeedRandom PROC {}
        PUSH    {R0-R1}
        LDR     R1,=Count          ; current stopwatch value
        LDR     R0,[R1,#0]
        LDR     R1,=RandomSeed
        STR     R0,[R1,#0]
        POP     {R0-R1}
        BX      LR
        ENDP

;****************************************************************
; GetRandom 
;****************************************************************
GetRandom PROC {}
        PUSH    {R1-R3,LR}
        ;Load seed
        LDR     R1,=RandomSeed
        LDR     R0,[R1,#0]
        ;xor shifting the randomseed with count in it
        MOVS    R2,R0
        LSLS    R2,R2,#7
        EORS    R0,R0,R2
        MOVS    R2,R0
        LSRS    R2,R2,#9
        EORS    R0,R0,R2
        MOVS    R2,#0x9E
        LSLS    R2,R2,#8           ;R2 = 0x9E00
        ADDS    R2,R2,#0x37        ;R2 = 0x9E37
        ADDS    R0,R0,R2
        STR     R0,[R1,#0]
        MOVS    R3,R0
        LSRS    R3,R3,#5
        EORS    R0,R0,R3
        MOVS    R1,#3
        ANDS    R0,R1              ; result is from 0-3
        POP     {R1-R3,PC}
        ENDP

;****************************************************************
; CheckAnswer 
;****************************************************************
CheckAnswer PROC {}
        PUSH    {R1,R7}
        ; to uppercase
        CMP     R0,#'a'
        BLT     CA_UpperDone
        CMP     R0,#'z'
        BGT     CA_UpperDone
        SUBS    R0,R0,#32         
CA_UpperDone
        MOVS    R1,#0xFF           ;invalid by default
        CMP     R0,#'R'
        BEQ     CA_R
        CMP     R0,#'G'
        BEQ     CA_G
        CMP     R0,#'B'
        BEQ     CA_B
        CMP     R0,#'W'
        BEQ     CA_W
        B       CA_Compare
CA_R
        MOVS    R1,#COLOR_RED
        B       CA_Compare
CA_G
        MOVS    R1,#COLOR_GREEN
        B       CA_Compare
CA_B
        MOVS    R1,#COLOR_BLUE
        B       CA_Compare
CA_W
        MOVS    R1,#COLOR_WHITE
CA_Compare
        CMP     R1,R7              ;sets Z if equal
        POP     {R1,R7}
        BX      LR
        ENDP

;****************************************************************
; PrintColorName 
;****************************************************************
PrintColorName PROC {}
        PUSH    {R0-R1,LR}
        CMP     R0,#COLOR_RED
        BEQ     PCN_R
        CMP     R0,#COLOR_GREEN
        BEQ     PCN_G
        CMP     R0,#COLOR_BLUE
        BEQ     PCN_B
        CMP     R0,#COLOR_WHITE
        BEQ     PCN_W
        B       PCN_Done
PCN_R
        LDR     R0,=COLOR_NAME_R
        B       PCN_Print
PCN_G
        LDR     R0,=COLOR_NAME_G
        B       PCN_Print
PCN_B
        LDR     R0,=COLOR_NAME_B
        B       PCN_Print
PCN_W
        LDR     R0,=COLOR_NAME_W
PCN_Print
        MOVS    R1,#0
        BL      PutStringSB
PCN_Done
        POP     {R0-R1,PC}
        ENDP

;****************************************************************
; Print_CRLF 
;****************************************************************
Print_CRLF PROC {}
        PUSH    {R0,LR}
        MOVS    R0,#CR
        BL      PutChar
        MOVS    R0,#LF
        BL      PutChar
        POP     {R0,PC}
        ENDP

;>>>>> end subroutine code <<<<<

;****************************************************************
;Vector Table Mapped to Address 0 at Reset
        AREA    RESET, DATA, READONLY
        EXPORT  __Vectors
        EXPORT  __Vectors_End
        EXPORT  __Vectors_Size
        IMPORT  __initial_sp
        IMPORT  Dummy_Handler
        IMPORT  HardFault_Handler

__Vectors ;ARM core vectors
        DCD     __initial_sp       ; 00: end of stack
        DCD     Reset_Handler      ; 01: reset vector
        DCD     Dummy_Handler      ; 02: NMI
        DCD     HardFault_Handler  ; 03: hard fault
        DCD     Dummy_Handler      ; 04
        DCD     Dummy_Handler      ; 05
        DCD     Dummy_Handler      ; 06
        DCD     Dummy_Handler      ; 07
        DCD     Dummy_Handler      ; 08
        DCD     Dummy_Handler      ; 09
        DCD     Dummy_Handler      ; 10
        DCD     Dummy_Handler      ; 11: SVCall
        DCD     Dummy_Handler      ; 12
        DCD     Dummy_Handler      ; 13
        DCD     Dummy_Handler      ; 14: PendSV
        DCD     Dummy_Handler      ; 15: SysTick
        DCD     Dummy_Handler      ; 16: DMA0
        DCD     Dummy_Handler      ; 17: DMA1
        DCD     Dummy_Handler      ; 18: DMA2
        DCD     Dummy_Handler      ; 19: DMA3
        DCD     Dummy_Handler      ; 20
        DCD     Dummy_Handler      ; 21: FTFA
        DCD     Dummy_Handler      ; 22: LVD
        DCD     Dummy_Handler      ; 23: LLWU
        DCD     Dummy_Handler      ; 24: I2C0
        DCD     Dummy_Handler      ; 25
        DCD     Dummy_Handler      ; 26: SPI0
        DCD     Dummy_Handler      ; 27
        DCD     UART0_ISR          ; 28: UART0
        DCD     Dummy_Handler      ; 29
        DCD     Dummy_Handler      ; 30
        DCD     Dummy_Handler      ; 31: ADC0
        DCD     Dummy_Handler      ; 32: CMP0
        DCD     Dummy_Handler      ; 33: TPM0
        DCD     Dummy_Handler      ; 34: TPM1
        DCD     Dummy_Handler      ; 35
        DCD     Dummy_Handler      ; 36: RTC alarm
        DCD     Dummy_Handler      ; 37: RTC seconds
        DCD     PIT_ISR            ; 38: PIT
        DCD     Dummy_Handler      ; 39
        DCD     Dummy_Handler      ; 40
        DCD     Dummy_Handler      ; 41: DAC0
        DCD     Dummy_Handler      ; 42: TSI0
        DCD     Dummy_Handler      ; 43: MCG
        DCD     Dummy_Handler      ; 44: LPTMR0
        DCD     Dummy_Handler      ; 45
        DCD     Dummy_Handler      ; 46: PORTA
        DCD     Dummy_Handler      ; 47: PORTB
__Vectors_End
__Vectors_Size EQU __Vectors_End - __Vectors
        ALIGN

;****************************************************************
; Constants
;****************************************************************
        AREA    MyConst,DATA,READONLY
MSG_INSTR   DCB     "This is the Assembly and Embedded Programming LED game,",CR,LF
            DCB     "A LED will light up on the board",CR,LF
            DCB     "Type the first letter of the color pls: r,g,b,w (red green blue white)",CR,LF
            DCB     "There are 10 rounds and they get faster each time",CR,LF
            DCB     "Retries allowed during the timeframe",CR,LF,0
MSG_START   DCB     "Press a key to start!!!",0
MSG_ROUND   DCB     "Round ",0
MSG_PROMPT  DCB     ">",0
MSG_CORRECT DCB     "Correct! the color was ",0
MSG_WRONG   DCB     "Incorrect!",0
MSG_TIMEOUT DCB     "Out of time! D;, the color was ",0
MSG_SCORE   DCB     "Final Score: ",0
COLOR_NAME_R DCB    "red",0
COLOR_NAME_G DCB    "green",0
COLOR_NAME_B DCB    "blue",0
COLOR_NAME_W DCB    "white",0
        ALIGN

;****************************************************************
; Variables
        AREA    MyData,DATA,READWRITE
Buffer      SPACE   MAX_STRING
RxQBuffer   SPACE   RX_Q_BUF_SZ
        ALIGN
RxQRecord   SPACE   Q_REC_SZ
TxQBuffer   SPACE   TX_Q_BUF_SZ
        ALIGN
TxQRecord   SPACE   Q_REC_SZ
RunStopWatch SPACE  1
        ALIGN
Count       SPACE   4
TotalScore  SPACE   4
RandomSeed  SPACE   4
        ALIGN

Heap_Size   EQU     0x00000000
        AREA    HEAP, NOINIT, READWRITE, ALIGN=3
__heap_base
Heap_Mem    SPACE   Heap_Size
__heap_limit EQU    Heap_Mem + Heap_Size
        ALIGN
        END