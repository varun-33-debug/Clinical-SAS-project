/* Adapted from "sas demography project.sas" (varun-33-debug/Clinical-SAS-project).
 * Original derives the SDTM DM (Demographics) domain from a raw Excel
 * export via PROC IMPORT against a hardcoded local path
 * (C:\Users\Mohnish\Desktop\sas project\project Demography\...). Jenner has
 * no filesystem access to that path, so this bundle substitutes a small
 * inline DATALINES step (Demo) with the same column shape and same mixed
 * character/numeric date typing PROC IMPORT produced from the source
 * workbook's DM sheet (ENTDT arrives as a text date string, CMPDT/INFDT
 * arrive as Excel serial date numbers -- exactly what the repo's own
 * RFSTDTC/RFENDTC/RFICDTC logic below expects), then runs the repo's own
 * DM1 -> DM2 -> DM3 derivation logic unmodified: STRIP-built USUBJID,
 * PUT/INPUT ISO8601 datetime construction, the AGEU conditional, and the
 * PROC SQL CASE-WHEN that maps GEN ('Male'/'Female') onto the
 * SDTM-controlled SEX ('M'/'F') codelist.
 */

data Demo;
  length STUDY $10 SUBJID $10 VISIT $12 GEN $10 ETH $10 ENTDT $10 INV $30 SITE $4;
  informat CMPDT INFDT date9.;
  format CMPDT INFDT date9.;
  input STUDY $ SUBJID $ VISIT $ GEN $ AGEUN ETH $ HT WT BMI ENTDT $ ENRTM CMPDT :date9. CMPTM INFDT :date9. INFTM INV $ SITE $;
  datalines;
009/01 S1 SCREENING Male 20 Asian 175 59 19.3 10/21/2018 0.833333 15DEC2018 0.375 18OCT2018 0.75 Dr.A.Sumarlata 1
009/01 S2 SCREENING Female 25 Asian 150 89 24.9 10/21/2018 0.75 15DEC2018 0.375 15OCT2018 0.833333 Dr.A.Sumarlata 1
009/01 S3 SCREENING Female 24 Asian 140 78 24.9 10/21/2018 0.791667 15DEC2018 0.375 18OCT2018 0.833333 Dr.A.Sumarlata 1
009/01 S4 SCREENING Male 24 Asian 170 68 22.9 10/21/2018 0.75 15DEC2018 0.375 16OCT2018 0.75 Dr.A.Sumarlata 1
009/01 S5 SCREENING Male 21 Other 172 60 19.8 10/21/2018 0.833333 15DEC2018 0.375 15OCT2018 0.75 Dr.A.Sumarlata 1
009/01 S6 SCREENING Male 22 Asian 170 52 19.1 10/21/2018 0.75 15DEC2018 0.375 18OCT2018 0.75 Dr.A.Sumarlata 1
009/01 S7 SCREENING Male 24 Asian 170 65 23.4 10/22/2018 0.75 15DEC2018 0.375 16OCT2018 0.75 Dr.A.Sumarlata 1
009/01 S8 SCREENING Male 25 Asian 155 72 26.3 10/22/2018 0.75 15DEC2018 0.375 16OCT2018 0.75 Dr.A.Sumarlata 1
;
run;

data DM1;
set Demo;
STUDYID=STRIP(STUDY);
DOMIN='DM';
SITEID=STRIP(SITE);
SUBJID=STRIP(SUBJID);
USUBJID=STRIP(STUDYID)||'-'||STRIP(SITEID)||'-'||STRIP(SUBJID);
RFSTDTC=PUT(INPUT(ENTDT, MMDDYY10.), IS8601DA.) || 'T' || PUT(ENRTM, TOD8.);
RFENDTC=PUT(CMPDT,IS8601DA.)||'T'||PUT(CMPTM,TOD8.);
RFICDTC=PUT(INFDT,IS8601DA.)||'T'||PUT(INFTM,TOD8.);
RFPENDTC=PUT(CMPDT,IS8601DA.)||'T'||PUT(CMPTM,TOD8.);
DTHDTC='';
DTHFL='';
INVNAM=STRIP(INV);
AGE=AGEUN;
RACE=UPCASE(ETH);
RUN;
DATA DM2;
SET DM1;
IF AGE NE . THEN AGEU='YEARS';
RUN;
PROC SQL;
CREATE TABLE DM3 AS
SELECT *,
CASE
WHEN UPCASE(GEN) IN ('FEMALE')THEN 'F'
WHEN UPCASE(GEN) IN ('MALE') THEN 'M'
ELSE''
END AS SEX FROM DM2;
QUIT;

proc print data=DM3 label;
  var USUBJID SITEID AGE AGEU SEX RACE RFSTDTC RFICDTC;
  title "DM3 -- SDTM DM domain derivation (subset)";
run;
