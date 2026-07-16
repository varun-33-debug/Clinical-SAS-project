/* Adapted from "sas demography project.sas" (varun-33-debug/Clinical-SAS-project).
 * Original derives the SDTM EX (Exposure) domain from a raw Excel export
 * via PROC IMPORT against a hardcoded local path. Jenner has no filesystem
 * access to that path, so this bundle substitutes a small inline DATALINES
 * step (EX) with the same column shape as the source workbook's EX sheet
 * (VISIT DSDT DSDTM DOSTP DOSE DOSEN TRT SITE STUDY SUBJID ROUTE FREQ
 * FAST), then runs the repo's own EX1/EX2 -> PROC SORT -> MERGE BY logic
 * unmodified: each subject's Period-1 dose defines RFXSTDTC/TRT1, their
 * Period-2 dose defines RFXENDTC/TRT2, and the two are combined with a
 * BY-group MERGE (IN=A IN=B, "IF A OR B") that also backfills a missing
 * RFXENDTC from RFXSTDTC for subjects only seen in one period.
 */

data EX;
  length VISIT $10 DOSTP $10 DOSE $10 DOSEN $20 TRT $4 STUDY $10 SUBJID $10 ROUTE $10 FREQ $10 FAST $4;
  informat DSDT date9.;
  format DSDT date9.;
  input VISIT $ DSDT :date9. DSDTM DOSTP $ DOSE $ DOSEN $ TRT $ SITE $ STUDY $ SUBJID $ ROUTE $ FREQ $ FAST $;
  datalines;
Period-1 22OCT2018 0.375 TABLET 10mg Oxybutynin REF 1 009/01 S1 oral once yes
Period-2 22NOV2018 0.375 TABLET 10mg Oxybutynin TES 1 009/01 S1 oral once yes
Period-1 22OCT2018 0.376389 TABLET 10mg Oxybutynin TES 1 009/01 S2 oral once yes
Period-2 22NOV2018 0.376389 TABLET 10mg Oxybutynin REF 1 009/01 S2 oral once yes
Period-1 22OCT2018 0.379167 TABLET 10mg Oxybutynin TES 1 009/01 S4 oral once yes
Period-1 22OCT2018 0.380556 TABLET 10mg Oxybutynin REF 1 009/01 S5 oral once yes
Period-2 22NOV2018 0.380556 TABLET 10mg Oxybutynin TES 1 009/01 S5 oral once yes
Period-1 22OCT2018 0.381944 TABLET 10mg Oxybutynin TES 1 009/01 S6 oral once yes
;
run;

DATA EX1;
SET  EX;
STUDYID=STRIP(STUDY);
DOMIN='EX';
SITEID=STRIP(SITE);
SUBJID=STRIP(SUBJID);
USUBJID=STRIP(STUDYID)||'-'||STRIP(SITEID)||'-'||STRIP(SUBJID);
RFXSTDTC=PUT(INPUT(PUT(DSDT,date9.),date9.),IS8601DA.)||'T'||PUT(DSDTM,TOD8.);
IF VISIT='Period-1';
TRT1=TRT;
KEEP USUBJID RFXSTDTC TRT1;
RUN;
DATA EX2;
SET EX;
STUDYID=STRIP(STUDY);
DOMIN='EX';
SITEID=STRIP(SITE);
SUBJID=STRIP(SUBJID);
USUBJID=STRIP(STUDYID)||'-'||STRIP(SITEID)||'-'||STRIP(SUBJID);
RFXENDTC=PUT(INPUT(PUT(DSDT,date9.),date9.),IS8601DA.)||'T'||PUT(DSDTM,TOD8.);
IF VISIT='Period-2';
TRT2=TRT;
KEEP USUBJID RFXENDTC TRT2;
RUN;
PROC SORT DATA=EX1; BY USUBJID; RUN;
PROC SORT DATA=EX2; BY USUBJID; RUN;
DATA EXM;
MERGE EX1(IN=A) EX2(IN=B);
BY USUBJID;
IF A OR B;
IF RFXENDTC EQ " " THEN RFXENDTC=RFXSTDTC;
RUN;

proc print data=EXM;
  var USUBJID TRT1 TRT2 RFXSTDTC RFXENDTC;
  title "EXM -- SDTM EX exposure domain, Period-1/Period-2 BY-group merge";
run;
