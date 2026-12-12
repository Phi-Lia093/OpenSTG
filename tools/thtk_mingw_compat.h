/* MinGW compatibility shims for thtk.
 *
 * thtk targets glibc and MSVC. Two things it uses are not visible under MinGW out of the
 * box:
 *
 *   fileno_unlocked  glibc/MSVC extension; MinGW's CRT has only _fileno. thtk's own
 *                    config.h maps fileno_unlocked to fileno for this platform, which is
 *                    declared by <stdio.h> and works.
 *   _get_osfhandle   exported by the CRT, but declared in <io.h> only inside the _POSIX
 *                    area that a plain -std=gnu11 build does not select.
 *
 * Force-included ahead of every thtk translation unit, so the upstream sources are not
 * edited.
 */
#ifndef THTK_MINGW_COMPAT_H
#define THTK_MINGW_COMPAT_H

#ifdef _WIN32

#include <stdint.h>
#include <io.h>
#include <stdio.h>

/* The CRT exports this; only the declaration is conditional. */
intptr_t _get_osfhandle(int fd);

#endif /* _WIN32 */

#endif /* THTK_MINGW_COMPAT_H */
