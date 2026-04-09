M_SET=0
M_ADDITION=1
M_SUBSTRACTION=2

;w должен быть 0.0
proc Mat4.Translate uses ebx,\
    mtrx, x, y, z, w, operation
    
    mov ebx,[mtrx]
    movups xmm1,[x]
    
    _if dword[operation] == M_ADDITION
        addps xmm1, [ebx + Mat4.m30]
    _elseif dword[operation] == M_SUBSTRACTION
        subps xmm1, [ebx + Mat4.m30]
    _end
    movaps [ebx + Mat4.m30],xmm1

    ret
endp

proc Mat4.TranslateMovaps uses ebx esi,\
    mtrx, v
    
    mov ebx,[v]
    mov esi,[mtrx]
    movaps xmm1,dqword[ebx]
    movaps dqword[esi + Mat4.m30],xmm1
    mov dword[esi + Mat4.m33],1.0
    
    ret
endp

proc Mat4.TranslateAdd uses ebx,\
    mtrx, x, y, z, w
    
    mov ebx,[mtrx]
    movups xmm1,dqword[x]
    addps xmm1,dqword[ebx + Mat4.m30]
    movaps dqword[ebx + Mat4.m30],xmm1

    ret
endp

proc Mat4.TranslateMov uses ebx,\
    mtrx, x, y, z, w
    
    mov ebx,[mtrx]
    movups xmm1,dqword[x]
    movaps dqword[ebx + Mat4.m30],xmm1

    ret
endp


proc Mat4.TranslateSub uses ebx,\
    mtrx, x, y, z, w
    
    mov ebx,[mtrx]
    movaps xmm0,dqword[ebx + Mat4.m30]
    movups xmm1,dqword[x]
    subps xmm0,xmm1
    movaps dqword[ebx + Mat4.m30],xmm0

    ret
endp

; Матрица масштабирования (Scale) 
; [ x  0  0  0 ]
; [ 0  y  0  0 ]
; [ 0  0  z  0 ]
; [ 0  0  0  1 ]
proc Mat4.Scale uses ebx,\
    mtrx, x, y, z, operation
    
    mov ebx,[mtrx]
    movss xmm0,dword[x]
    movss xmm1,dword[y]
    movss xmm2,dword[z]
    
    _if dword[operation] == M_ADDITION
        addss dword[ebx + Mat4.m00],xmm0
        addss dword[ebx + Mat4.m11],xmm1
        addss dword[ebx + Mat4.m22],xmm2
    _elseif dword[operation] == M_SUBSTRACTION
        subss dword[ebx + Mat4.m00],xmm0
        subss dword[ebx + Mat4.m11],xmm1
        subss dword[ebx + Mat4.m22],xmm2
    _else
        movss dword[ebx + Mat4.m00],xmm0
        movss dword[ebx + Mat4.m11],xmm1
        movss dword[ebx + Mat4.m22],xmm2
    _end
    
    ret
endp

proc Mat4.ScaleMov uses ebx,\
    mtrx, x, y, z
    
    mov ebx,[mtrx]
    
    movss xmm0,dword[x]
    movss xmm1,dword[y]
    movss xmm2,dword[z]
    
    movss dword[ebx + Mat4.m00],xmm0
    movss dword[ebx + Mat4.m11],xmm1
    movss dword[ebx + Mat4.m22],xmm2
    
    ret
endp

proc Mat4.ScaleAdd uses ebx,\
    mtrx, x, y, z
    
    mov ebx,[mtrx]

    movss xmm0,dword[ebx + Mat4.m00]
    movss xmm1,dword[ebx + Mat4.m11]
    movss xmm2,dword[ebx + Mat4.m22]
    
    addss xmm0,dword[x]
    addss xmm1,dword[y]
    addss xmm2,dword[z]
    
    movss dword[ebx + Mat4.m00],xmm0
    movss dword[ebx + Mat4.m11],xmm1
    movss dword[ebx + Mat4.m22],xmm2

    ret
endp

proc Mat4.ScaleSub uses ebx,\
    mtrx, x, y, z
    
    mov ebx,[mtrx]
    
    movss xmm0,dword[ebx + Mat4.m00]
    movss xmm1,dword[ebx + Mat4.m11]
    movss xmm2,dword[ebx + Mat4.m22]
    
    subss xmm0,dword[x]
    subss xmm1,dword[y]
    subss xmm2,dword[z]
    
    movss dword[ebx + Mat4.m00],xmm0
    movss dword[ebx + Mat4.m11],xmm1
    movss dword[ebx + Mat4.m22],xmm2
    
    ret
endp

; Res := A * B 
proc Mat4.Mul uses ebx edi esi,\
    res,a,b 
    
    mov ebx,[a]
    mov edi,[b]
    mov esi,[res]

    movaps xmm4,dqword[ebx + Mat4.m00]
    movaps xmm5,dqword[ebx + Mat4.m10]
    movaps xmm6,dqword[ebx + Mat4.m20]
    movaps xmm7,dqword[ebx + Mat4.m30]

    movss xmm0,[edi + Mat4.m00]
    shufps xmm0,xmm0,00h
    mulps xmm0,xmm4

    movss xmm1,[edi + Mat4.m01]
    shufps xmm1,xmm1,00h
    mulps xmm1,xmm5
    addps xmm0,xmm1

    movss xmm1,[edi + Mat4.m02]
    shufps xmm1,xmm1,00h
    mulps xmm1,xmm6
    addps xmm0,xmm1

    movss xmm1,[edi + Mat4.m03]
    shufps xmm1,xmm1,00h
    mulps xmm1,xmm7
    addps xmm0,xmm1

    movaps dqword[esi + Mat4.m00],xmm0

    movss xmm0,[edi + Mat4.m10]
    shufps xmm0,xmm0,00h
    mulps xmm0,xmm4

    movss xmm1,[edi + Mat4.m11]
    shufps xmm1,xmm1,00h
    mulps xmm1,xmm5
    addps xmm0,xmm1

    movss xmm1,[edi + Mat4.m12]
    shufps xmm1,xmm1,00h
    mulps xmm1,xmm6
    addps xmm0,xmm1

    movss xmm1,[edi + Mat4.m13]
    shufps xmm1,xmm1,00h
    mulps xmm1,xmm7
    addps xmm0,xmm1

    movaps dqword[esi + Mat4.m10],xmm0

    movss xmm0,[edi + Mat4.m20]
    shufps xmm0,xmm0,00h
    mulps xmm0,xmm4

    movss xmm1,[edi + Mat4.m21]
    shufps xmm1,xmm1,00h
    mulps xmm1,xmm5
    addps xmm0,xmm1

    movss xmm1,[edi + Mat4.m22]
    shufps xmm1,xmm1,00h
    mulps xmm1,xmm6
    addps xmm0,xmm1

    movss xmm1,[edi + Mat4.m23]
    shufps xmm1,xmm1,00h
    mulps xmm1,xmm7
    addps xmm0,xmm1

    movaps dqword[esi + Mat4.m20],xmm0

    movss xmm0,[edi + Mat4.m30]
    shufps xmm0,xmm0,00h
    mulps xmm0,xmm4

    movss xmm1,[edi + Mat4.m31]
    shufps xmm1,xmm1,00h
    mulps xmm1,xmm5
    addps xmm0,xmm1

    movss xmm1,[edi + Mat4.m32]
    shufps xmm1,xmm1,00h
    mulps xmm1,xmm6
    addps xmm0,xmm1

    movss xmm1,[edi + Mat4.m33]
    shufps xmm1,xmm1,00h
    mulps xmm1,xmm7
    addps xmm0,xmm1

    movaps dqword[esi + Mat4.m30],xmm0

    ret
endp

proc Mat4.Copy uses ebx esi,\
    copy, mtrx
    
    mov ebx,[mtrx]
    mov esi,[copy]
    
    movaps xmm0,dqword[ebx + Mat4.m00]
    movaps xmm1,dqword[ebx + Mat4.m10]
    movaps xmm2,dqword[ebx + Mat4.m20]
    movaps xmm3,dqword[ebx + Mat4.m30]
    
    movaps dqword[esi + Mat4.m00],xmm0
    movaps dqword[esi + Mat4.m10],xmm1
    movaps dqword[esi + Mat4.m20],xmm2
    movaps dqword[esi + Mat4.m30],xmm3
    
    ret
endp

;[  right.x     right.y     right.z  0.0 ]
;[  up.x        up.y        up.z       0.0 ]
;[ -forward.x  -forward.y  -forward.z  0.0 ]
;[ -dot(R,pos) -dot(U,pos)  dot(F,pos)   1 ]

; [ebp + 8] = mtrxRes
; [ebp + 12] = cameraPos
; [ebp + 16] = cameraTarget
; [ebp + 20] = vecUp
proc Mat4.MakeViewMtrx,\
    mtrxRes, cameraPos, cameraTarget, vecUp
    sub esp,48
    and esp,0FFFFFFF0h ; выравнивание стека по 16 байт
    push ebx esi edi
    LOCAL_CMR_DIR equ esp + 0 + 12    
    LOCAL_CMR_RIGHT equ esp + 16 + 12
    LOCAL_CMR_UP equ esp + 32 + 12

    lea ebx,[LOCAL_CMR_DIR]
    lea esi,[LOCAL_CMR_RIGHT]
    lea edi,[LOCAL_CMR_UP]
    
    mov ecx,[cameraPos]
    mov edx,[cameraTarget]
    ; cameraDirection(forward) = cameraTarget - cameraPos
    stdcall Vec.Sub, ebx,edx,ecx
    stdcall Vec.Normalize, ebx
    
    mov edx,[vecUp]
    ; LOCAL_CMR_RIGHT = LOCAL_CMR_DIR * vecUp
    stdcall Vec.Mul, esi,ebx, edx ;  
    stdcall Vec.Normalize, esi
    ; LOCAL_CMR_UP = LOCAL_CMR_RIGHT * LOCAL_CMR_DIR 
    stdcall Vec.Mul, edi,esi,ebx
    stdcall Vec.Normalize, edi
    
    mov edi,[mtrxRes]
    
    movaps xmm0,dqword[LOCAL_CMR_RIGHT]
    movaps dqword[edi + Mat4.m00],xmm0
    
    movaps xmm0,dqword[LOCAL_CMR_UP]
    movaps dqword[edi + Mat4.m10],xmm0
    
    movaps xmm0,dqword[LOCAL_CMR_DIR]
    xorps xmm0,dqword[SIGN_MASK_4F]
    movaps dqword[edi + Mat4.m20],xmm0    
    
    mov esi,[cameraPos]
    lea eax,[LOCAL_CMR_RIGHT]
    
    stdcall Vec.Dot, eax,esi
    xor eax,[MASK_SIGN_1F]
    mov [edi + Mat4.m30],eax
    
    lea eax,[LOCAL_CMR_UP]
    
    stdcall Vec.Dot, eax,esi
    xor eax,[MASK_SIGN_1F]
    mov [edi + Mat4.m31],eax
    
    stdcall Vec.Dot, ebx, esi
    xor eax, [MASK_SIGN_1F]    
    mov [edi + Mat4.m32], eax
    
    mov eax,0.0
    mov [edi + Mat4.m03],eax
    mov [edi + Mat4.m13],eax
    mov [edi + Mat4.m23],eax
    mov [edi + Mat4.m33],1.0
    
    pop edi esi ebx
    ret
endp
    
proc Mat4.MakeModelMtrx uses ebx esi edi,\
    res, t, r, s
    
    mov ebx,[res]
    mov esi,[s]
    mov edi,[r]
    mov edx,[t]
    ; ModelMtrx = Translate * Rotate * Scale
    _if edx
        stdcall Mat4.Copy, ebx,edx
    _else
        stdcall Mat4.Copy, ebx,IDENTITY_MTRX
    _end
    _if edi
        stdcall Mat4.Mul, ebx,ebx,edi
    _end
    _if esi
        stdcall Mat4.Mul, ebx,ebx,esi   
    _end
    
    ret
endp

proc Mat4.MakeMVPMtrx uses ebx esi edi,\
    res, mtrxModel, mtrxView, mtrxProjection
    
    mov edi,[res]
    mov ebx,[mtrxModel]
    mov esi,[mtrxView]
    mov edx,[mtrxProjection]
    ;res = Model * View * Projection
    _if edx
        stdcall Mat4.Copy, edi,edx
    _else
        stdcall Mat4.Copy, edi,IDENTITY_MTRX
    _end
    stdcall Mat4.Mul, edi,edi,esi
    stdcall Mat4.Mul, edi,edi,ebx
    ret
endp
; f/aspect 0 0 0
; 0 f 0 0
; 0	0 (far+near)/(near-far) (2farnear)/(near-far)
; 0 0 -1 0
proc Mat4.MakeProjectionMtrx uses ebx esi edi,\
    res, fov, aspect, zNear, zFar
    locals
        tanHalf dd ?
        f dd ?
        angle dd ?
    endl
    
    mov edi,[res]
    xorps xmm0,xmm0
    movaps dqword[edi + Mat4.m00],xmm0
    movaps dqword[edi + Mat4.m10],xmm0
    movaps dqword[edi + Mat4.m20],xmm0
    movaps dqword[edi + Mat4.m30],xmm0
    
    ; f = 1 / tan(fov / 2)
    stdcall Angle.ToRadian, [fov]
    mov [angle],eax
    
    fld dword[angle]
    fld1
    fadd st0,st0
    fdivp
    fptan
    fstp st0
    fld1
    fdivrp
    fstp [f]
    
    ; m00 = f / aspect
    fld [f]
    fld dword[aspect]
    fdivp
    fstp dword[edi + Mat4.m00]
    
    mov eax,[f]
    mov [edi + Mat4.m11],eax
    ; m22 = (zFar + zNear) / (zNear - zFar)
    fld dword[zFar]
    fadd dword[zNear]
    fld dword[zNear]
    fsub dword[zFar]
    fdivp 
    fstp dword[edi + Mat4.m22]
    
    mov dword[edi + Mat4.m23],-1.0
    ; m23 = (2 * zFar * zNear) / (zNear - zFar)
    fld1
    fadd st0,st0
    fmul dword[zFar]
    fmul dword[zNear]
    fld dword[zNear]
    fsub dword[zFar]
    fdivp
    fstp dword[edi + Mat4.m32]
    
    ret
endp


