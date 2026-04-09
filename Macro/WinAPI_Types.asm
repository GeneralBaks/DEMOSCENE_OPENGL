WIN = 32
if WIN = 64 
    define UINT_PTR qword
    define LONG_PTR qword
else if WIN = 32 
    define UINT_PTR dword
    define LONG_PTR dword
end if 
define LPARAM LONG_PTR
define WPARAM UINT_PTR
define UINT dword
define PVOID dword
define HANDLE PVOID
define HWND HANDLE
