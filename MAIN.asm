include "StdInclude\macro\proc32.inc" 
include "StdInclude\macro\struct.inc"
include "StdInclude\win32wx.inc"
include "StdInclude\api\kernel32.inc"
include "StdInclude\api\user32.inc"
include "StdInclude\api\gdi32.inc"
include "StdInclude\api\opengl.inc"
include "StdInclude\encoding\utf8.inc"

include "Config.inc"

include "Macro\macros.asm"
include "Macro\WinAPI_Types.asm"
include "Macro\TYPES.asm"
include "Math\MathStruct.inc"

entry WinMain

section '.text' code readable executable

WinMain:
    xor ebx, ebx
    stdcall CreateGLWindow
    stdcall HandelError

    invoke GetTickCount
    mov [lastTime], eax

.MainLoop:
    invoke PeekMessage, msg, NULL, 0, 0, PM_REMOVE
    test eax, eax
    jz .Frame

    cmp dword [msg.message], WM_QUIT
    je ExitProcess
    invoke TranslateMessage, msg
    invoke DispatchMessage, msg
    jmp .MainLoop

.Frame:


    ; --- Мышь ---
    cmp byte [active], TRUE
    jne .NoMouse

    invoke GetCursorPos, mousePoint

    mov eax, [screenWidth]
    shr eax, 1
    mov [mouseCenterX], eax

    mov ebx, [screenHeight]
    shr ebx, 1
    mov [mouseCenterY], ebx

    mov ecx, [mousePoint.x]
    sub ecx, eax
    mov edx, ebx
    sub edx, [mousePoint.y]

.ApplyMouse:
    cvtsi2ss xmm0, ecx
    mulss xmm0, [mouseSensitivity]
    movss [mouseDeltaX], xmm0

    cvtsi2ss xmm1, edx
    mulss xmm1, [mouseSensitivity]
    movss [mouseDeltaY], xmm1

.CenterMouse:
    invoke SetCursorPos, [mouseCenterX], [mouseCenterY]

.NoMouse:
    stdcall Draw
    invoke Sleep, 2
    jmp .MainLoop

    
    invoke glDeleteVertexArrays, 1,VAOs
    invoke glDeleteBuffers, 1,VBOs
    invoke glDeleteBuffers, 1,EBOs
    invoke glDeleteProgram, shaderProgram
    
    jmp EndProgram
EndProgramWithError:
    invoke MessageBox, ebx, esi, ebx, MB_ICONERROR + MB_OK
    invoke ExitProcess, edx
EndProgram:
    invoke ExitProcess, [msg.wParam]
    
include "Math\MathProc.asm"
include "Resources\ResourcesProc.asm" 
include "Render\CameraProc.asm"   
include "Render\HitBoxesProc.asm"

proc InitWcex uses ebx

    xor ebx, ebx
    invoke GetModuleHandle, ebx
    mov [wcex.hInstance], eax
    invoke LoadCursor, ebx, IDC_HAND
    mov [wcex.hCursor], eax
    invoke GetSysColorBrush, COLOR_HIGHLIGHT
    mov [wcex.hbrBackground], eax

    ret
endp

proc CreateGLWindow uses ebx 
    
    stdcall InitWcex
    
    invoke RegisterClassEx, wcex
    
    WINDOW_STYLE = 10CF0000h or WS_VISIBLE
    W_X = CW_USEDEFAULT
    W_Y = CW_USEDEFAULT
    W_WIDTH = 1920
    W_HEIGHT = 1080
    
    xor ebx, ebx
        ; === FULLSCREEN MODE ===
    ; Получаем размер экрана
    invoke GetSystemMetrics, SM_CXSCREEN
    mov [screenWidth], eax
    
    invoke GetSystemMetrics, SM_CYSCREEN
    mov [screenHeight], eax
    
    ; Стиль без рамок
    WINDOW_STYLE = WS_POPUP or WS_VISIBLE
    
    xor ebx, ebx
    invoke CreateWindowEx, ebx, wcexName, winLabel, WINDOW_STYLE,\
        0, 0, [screenWidth], [screenHeight], ebx, ebx, [wcex.hInstance], ebx
    mov [hWindow], eax
    invoke GetDC, [hWindow]
    mov [hDeviceContext], eax 
    invoke GetProcessHeap
    mov [hHeap],eax
    invoke ChoosePixelFormat, [hDeviceContext], pfd
    invoke SetPixelFormat, [hDeviceContext], eax, pfd
    invoke wglCreateContext, [hDeviceContext]
    mov [hGLRenderContext], eax
    invoke wglMakeCurrent, [hDeviceContext], eax
    invoke GetClientRect, [hWindow], rc
    
    cvtsi2ss xmm0, [rc.right]
    cvtsi2ss xmm1, [rc.bottom]
    divss xmm0, xmm1
    movss [aspect], xmm0
    
    invoke ShowCursor, ebx
    invoke	glViewport,0,0,[rc.right],[rc.bottom]
    
    stdcall GetNewGLProc
    ; создание шейдера программы
    stdcall Shader.Create, shaderProgram, vertexShaderPtr, fragmentShaderPtr
    mov [errCode],eax
    _if eax ~= ERR_CORRECT jmp .Return
    ; Генерируем иммена для буферов
    invoke glGenVertexArrays, 1,VAOs
    invoke glGenBuffers, 1,VBOs
    invoke glGenBuffers, 1,EBOs
    ; привязываем VAO. VAO служит контейнером для настроек атрибутов вершин и для привязки EBO 
    ; - то есть сохраняет привязку GL_ELEMENT_ARRAY_BUFFER как часть своего состояния.
    ; Все последующие настройки VBO/EBO и glVertexAttribPointer будут ассоциированы с этим VAO
    invoke glBindVertexArray, [VAOs]
    ; привязываем VBO как текущий буфер вершин
    invoke glBindBuffer, GL_ARRAY_BUFFER,[VBOs]
    ; выделяем память на GPU и копируем туда массив Vertices
    invoke glBufferData, GL_ARRAY_BUFFER,sizeof.Vertices,Vertices,GL_STATIC_DRAW
    ; та же логика, только для буффера индексов
    ; он так же привязывается к текущему VAO
    invoke glBindBuffer, GL_ELEMENT_ARRAY_BUFFER,[EBOs]
    invoke glBufferData, GL_ELEMENT_ARRAY_BUFFER,sizeof.VerIdx,VerIdx,GL_STATIC_DRAW
    
    ; описываем форматы вершин
    invoke glVertexAttribPointer, 0,3,GL_FLOAT,FALSE,5*4,0
    ; активируем указанный атрибут и OpenGL начинает использовать описание,
    ; заданное через glVertexAttribPointer
    invoke glEnableVertexAttribArray, 0
    
    invoke glVertexAttribPointer, 1,3,GL_FLOAT,FALSE,5*4,3*4
    invoke glEnableVertexAttribArray, 1
    
    invoke glBindVertexArray, 0
    
    invoke glBindBuffer, GL_ELEMENT_ARRAY_BUFFER,0
    invoke glBindBuffer, GL_ARRAY_BUFFER,0
    
    stdcall Texture.Create, BrickBMPPath
    mov [brickTexture],eax
    
    stdcall Texture.Create, faceBMPPath
    mov [faceTexture],eax
    
    invoke glEnable, GL_DEPTH_TEST
    
    invoke glGetUniformLocation, [shaderProgram],uniform_texture1 ; получаем число, которое описывает положение uniform переменной (можно 1 раз, а не для каждой отрисовки)
    mov [uniLocTexture1],eax
    
    invoke glGetUniformLocation, [shaderProgram],uniform_texture2
    mov [uniLocTexture2],eax
    
    invoke glGetUniformLocation, [shaderProgram],uniform_MVPMtrx
    mov [uniLocMVPMtrx],eax
    
    invoke glGetUniformLocation, [shaderProgram],uniform_percent
    mov [uniLocPrecent],eax
    
    stdcall Camera.Init, mainCamera,camPos
    
    xor eax,eax
.Return:
    ret
endp

proc HandelError
    mov edx,dword[errCode]
    _if edx ~= ERR_CORRECT
        mov esi,[errorMessages + edx * 4]
        invoke MessageBox, 0,esi,strError,MB_ICONERROR + MB_OK
        invoke PostMessage, [hWindow],WM_CLOSE,0,0
    _end
    ret
endp

proc Mem.HeapAlloc,\
    size
    invoke HeapAlloc, [hHeap],HEAP_ZERO_MEMORY,[size]
    _if ~ eax
        invoke MessageBox, 0,errMemAlloc,strError,MB_ICONERROR + MB_OK
    _end
    ret
endp

proc Mem.HeapFree,\
    pMem
    invoke HeapFree, [hHeap],0,[pMem]
    _if ~ eax
        invoke MessageBox, 0,errMemFree,strError,MB_ICONERROR + MB_OK
    _end
    ret
endp

proc WindowProc uses esi, \
    hWnd: dword, uMsg: dword, wPrm: dword, lPrm: dword
    
    mov eax, [uMsg]
    cmp eax, WM_ACTIVATE
    je .Activate
    cmp eax, WM_CLOSE
    je .Close
    cmp eax, WM_KEYDOWN
    je .KeyDown         
    cmp eax, WM_DESTROY
    je .Destroy
    cmp eax, WM_SIZE
    je .Size

.Def:
    invoke DefWindowProc, [hWnd], [uMsg], [wPrm], [lPrm]
    jmp .Return
    

.Activate:
    movzx eax, word[wPrm]
    test eax, eax
    setnz byte[active]
    jmp .ReturnWithZero

.Close:
    _if dword[errCode] ~= ERR_CORRECT jmp @f

    invoke MessageBox, [hWnd],strConfirm,strClosing,MB_YESNO
    _if eax == IDYES
        @@:
        stdcall KillGLWindow
    _end
    jmp .ReturnWithZero

.KeyDown:
    _if dword[wPrm] == VK_UP jmp .KUp
    _if dword[wPrm] == VK_DOWN jmp .KDown
    _if dword[wPrm] == VK_ESCAPE jmp .KEsc
    jmp .Return
    .KUp:
        movss xmm0,dword[mixPrecent]
        comiss xmm0,dword[mixMax]
        jae .FinKeyDown
        addss xmm0,dword[mixChg]
        movss dword[mixPrecent],xmm0
        jmp .FinKeyDown
    .KDown:
        movss xmm0,dword[mixPrecent]
        comiss xmm0,dword[mixMin]
        jbe .FinKeyDown
        subss xmm0,dword[mixChg]
        movss dword[mixPrecent],xmm0
        jmp .FinKeyDown
    .KEsc:
        invoke PostMessage ,[hWnd], WM_CLOSE, 0, 0
    .FinKeyDown:
    jmp .ReturnWithZero

.Destroy:
    invoke PostQuitMessage, 0
    jmp .ReturnWithZero

.Size:
    invoke GetClientRect, [hWnd], rc
    invoke glViewport, 0, 0, [rc.right], [rc.bottom]
    
.ReturnWithZero:
    xor eax, eax
.Return:
    ret
endp

proc Draw

    stdcall RotateQuat, quat
    stdcall Vec.Copy, quat_copy, quat
    stdcall Quat.Prepare, quat_copy
    stdcall Quat.ToMat4, QuatMtrx, quat_copy

    invoke glClearColor, 0.2, 0.3, 0.3, 1.0
    invoke glClear, GL_COLOR_BUFFER_BIT or GL_DEPTH_BUFFER_BIT

    invoke glActiveTexture, GL_TEXTURE0
    invoke glBindTexture, GL_TEXTURE_2D, [brickTexture]
    invoke glActiveTexture, GL_TEXTURE1
    invoke glBindTexture, GL_TEXTURE_2D, [faceTexture]

    stdcall Shader.Use, shaderProgram
    invoke glUniform1i, [uniLocTexture1], 0
    invoke glUniform1i, [uniLocTexture2], 1
    invoke glUniform1f, [uniLocPrecent], [mixPrecent]

    invoke glBindVertexArray, [VAOs]

    ; Сглаживание мыши
    movss xmm0, [mouseDeltaX]
    subss xmm0, [mouseSmoothedX]
    mulss xmm0, [mouseSmoothFactor]
    addss xmm0, [mouseSmoothedX]
    movss [mouseSmoothedX], xmm0

    movss xmm1, [mouseDeltaY]
    subss xmm1, [mouseSmoothedY]
    mulss xmm1, [mouseSmoothFactor]
    addss xmm1, [mouseSmoothedY]
    movss [mouseSmoothedY], xmm1

    movd eax, xmm0
    movd ebx, xmm1
    stdcall Camera.ProcessMouse, mainCamera, eax, ebx

    movss xmm0, [zeroFloat]
    movss [mouseDeltaX], xmm0
    movss [mouseDeltaY], xmm0

    stdcall Camera.GetViewMatrix, mainCamera, viewMtrx


    
    mov ebx, cubePos
    mov esi, 16
    mov ecx, 9

.DrawLoop:
    push ecx
    mov eax, 10
    sub eax, ecx
    cmp byte [cubeAlive + eax], 0
    je .Skip
    
    _if dword[curScaleMtrx] == ScalingMtrx1
        mov dword[curScaleMtrx], ScalingMtrx2
        jmp @f
    _end
    _if dword[curScaleMtrx] == ScalingMtrx2
        mov dword[curScaleMtrx], ScalingMtrx3
        jmp @f
    _end
    _if dword[curScaleMtrx] == ScalingMtrx3
        mov dword[curScaleMtrx], ScalingMtrx1
        jmp @f
    _end
    @@:
    
    mov edi,dword[curScaleMtrx]
    stdcall ChangeScaleMtrx, edi
    
    
    stdcall Mat4.MakeModelMtrx, ModelMtrx, TransformMtrx, QuatMtrx, edi
    stdcall Mat4.TranslateMovaps, TransformMtrx, ebx
    stdcall Mat4.MakeProjectionMtrx, projectionMtrx, [fov], [aspect], [zNear], [zFar]
    stdcall Mat4.MakeMVPMtrx, MVPMtrx, ModelMtrx, viewMtrx, projectionMtrx
    invoke glUniformMatrix4fv, [uniLocMVPMtrx], 1, GL_FALSE, MVPMtrx
    invoke glDrawElements, GL_TRIANGLES, 36, GL_UNSIGNED_INT, 0

.Skip:
    add ebx, esi
    pop ecx
    dec ecx
    jnz .DrawLoop

    invoke SwapBuffers, [hDeviceContext]
    xor eax, eax
    ret
endp


proc KillGLWindow

    invoke wglMakeCurrent, 0, 0        
    invoke wglDeleteContext, [hGLRenderContext]
    invoke ReleaseDC, [hWindow], [hDeviceContext]
    invoke DestroyWindow, [hWindow]
    invoke UnregisterClass, wcexName, [wcex.hInstance]

    ret
endp

R_LEFT=0
R_RIGHT=1

S_UP = 0
S_DOWN = 1

T_UP = 0
T_DOWN = 1

proc ChangeScaleMtrx uses esi,\
    scaleMtrx
    locals
        chg   dd 0.01
        max   dd 1.5
        min   dd -1.5
    endl
    
    mov esi,[scaleMtrx]
    
    movss xmm0,dword[esi + Mat4.m00]
    _if dword[scaleDir] == S_UP
        addss xmm0,dword[chg]
        movss xmm1,dword[max]
        minss xmm0,xmm1
    _else
        subss xmm0,dword[chg]
        movss xmm1,dword[min]
        maxss xmm0,xmm1
    _end
    movss dword[esi + Mat4.m00],xmm0
    
    movss xmm0,dword[esi + Mat4.m11]
    _if dword[scaleDir] == S_UP
        addss xmm0,dword[chg]
        movss xmm1,dword[max]
        minss xmm0,xmm1
    _else
        subss xmm0,dword[chg]
        movss xmm1,dword[min]
        maxss xmm0,xmm1
    _end
    movss dword[esi + Mat4.m11],xmm0
    
    movss xmm0,dword[esi + Mat4.m22]
    _if dword[scaleDir] == S_UP
        addss xmm0,dword[chg]
        movss xmm1,dword[max]
        minss xmm0,xmm1
    _else
        subss xmm0,dword[chg]
        movss xmm1,dword[min]
        maxss xmm0,xmm1
    _end
    movss dword[esi + Mat4.m22],xmm0
    
    movd eax,xmm0
    _if eax == dword[min]
        mov dword[scaleDir],S_UP
    _end
    _if eax == dword[max]
        mov dword[scaleDir],S_DOWN
    _end
    
    ret
endp

proc ChangeTransformYMatrix uses esi,\
    TransformMtrx
    
    locals
        chg   dd 0.01
        max   dd 5.0
        min   dd -5.0
    endl
    
    mov esi,[TransformMtrx]
    
    movss xmm0,dword[esi + Mat4.m31]
    _if dword[transformDir] == T_UP
        addss xmm0,dword[chg]
        movss xmm1,dword[max]
        minss xmm0,xmm1
    _else
        subss xmm0,dword[chg]
        movss xmm1,dword[min]
        maxss xmm0,xmm1
    _end
    movss dword[esi + Mat4.m13],xmm0
    
    movd eax,xmm0
    _if eax == dword[min]
        mov dword[transformDir],T_UP
    _end
    _if eax == dword[max]
        mov dword[transformDir],T_DOWN
    _end
    
    ret
endp

proc RotateQuat uses ebx, q
    locals
        chg   dd -1.0
        max   dd 180.0
        min   dd -180.0
        range dd 360.0
    endl

    mov ebx, [q]
    movss xmm0, dword [ebx + Quat.w]  

    cmp dword [rotationDir], R_RIGHT
    je .DoRight

    ; === Left: уменьшаем w ===
    subss xmm0, dword [chg]           
    movss xmm1, dword [min]
    comiss xmm0, xmm1
    jb  .LeftWrap                     
    jmp .StoreAndRet

.LeftWrap:
    addss xmm0, dword [range]         
    jmp .StoreAndRet

.DoRight:
    ; === Right: увеличиваем w ===
    addss xmm0, dword [chg]           
    movss xmm1, dword [max]
    comiss xmm0, xmm1
    ja  .RightWrap                    
    jmp .StoreAndRet

.RightWrap:
    subss xmm0, dword [range]         

.StoreAndRet:
    movss dword [ebx + Quat.w], xmm0
    ret
endp



section '.data' data readable writeable

include "Resources\ResourcesData.asm"
include "Math\MathData.asm"


; ========================
; Буферы/объекты OpenGL
VBOs        dd ?
VAOs        dd ?
EBOs        dd ?

brickTexture dd ?
faceTexture  dd ?

; ================================
; Управление смешиванием шейдеров
mixPrecent dd 0.1
mixChg     dd 0.05
mixMax     dd 0.5
mixMin     dd -0.5

; ============
; Геометрия
align 16
Vertices dd \
    -0.5,-0.5, 0.5, 0.0,0.0, \
     0.5,-0.5, 0.5, 1.0,0.0, \
     0.5, 0.5, 0.5, 1.0,1.0, \
    -0.5, 0.5, 0.5, 0.0,1.0, \
    -0.5,-0.5,-0.5, 1.0,0.0, \
    -0.5, 0.5,-0.5, 1.0,1.0, \
     0.5, 0.5,-0.5, 0.0,1.0, \
     0.5,-0.5,-0.5, 0.0,0.0, \
    -0.5,-0.5,-0.5, 0.0,0.0, \
    -0.5,-0.5, 0.5, 1.0,0.0, \
    -0.5, 0.5, 0.5, 1.0,1.0, \
    -0.5, 0.5,-0.5, 0.0,1.0, \
     0.5,-0.5,-0.5, 1.0,0.0, \
     0.5, 0.5,-0.5, 1.0,1.0, \
     0.5, 0.5, 0.5, 0.0,1.0, \
     0.5,-0.5, 0.5, 0.0,0.0, \
    -0.5, 0.5,-0.5, 0.0,0.0, \
    -0.5, 0.5, 0.5, 0.0,1.0, \
     0.5, 0.5, 0.5, 1.0,1.0, \
     0.5, 0.5,-0.5, 1.0,0.0, \
    -0.5,-0.5,-0.5, 1.0,1.0, \
     0.5,-0.5,-0.5, 0.0,1.0, \
     0.5,-0.5, 0.5, 0.0,0.0, \
    -0.5,-0.5, 0.5, 1.0,0.0
_sizeof Vertices

VerIdx dd \
    0,1,2, 2,3,0, \
    4,5,6, 6,7,4, \
    8,9,10, 10,11,8, \
    12,13,14, 14,15,12, \
    16,17,18, 18,19,16, \
    20,21,22, 22,23,20
_sizeof VerIdx

; ==================
; Объекты сцены
align 16
cubePos dd \
     8.1, 0.0,  0.0, 0.0, \
     6.5, 0.0,  4.6, 0.0, \
     2.4, 0.0,  7.7, 0.0, \
    -2.6, 0.0,  7.5, 0.0, \
    -6.4, 0.0,  4.8, 0.0, \
    -7.9, 0.0, -0.1, 0.0, \
    -6.6, 0.0, -4.7, 0.0, \
    -2.5, 0.0, -7.6, 0.0, \
     2.3, 0.0, -12.7,0.0

cubeAlive db 1,1,1,1,1,1,1,1,1

; ===========
; Матрицы
curScaleMtrx dd ScalingMtrx1

align 16
ScalingMtrx1 dd \
    1.0,0.0,0.0,0.0, \
    0.0,1.0,0.0,0.0, \
    0.0,0.0,1.0,0.0, \
    0.0,0.0,0.0,1.0

align 16
ScalingMtrx2 dd \
    0.5,0.0,0.0,0.0, \
    0.0,0.5,0.0,0.0, \
    0.0,0.0,0.5,0.0, \
    0.0,0.0,0.0,1.0
    
align 16
ScalingMtrx3 dd \
    -1.0,0.0,0.0,0.0, \
    0.0,-1.0,0.0,0.0, \
    0.0,0.0,-1.0,0.0, \
    0.0,0.0,0.0,1.0

align 16
TransformMtrx dd \
    1.0,0.0,0.0,0.0, \
    0.0,1.0,0.0,0.0, \
    0.0,0.0,1.0,0.0, \
    0.0,0.0,0.0,1.0

align 16
ModelMtrx      Mat4
align 16
viewMtrx       Mat4
align 16
projectionMtrx Mat4
align 16
MVPMtrx        Mat4
align 16
QuatMtrx       Mat4

; ========================
; Параметры проекции
fov     dd 60.0
aspect  dd 1.77
zNear   dd 0.1
zFar    dd 100.0

; ==========
; Камера
align 16
mainCamera Camera

align 16
camPos    Vec 0.0,0.0,0.0,0.0


camRadius dd 12.0

; ===============
; Кватернионы
align 16
quat      Quat 0.5,1.0,0.0,30.0
align 16
quat_copy Quat 0.0,0.0,0.0,0.0

rotationDir dd R_RIGHT
scaleDir dd S_DOWN
transformDir dd T_DOWN

; =================
; Ввод (мышь)
align 16
mouseCenterX dd 0
mouseCenterY dd 0

mouseDeltaX dd 0.0
mouseDeltaY dd 0.0
mouseSmoothedX dd 0.0
mouseSmoothedY dd 0.0

mouseSensitivity  dd 0.08
mouseSmoothFactor dd 0.1

mousePoint POINT 0,0

; =====================
; Тайминг / движение
lastTime  dd 0
time      dd 0
memF1000  dd 1000.0

moveSpeed dd 5.0
tmpMove   dd 0.0
tmpNeg    dd 0.0

zeroFloat dd 0.0

; ==================
; Окно / система
screenWidth  dd 0
screenHeight dd 0

hHeap dd ?
active db TRUE
errCode dd ERR_CORRECT

msg MSG
rc  RECT

hGLRenderContext dd 0
hDeviceContext   dd 0
hWindow          dd 0


wcex WNDCLASSEX sizeof.WNDCLASSEX, CS_DBLCLKS or CS_OWNDC, WindowProc, 0, 0, 0, 0,\
    0, 0, 0, wcexName, 0
    
PFD_FLAGS = PFD_SUPPORT_OPENGL or PFD_DOUBLEBUFFER or PFD_DRAW_TO_WINDOW
WINDOW_STYLE = WS_VISIBLE or WS_MAXIMIZE or WS_POPUP 

pfd PIXELFORMATDESCRIPTOR sizeof.PIXELFORMATDESCRIPTOR, 1, PFD_FLAGS,\
    PFD_TYPE_RGBA, COLOR_DEPTH, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,\
    COLOR_DEPTH, 0, 0, PFD_MAIN_PLANE, 0, PFD_MAIN_PLANE 
    
CHAR_TYPE equ wchar_t

_string BrickBMPPath, <type = CHAR_TYPE>, <"wall.bmp">
_string faceBMPPath, <type = CHAR_TYPE>, <"face.bmp">
_string wcexName, <type = CHAR_TYPE>, <"std_window">
_string winLabel, <type = CHAR_TYPE>, <"Test window">
_string menuName, <type = CHAR_TYPE>, <"Menu">

_string uniform_texture1, <type = char>, <"texture1">
uniLocTexture1 dd ?
_string uniform_texture2, <type = char>, <"texture2">
uniLocTexture2 dd ?
_string uniform_percent, <type = char>, <"percent">
uniLocPrecent dd ?
_string uniform_MVPMtrx, <type = char>, <"MVPMtrx">
uniLocMVPMtrx dd ?
_string uniform_model, <type = char>, <"model">
uniLocModel dd ? 
_string uniform_view, <type = char>, <"view">
uniLocView dd ?
_string uniform_projection, <type = char>, <"projection">
uniLocProjection dd ?


_string strError, <type = CHAR_TYPE>, <"Error">
_string strErrorA, <type = char>, <"Error">
_string strVertexShader, <type = char>, <"Vertex Shader">
_string strFragmentShader, <type = char>, <"Fragment Shader">
_string strShaderProgram, <type = char>, <"Shader Program">
_string strTest, <type = CHAR_TYPE>, <"проверка">
_string strConfirm, <type = CHAR_TYPE>, <"Вы уверены?">
_string strClosing, <type = CHAR_TYPE>, <"Закрытие">

_string errCorrect,        <type = CHAR_TYPE>, <"Успех">
_string errShaderComp,     <type = CHAR_TYPE>, <"Ошибка компиляции шейдеров">
_string errMemAlloc, <type = CHAR_TYPE>, <"Ошибка при выделении памяти">
_string errMemFree, <type = CHAR_TYPE>, <"Ошибка при освобождении памяти">
_string errOpenFile, <type = CHAR_TYPE>, <"Ошибка при открытии файла">
_string errReadFile, <type = CHAR_TYPE>, <"Ошибка при считывании файла">

errorMessages:
              dd errCorrect        ; ERR_CORRECT = 0
              dd errShaderComp      ; ERR_REGISTER_WC = 1
              

section '.idata' data import readable writeable

library kernel32,       "KERNEL32.DLL",\
        user32,         "USER32.DLL",\
        gdi32,          "GDI32.DLL",\
        opengl32,       "OPENGL32.DLL",\
        glu32,          "GLU32.DLL"
    
    
    import opengl32,\
    \
	glAccum,'glAccum',\
	glAlphaFunc,'glAlphaFunc',\
	glAreTexturesResident,'glAreTexturesResident',\
	glArrayElement,'glArrayElement',\
	glBegin,'glBegin',\
	glBindTexture,'glBindTexture',\
	glBitmap,'glBitmap',\
	glBlendFunc,'glBlendFunc',\
	glCallList,'glCallList',\
	glCallLists,'glCallLists',\
	glClear,'glClear',\
	glClearAccum,'glClearAccum',\
	glClearColor,'glClearColor',\
	glClearDepth,'glClearDepth',\
	glClearIndex,'glClearIndex',\
	glClearStencil,'glClearStencil',\
	glClipPlane,'glClipPlane',\
	glColor3b,'glColor3b',\
	glColor3bv,'glColor3bv',\
	glColor3d,'glColor3d',\
	glColor3dv,'glColor3dv',\
	glColor3f,'glColor3f',\
	glColor3fv,'glColor3fv',\
	glColor3i,'glColor3i',\
	glColor3iv,'glColor3iv',\
	glColor3s,'glColor3s',\
	glColor3sv,'glColor3sv',\
	glColor3ub,'glColor3ub',\
	glColor3ubv,'glColor3ubv',\
	glColor3ui,'glColor3ui',\
	glColor3uiv,'glColor3uiv',\
	glColor3us,'glColor3us',\
	glColor3usv,'glColor3usv',\
	glColor4b,'glColor4b',\
	glColor4bv,'glColor4bv',\
	glColor4d,'glColor4d',\
	glColor4dv,'glColor4dv',\
	glColor4f,'glColor4f',\
	glColor4fv,'glColor4fv',\
	glColor4i,'glColor4i',\
	glColor4iv,'glColor4iv',\
	glColor4s,'glColor4s',\
	glColor4sv,'glColor4sv',\
	glColor4ub,'glColor4ub',\
	glColor4ubv,'glColor4ubv',\
	glColor4ui,'glColor4ui',\
	glColor4uiv,'glColor4uiv',\
	glColor4us,'glColor4us',\
	glColor4usv,'glColor4usv',\
	glColorMask,'glColorMask',\
	glColorMaterial,'glColorMaterial',\
	glColorPointer,'glColorPointer',\
	glCopyPixels,'glCopyPixels',\
	glCopyTexImage1D,'glCopyTexImage1D',\
	glCopyTexImage2D,'glCopyTexImage2D',\
	glCopyTexSubImage1D,'glCopyTexSubImage1D',\
	glCopyTexSubImage2D,'glCopyTexSubImage2D',\
	glCullFace,'glCullFace',\
	glDeleteLists,'glDeleteLists',\
	glDeleteTextures,'glDeleteTextures',\
	glDepthFunc,'glDepthFunc',\
	glDepthMask,'glDepthMask',\
	glDepthRange,'glDepthRange',\
	glDisable,'glDisable',\
	glDisableClientState,'glDisableClientState',\
	glDrawArrays,'glDrawArrays',\
	glDrawBuffer,'glDrawBuffer',\
	glDrawElements,'glDrawElements',\
	glDrawPixels,'glDrawPixels',\
	glEdgeFlag,'glEdgeFlag',\
	glEdgeFlagPointer,'glEdgeFlagPointer',\
	glEdgeFlagv,'glEdgeFlagv',\
	glEnable,'glEnable',\
	glEnableClientState,'glEnableClientState',\
	glEnd,'glEnd',\
	glEndList,'glEndList',\
	glEvalCoord1d,'glEvalCoord1d',\
	glEvalCoord1dv,'glEvalCoord1dv',\
	glEvalCoord1f,'glEvalCoord1f',\
	glEvalCoord1fv,'glEvalCoord1fv',\
	glEvalCoord2d,'glEvalCoord2d',\
	glEvalCoord2dv,'glEvalCoord2dv',\
	glEvalCoord2f,'glEvalCoord2f',\
	glEvalCoord2fv,'glEvalCoord2fv',\
	glEvalMesh1,'glEvalMesh1',\
	glEvalMesh2,'glEvalMesh2',\
	glEvalPoint1,'glEvalPoint1',\
	glEvalPoint2,'glEvalPoint2',\
	glFeedbackBuffer,'glFeedbackBuffer',\
	glFinish,'glFinish',\
	glFlush,'glFlush',\
	glFogf,'glFogf',\
	glFogfv,'glFogfv',\
	glFogi,'glFogi',\
	glFogiv,'glFogiv',\
	glFrontFace,'glFrontFace',\
	glFrustum,'glFrustum',\
	glGenLists,'glGenLists',\
	glGenTextures,'glGenTextures',\
	glGetBooleanv,'glGetBooleanv',\
	glGetClipPlane,'glGetClipPlane',\
	glGetDoublev,'glGetDoublev',\
	glGetError,'glGetError',\
	glGetFloatv,'glGetFloatv',\
	glGetIntegerv,'glGetIntegerv',\
	glGetLightfv,'glGetLightfv',\
	glGetLightiv,'glGetLightiv',\
	glGetMapdv,'glGetMapdv',\
	glGetMapfv,'glGetMapfv',\
	glGetMapiv,'glGetMapiv',\
	glGetMaterialfv,'glGetMaterialfv',\
	glGetMaterialiv,'glGetMaterialiv',\
	glGetPixelMapfv,'glGetPixelMapfv',\
	glGetPixelMapuiv,'glGetPixelMapuiv',\
	glGetPixelMapusv,'glGetPixelMapusv',\
	glGetPointerv,'glGetPointerv',\
	glGetPolygonStipple,'glGetPolygonStipple',\
	glGetString,'glGetString',\
	glGetTexEnvfv,'glGetTexEnvfv',\
	glGetTexEnviv,'glGetTexEnviv',\
	glGetTexGendv,'glGetTexGendv',\
	glGetTexGenfv,'glGetTexGenfv',\
	glGetTexGeniv,'glGetTexGeniv',\
	glGetTexImage,'glGetTexImage',\
	glGetTexLevelParameterfv,'glGetTexLevelParameterfv',\
	glGetTexLevelParameteriv,'glGetTexLevelParameteriv',\
	glGetTexParameterfv,'glGetTexParameterfv',\
	glGetTexParameteriv,'glGetTexParameteriv',\
	glHint,'glHint',\
	glIndexMask,'glIndexMask',\
	glIndexPointer,'glIndexPointer',\
	glIndexd,'glIndexd',\
	glIndexdv,'glIndexdv',\
	glIndexf,'glIndexf',\
	glIndexfv,'glIndexfv',\
	glIndexi,'glIndexi',\
	glIndexiv,'glIndexiv',\
	glIndexs,'glIndexs',\
	glIndexsv,'glIndexsv',\
	glIndexub,'glIndexub',\
	glIndexubv,'glIndexubv',\
	glInitNames,'glInitNames',\
	glInterleavedArrays,'glInterleavedArrays',\
	glIsEnabled,'glIsEnabled',\
	glIsList,'glIsList',\
	glIsTexture,'glIsTexture',\
	glLightModelf,'glLightModelf',\
	glLightModelfv,'glLightModelfv',\
	glLightModeli,'glLightModeli',\
	glLightModeliv,'glLightModeliv',\
	glLightf,'glLightf',\
	glLightfv,'glLightfv',\
	glLighti,'glLighti',\
	glLightiv,'glLightiv',\
	glLineStipple,'glLineStipple',\
	glLineWidth,'glLineWidth',\
	glListBase,'glListBase',\
	glLoadIdentity,'glLoadIdentity',\
	glLoadMatrixd,'glLoadMatrixd',\
	glLoadMatrixf,'glLoadMatrixf',\
	glLoadName,'glLoadName',\
	glLogicOp,'glLogicOp',\
	glMap1d,'glMap1d',\
	glMap1f,'glMap1f',\
	glMap2d,'glMap2d',\
	glMap2f,'glMap2f',\
	glMapGrid1d,'glMapGrid1d',\
	glMapGrid1f,'glMapGrid1f',\
	glMapGrid2d,'glMapGrid2d',\
	glMapGrid2f,'glMapGrid2f',\
	glMaterialf,'glMaterialf',\
	glMaterialfv,'glMaterialfv',\
	glMateriali,'glMateriali',\
	glMaterialiv,'glMaterialiv',\
	glMatrixMode,'glMatrixMode',\
	glMultMatrixd,'glMultMatrixd',\
	glMultMatrixf,'glMultMatrixf',\
	glNewList,'glNewList',\
	glNormal3b,'glNormal3b',\
	glNormal3bv,'glNormal3bv',\
	glNormal3d,'glNormal3d',\
	glNormal3dv,'glNormal3dv',\
	glNormal3f,'glNormal3f',\
	glNormal3fv,'glNormal3fv',\
	glNormal3i,'glNormal3i',\
	glNormal3iv,'glNormal3iv',\
	glNormal3s,'glNormal3s',\
	glNormal3sv,'glNormal3sv',\
	glNormalPointer,'glNormalPointer',\
	glOrtho,'glOrtho',\
	glPassThrough,'glPassThrough',\
	glPixelMapfv,'glPixelMapfv',\
	glPixelMapuiv,'glPixelMapuiv',\
	glPixelMapusv,'glPixelMapusv',\
	glPixelStoref,'glPixelStoref',\
	glPixelStorei,'glPixelStorei',\
	glPixelTransferf,'glPixelTransferf',\
	glPixelTransferi,'glPixelTransferi',\
	glPixelZoom,'glPixelZoom',\
	glPointSize,'glPointSize',\
	glPolygonMode,'glPolygonMode',\
	glPolygonOffset,'glPolygonOffset',\
	glPolygonStipple,'glPolygonStipple',\
	glPopAttrib,'glPopAttrib',\
	glPopClientAttrib,'glPopClientAttrib',\
	glPopMatrix,'glPopMatrix',\
	glPopName,'glPopName',\
	glPrioritizeTextures,'glPrioritizeTextures',\
	glPushAttrib,'glPushAttrib',\
	glPushClientAttrib,'glPushClientAttrib',\
	glPushMatrix,'glPushMatrix',\
	glPushName,'glPushName',\
	glRasterPos2d,'glRasterPos2d',\
	glRasterPos2dv,'glRasterPos2dv',\
	glRasterPos2f,'glRasterPos2f',\
	glRasterPos2fv,'glRasterPos2fv',\
	glRasterPos2i,'glRasterPos2i',\
	glRasterPos2iv,'glRasterPos2iv',\
	glRasterPos2s,'glRasterPos2s',\
	glRasterPos2sv,'glRasterPos2sv',\
	glRasterPos3d,'glRasterPos3d',\
	glRasterPos3dv,'glRasterPos3dv',\
	glRasterPos3f,'glRasterPos3f',\
	glRasterPos3fv,'glRasterPos3fv',\
	glRasterPos3i,'glRasterPos3i',\
	glRasterPos3iv,'glRasterPos3iv',\
	glRasterPos3s,'glRasterPos3s',\
	glRasterPos3sv,'glRasterPos3sv',\
	glRasterPos4d,'glRasterPos4d',\
	glRasterPos4dv,'glRasterPos4dv',\
	glRasterPos4f,'glRasterPos4f',\
	glRasterPos4fv,'glRasterPos4fv',\
	glRasterPos4i,'glRasterPos4i',\
	glRasterPos4iv,'glRasterPos4iv',\
	glRasterPos4s,'glRasterPos4s',\
	glRasterPos4sv,'glRasterPos4sv',\
	glReadBuffer,'glReadBuffer',\
	glReadPixels,'glReadPixels',\
	glRectd,'glRectd',\
	glRectdv,'glRectdv',\
	glRectf,'glRectf',\
	glRectfv,'glRectfv',\
	glRecti,'glRecti',\
	glRectiv,'glRectiv',\
	glRects,'glRects',\
	glRectsv,'glRectsv',\
	glRenderMode,'glRenderMode',\
	glRotated,'glRotated',\
	glRotatef,'glRotatef',\
	glScaled,'glScaled',\
	glScalef,'glScalef',\
	glScissor,'glScissor',\
	glSelectBuffer,'glSelectBuffer',\
	glShadeModel,'glShadeModel',\
	glStencilFunc,'glStencilFunc',\
	glStencilMask,'glStencilMask',\
	glStencilOp,'glStencilOp',\
	glTexCoord1d,'glTexCoord1d',\
	glTexCoord1dv,'glTexCoord1dv',\
	glTexCoord1f,'glTexCoord1f',\
	glTexCoord1fv,'glTexCoord1fv',\
	glTexCoord1i,'glTexCoord1i',\
	glTexCoord1iv,'glTexCoord1iv',\
	glTexCoord1s,'glTexCoord1s',\
	glTexCoord1sv,'glTexCoord1sv',\
	glTexCoord2d,'glTexCoord2d',\
	glTexCoord2dv,'glTexCoord2dv',\
	glTexCoord2f,'glTexCoord2f',\
	glTexCoord2fv,'glTexCoord2fv',\
	glTexCoord2i,'glTexCoord2i',\
	glTexCoord2iv,'glTexCoord2iv',\
	glTexCoord2s,'glTexCoord2s',\
	glTexCoord2sv,'glTexCoord2sv',\
	glTexCoord3d,'glTexCoord3d',\
	glTexCoord3dv,'glTexCoord3dv',\
	glTexCoord3f,'glTexCoord3f',\
	glTexCoord3fv,'glTexCoord3fv',\
	glTexCoord3i,'glTexCoord3i',\
	glTexCoord3iv,'glTexCoord3iv',\
	glTexCoord3s,'glTexCoord3s',\
	glTexCoord3sv,'glTexCoord3sv',\
	glTexCoord4d,'glTexCoord4d',\
	glTexCoord4dv,'glTexCoord4dv',\
	glTexCoord4f,'glTexCoord4f',\
	glTexCoord4fv,'glTexCoord4fv',\
	glTexCoord4i,'glTexCoord4i',\
	glTexCoord4iv,'glTexCoord4iv',\
	glTexCoord4s,'glTexCoord4s',\
	glTexCoord4sv,'glTexCoord4sv',\
	glTexCoordPointer,'glTexCoordPointer',\
	glTexEnvf,'glTexEnvf',\
	glTexEnvfv,'glTexEnvfv',\
	glTexEnvi,'glTexEnvi',\
	glTexEnviv,'glTexEnviv',\
	glTexGend,'glTexGend',\
	glTexGendv,'glTexGendv',\
	glTexGenf,'glTexGenf',\
	glTexGenfv,'glTexGenfv',\
	glTexGeni,'glTexGeni',\
	glTexGeniv,'glTexGeniv',\
	glTexImage1D,'glTexImage1D',\
	glTexImage2D,'glTexImage2D',\
	glTexParameterf,'glTexParameterf',\
	glTexParameterfv,'glTexParameterfv',\
	glTexParameteri,'glTexParameteri',\
	glTexParameteriv,'glTexParameteriv',\
	glTexSubImage1D,'glTexSubImage1D',\
	glTexSubImage2D,'glTexSubImage2D',\
	glTranslated,'glTranslated',\
	glTranslatef,'glTranslatef',\
	glVertex2d,'glVertex2d',\
	glVertex2dv,'glVertex2dv',\
	glVertex2f,'glVertex2f',\
	glVertex2fv,'glVertex2fv',\
	glVertex2i,'glVertex2i',\
	glVertex2iv,'glVertex2iv',\
	glVertex2s,'glVertex2s',\
	glVertex2sv,'glVertex2sv',\
	glVertex3d,'glVertex3d',\
	glVertex3dv,'glVertex3dv',\
	glVertex3f,'glVertex3f',\
	glVertex3fv,'glVertex3fv',\
	glVertex3i,'glVertex3i',\
	glVertex3iv,'glVertex3iv',\
	glVertex3s,'glVertex3s',\
	glVertex3sv,'glVertex3sv',\
	glVertex4d,'glVertex4d',\
	glVertex4dv,'glVertex4dv',\
	glVertex4f,'glVertex4f',\
	glVertex4fv,'glVertex4fv',\
	glVertex4i,'glVertex4i',\
	glVertex4iv,'glVertex4iv',\
	glVertex4s,'glVertex4s',\
	glVertex4sv,'glVertex4sv',\
	glVertexPointer,'glVertexPointer',\
	glViewport,'glViewport',\
	wglGetProcAddress,'wglGetProcAddress',\
	wglCopyContext,'wglCopyContext',\
	wglCreateContext,'wglCreateContext',\
	wglCreateLayerContext,'wglCreateLayerContext',\
	wglDeleteContext,'wglDeleteContext',\
	wglDescribeLayerPlane,'wglDescribeLayerPlane',\
	wglGetCurrentContext,'wglGetCurrentContext',\
	wglGetCurrentDC,'wglGetCurrentDC',\
	wglGetLayerPaletteEntries,'wglGetLayerPaletteEntries',\
	wglMakeCurrent,'wglMakeCurrent',\
	wglRealizeLayerPalette,'wglRealizeLayerPalette',\
	wglSetLayerPaletteEntries,'wglSetLayerPaletteEntries',\
	wglShareLists,'wglShareLists',\
	wglSwapLayerBuffers,'wglSwapLayerBuffers',\
	wglSwapMultipleBuffers,'wglSwapMultipleBuffers',\
	wglUseFontBitmapsA,'wglUseFontBitmapsA',\
	wglUseFontOutlinesA,'wglUseFontOutlinesA',\
	wglUseFontBitmapsW,'wglUseFontBitmapsW',\
	wglUseFontOutlinesW,'wglUseFontOutlinesW',\
	glDrawRangeElements,'glDrawRangeElements',\
	glTexImage3D,'glTexImage3D',\
	glBlendColor,'glBlendColor',\
	glBlendEquation,'glBlendEquation',\
	glColorSubTable,'glColorSubTable',\
	glCopyColorSubTable,'glCopyColorSubTable',\
	glColorTable,'glColorTable',\
	glCopyColorTable,'glCopyColorTable',\
	glColorTableParameteriv,'glColorTableParameteriv',\
	glColorTableParameterfv,'glColorTableParameterfv',\
	glGetColorTable,'glGetColorTable',\
	glGetColorTableParameteriv,'glGetColorTableParameteriv',\
	glGetColorTableParameterfv,'glGetColorTableParameterfv',\
	glConvolutionFilter1D,'glConvolutionFilter1D',\
	glConvolutionFilter2D,'glConvolutionFilter2D',\
	glCopyConvolutionFilter1D,'glCopyConvolutionFilter1D',\
	glCopyConvolutionFilter2D,'glCopyConvolutionFilter2D',\
	glGetConvolutionFilter,'glGetConvolutionFilter',\
	glSeparableFilter2D,'glSeparableFilter2D',\
	glGetSeparableFilter,'glGetSeparableFilter',\
	glConvolutionParameteri,'glConvolutionParameteri',\
	glConvolutionParameteriv,'glConvolutionParameteriv',\
	glConvolutionParameterf,'glConvolutionParameterf',\
	glConvolutionParameterfv,'glConvolutionParameterfv',\
	glGetConvolutionParameteriv,'glGetConvolutionParameteriv',\
	glGetConvolutionParameterfv,'glGetConvolutionParameterfv',\
	glHistogram,'glHistogram',\
	glResetHistogram,'glResetHistogram',\
	glGetHistogram,'glGetHistogram',\
	glGetHistogramParameteriv,'glGetHistogramParameteriv',\
	glGetHistogramParameterfv,'glGetHistogramParameterfv',\
	glMinmax,'glMinmax',\
	glResetMinmax,'glResetMinmax',\
	glGetMinmax,'glGetMinmax',\
	glGetMinmaxParameteriv,'glGetMinmaxParameteriv',\
	glGetMinmaxParameterfv,'glGetMinmaxParameterfv'

  import glu32,\
	 gluBeginCurve,'gluBeginCurve',\
	 gluBeginPolygon,'gluBeginPolygon',\
	 gluBeginSurface,'gluBeginSurface',\
	 gluBeginTrim,'gluBeginTrim',\
	 gluBuild1DMipmaps,'gluBuild1DMipmaps',\
	 gluBuild2DMipmaps,'gluBuild2DMipmaps',\
	 gluCylinder,'gluCylinder',\
	 gluDeleteNurbsRenderer,'gluDeleteNurbsRenderer',\
	 gluDeleteQuadric,'gluDeleteQuadric',\
	 gluDeleteTess,'gluDeleteTess',\
	 gluDisk,'gluDisk',\
	 gluEndCurve,'gluEndCurve',\
	 gluEndPolygon,'gluEndPolygon',\
	 gluEndSurface,'gluEndSurface',\
	 gluEndTrim,'gluEndTrim',\
	 gluErrorString,'gluErrorString',\
	 gluGetNurbsProperty,'gluGetNurbsProperty',\
	 gluGetString,'gluGetString',\
	 gluGetTessProperty,'gluGetTessProperty',\
	 gluLoadSamplingMatrices,'gluLoadSamplingMatrices',\
	 gluLookAt,'gluLookAt',\
	 gluNewNurbsRenderer,'gluNewNurbsRenderer',\
	 gluNewQuadric,'gluNewQuadric',\
	 gluNewTess,'gluNewTess',\
	 gluNextContour,'gluNextContour',\
	 gluNurbsCallback,'gluNurbsCallback',\
	 gluNurbsCurve,'gluNurbsCurve',\
	 gluNurbsProperty,'gluNurbsProperty',\
	 gluNurbsSurface,'gluNurbsSurface',\
	 gluOrtho2D,'gluOrtho2D',\
	 gluPartialDisk,'gluPartialDisk',\
	 gluPerspective,'gluPerspective',\
	 gluPickMatrix,'gluPickMatrix',\
	 gluProject,'gluProject',\
	 gluPwlCurve,'gluPwlCurve',\
	 gluQuadricCallback,'gluQuadricCallback',\
	 gluQuadricDrawStyle,'gluQuadricDrawStyle',\
	 gluQuadricNormals,'gluQuadricNormals',\
	 gluQuadricOrientation,'gluQuadricOrientation',\
	 gluQuadricTexture,'gluQuadricTexture',\
	 gluScaleImage,'gluScaleImage',\
	 gluSphere,'gluSphere',\
	 gluTessBeginContour,'gluTessBeginContour',\
	 gluTessBeginPolygon,'gluTessBeginPolygon',\
	 gluTessCallback,'gluTessCallback',\
	 gluTessEndContour,'gluTessEndContour',\
	 gluTessEndPolygon,'gluTessEndPolygon',\
	 gluTessNormal,'gluTessNormal',\
	 gluTessProperty,'gluTessProperty',\
	 gluTessVertex,'gluTessVertex',\
	 gluUnProject,'gluUnProject'