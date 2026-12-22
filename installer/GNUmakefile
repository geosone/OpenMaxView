# Open MaxView's installer:  a fork of Open 386MAX's SETUPDOS (INSTALL/),
# built with 386MAX's tool chain and its QUILIB, HELPENG and VERLIB.
#   make -C installer OUT=<dir for objects> BINDIR=<dir for the program>
# (the top level GNUmakefile does that, see "installer")
MAXROOT  ?= $(abspath ../../Open386MAX)
ROOT     := $(MAXROOT)
PROJ     := MAXVIEW-INSTALL
SRCDIRS  := .
ASMINC   := . $(MAXROOT)/INCLUDE $(MAXROOT)/INC $(MAXROOT)/386MAX $(MAXROOT)/MAXIMIZE $(MAXROOT)/QUILIB
CASEMAP  := mx
CMODEL   := l
DEFS     := MODEL=LARGE BETA=0 ASYS=0 C700
CDEFS    := MAXIB
PRODEFS  := PROTO CVDBG UPDATE=1 REDUIT=1 WINDOWS30=1
PROGS    := SETUP.EXE

SETUP.EXE_OBJS := DRVE.OBJ FILES.OBJ INPRINT.OBJ INSTALL.OBJ MISC.OBJ SCRN.OBJ \
	PD_SUB.OBJ VERSDATA.OBJ VERSRET.OBJ EXPLODE.OBJ \
	MULTIME.OBJ VERSBETA.OBJ INS_POS.OBJ UNATTEND.OBJ ZZTAIL.OBJ
SETUP.EXE_LIBS  := $(MAXROOT)/build/QUILIB/LQUILIBR.LIB $(MAXROOT)/build/HELPENG/LHELP.LIB \
	$(MAXROOT)/build/VERLIB/VERL.LIB
SETUP.EXE_STACK := 8192

PROS := DRVE.PRO FILES.PRO INPRINT.PRO INSTALL.PRO MISC.PRO SCRN.PRO \
	EXPLODE.PRO

include $(MAXROOT)/linux/mk/dos.mk

# Help file SETUP.HLP: QuickHelp database from the RTF sources in help/,
# built with Open 386MAX's qhelp.py (as DOSHELP does for SETUPDOS).
HELPSRC := help/IN_H_HLP.RUS:69 help/IN_S_HLP.RUS:33 help/IN_M_HLP.RUS:52 \
           help/IN_L_HLP.RUS:69 help/IN_Q_HLP.RUS:19
$(BINDIR)/SETUP.HLP: $(foreach s,$(HELPSRC),$(firstword $(subst :, ,$(s)))) help/HMAKEL.C
	mkdir -p $(BINDIR)
	python3 $(MAXROOT)/linux/tools/qhelp.py build $@ help/HMAKEL.C $(HELPSRC)

all: $(BINDIR)/SETUP.HLP
