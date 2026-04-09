proc Quat.LenAxis uses ebx,\
    q
    
    mov ebx,[q]

    movaps xmm0,dqword[ebx]
    dpps xmm0,[ebx],01110001b

    sqrtss xmm1,xmm0
    
    movd eax,xmm1
    
    ret
endp

proc Quat.NormalizeAxis uses ebx,\
    q
    
    mov ebx,[q]
    stdcall Quat.LenAxis, ebx
    push dword[ebx + Quat.w]

    movaps xmm0,dqword[ebx]
    movd xmm1,eax
    shufps xmm1,xmm1,0h
    divps xmm0,xmm1
    
    mov ebx,[q]
    movaps dqword[ebx],xmm0
    pop dword[ebx + Quat.w]
    
    ret
endp

proc Quat.Prepare uses ebx,\
    q
    
    mov ebx,[q]
    
    stdcall Quat.NormalizeAxis, ebx

    stdcall Angle.ToRadian, [ebx + Quat.w]
    stdcall Angle.Div, eax,2.0
    push eax
    
    stdcall Angle.Sin, eax
    movd xmm0,eax
    shufps xmm0,xmm0,0h
    movaps xmm1,[ebx]
    mulps xmm1,xmm0
    movaps [ebx],xmm1
    pop eax
    stdcall Angle.Cos, eax
    mov [ebx + Quat.w],eax
    stdcall Vec.Normalize, ebx
    
    ret
endp

proc Quat.ToMat4 uses ebx esi,\
    mtrxRes, q
    locals
        xx dd 0.0
        xy dd 0.0
        xz dd 0.0
        wx dd 0.0
        
        wy dd 0.0
        yy dd 0.0
        
        yz dd 0.0
        zz dd 0.0
        wz dd 0.0
    endl

    mov esi,[mtrxRes]
    mov ebx,[q]
    
    ; xx = x*x ; xy = x*y ; xz = x*z ; wx = w*x
    movaps xmm0,[ebx]
    movss xmm1,dword[ebx + Quat.x]
    shufps xmm1,xmm1,0h
    mulps xmm0,xmm1
    movups dqword[xx],xmm0
    ; zz = z*z ; yz = y*z ; wz = w*z
    movaps xmm0,[ebx]
    movss xmm1,dword[ebx + Quat.z]
    shufps xmm1,xmm1,0h
    mulps xmm0,xmm1
    movups dqword[yy],xmm0

    ; yy = y*y 
    movss xmm0,dword[ebx + Quat.y]
    movss xmm1,xmm0
    mulss xmm1,xmm0
    movss [yy],xmm1

    ; wy = w*y
    movss xmm1,dword[ebx + Quat.w]
    mulss xmm1,xmm0
    movss [wy],xmm1

    ; --- Собираем матрицу ---
    mov eax,1.0
    mov edx,2.0
    movd xmm1,eax
    movd xmm2,edx
    
    ; m00 = 1 - 2*(yy + zz)
    movss xmm0,dword[yy]
    addss xmm0,dword[zz]
    mulss xmm0,xmm2
    movss xmm3,xmm1
    subss xmm3,xmm0
    movss dword[esi + Mat4.m00],xmm3

    ; m10 = 2*(xy - wz)
    movss xmm0,dword[xy]
    subss xmm0,dword[wz]
    mulss xmm0,xmm2
    movss dword[esi + Mat4.m10],xmm0

    ; m20 = 2*(xz + wy)
    movss xmm0,dword[xz]
    addss xmm0,dword[wy]
    mulss xmm0,xmm2
    movss dword[esi + Mat4.m20],xmm0

    ; m01 = 2*(xy + wz)
    movss xmm0,dword[xy]
    addss xmm0,dword[wz]
    mulss xmm0,xmm2
    movss dword[esi + Mat4.m01],xmm0

    ; m11 = 1 - 2*(xx + zz)
    movss xmm0,dword[xx]
    addss xmm0,dword[zz]
    mulss xmm0,xmm2
    movss xmm3,xmm1
    subss xmm3,xmm0
    movss dword[esi + Mat4.m11],xmm3

    ; m21 = 2*(yz - wx)
    movss xmm0,dword[yz]
    subss xmm0,dword[wx]
    mulss xmm0,xmm2
    movss dword[esi + Mat4.m21],xmm0

    ; m02 = 2*(xz - wy)
    movss xmm0,dword[xz]
    subss xmm0,dword[wy]
    mulss xmm0,xmm2
    movss dword[esi + Mat4.m02],xmm0

    ; m12 = 2*(yz + wx)
    movss xmm0,dword[yz]
    addss xmm0,dword[wx]
    mulss xmm0,xmm2
    movss dword[esi + Mat4.m12],xmm0

    ; m22 = 1 - 2*(xx + yy)
    movss xmm0,dword[xx]
    addss xmm0,dword[yy]
    mulss xmm0,xmm2
    movss xmm3,xmm1
    subss xmm3,xmm0
    movss dword[esi + Mat4.m22],xmm3

    ; последний ряд/столбец
    movss dword[esi + Mat4.m33],xmm1
    mov eax,0
    mov dword[esi + Mat4.m03],eax
    mov dword[esi + Mat4.m13],eax
    mov dword[esi + Mat4.m23],eax
    mov dword[esi + Mat4.m30],eax
    mov dword[esi + Mat4.m31],eax
    mov dword[esi + Mat4.m32],eax
    
    ret
endp
