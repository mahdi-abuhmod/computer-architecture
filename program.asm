00: ADDI R1, R0, 5           
01: ADDI R2, R0, 10          
02: ADD R3, R1, R2           
03: SUB R4, R2, R1           
04: AND R5, R1, R2           
05: OR R6, R1, R2            
06: XOR R7, R1, R2           
07: NOR R8, R1, R2           
08: ADDI R9, R0, 1           
09: SLL R10, R1, R9          
10: SRL R11, R2, R9          
11: ADDI R12, R0, 99         
12: CLR R12                  
13: SW R12, 3(R0)            
14: ADDI R0, R0, 123         
15: ADDI R13, R0, -5         
16: ANDI R15, R13, 262140     
17: ORI R15, R15, 3          
18: SW R15, 2(R0)           
19: SW R3, 0(R0)            
20: LW R13, 0(R0)           
21: ADD R12, R13, R13       
22: SWAP R1, 1(R0)          
23: ADD R2, R1, R3          
24: BEQ R13, R3, 3          
25: ADDI R4, R0, 99        
26: ADDI R5, R0, 77        
27: BNE R13, R4, 3         
28: ADDI R5, R0, 55         
29: ADDI R6, R0, 88         
30: J 3                     
31: ADDI R6, R0, 99         
32: ADDI R7, R0, 99         
33: JAL 5                   
34: ADDI R10, R10, 1        
35: J 5                     
36: ADDI R4, R0, 123        
37: CLR R0                   
38: ADDI R15, R0, 222       
39: JR R14                    // Return to PC 34                                         machine=24380000
