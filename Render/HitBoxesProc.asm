struct Ray
    originX dd ?
    originY dd ?
    originZ dd ?
    _pad1   dd ?
    dirX    dd ?
    dirY    dd ?
    dirZ    dd ?
    _pad2   dd ?
ends

struct AABB
    minX dd ?
    minY dd ?
    minZ dd ?
    _pad1 dd ?
    maxX dd ?
    maxY dd ?
    maxZ dd ?
    _pad2 dd ?
ends

; Ray = Origin + t * Direction
; Origin = Camera.position
; Direction = Camera.front (normalized)
proc Ray.FromCamera, cam
    mov esi, [cam]
    
    ; Origin = Camera.position
    movss xmm0, [esi + Camera.position + Vec.x]
    movss [currentRay.originX], xmm0
    
    movss xmm0, [esi + Camera.position + Vec.y]
    movss [currentRay.originY], xmm0
    
    movss xmm0, [esi + Camera.position + Vec.z]
    movss [currentRay.originZ], xmm0
    
    ; Direction = Camera.front
    movss xmm0, [esi + Camera.front + Vec.x]
    movss [currentRay.dirX], xmm0
    
    movss xmm0, [esi + Camera.front + Vec.y]
    movss [currentRay.dirY], xmm0
    
    movss xmm0, [esi + Camera.front + Vec.z]
    movss [currentRay.dirZ], xmm0
    
    ret
endp

; Ray-AABB Intersection (Slab method)
; Для каждой оси: t = (plane - origin) / direction
; tmin = max(txmin, tymin, tzmin)
; tmax = min(txmax, tymax, tzmax)
; Hit если: tmin <= tmax && tmax >= 0
proc Ray.IntersectAABB, ray, aabb
    locals
        txmin dd ?
        txmax dd ?
        tymin dd ?
        tymax dd ?
        tzmin dd ?
        tzmax dd ?
        tmin dd ?
        tmax dd ?
        one dd 1.0
        epsilon dd 0.0001
    endl
    
    mov esi, [ray]
    mov edi, [aabb]
    
    ; === X AXIS ===
    ; t = (plane - origin) / direction
    movss xmm0, [esi + Ray.dirX]
    movss xmm7, [epsilon]
    
    ; Проверка на параллельность: |dirX| < epsilon
    movss xmm1, xmm0
    andps xmm1, dqword[abs_mask]
    comiss xmm1, xmm7
    jb .ParallelX
    
    ; txmin = (AABB.minX - Ray.originX) / Ray.dirX
    movss xmm1, [edi + AABB.minX]
    subss xmm1, [esi + Ray.originX]
    divss xmm1, xmm0
    movss [txmin], xmm1
    
    ; txmax = (AABB.maxX - Ray.originX) / Ray.dirX
    movss xmm2, [edi + AABB.maxX]
    subss xmm2, [esi + Ray.originX]
    divss xmm2, xmm0
    movss [txmax], xmm2
    
    ; Если dirX < 0, меняем местами txmin и txmax
    comiss xmm1, xmm2
    jbe .XDone
    movss [txmin], xmm2
    movss [txmax], xmm1
    jmp .XDone
    
.ParallelX:
    ; Луч параллелен X: проверяем minX <= originX <= maxX
    movss xmm0, [esi + Ray.originX]
    comiss xmm0, [edi + AABB.minX]
    jb .NoHit
    comiss xmm0, [edi + AABB.maxX]
    ja .NoHit
    mov dword [txmin], -999999.0
    mov dword [txmax], 999999.0
    
.XDone:
    
    ; === Y AXIS ===
    ; tymin = (AABB.minY - Ray.originY) / Ray.dirY
    ; tymax = (AABB.maxY - Ray.originY) / Ray.dirY
    movss xmm0, [esi + Ray.dirY]
    movss xmm1, xmm0
    andps xmm1, dqword[abs_mask]
    comiss xmm1, xmm7
    jb .ParallelY
    
    movss xmm1, [edi + AABB.minY]
    subss xmm1, [esi + Ray.originY]
    divss xmm1, xmm0
    movss [tymin], xmm1
    
    movss xmm2, [edi + AABB.maxY]
    subss xmm2, [esi + Ray.originY]
    divss xmm2, xmm0
    movss [tymax], xmm2
    
    comiss xmm1, xmm2
    jbe .YDone
    movss [tymin], xmm2
    movss [tymax], xmm1
    jmp .YDone
    
.ParallelY:
    movss xmm0, [esi + Ray.originY]
    comiss xmm0, [edi + AABB.minY]
    jb .NoHit
    comiss xmm0, [edi + AABB.maxY]
    ja .NoHit
    mov dword [tymin],-999999.0
    mov dword [tymax],999999.0
    
.YDone:
    
    ; === Z AXIS ===
    ; tzmin = (AABB.minZ - Ray.originZ) / Ray.dirZ
    ; tzmax = (AABB.maxZ - Ray.originZ) / Ray.dirZ
    movss xmm0, [esi + Ray.dirZ]
    movss xmm1, xmm0
    andps xmm1, dqword[abs_mask]
    comiss xmm1, xmm7
    jb .ParallelZ
    
    movss xmm1, [edi + AABB.minZ]
    subss xmm1, [esi + Ray.originZ]
    divss xmm1, xmm0
    movss [tzmin], xmm1
    
    movss xmm2, [edi + AABB.maxZ]
    subss xmm2, [esi + Ray.originZ]
    divss xmm2, xmm0
    movss [tzmax], xmm2
    
    comiss xmm1, xmm2
    jbe .ZDone
    movss [tzmin], xmm2
    movss [tzmax], xmm1
    jmp .ZDone
    
.ParallelZ:
    movss xmm0, [esi + Ray.originZ]
    comiss xmm0, [edi + AABB.minZ]
    jb .NoHit
    comiss xmm0, [edi + AABB.maxZ]
    ja .NoHit
    mov dword [tzmin], -999999.0
    mov dword [tzmax], 999999.0
    
.ZDone:
    
    ; === FINAL CHECK ===
    ; tmin = max(txmin, tymin, tzmin)
    movss xmm0, [txmin]
    maxss xmm0, [tymin]
    maxss xmm0, [tzmin]
    movss [tmin], xmm0
    
    ; tmax = min(txmax, tymax, tzmax)
    movss xmm1, [txmax]
    minss xmm1, [tymax]
    minss xmm1, [tzmin]
    movss [tmax], xmm1
    
    ; Hit если: tmin <= tmax
    comiss xmm0, xmm1
    ja .NoHit
    
    ; И tmax >= 0 (луч идёт вперёд)
    xorps xmm2, xmm2
    comiss xmm1, xmm2
    jb .NoHit
    
    mov eax, 1
    ret
    
.NoHit:
    xor eax, eax
    ret
endp

; Создаёт AABB вокруг точки
; AABB.min = pos - halfSize
; AABB.max = pos + halfSize
proc Hitbox.CreateAABB, aabb, cubePos
    mov edi, [aabb]
    mov esi, [cubePos]
    
    movss xmm7, [hitboxHalfSize]
    
    ; X: min = x - 0.5, max = x + 0.5
    movss xmm0, [esi]
    movss xmm1, xmm0
    subss xmm0, xmm7
    movss [edi + AABB.minX], xmm0
    addss xmm1, xmm7
    movss [edi + AABB.maxX], xmm1
    
    ; Y: min = y - 0.5, max = y + 0.5
    movss xmm0, [esi + 4]
    movss xmm1, xmm0
    subss xmm0, xmm7
    movss [edi + AABB.minY], xmm0
    addss xmm1, xmm7
    movss [edi + AABB.maxY], xmm1
    
    ; Z: min = z - 0.5, max = z + 0.5
    movss xmm0, [esi + 8]
    movss xmm1, xmm0
    subss xmm0, xmm7
    movss [edi + AABB.minZ], xmm0
    addss xmm1, xmm7
    movss [edi + AABB.maxZ], xmm1
    
    ret
endp

; Проверяет луч на всех кубах и убивает ближайший
; distance = sqrt((x2-x1)^2 + (y2-y1)^2 + (z2-z1)^2)
proc Hitbox.CheckAllCubes
    locals
        tempAABB AABB
        closestDist dd 999999.0
        closestIdx dd -1
        debugBuf db 128 dup(?)
    endl
    
    stdcall Ray.FromCamera, mainCamera
    
    xor ecx, ecx
    mov ebx, cubePos
    
.CheckLoop:
    cmp ecx, 10
    jge .FinishCheck
    
    movzx esi, byte [cubeAlive + ecx]
    test esi, esi
    jz .NextCube
    
    lea eax, [tempAABB]
    stdcall Hitbox.CreateAABB, eax, ebx
    
    lea eax, [tempAABB]
    stdcall Ray.IntersectAABB, currentRay, eax
    
    test eax, eax
    jz .NextCube
    
    ; Вычисляем расстояние: d = sqrt(dx^2 + dy^2 + dz^2)
    ; dx = cubeX - rayOriginX
    movss xmm0, [ebx]
    subss xmm0, [currentRay.originX]
    mulss xmm0, xmm0
    
    ; dy = cubeY - rayOriginY
    movss xmm1, [ebx + 4]
    subss xmm1, [currentRay.originY]
    mulss xmm1, xmm1
    
    ; dz = cubeZ - rayOriginZ
    movss xmm2, [ebx + 8]
    subss xmm2, [currentRay.originZ]
    mulss xmm2, xmm2
    
    ; d = sqrt(dx^2 + dy^2 + dz^2)
    addss xmm0, xmm1
    addss xmm0, xmm2
    sqrtss xmm0, xmm0
    
    ; Сохраняем если ближе
    comiss xmm0, [closestDist]
    jae .NextCube
    
    movss [closestDist], xmm0
    mov [closestIdx], ecx
    
.NextCube:
    add ebx, 16
    inc ecx
    jmp .CheckLoop
    
.FinishCheck:
    mov eax, [closestIdx]
    cmp eax, -1
    je .NoHit
    
    mov byte [cubeAlive + eax], 0
    
.NoHit:
    ret
endp