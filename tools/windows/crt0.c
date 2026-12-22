// Startup shim for cross-linking without the MSVC runtime libraries: process entry, TLS
// directory, stack probe and the two printf-family wrappers ucrtbase.dll does not export.
typedef unsigned long long u64; typedef unsigned int u32;
extern int main(int, char **);
extern int _configure_narrow_argv(int); extern int _initialize_narrow_environment(void);
extern int *__p___argc(void); extern char ***__p___argv(void);
extern void exit(int); extern void *__acrt_iob_func(unsigned);
extern int __stdio_common_vfprintf(u64, void *, const char *, void *, __builtin_va_list);
extern int __stdio_common_vsprintf(u64, char *, u64, const char *, void *, __builtin_va_list);
int _fltused = 0x9875;
#pragma section(".tls", read, write)
#pragma section(".tls$ZZZ", read, write)
#pragma section(".CRT$XLA", read)
#pragma section(".CRT$XLZ", read)
#pragma section(".rdata$T", read)
u32 _tls_index = 0;
__declspec(allocate(".tls")) char _tls_start = 0;
__declspec(allocate(".tls$ZZZ")) char _tls_end = 0;
__declspec(allocate(".CRT$XLA")) void *const __xl_a = 0;
__declspec(allocate(".CRT$XLZ")) void *const __xl_z = 0;
struct tlsdir { void *start, *end, *index; const void *callbacks; u32 zero, characteristics; };
__declspec(allocate(".rdata$T")) const struct tlsdir _tls_used = { &_tls_start, &_tls_end, &_tls_index, &__xl_a + 1, 0, 0 };
__attribute__((naked)) void __chkstk(void) {
  __asm__("push %rcx\n push %rax\n cmp $0x1000, %rax\n lea 24(%rsp), %rcx\n jb 1f\n"
          "2: sub $0x1000, %rcx\n test %rcx, (%rcx)\n sub $0x1000, %rax\n cmp $0x1000, %rax\n ja 2b\n"
          "1: sub %rax, %rcx\n test %rcx, (%rcx)\n pop %rax\n pop %rcx\n ret\n");
}
int printf(const char *f, ...) { __builtin_va_list a; __builtin_va_start(a, f);
  int r = __stdio_common_vfprintf(0, __acrt_iob_func(1), f, 0, a); __builtin_va_end(a); return r; }
int snprintf(char *b, u64 n, const char *f, ...) { __builtin_va_list a; __builtin_va_start(a, f);
  int r = __stdio_common_vsprintf(2, b, n, f, 0, a); __builtin_va_end(a); return r; }
void mainCRTStartup(void) {
  _configure_narrow_argv(1); _initialize_narrow_environment();
  exit(main(*__p___argc(), *__p___argv()));
}
