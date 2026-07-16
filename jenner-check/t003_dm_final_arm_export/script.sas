/* Adapted from "sas demography project.sas" (varun-33-debug/Clinical-SAS-project).
 * Original derives the final SDTM DM_FINAL dataset by importing a
 * randomization workbook via PROC IMPORT against a hardcoded local path,
 * sorting and merging it onto the DM/EX pipeline (DM4), deriving the
 * ACTARMCD/ACTARM actual-treatment-arm variables from the TRT1/TRT2
 * exposure flags, and finally re-selecting the whole domain through a
 * labeled PROC SQL with explicit LENGTH= column specs (the shape SDTM
 * define.xml / XPT export expects) before writing to a local LIBNAME and
 * an XPORT file. Jenner has no filesystem access to the hardcoded local
 * paths, so this bundle substitutes a small inline DATALINES step (DM4)
 * standing in for the already-merged DM+EX pipeline, and a RND DATALINES
 * step with the source workbook's Rnd-sheet column shape (SUBJID ARMDP
 * ARMP ARMDA ARMA); PROC SORT/MERGE, the ARMCD/ARM/ACTARM conditional
 * logic, the labeled PROC SQL, and the final LIBNAME write are the
 * repo's own code, retargeted from the hardcoded Windows path to WORK.
 */

data DM4;
  length STUDYID $10 DOMIN $2 USUBJID $50 SUBJID $10 SITEID $4
         RFSTDTC $25 RFENDTC $25 RFXSTDTC $25 RFXENDTC $25 RFICDTC $25 RFPENDTC $25
         DTHDTC $25 DTHFL $2 INVNAM $30 AGEU $6 SEX $2 RACE $10 TRT1 $4 TRT2 $4;
  input STUDYID $ DOMIN $ USUBJID $ SUBJID $ SITEID $ AGE AGEU $ SEX $ RACE $ TRT1 $ TRT2 $;
  RFSTDTC = '2018-10-21T20:00:00'; RFENDTC = '2018-12-15T09:00:00';
  RFXSTDTC = '2018-10-22T09:00:00'; RFXENDTC = '2018-11-22T09:00:00';
  RFICDTC = '2018-10-18T18:00:00'; RFPENDTC = '2018-12-15T09:00:00';
  DTHDTC=''; DTHFL=''; INVNAM='Dr.A.Sumarlata';
  datalines;
009/01 DM 009/01-1-S1 S1 1 20 YEARS M ASIAN REF TES
009/01 DM 009/01-1-S2 S2 1 25 YEARS F ASIAN TES REF
009/01 DM 009/01-1-S4 S4 1 24 YEARS M ASIAN TES
009/01 DM 009/01-1-S5 S5 1 21 YEARS M OTHER REF TES
009/01 DM 009/01-1-S6 S6 1 22 YEARS M ASIAN TES
;
run;

data RND;
  length SUBJID $10 ARMDP $4 ARMP $10 ARMDA $4 ARMA $10;
  input SUBJID $ ARMDP $ ARMP $ ARMDA $ ARMA $;
  datalines;
S1 R-T REFE-TEST R-T REFE-TEST
S2 T-R REFE-TEST R-T REFE-TEST
S4 T-R TEST-REFE T-R TEST-REFE
S5 T-R TEST-REFE T-R REFE-TEST
S6 R-T REFE-TEST R-T TEST-REFE
;
run;

PROC SORT DATA=DM4; BY SUBJID; RUN;
PROC SORT DATA=RND; BY SUBJID; RUN;
DATA DM5;
MERGE DM4(IN=A) RND(IN=B DROP=ARMDA ARMA) ;
BY SUBJID;
RUN;
DATA DM6;
SET DM5;
ARMCD=ARMDP;
ARM=ARMP;
IF TRT1='REF' AND TRT2='TEST' THEN DO ATRT='R-T'; ATRTA='REFE-TEST'; END;
IF TRT2='TEST' AND TRT2='REF' THEN DO ATRT='T-R'; ATRTA='TEST-REFE'; END;
ACTARMCD=ATRT;
ACTARM=ATRTA;
COUNTRY='IND';
KEEP
STUDYID
DOMIN
USUBJID
SUBJID
SITEID
RFSTDTC
RFENDTC
RFXSTDTC
RFXENDTC
RFICDTC
RFPENDTC
DTHDTC
DTHFL
INVNAM
AGE
AGEU
SEX
RACE
ARMCD
ARM
ACTARMCD
ACTARM
COUNTRY
;
RUN;
PROC SQL;
CREATE TABLE  DM_FINAL AS
SELECT
STUDYID  "Study identifier" LENGTH=8,
DOMIN "Domin Abbreviation" LENGTH=2,
USUBJID "Unique Subject Identifier" LENGTH=50,
SUBJID "Subject Identifier for the Study" LENGTH=50,
SITEID "Study Site Identifier" LENGTH=20,
RFSTDTC "Subject Reference Start Date/Time" LENGTH=25,
RFENDTC  "Subject Reference End Date/Time" LENGTH=25,
RFXSTDTC  "Date/Time of First study Treatment" LENGTH=25,
RFXENDTC  "Date/Time of Last study Treatment" LENGTH=25,
RFICDTC  "Date/Time of Informed Consent" LENGTH=25,
RFPENDTC  "Date/Time of End of Participation" LENGTH=25,
DTHDTC  "Date/Time of Death" LENGTH=25,
DTHFL  "Subject Death Flag" LENGTH=2,
INVNAM  "Investigator Name" LENGTH=100,
AGE "Age" LENGTH=8,
AGEU  "Age units" LENGTH=6,
SEX  "Sex" LENGTH=2,
RACE  "Race" LENGTH=100,
ARMCD  "Planned Arm Code" LENGTH=100,
ARM  "Description of Planned Arm" LENGTH=200,
ACTARMCD  "Actual Arm Code" LENGTH=100,
ACTARM  "Description of Actual Arm" LENGTH=200,
COUNTRY  "Country" LENGTH=50
FROM DM6;
QUIT;

LIBNAME SDTM "%sysfunc(pathname(work))";
DATA SDTM.DM (LABEL='DEMOGRAPHIC');
SET DM6;
RUN;

proc print data=DM_FINAL label;
  var USUBJID SUBJID ARMCD ARM ACTARMCD ACTARM COUNTRY;
  title "DM_FINAL -- labeled SDTM DM export shape (subset)";
run;
