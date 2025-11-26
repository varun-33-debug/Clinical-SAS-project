/*HEADER SECTION*/
/*Filename:ExtractRaw.SAS
Author:VARUN
Date:22:03:2025
SAS:SAS 9.4
Platform:window/linux/unix
Description: To Extract the raw dataset
input:Excel sheet
output:SDTM dataset
Macroused:<  >
--------------------------------------------------------------------------
Modification history
--------------------------------------------------------------------------*/;
proc import datafile="C:\Users\Mohnish\Desktop\sas project\project Demography\SAS Project SDTM DM Raw data.xlsx"
out=Demo
DBMS=xlsx
Replace;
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
RUN;
PROC IMPORT DATAFILE='C:\Users\Mohnish\Desktop\sas project\project Demography\SAS Project SDTM -EX Raw data.xlsx'
OUT=WORK.EX
DBMS=XLSX
REPLACE;
RUN;
DATA EX1;
SET  EX;
STUDYID=STRIP(STUDY);
DOMIN='EX';
SITEID=STRIP(SITE);
SUBJID=STRIP(SUBJID);
USUBJID=STRIP(STUDYID)||'-'||STRIP(SITEID)||'-'||STRIP(SUBJID);
RFXSTDTC=PUT(INPUT(DSDT,MMDDYY10.),IS8601DA.)||'T'||PUT(DSDTM,TOD8.);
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
RFXENDTC=PUT(INPUT(DSDT,MMDDYY10.),IS8601DA.)||'T'||PUT(DSDTM,TOD8.);
IF VISIT='Period-2';
TRT2=TRT;
KEEP USUBJID RFXENDTC TRT2;
RUN;
PROC SORT DATA=EX1; BY USUBJID; RUN;
PROC SORT DATA=EX2; BY USUBJID; RUN;
DATA EX;
MERGE EX1(IN=A) EX2(IN=B);
BY USUBJID;
IF A OR B;
IF RFXENDTC EQ " " THEN RFXENDTC=RFXSTDTC;
RUN;
PROC SORT DATA=DM3;BY USUBJID; RUN;
DATA DM4;
MERGE DM3(IN=A) EX(IN=B);
BY USUBJID;
RUN;
PROC IMPORT DATAFILE='C:\Users\Mohnish\Desktop\sas project\project Demography\SAS Project SDTM-Rnd raw data.xlsx'
OUT=RND
DBMS=XLSX
REPLACE;
RUN;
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
LIBNAME SDTM 'C:\Users\Mohnish\Desktop\sas project\project Demography';
DATA SDTM.DM (LABEL='DEMOGRAPHIC');
SET DM6;
RUN;
LIBNAME XPT XPORT 'C:\Users\Mohnish\Desktop\sas project\project Demography\XPT_SDTM\DM.XPT';
DATA XPT.DM;
SET DM_FINAL;
RUN;















