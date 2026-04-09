proc File.LoadBMP uses ebx,\
     path
    BMP_HEADER_LEN=54
    locals
        hFile dd NULL
        Header db BMP_HEADER_LEN dup(?)
        imgSize dd 0 
        pBuf  dd 0
        readen dd 0
        width dd 0
        height dd 0
    endl
    
    invoke CreateFile, [path],GENERIC_READ,FILE_SHARE_READ,NULL,\
        OPEN_EXISTING,FILE_ATTRIBUTE_NORMAL,NULL
    mov [hFile],eax
    _if eax == INVALID_HANDLE_VALUE
        invoke MessageBox, 0,errOpenFile,strError,MB_ICONERROR + MB_OK
        jmp .Return
    _end
    ;--- Прочитать заголовок ---
    lea ebx,[Header]
    invoke ReadFile, [hFile],ebx,BMP_HEADER_LEN,[readen],0
    _if ~ eax
        invoke MessageBox, 0,errReadFile,strError,MB_ICONERROR + MB_OK
        jmp .Return
    _end
    
    mov eax,[ebx+0Ah] ;data start offset
    invoke SetFilePointer, [hFile],eax,0,FILE_BEGIN
    
    mov eax,[ebx + 02h]
    mov [imgSize],eax
    mov edx,[ebx + 16h]
    mov [height],edx
    mov eax,[ebx + 12h]
    mov [width],eax
    
    _if [imgSize] == 0 
        mul edx ;eax - ширина; edx - высота
        mov edx,3
        mul edx
        mov [imgSize],eax
    _end
    ;--- Прочитать весь файл ---
    stdcall Mem.HeapAlloc, [hHeap],[imgSize]
    mov [pBuf], eax
    
    invoke ReadFile, [hFile],eax,[imgSize],[readen],0
    _if ~ eax
        invoke MessageBox, 0,errReadFile,strError,MB_ICONERROR + MB_OK
    _end
    
    invoke CloseHandle, [hFile]
    
    mov ecx,[width]
    mov edx,[height]
    mov eax,[pBuf]
.Return:
    ret
endp
