; Не для смертных.
; Я не пытался сделать это читаемым — так что, удачи.

; +----------------------------------+
; |  _____  *    _  _  +-+ +-+ +-+   |
; | |_   _|/ \  |_|| | |A| |S| |M|   |
; |   | | / _ \ | || | +-+ +-+ +-+   |
; |   | |/ ___ \| || |__             |
; |   |_/_/   \_|_||____| 0xB16B00B5 |
; +----------------------------------+

; ========== SYNTAX OVERVIEW ==========
; Поддержка циклов (_cycle, _for, _while, _repeat), условий (_if, _elseif, _else), switch/case
; Все конструкции завершаются _end или спец. макросами (_endfor, _endif и т.п.)
; Поддержка _break для выхода из любого(почти) цикла
;=========SYNTAX=============
;_cycle number 
;... 
;_endncycle(_end) +_break
;- - - - - - - - - - - - - 
;_for reg/mem = val : cond : step
;... 
;_endfor(_end) +_break
;- - - - - - - - - - - - - 
;_for reg/mem = val to/downto val
;... 
;_endfor(_end) +_break
;- - - - - - - - - - - - - 
;_if cond
;... 
;_elseif cond
;... 
;_else 
;... 
;_endif(_end)
;- - - - - - - - - - - - - 
;_if cond jmp lable
;- - - - - - - - - - - - - 
;_while cond
;... 
;_endwhile(_end) +break
;- - - - - - - - - - - - - 
;_repeat 
;... 
;_until cond +break
;- - - - - - - - - - - - - 
;_switch val 
;_case a 
;... 
;_case b 
;... 
;_endswitch(_end)
;- - - - - - - - - - - - - 
;_mcall obj:method
;==========FACTS============
; 1)for all cond: 
; a > b, a <= b, a != b, ...
; transform to instructions
; cmp a,b j(cond) lable

loop_depth = 0 ; вложеность _cycle

; ========== BASIC CYCLE MACRO ==========
; Реализует loop
; Использует регистр CX как счетчик
macro _loop iter {
    local ..end
    lst_loop_end equ ..end ; Для _break
    
    if ~ iter eq
        mov ecx,iter
    end if
    
    local .loop
    curloop equ .loop ; Для команды loop
    
    curloop: ; Начало цикла
    
    _end_ equ _loop_ ; Для универсального _end
}

macro _endloop {
    loop curloop ; Повтор цикла
     
    lst_loop_end: ; Метка выхода
    
    ; Очищаем временные метки
    restore lst_loop_end
    restore curloop
    restore _end_
}

; ========= FOR =============
; Только С стиль, зато может 
; генерировать inc, dec, add, sub.
macro _for param* {
    local ..begpos, ..endpos
    beg equ ..begpos ; Метка начала цикла
    lst_loop_end equ ..endpos ; Метка выхода
    
    define definstr 0
    define defvar 0
    
    match assign:cond:step, param \{
        match var == num, assign \\{
            mov var,num
            for_var equ var
            define defvar 1
        \\}
        
        match =0 var,defvar assign \\{
            for_var equ var
            define defvar 1
        \\}
    
        beg:
        
        gen_cmp_jmp_rev cond,lst_loop_end
        
        match =0 =- =1, definstr step \\{
            define definstr dec
        \\}
        
        match =0 =1, definstr step \\{
            define definstr inc
        \\}
        
        match =0 =- num, definstr step \\{
            define definstr sub
            for_num equ num
        \\}
        
        match =0 num, definstr step \\{
            define definstr add
            for_num equ num
        \\}
    \}

    _end_ equ _for_ ; Для универсального _end
}

macro _endfor {
    match =inc,definstr \{
        inc for_var
    \}
    
    match =dec,definstr \{
        dec for_var
    \}
    
    match =sub,definstr \{
        sub for_var,for_num
        restore for_num
    \}
    
    match =add,definstr \{
        add for_var,for_num
        restore for_num
    \}
    
    jmp beg         ; Следующая итерация
    lst_loop_end:   ; Выход
    
    restore for_var
    restore beg
    restore lst_loop_end
    restore _end_
}

; ========== PRINT ==========
macro _print [string] {
        mov ah,9
        if ~ string eq
            mov dx,string
        end if
        int 21h
}

; ========== COMPARE GENERATORS ==========
; Простая генерация сравнения и перехода
; Реализация сравнений: ==, ~=, >=, <=, >, <
; с генерацией соответствующих jmp-инструкций
macro gen_cmp_jmp param,lbl {
    local def
    define def 0
    
    match =0 =zf ==== =1,def param \{
        jz lbl
        define def 1
    \}
    
    match =0 =zf ==== =0,def param \{
        jnz lbl
        define def 1
    \}
    
    match =0 arg1 ==== =0,def param \{
        if arg1 eqtype eax
            test arg1,arg1
        else 
            cmp arg1,0
        end if
        jz lbl
        define def 1
    \}
    
    match =0 arg1 =~== =0,def param \{
        if arg1 eqtype eax
            test arg1,arg1
        else 
            cmp arg1,0
        end if
        jnz lbl
        define def 1
    \}
    
    match =0 arg1 ==== arg2,def param \{
        cmp arg1, arg2
        je lbl
        define def 1
    \}
    
    match =0 arg1 =~== arg2,def param \{
        cmp arg1, arg2
        jne lbl
        define def 1
    \}
    
    match =0 arg1 =>== arg2,def param \{
        cmp arg1, arg2
        jge lbl
        define def 1
    \}
    
    match =0 arg1 =<== arg2,def param \{
        cmp arg1, arg2
        jle lbl
        define def 1
    \}
    
    match =0 arg1 => arg2,def param \{
        cmp arg1, arg2
        jg lbl
        define def 1
    \}
    
    match =0 arg1 =< arg2,def param \{
        cmp arg1, arg2
        jl lbl
        define def 1
    \}
    
    match =0 =~ arg1,def param \{
        if arg1 eqtype eax
            test arg1,arg1
        else 
            cmp arg1,0
        end if
        jnz lbl
        define def 1
    \}
    
    match =0 arg1,def param \{
        if arg1 eqtype eax
            test arg1,arg1
        else 
            cmp arg1,0
        end if
        jnz lbl
        define def 1
    \}
}

; Инвертированная версия (для if и условий в цикле)
macro gen_cmp_jmp_rev param,lbl {
    local def
    define def 0
    
    match =0 =zf ==== =1,def param \{
        jnz lbl
        define def 1
    \}
    
    match =0 =zf ==== =0,def param \{
        jz lbl
        define def 1
    \}
    
    match =0 arg1 ==== =0,def param \{
        if arg1 eqtype eax
            test arg1,arg1
        else 
            cmp arg1,0
        end if
        jnz lbl
        define def 1
    \}
    
    match =0 arg1 =~== =0,def param \{
        if arg1 eqtype eax
            test arg1,arg1
        else 
            cmp arg1,0
        end if
        jz lbl
        define def 1
    \}
    
    match =0 arg1 ==== arg2,def param \{
        cmp arg1, arg2
        jne lbl
        define def 1
    \}
    
    match =0 arg1 =>== arg2,def param \{
        cmp arg1, arg2
        jl lbl
        define def 1
    \}
    
    match =0 arg1 =<== arg2,def param \{
        cmp arg1, arg2
        jg lbl
        define def 1
    \}
    
    match =0 arg1 =~== arg2,def param \{
        cmp arg1, arg2
        je lbl
        define def 1
    \}
    
    match =0 arg1 => arg2, def param \{
        cmp arg1, arg2
        jle lbl
        define def 1
    \}
    
    match =0 arg1 =< arg2, def param \{
        cmp arg1, arg2
        jge lbl
        define def 1
    \}
    
    
    match =0 =~ arg1,def param \{
        if arg1 eqtype eax
            test arg1,arg1
        else 
            cmp arg1,0
        end if
        jnz lbl
        define def 1
    \}
    
    match =0 arg1,def param \{
        if arg1 eqtype eax
            test arg1,arg1
        else 
            cmp arg1,0
        end if
        jz lbl
        define def 1
    \}
}

; ========== IF / ELSE / ELSEIF ==========
; Простая поддержка if/elseif/else
macro _if param* {
    local ..end, ..if_local, isdef
    
    if_fin equ ..end     ; Метка конца блока
    curif equ ..if_local ; Текущая метка
     
    define has_else FALSE
    define isdef FALSE
    ; Форма с переходом: _if cond jmp label
    match =FALSE cond =jmp lbl, isdef param \{
        gen_cmp_jmp cond,lbl
        
        define isdef TRUE
    \}
    
    ; Обычная форма if
    match =FALSE cond, isdef param \{
        gen_cmp_jmp_rev cond,curif ; Инвертированное условие
        _end_ equ _if_
        
        define isdef TRUE
    \}
}

; Блок else
; ВНИМАНИЕ!!! Он хреново работает(или я уже пофиксил? Хз)
macro _else {
    jmp if_fin ; Пропускаем блок else
    curif:     ; Продолжение if
    restore curif
    
    define has_else TRUE
}

; Блок elseif
macro _elseif param* {
    local ..if_local
    jmp if_fin ; Пропускаем следующий блок
    
    curif:
    restore curif
    curif equ ..if_local
    
    match cond ,param \{
        gen_cmp_jmp_rev cond,curif ; Проверка нового условия
    \}
}

; Конец условного блока
macro _endif {
    match =FALSE, has_else \{
        curif:
        restore curif
    \}
    
    if_fin:
    restore has_else
    restore if_fin
    restore _end_
}

; ========== WHILE LOOP ==========
macro _while param* {
    local ..beg,..end
    bwhl equ ..beg 
    lst_loop_end equ ..end
    
    bwhl:
    match cond,param \{
        gen_cmp_jmp_rev cond,lst_loop_end
    \}  
    _end_ equ _while_
}

macro _endwhile {
    jmp bwhl
    lst_loop_end:
    
    restore bwhl
    restore lst_loop_end
    restore _end_
}

; ========== REPEAT-UNTIL ==========
macro _repeat {
    local ..rep, ..end  
    rep_beg equ ..rep 
    lst_loop_end equ ..end
    
    rep_beg:
}

macro _until param* {
    match cond,param \{
        gen_cmp_jmp_rev cond,rep_beg
    \}
    
    lst_loop_end:
    
    restore rep_beg
    restore lst_loop_end 
}

; ========== SWITCH-CASE ==========
macro _switch arg* {
    define sw_depth 0
    
    local ..curcase, ..end
    case_lbl equ ..curcase
    sw_end equ ..end 
    
    solution equ arg
    _end_ equ _switch_
}

macro _case val* {
    match =1 , sw_depth \{
        jmp sw_end
    \}

    define sw_depth 1

    case_lbl:
    restore case_lbl
    
    local ..curcase
    case_lbl equ ..curcase
    
    cmp solution, val
    jne case_lbl
}

macro _standart {
    match =1 , sw_depth \{
        jmp sw_end
    \}
    ; ABOBA
    define sw_depth 1
    
    case_lbl:
    restore case_lbl
    
    local ..curcase
    case_lbl equ ..curcase
    
}

macro _endswitch {  
    case_lbl:
    sw_end: 
    
    restore case_lbl
    restore solution
    restore sw_end
    restore _end_
}


; ========== GENERIC END ==========
; Универсальный end
macro _end {
    local def
    define def 0
    match =0 =_loop_, def _end_ \{
        _endloop
        define def 1
    \}
    match =0 =_for_, def _end_ \{
        _endfor
        define def 1
    \}
    match =0 =_if_, def _end_ \{
        _endif 
        define def 1
    \}
    match =0 =_switch_, def _end_ \{
        _endswitch
        define def 1
    \}
    match =0 =_while_, def _end_ \{
        _endwhile
        define def 1
    \}
}

; ========== BREAK ==========
macro _break { jmp lst_loop_end }  ; Выход из цикла

; ========== UTILS ==========
; Ни разу не использовал, но надо было бы
struc PascalString data{
    local .length
    db .length
    . db data
    .length = $ - . - 1
}

; ========== STRUCTURE HELPERS ==========
; Используется для вызова методов
macro mcall obj, method, var{
    if ~ var eq
        stdcall [obj#.#method], obj, var
    else
        stdcall [obj#.#method], obj
    end if
}

macro _mcall param,var {
    match obj:method , param \{
        mcall obj, method, <var>
    \}
}

macro _string name*, params*, strings 
{
    ;display 'Генерируется строка: ', `name, 10, 13
    name _struc_string <params>, <strings>
}
; Основная логика генерации строки
struc _struc_string params, strings 
{
    local char_type, data_size, data_directive
    local byte_count, max_byte_count, char_count, max_char_count, \
        real_byte_count, additional_size ; Значение метаданных
    local f_b, f_max_b, f_c, f_max_c ; флаги метаданных
        
    f_b     equ SF_NONE
    f_max_b equ SF_NONE
    f_c     equ SF_NONE
    f_max_c equ SF_NONE
        
    _string@pars_params <params>, data_directive, data_size, \
        byte_count, max_byte_count, char_count, max_char_count, \
        f_b, f_max_b, f_c, f_max_c
    
    _string@generate_fields ., \
        byte_count, max_byte_count, char_count, max_char_count, \
        f_b, f_max_b, f_c, f_max_c
    
    if ~ <strings> eq 
        if data_directive eq du
            . du strings
        else if data_directive eq db
            . db strings
        end if
    end if
    
    real_byte_count = $ - .

    ; Автоматически вычисляем размеры
    if ~ f_b eq SF_FIELD_AND_NUM
        byte_count = real_byte_count
    end if
    
    if f_max_b eq SF_FIELD
        max_byte_count = real_byte_count
    end if
    
    if f_c eq SF_FIELD
        char_count = real_byte_count / data_size
    end if
    
    if f_max_c eq SF_FIELD
        max_char_count = max_byte_count / data_size
    end if
    
    ; Если есть 2 максимума, то приравниваем оба к наименьшему значению
    if ~ f_max_b eq SF_NONE & ~ f_max_c eq SF_NONE 
        if max_char_count * data_size <> max_byte_count 
            max_byte_count = max_char_count * data_size
        end if
    end if
    
    if f_max_b eq SF_FIELD_AND_NUM | f_max_c eq SF_FIELD_AND_NUM  
        additional_size = max_byte_count - real_byte_count
        if data_directive eq du
            du additional_size dup (?)
        else if data_directive eq db
            db additional_size dup (?)
        end if
    end if 
    
    if data_directive eq du
        du 0
    else if data_directive eq db
        db 0
    end if
}
; Парсим параметры строки
macro _string@pars_params params, data_directive, data_size, \
    byte_count, max_byte_count, char_count, max_char_count, \
    f_b, f_max_b, f_c, f_max_c
{
    local s 
    define s == ; Сделано на тот случай, если захочется поменять = 

    ; Обрабатываем все указаные флаги. 
    ; Такая обработка позволяет указывать флаги в произвольном порядке.
    
    irp param, params \{
        ; Определяем тип символа
        
        match =type s type_char, param \\{
            match =char, type_char \\\{
                data_directive equ db
                data_size equ 1
            \\\}
            match =wchar_t, type_char \\\{
                data_directive equ du
                data_size equ 2
            \\\}
        \\}
        ; Определяем создавать ли поле, если создавать то
        ; брать указанное значение или определять автоматически.
        match =size s num, param \\{
            f_b equ SF_FIELD_AND_NUM
            byte_count equ num 
        \\}
        match =size, param \\{
            f_b equ SF_FIELD
        \\}
        
        match =max_size s num, param \\{
            f_max_b equ SF_FIELD_AND_NUM
            max_byte_count equ num 
        \\}
        match =max_size, param \\{
            f_max_b equ SF_FIELD
        \\}
        
        match =len s num, param \\{
            f_c equ SF_FIELD_AND_NUM
            char_count equ num 
        \\}
        match =len, param \\{
            f_c equ SF_FIELD
        \\}
        
        match =max_len s num, param \\{
            f_max_c equ SF_FIELD_AND_NUM
            max_char_count equ num 
        \\}
        match =max_len, param \\{
            f_max_c equ SF_FIELD
        \\}
    \}    
}

; Генерируем поля на основезначений флагов (переменные с приставкой f)
macro _string@generate_fields name, \
    byte_count, max_byte_count, char_count, max_char_count, \
    f_b, f_max_b, f_c, f_max_c
{             
    if ~f_b eq SF_NONE
        name#.size dd byte_count
    end if
    if ~ f_max_b eq SF_NONE
        name#.max_size dd max_byte_count
    end if
    if ~ f_c eq SF_NONE
        name#.len dd char_count
    end if 
    if ~ f_max_c eq SF_NONE
        name#.max_len dd max_char_count
    end if
}

macro _sizeof name 
{
    sizeof.#name = $ - name
}