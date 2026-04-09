proc GetNewGLProc uses esi edi
    mov esi,NewGLFuncAddr
    mov edi,NewGLFuncName
    
.GetAddr:    
    movzx eax,byte[edi]
    test eax,eax
    jz .Return

    invoke wglGetProcAddress,edi
    mov [esi],eax
    add esi,4
    
    xor eax,eax
    
    mov ecx,0FFFFFFFFh
    repne scasb
    
    jmp .GetAddr
.Return:
    ret
endp
