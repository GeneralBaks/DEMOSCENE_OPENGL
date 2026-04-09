proc Vec.Add,\
    res, v1, v2
    
    mov eax,[res]
    mov edx,[v1]
    mov ecx,[v2]
    
    movaps xmm0,dqword[edx]
    addps xmm0,dqword[ecx]
    movaps dqword[eax],xmm0
    
    ret
endp

proc Vec.Sub,\
    res, v1, v2
    
    mov eax,[res]
    mov edx,[v1]
    mov ecx,[v2]
    
    movaps xmm0,dqword[edx]
    subps xmm0,dqword[ecx]
    movaps dqword[eax],xmm0
    
    ret
endp

proc Vec.Copy,\
    copy, v
    
    mov edx,[v]
    mov eax,[copy]
    
    movaps xmm0,dqword[edx]
    movaps dqword[eax],xmm0
    
    ret
endp

; Требование: vec.w = 0
proc Vec.Mul,\
    res, v1, v2
    
    mov eax,[res]
    mov edx,[v1]
    mov ecx,[v2]
    
    movaps xmm0,dqword[edx]
    movaps xmm1,dqword[ecx]
    movaps xmm2,xmm0
    movaps xmm3,xmm1

    shufps xmm0,xmm0,00001001b ; xmm1 = [ay az ax 0]
    shufps xmm1,xmm1,00010010b ; xmm1 = [bz bx by 0]
    shufps xmm2,xmm2,00010010b ; xmm2 = [az ax ay 0]
    shufps xmm3,xmm3,00001001b ; xmm3 = [by bz bx 0]
    
    mulps xmm0,xmm1 ; xmm0 = [ay*bz az*bx ax*by 0]
    mulps xmm2,xmm3 ; xmm2 = [az*by ax*bz ay*bx 0]
    
    subps xmm0,xmm2
    
    movaps dqword[eax],xmm0
    
    ret
endp
; Требование: vec.w = 0
proc Vec.Dot,\
    v1, v2
    
    mov eax,[v1]
    mov edx,[v2]
    
    movaps xmm0,dqword[eax] 
    movaps xmm1,dqword[edx]
    
    mulps xmm0,xmm1 ; xmm0 = [ax*bx ay*by az*bz 0]
    
    movaps xmm1,xmm0 
    shufps xmm1,xmm1,10110001b ; xmm0 = [ay*by ax*bx 0 az*bz]
    addps xmm0,xmm1 ; xmm0 = [ax*bx+ay*by ax*bx+ay*by az*bz az*bz]
    
    movaps xmm1,xmm0 
    shufps xmm1,xmm1,00011011b
    addps xmm0,xmm1 ; xmm = [Total, Total, Total, Total]
    
    movd eax,xmm0
    
    ret
endp

proc Vec.Len,\
    v
    
    mov eax,[v]

    movaps xmm0,dqword[eax]
    dpps xmm0,[eax],11110001b

    sqrtss xmm1,xmm0
    
    movd eax,xmm1
    
    ret
endp
; осторожно с edx т.к. он не сохраняется 
proc Vec.Normalize,\
    v
    
    mov edx,[v]
    stdcall Vec.Len, edx

    movaps xmm0,dqword[edx]
    movd xmm1,eax
    shufps xmm1,xmm1,0h
    divps xmm0,xmm1
    
    movaps dqword[edx],xmm0
    
    ret
endp
