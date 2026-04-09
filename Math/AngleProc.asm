proc Angle.ToRadian,\
    angle
    locals
        half dd 180.0
        pi dd 3.14
        res dd ? 
    endl
    
    fld dword[angle]
    fld dword[pi]
    fld dword[half]
    
    fdivp
    fmulp
    
    fstp dword[res]
    mov eax,dword[res]
    
    ret
endp

proc Angle.Cos,\
    angle
    locals
        res dd ?
    endl
    
    fld dword[angle]
    fcos
    fstp dword[res]
    mov eax,[res]
    
    ret
endp

proc Angle.Div,\
    angle, val
    locals  
        res dd ?
    endl
    
    fld dword[angle]
    fld dword[val]
    fdivp    
    fstp dword[res]
    mov eax,[res]

    ret
endp

proc Angle.Sin,\
    angle
    locals
        res dd ?
    endl

    fld dword[angle]
    fsin
    fstp dword[res]
    mov eax,[res]

    ret
endp

proc Angle.HalfCos,\
    angle
    locals
        res dd ?
        two dd 2.0
    endl
    
    fld dword[angle]
    fld dword[two]
    fdivp
    fcos
    fstp dword[res]
    mov eax,[res]
    
    ret
endp

proc Angle.HalfSin,\
    angle
    locals
        res dd ?
        two dd 2.0
    endl
    
    fld dword[angle]
    fld dword[two]
    fdivp
    fsin
    fstp dword[res]
    mov eax,[res]

    ret
endp
