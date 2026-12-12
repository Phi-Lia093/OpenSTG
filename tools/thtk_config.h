/* config.h for thtk, written by hand for the MinGW build.
 *
 * thtk normally gets this from CMake, which probes the compiler for struct packing, ssize_t
 * and the unlocked stdio functions. The probes are cheap, but the full thtk CMake project
 * also builds thanm, which needs bison -- and only thdat is wanted, to unpack th07.dat.
 *
 * The values below are what those probes report for i686-w64-mingw32 GCC: it has the
 * packing pragma and the attribute, no unistd.h or mmap, and the _nolock stdio family.
 */
#ifndef THTK_CONFIG_H_
#define THTK_CONFIG_H_

#define PRAGMA(x) _Pragma(#x)

/* GCC understands `#pragma pack(push,1)`, so this is the form the headers will use. */
#define HAVE_PACKING_PRAGMA_PUSH
#ifdef HAVE_PACKING_PRAGMA_PUSH
# define PACK_BEGIN PRAGMA(pack(push,1))
# define PACK_END PRAGMA(pack(pop))
#else
# define PACK_BEGIN
# define PACK_END
#endif

#define HAVE_PACKING_GNUC_ATTRIBUTE
#ifdef HAVE_PACKING_GNUC_ATTRIBUTE
#define PACK_ATTRIBUTE __attribute__((__packed__))
#else
#define PACK_ATTRIBUTE
#endif

/* No libpng: nothing thdat does needs it. */
/* #undef PNG_FOUND */

/* MinGW has no <sys/types.h>, <unistd.h> or mmap. off_t and ssize_t come from the CRT. */
#define HAVE_OFF_T
#define HAVE_SSIZE_T
#define HAVE_SSIZE_T_BASETSD
#if !defined(HAVE_SSIZE_T) && defined(HAVE_SSIZE_T_BASETSD)
# include <basetsd.h>
typedef SSIZE_T ssize_t;
#endif

/* #undef HAVE_UNISTD_H */
#ifndef HAVE_UNISTD_H
# define YY_NO_UNISTD_H
#endif

/* #undef HAVE_MMAP */
#define HAVE_FSTAT
/* #undef HAVE_SCANDIR */
#define HAVE_FILENO
/* #undef HAVE_CHDIR */
#define HAVE__CHDIR
/* #undef HAVE_PREAD */

/* The C runtime provides the non-locking stdio family under its own names. */
/* #undef HAVE_GETC_UNLOCKED */
/* #undef HAVE_FREAD_UNLOCKED */
/* #undef HAVE_FEOF_UNLOCKED */
/* MinGW's CRT has the _nolock getc family but not _fread_nolock/_fwrite_nolock, which are
 * MSVC-only. The plain calls are what it provides. */
/* #undef HAVE_GETC_UNLOCKED */
/* #undef HAVE_FREAD_UNLOCKED */
/* #undef HAVE_FEOF_UNLOCKED */
#define HAVE__GETC_NOLOCK
/* #undef HAVE__FREAD_NOLOCK */
#ifndef HAVE_GETC_UNLOCKED
# ifdef HAVE__GETC_NOLOCK
#  define getc_unlocked _getc_nolock
#  define putc_unlocked _putc_nolock
# else
#  define getc_unlocked getc
#  define putc_unlocked putc
# endif
#endif
#ifndef HAVE_FREAD_UNLOCKED
# ifdef HAVE__FREAD_NOLOCK
#  define fread_unlocked _fread_nolock
#  define fwrite_unlocked _fwrite_nolock
# else
#  define fread_unlocked fread
#  define fwrite_unlocked fwrite
# endif
#endif
#ifndef HAVE_FEOF_UNLOCKED
# define feof_unlocked feof
# if defined(HAVE_FILENO)
#  define fileno_unlocked fileno
# endif
#endif
#undef HAVE_GETC_UNLOCKED
#undef HAVE_FREAD_UNLOCKED
#undef HAVE_FEOF_UNLOCKED
#undef HAVE__GETC_NOLOCK
#undef HAVE__FREAD_NOLOCK

#ifdef _WIN32
# include <io.h>
# include <fcntl.h>
#endif

/* thtk's own headers include <thtk_export.h>; it only carries visibility attributes and a
 * Windows dllimport decoration when building a DLL. This is a static build. */
#ifndef THTK_EXPORT_H_
#define THTK_EXPORT_H_
#define THTK_EXPORT
#define THTK_NO_EXPORT
#endif

#define PACKAGE_NAME "thtk"
#define PACKAGE_VERSION "n/a"
#define PACKAGE_BUGREPORT ""

#endif
