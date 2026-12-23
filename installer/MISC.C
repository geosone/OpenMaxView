/*' $Header:   P:/PVCS/MAX/INSTALL/MISC.C_V   1.5   30 Jan 1996 12:30:56   BOB  $ */
/******************************************************************************
 *									      *
 * (C) Copyright 1991-95 Qualitas, Inc.  GNU General Public License version 3.		      *
 *									      *
 * MISC.C								      *
 *									      *
 * Miscellaneous INSTALL routines					      *
 *									      *
 ******************************************************************************/

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <direct.h>
#include <io.h>
#include <dos.h>
#include <graph.h>
#include <conio.h>
#include <stdarg.h>
#include <errno.h>
#include <ctype.h>
#include <fcntl.h>
#include <process.h>
#include <malloc.h>
#include <memory.h>
#include <sys\types.h>
#include <sys\stat.h>

#include "bioscrc.h"
#include "compile.h"
#include "common.h"
#include "commfunc.h"
#include "extn.h"
#include "intmsg.h"
#include "stackdlg.h"
#include "stacker.h"
#include "svga_inf.h"
#include "video.h"

#include "myalloc.h"

#define MISC_C
#include "instext.h"
#undef MISC_C

#ifndef PROTO
#include "misc.pro"
#include "drve.pro"
#include "install.pro"
#include "scrn.pro"
#include "files.pro"
#include "pd_sub.pro"
#endif

int		 config_done = NO;
static char	 mwork2[MAXPATH+1] = { 0 },
		 archive_fname[MAXPATH+1]; // d:\filename.ext,0

/********************************* GET_MEM **********************************/
// Calls my_malloc() for the requested size.  If successful, allocated memory
// is filled with NULL, otherwise call error(-1).
void *get_mem (size_t s)
{
  void *ret;

  if (ret = my_malloc (s))	memset (ret, 0, s);
  else				error (-1, MsgMallocErr, "get_mem");

  return (ret);
} // get_mem ()

/********************************* STR_MEM *********************************/
// Same as strdup(), but quits if no memory
char *str_mem (char *str)
{ return (strcpy (get_mem (strlen (str)+1), str)); }

/********************************* KEYWORD_PART ****************************/
// Returns keyword (DEVICE, INSTALL, SHELL, DOS, etc)
char *keyword_part (CFGTEXT *p)
{
  char buff[512],*tok1;

  strncpy (buff, p->text, sizeof(buff)-1);
  buff[sizeof(buff)-1] = '\0';
  tok1 = strtok (buff, ValPathTerms);

  if (tok1) {
	strcpy (mwork2, tok1);
	return (mwork2);
  } // Line is not blank
  else	return (NULL);

} // keyword_part ()

/********************************* PATH_PART *******************************/
// Returns the path part of a DEVICE, INSTALL, or SHELL= statement
// If it's 386LOAD, skip to the prog= argument.

/********************************* FNAME_PART *****************************/
// Returns the file basename.ext part of a DEVICE= or INSTALL= statement
// If it's 386LOAD, skip to the prog= argument.

/********************************* PRO_PART *******************************/
// Returns the pathname of the pro= file on the command line (if any).
// If none found, returns NULL.

//******************************** ARCHIVE ***********************************
// Construct an archive filename using the supplied extent number and return
// a pointer to archive_fname[0]
char *archive (int extent)
{
 sprintf (archive_fname, "%s%s.%d", source_subdir, OEM_ProdFile, extent);
 return (archive_fname);
} // archive ()

//******************************** ERROR ***************************************
void	 error ( int err_code, char *fmt, ...)
{
va_list  arg_ptr;
char	 buffer[160] = { 0 };

	 reset_video ();

	 va_start (arg_ptr, fmt);
	 vsprintf ( buffer, fmt, arg_ptr);
	 fprintf(stderr,buffer);
	 restore_path ();

	 exit ( err_code );

} // End ERROR


//*************************  Ensure trailing backslash	************************
void	 do_backslash ( char *temp )
{
int	len;

    len = strlen (temp);
    if (temp[len-1] != '\\') {
	temp[len] = '\\';
	temp[len+1] = 0;
    } // End IF

} // End do_backslash


#if REDUIT
//****************************** CALC_CRCINFO **********************************
#endif

//***************************** ADJUST_PFNE ************************************
int	 adjust_pfne ( char *pfne, char dfltdrv, WORD Mask )
{
	int	 rc = 0;		// Assume the best

	// Be sure the entry conforms to 'Mask' format
	_splitpath ( pfne, drv_drive, drv_dir, drv_fname, drv_ext );
	if ( *drv_drive == '\0' || (Mask & ADJ_DRIVE)) {
		// We always need a drive
		*drv_drive = dfltdrv;
		drv_drive[1] = ':';
		drv_drive[2] = '\0';
	}

	if ( Mask & ADJ_PATH ) {
		if ( *drv_dir == '\0' ) strcat ( drv_dir, "\\" );
		else if (!strchr ("/\\", *drv_dir)) {
		  char *psz;

		  psz = get_mem (_MAX_PATH+strlen(drv_dir)-2);
		  if (getcwd (psz, _MAX_PATH)) {
		    do_backslash (psz); // Add trailing backslash
		    strcat (psz, drv_dir); // Add relative directory
		    strcpy (drv_dir, psz+2); // ...and copy it back, skipping
					// leading D: from getcwd()
		  }
		  free (psz);

		} // Directory relative to current path
	}

	if ( Mask & ADJ_FNAME ) {
		if ( *drv_fname == '\0' ) rc = 1;  // Non-zero (error)
	}

	sprintf ( pfne, "%s%s%s%s",
		drv_drive, drv_dir, drv_fname, drv_ext );
	return ( rc );

} // End adjust_pfne

//******************************* EXEC_STRIPMGR ********************************
// Chain to STRIPMGR with /E scriptfile.
// Note that we first change to the STRIPMGR drive/directory so
// we don't run out of command line.
// We'll regain control when we're reinvoked with the /Y restorefile option.

//********************************* SCAN_MDA ***********************************
// Check from B000-B800 in 4KB blocks for RAM.	The original offset is A000.
// (B000 - A000)/4KB == 16, 16 + 32/4 == 24 ==> B800

//********************************* EXEC_MAXIMIZE ******************************

#if REDUIT
//****************************** PROFILE_ADD ***********************************
#endif

/******************************** NOT_MSDOS *********************************/
// TRUE on the DR-DOS kernels (Enhanced DR-DOS, SvarDOS) and FreeDOS:
// INT 21h AX=4452h answers 10xxh, AX=33FFh returns the FreeDOS kernel name

/******************************** CHECK_SHELL_SUB ***************************/
// Process lines for check_shell()

//******************************* CHECK_SHELL **********************************
// Make sure that the SHELL statement, if it exists, has a second path
// specified.  I'm not completely sure why we do this, but it may be
// because COMMAND.COM is reloaded more when 386LOAD is running because
// of the filler pattern corrupting the transient portion.  There's
// probably some DOS version out there that doesn't properly reload
// COMMAND.COM unless the reload path is specified...

/********************* WRITEFILES *****************************************/
// Write the CONFIG.SYS and 386MAX.PRO in memory to CONFIG.ADD and 386MAX.ADD
// Free the lists as we go so we'll have some room for the browser.
void writefiles (void)
{
  FILE	*f;
  CFGTEXT *p, *pn;
  PROTEXT *m, *mn;
  FILEDELTA *pF;

  pF = get_filedelta (con_dpfne);
  (void) get_outname (pF);	// Force creation of .ADD and backup names
  f = cfopen (pF->pszOutput, "w", 1);
  for (p = CfgSys; p; p = pn) {
	  cfputs (p->text, f);
	  pn = p->next;
	  free (p->text);
	  free (p);
  } // for all lines in CONFIG.SYS
  fclose (f);

  if (*pro_dpfne) {	// 386MAX's profile; Open MaxView has none
  pF = get_filedelta (pro_dpfne);
  (void) get_outname (pF);
  f = cfopen (pF->pszOutput, "w", 1);
  for (m = MaxPro; m; m = mn) {
	  cfputs (m->text, f);
	  mn = m->next;
	  free (m->text);
//	  free (m->keyword); // Doesn't get allocated?
	  free (m);
  } // for all lines in MAX.PRO
  fclose (f);
  } // profile

  // As long as we're freeing things up, let's lose INSTALL.CFG

} // writecfg ()

/********************* WARN_B8 () ***************************************/
// Return a value based on potential problems with recovering MDA buffer
// area.  Return values are defined as bits in common.h (VW_*)
// Calls to SVGA_VENDOR(), SVGA_MODEL(), and SVGA_MEMSIZE() must be
// made IN THAT ORDER until I can change the interface. -HG
unsigned int warn_b8 ( void )
{
 unsigned int rval = 0;
 int svendor, smodel;

 svendor = SVGA_VENDOR ();
 smodel = SVGA_MODEL ();
 if ((VGAMEM = SVGA_MEMSIZE ()) > 256 || svendor == STB || svendor == VESA) {

  switch (svendor) {

	case ATI:
		rval |= VW_NOSWAP;	// OK to recover MDA, but VGASWAP
		break;			// doesn't work with MACH32

	case TRIDENT:
		if (smodel == TRIDENT_8800)
		 rval |= VW_UNSAFE;	// Uses 128K segments by default
		else
		 rval |= VW_RISKY;
		break;

	case PARADISE:
	case GENOA:
		rval |= VW_RISKY;
		break;

	case STB:
		if (smodel == STB_ET4000 || smodel == STB_S3) {
			rval |= VW_UNSAFE;
		} else {
			rval |= VW_RISKY;
		}
		break;

	case VESA:
		if (smodel == VESA_128) rval |= VW_RISKY;
		// else fall through

	case VIDEO7:	// Fully bank switched
	case TSENG:	// Capable of linear addressing only in protected mode
	case CHIPS:	// Fully bank switched
	case AHEAD:	// Paged mode only
	case ORCHID:
	case CIRRUS:
	case DIAMOND:
	default:
		/* rval |= 0 */ ;

  } // switch (SVGA_VENDOR ()) ...

 } // > 256K

 return (rval);

} // warn_b8 ()

/************************** READ_DOSHELP *************************************/
// Read DOSHELP.ADD from the MAX/Move'EM directory.
// Parse lines and allocate DosHelpText.
// Return number of HELP ITEMS read (not lines - some items have >1 lines)

#ifdef STACKER
/************************** CHECK_ALTSUB *************************************/
// Called by check_altpath ().	If docopy, copy specified source file to
// identical path/filename on altdrive if the time/date is different.
// If missing is TRUE, copy even if destination file does not exist.
// Return the rounded up size of the destination file.
DWORD check_altsub (char *src, char altdrive, BOOL missing, BOOL docopy)
{
 char dest[MAXPATH+1];
 int srcH,destH;
 unsigned int srcT, srcD, destT, destD;
 DWORD fsize = 0L;

 strcpy (dest, src);
 dest[0] = altdrive;

 srcH = open (src, O_RDONLY);
 destH = open (dest, O_RDONLY);

 if (srcH != -1) {
	_dos_getftime (srcH, &srcD, &srcT);
	close (srcH);
 }

 if (destH != -1) {
	_dos_getftime (destH, &destD, &destT);
	fsize = lseek (destH, 0L, SEEK_END); // Get file size in bytes
	fsize = (fsize + 4096L-1) & ~(4096L-1); // Round up in blocking units
	close (destH);
 }
 else if (!missing) return (0L);
 if (srcH == -1 && docopy) return (0L); // Nothing to copy

 if ((destH == -1 || srcT != destT || srcD != destD) && docopy) {
	(void) copy (src, dest);
 }

 return (fsize);

} // check_altsub ()
#endif // ifdef STACKER

#ifdef STACKER
/**************************** CHECK_ALTFILES ********************************/
// Check specified file(s) and copy from dest_subdir to AltDir on drive altdrive
// Return total space occupied on destination.
DWORD check_altfiles (char *fmt, char *arg1, char *arg2,
			char altdrive, int attr, BOOL docopy)
{
 char temp[MAXPATH+1];
 struct find_t find_str;
 DWORD fsize = 0L;

 sprintf (temp, fmt, arg1, arg2);

 if (!_dos_findfirst (temp, attr, &find_str)) {

	do {
		if (!stricmp (find_str.name, DOSNAME ".hlp")) continue;
		sprintf (temp, "%s%s", dest_subdir, find_str.name);
		fsize += check_altsub (temp, altdrive, attr&_A_RDONLY, docopy);
	} while (!_dos_findnext (&find_str));

 } // Found file(s)

 return (fsize);

} // check_altfiles ()
#endif // ifdef STACKER

#ifdef STACKER
/*************************** CHECK_ALTPATH ************************************/
// Check AltPath (if SwappedDrive) for any files to be copied over in a split
// installation.  Source of copy is dest_subdir for all except CONFIG.SYS,
// AUTOEXEC.BAT, and 386MAX.PRO, which are copied to the corresponding path
// on the AltPath drive.
// Files are:
// CONFIG.SYS
// AUTOEXEC.BAT
// 386MAX.PRO
// dest_subdir\386MAX.SYS
// dest_subdir\XLAT.COM
// dest_subdir\@xxxx.BCF
// dest_subdir\386MAX.VXD
// dest_subdir\386LOAD.SYS
// dest_subdir\386LOAD.CFG
// dest_subdir\QCACHE.WIN
// dest_subdir\EXTRADOS.MAX
// dest_subdir\*.PRO
// dest_subdir\*.LOD
// Any other files existing in AltPath with a different time/date stamp
DWORD CopyMax2Size;
DWORD check_altpath (BOOL docopy)
{
 static char Altfmt1[] = "%s%s";	// static: constant address (OpenWatcom)
#if REDUIT
 static char bcftext[5];
#endif
 char	fdrive[_MAX_DRIVE],
	fdir[_MAX_DIR],
	fname[_MAX_FNAME],
	fext[_MAX_EXT];
 char *Altfmts[][2] = {
	{Altfmt1, NULL},		// 386max.sys (OEM_FileName, set below)
	{Altfmt1, MAX_XLAT},		// XLAT.COM
#if REDUIT
	{"%s@%s.BCF", bcftext},         // @xxxx.BCF
#endif
	{"%s%s.VXD", NULL},             // 386MAX.VXD (OEM_ProdFile)
	{"%s%s.SYS", NULL},             // 386LOAD.SYS (OEM_LoadBase)
	{"%s%s.CFG", NULL},             // 386LOAD.CFG (OEM_LoadBase)
	{Altfmt1, QCACHE_WIN},		// QCACHE.WIN
	{"%s%s", MAX_HARPO_EXE},        // EXTRADOS.MAX
	{"%s%s.PRO", "*"},              // *.PRO (386SWAT, EXTRADOS)
	{"%s%s.LOD", "*"},              // *.LOD
	{NULL, NULL}
 };

 int i;
 DWORD fsize = 0L;

 // OpenWatcom: no variables in the initializer above
 i = 0;
 Altfmts[i][1] = OEM_FileName;
 i += 2;
#if REDUIT
 i++;
#endif
 Altfmts[i++][1] = OEM_ProdFile;
 Altfmts[i++][1] = OEM_LoadBase;
 Altfmts[i][1] = OEM_LoadBase;

 CopyMax2Size = 0L;

 if (SwappedDrive < 1)	return (fsize);

 // Ensure that directory exists.  set_maxdir() will do this recursively.
 *AltDir = CopyMax1;
 if (docopy) {
	(void) set_maxdir (AltDir);
	if (CopyMax2) {
	  *AltDir = CopyMax2;
	  (void) set_maxdir (AltDir);
	} // Other alternate drive exists
 } // We're copying files

 do_backslash (AltDir);

 // Handle special cases first
 if (*con_dpfne && CopyBoot) {
	fsize += check_altsub (con_dpfne, CopyBoot, TRUE, docopy);
 } // Update CONFIG.SYS

 if (*pro_dpfne && CopyMax1) {
	fsize += check_altsub (pro_dpfne, CopyMax1, TRUE, docopy);
 } // Update MAX profile

 if (*StartupBat && CopyBoot) {
	// Only copy startup batch file if it's in the root directory
	_splitpath (StartupBat, fdrive, fdir, fname, fext);
	if (!strcmp (fdir, "\\")) fsize += check_altsub (StartupBat, CopyBoot, TRUE, docopy);
 } // Update AUTOEXEC.BAT

#if REDUIT
 sprintf (bcftext, "%04x", BIOSCRC);    // Convert CRC to string
#endif

 for (i=0; Altfmts[i][0]; i++) {

	fsize += check_altfiles (Altfmts[i][0], dest_subdir, Altfmts[i][1], CopyMax1,
		_A_ARCH|_A_RDONLY, docopy);

	if (CopyMax2) {
		CopyMax2Size += check_altfiles (Altfmts[i][0], dest_subdir,
			Altfmts[i][1], CopyMax2, _A_ARCH|_A_RDONLY, docopy);
	}

 } // for ();

 // Now check all programs found in AltDir.  We won't try to
 // overwrite anything that's read-only.  Note that we won't add
 // these to our count of existing files; these have already been
 // counted, or have nothing to do with the basic files that need
 // to be there.
 *AltDir = CopyMax1;
 (void) check_altfiles ("%s%s", AltDir, "*.*", *AltDir, _A_NORMAL, docopy);

 if (CopyMax2) {
	*AltDir = CopyMax2;
	(void) check_altfiles ("%s%s", AltDir, "*.*", *AltDir, _A_NORMAL, docopy);
 }

 return (fsize);

} // check_altpath ()
#endif // ifdef STACKER
