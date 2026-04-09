proc Shader.Create uses ebx esi esi,\
    ShaderProgAddr, vertexCode, fragmentCode
    locals
        vertexShader dd ?
        fragmentShader dd ?
        isShaderSuccess dd TRUE
        ShaderErrorInfo db 512 dup(0)
    endl
    
    lea edi,[ShaderErrorInfo]
    lea esi,[isShaderSuccess]
    lea ebx,[vertexShader]
    ;--- Вершинный шейдер ---
    invoke glCreateShader, GL_VERTEX_SHADER ; создаём новый объект-шейдер
    mov [ebx],eax
    invoke glShaderSource, dword[ebx],1,vertexShaderPtr,NULL ; указываем исходный код шейдера
    invoke glCompileShader, dword[ebx] 
    ; проверка ошибок
    invoke glGetShaderiv, dword[ebx],GL_COMPILE_STATUS,esi
    _if dword[esi] == FALSE
        invoke glGetShaderInfoLog, dword[ebx],SHADER_ERROR_INFO_LEN,\
            NULL,edi
        invoke MessageBoxA, 0, edi, strVertexShader, MB_ICONERROR + MB_OK
        jmp .Error
    _end
    ;--- Фрагментный шейдер ---
    lea ebx,[fragmentShader]
    invoke glCreateShader, GL_FRAGMENT_SHADER
    mov [ebx],eax
    invoke glShaderSource, dword[ebx],1,fragmentShaderPtr,NULL
    invoke glCompileShader, dword[ebx]
    
    invoke glGetShaderiv, dword[ebx],GL_COMPILE_STATUS,esi
    _if dword[esi] == FALSE
        invoke glGetShaderInfoLog, dword[ebx],SHADER_ERROR_INFO_LEN,\
            NULL,edi
        invoke MessageBoxA, 0, edi,strFragmentShader,MB_ICONERROR + MB_OK
        invoke glDeleteShader, [vertexShader]
        jmp .Error
    _end
    ;--- программа шейдер ---
    mov ebx,[ShaderProgAddr]
    invoke glCreateProgram ; создаём объект-программу шейдера
    mov dword[ebx],eax
    ; линкуем объекты-шейдеры в итоговую программу
    invoke glAttachShader, dword[ebx],[vertexShader]
    invoke glAttachShader, dword[ebx],[fragmentShader]
    
    invoke glLinkProgram, dword[ebx]
    
    invoke glGetShaderiv, dword[ebx],GL_LINK_STATUS,esi
    _if dword[esi] == FALSE
        invoke glGetProgramInfoLog, dword[ebx],SHADER_ERROR_INFO_LEN,\
            NULL,edi
        invoke MessageBoxA, 0, edi, strShaderProgram, MB_ICONERROR + MB_OK
        invoke glDeleteShader, [vertexShader]
        invoke glDeleteShader, [fragmentShader]
        jmp .Error
    _end
    
    invoke glDeleteShader, [vertexShader]
    invoke glDeleteShader, [fragmentShader]
    xor eax,eax
    jmp .Return
.Error:
    mov eax,ERR_SHADER_CMPL
.Return:
    ret
endp    

proc Shader.Use uses ebx,\
    Obj
    mov ebx,[Obj]
    invoke glUseProgram, dword[ebx]
    ret
endp
