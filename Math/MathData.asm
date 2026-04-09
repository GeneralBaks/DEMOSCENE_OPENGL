align 16
VEC_UP Vec 0.0,1.0,0.0,0.0 
align 16
IDENTITY_MTRX Mat4 1.0,0.0,0.0,0.0,\
                   0.0,1.0,0.0,0.0,\
                   0.0,0.0,1.0,0.0,\
                   0.0,0.0,0.0,1.0
align 16 
SIGN_MASK_4F: dd 80000000h
              dd 80000000h
              dd 80000000h
              dd 80000000h              

MASK_SIGN_1F: dd 80000000h
              dd 0
              dd 0
              dd 0
              
align 16
MASK_XYZ_ONLY:
    dd 0FFFFFFFFh, 0FFFFFFFFh, 0FFFFFFFFh, 00000000h
align 16
MASK_SIGN_XYZ:
    dd 80000000h, 80000000h, 80000000h, 00000000h
align 16 
ABS_MASK_4F:
    dd 7FFFFFFFh