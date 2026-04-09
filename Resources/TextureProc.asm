proc Texture.Create uses ebx,\
    path
    locals
        texture dd 0
        pBuf dd 0
    endl
    
    lea ebx,[texture]
    invoke glGenTextures, 1,ebx
    invoke glBindTexture, GL_TEXTURE_2D,dword[ebx]
    
    invoke glTexParameteri, GL_TEXTURE_2D,GL_TEXTURE_WRAP_S,GL_REPEAT
    invoke glTexParameteri, GL_TEXTURE_2D,GL_TEXTURE_WRAP_T,GL_REPEAT
    invoke glTexParameteri, GL_TEXTURE_2D,GL_TEXTURE_MIN_FILTER,GL_LINEAR_MIPMAP_LINEAR
    invoke glTexParameteri, GL_TEXTURE_2D,GL_TEXTURE_MAG_FILTER,GL_NEAREST
    
    stdcall File.LoadBMP, [path]
    mov [pBuf],eax
    
    invoke glTexImage2D, GL_TEXTURE_2D,0,GL_RGB,ecx,edx,0,GL_BGR,GL_UNSIGNED_BYTE,eax
    invoke glGenerateMipmap, GL_TEXTURE_2D
    
    stdcall Mem.HeapFree, [pBuf]
    invoke glBindTexture, GL_TEXTURE_2D, 0
    
    mov eax,[texture]
.Return:
    ret
endp
