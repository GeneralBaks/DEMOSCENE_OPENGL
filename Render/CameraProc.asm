struct Camera
    position   Vec
    front      Vec
    right      Vec
    up         Vec

    yaw        dd ?
    pitch      dd ?

    moveSpeed  dd ?
    mouseSens  dd ?
ends


proc Camera.Init uses ebx esi,\
    cam, posVec

    mov esi, [cam]
    mov ebx, [posVec]

    movaps xmm0, dqword[ebx]
    movaps dqword[esi + Camera.position], xmm0
    mov dword [esi + Camera.position + 12], 0.0

    mov dword [esi + Camera.yaw],   -90.0
    mov dword [esi + Camera.pitch],  0.0

    mov dword [esi + Camera.moveSpeed], 3.5
    mov dword [esi + Camera.mouseSens], 0.2

    stdcall Camera.UpdateVectors, esi
    ret
endp


proc Camera.UpdateVectors,\
    cam
    sub  esp, 32 + 15
    and  esp, 0FFFFFFF0h
    push ebx esi edi
    LOCAL_FRONT equ esp + 0  + 12
    LOCAL_UP    equ esp + 16 + 12
    
    mov esi, [cam]
    
    ; front.x = cos(yaw) * cos(pitch)
    stdcall Angle.ToRadian, [esi + Camera.pitch]
    mov ebx,eax
    stdcall Angle.Cos, eax
    push eax
    
    stdcall Angle.ToRadian, [esi + Camera.yaw]
    mov edi,eax
    stdcall Angle.Cos, eax
    
    movd xmm0, eax
    pop eax
    movd xmm1, eax
    mulss xmm0, xmm1
    movss [LOCAL_FRONT + Vec.x], xmm0
    
    ; front.y = sin(pitch)
    stdcall Angle.Sin, ebx
    mov [LOCAL_FRONT + Vec.y], eax
    
    ; front.z = sin(yaw) * cos(pitch)
 
    stdcall Angle.Sin, edi
    push eax
    stdcall Angle.Cos, ebx
    movd xmm0, eax
    pop eax
    movd xmm1,eax
    mulss xmm0, xmm1
    movss [LOCAL_FRONT + Vec.z], xmm0
    
    mov dword [LOCAL_FRONT + Vec.w], 0.0
    
    lea eax, [LOCAL_FRONT]
    stdcall Vec.Normalize, eax
    movaps xmm0, dqword[LOCAL_FRONT]
    movaps dqword[esi + Camera.front], xmm0
    
    ; right = normalize(cross(front, worldUp))
    lea ebx, [esi + Camera.right]
    lea ecx, [esi + Camera.front]
    mov edx, VEC_UP
    stdcall Vec.Mul, ebx, ecx, edx
    stdcall Vec.Normalize, ebx
    
    ; up = normalize(cross(right, front))
    lea ebx, [esi + Camera.up]
    lea ecx, [esi + Camera.right]
    lea edx, [esi + Camera.front]
    stdcall Vec.Mul, ebx, ecx, edx
    stdcall Vec.Normalize, ebx
    
    pop edi esi ebx
    ret
endp


proc Camera.ProcessMouse uses esi,\
    cam, xOffset, yOffset

    locals
        MIN dd -89.0
        MAX dd 89.0
    endl

    mov esi, [cam]

    ; yaw += xOffset * sens
    movss xmm0, [xOffset]
    mulss xmm0, [esi + Camera.mouseSens]
    addss xmm0, [esi + Camera.yaw]
    movss [esi + Camera.yaw], xmm0

    ; pitch += yOffset * sens
    movss xmm0, [yOffset]
    mulss xmm0, [esi + Camera.mouseSens]
    addss xmm0, [esi + Camera.pitch]
    movss [esi + Camera.pitch], xmm0

    movss xmm0, [esi + Camera.pitch]
    movss xmm1, [MAX]
    minss xmm0, xmm1
    movss xmm1, [MIN]
    maxss xmm0, xmm1
    movss [esi + Camera.pitch], xmm0

    stdcall Camera.UpdateVectors, esi
    ret
endp


proc Camera.MoveForward uses esi,\
    cam, distance

    mov esi, [cam]

    ; position += front * distance
    movss xmm2, [distance]

    movss xmm0, [esi + Camera.front + 0]
    mulss xmm0, xmm2
    addss xmm0, [esi + Camera.position + 0]
    movss [esi + Camera.position + 0], xmm0

    movss xmm0, [esi + Camera.front + 4]
    mulss xmm0, xmm2
    addss xmm0, [esi + Camera.position + 4]
    movss [esi + Camera.position + 4], xmm0

    movss xmm0, [esi + Camera.front + 8]
    mulss xmm0, xmm2
    addss xmm0, [esi + Camera.position + 8]
    movss [esi + Camera.position + 8], xmm0

    ret
endp


proc Camera.MoveRight uses esi,\
    cam, distance

    mov esi, [cam]

    movss xmm2, [distance]

    movss xmm0, [esi + Camera.right + 0]
    mulss xmm0, xmm2
    addss xmm0, [esi + Camera.position + 0]
    movss [esi + Camera.position + 0], xmm0

    movss xmm0, [esi + Camera.right + 4]
    mulss xmm0, xmm2
    addss xmm0, [esi + Camera.position + 4]
    movss [esi + Camera.position + 4], xmm0

    movss xmm0, [esi + Camera.right + 8]
    mulss xmm0, xmm2
    addss xmm0, [esi + Camera.position + 8]
    movss [esi + Camera.position + 8], xmm0

    ret
endp


proc Camera.MoveUp uses esi,\
    cam, distance

    mov esi, [cam]

    movss xmm2, [distance]

    movss xmm0, [esi + Camera.up + 0]
    mulss xmm0, xmm2
    addss xmm0, [esi + Camera.position + 0]
    movss [esi + Camera.position + 0], xmm0

    movss xmm0, [esi + Camera.up + 4]
    mulss xmm0, xmm2
    addss xmm0, [esi + Camera.position + 4]
    movss [esi + Camera.position + 4], xmm0

    movss xmm0, [esi + Camera.up + 8]
    mulss xmm0, xmm2
    addss xmm0, [esi + Camera.position + 8]
    movss [esi + Camera.position + 8], xmm0

    ret
endp


proc Camera.GetViewMatrix,\
    cam, out_matrix

    sub esp, 16
    and esp, 0FFFFFFF0h
    push esi edi

    LOCAL_CENTER equ esp + 0 + 8

    mov esi, [cam]
    mov edi, [out_matrix]

    ; center = position + front
    movaps xmm0, dqword[esi + Camera.position]
    movaps xmm1, dqword[esi + Camera.front]
    addps xmm0, xmm1
    movaps [LOCAL_CENTER], xmm0

    lea eax, [esi + Camera.position]
    lea ecx, [LOCAL_CENTER]
    lea edx, [esi + Camera.up]
    stdcall Mat4.MakeViewMtrx, edi, eax, ecx, edx

    pop edi esi
    ret
endp
