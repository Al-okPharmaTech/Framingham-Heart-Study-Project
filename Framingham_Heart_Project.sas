/* Accessing the data and viewing the content. */
proc contents data=sashelp.heart;
run;

/* creating a macro for path */
%let outpath = /home/u64533144/EPG1V2/output;

/* creating a libname that can store the data permanently */
libname project "&outpath";

/* Exploring and validating and understanding the data. */
proc freq data=sashelp.heart order=freq;
	tables weight height;
run;

title "Analysing missing data";

proc means data=sashelp.heart nmiss;
run;

proc univariate data=sashelp.heart;
run;

/* sorting the data */
proc sort data=sashelp.heart out="&outpath/sort_heart_data";
	by descending Status;
run;

/* PREPARING THE DATA */
/*GOAL= Data cleaning. Weight status are wrongly Labelled, Re evaluating Through forming new column "BMI CATEGORY" */
data project.cleaned_dataset;
	set "&outpath/sort_heart_data";
	label BMI = "Body Mass Index";
	height_in_meter=Height*0.0254;
	weight_in_kg=Weight*0.45359237;
	BMI=weight_in_kg/(height_in_meter*height_in_meter);

	if BMI<18.5 THEN
		BMI_CATEGORY="Underweight";
	else if 18.5=<BMI<25.0 THEN
		BMI_CATEGORY="Healthy";
	else if 25.0=<BMI<30.0 THEN
		BMI_CATEGORY="Overweight";
	else if BMI=>30.0 THEN
		BMI_CATEGORY="Obese";
	else
		BMI_CATEGORY=".";

	/* fixing the sex column */
	IF Sex="Male" then
		Sex="M";
	else if Sex="Female" then
		Sex="F";
	else
		Sex="missing";
	format BMI comma4.1 height_in_meter comma4.2 weight_in_kg comma4.1;
	drop Weight_Status Weight Height;
run;

/*  Goal: Calculating the percentage of deaths caused by  */
/* 	"Coronary Heart Disease" versus "Cancer", broken down by whether the patient  */
/* 	was a smoker or non-smoker. */
data project.DeathCause_by_smoke_category;
	set project.cleaned_dataset;
	length smoke_category $ 10;
	keep Status DeathCause smoke_category Sex;
	where Status="Dead" and DeathCause in("Coronary Heart Disease", "Cancer");

	if Smoking_Status in("Moderate (6-15)", "Light (1-5)", "Very Heavy (> 25)", 
		"Heavy (16-25)") then
			smoke_category="smoker";
	else if Smoking_Status="Non-smoker" then
		smoke_category="non smoker";
	else
		smoke_category="unknown";
run;

/* Preparing data using SQL. */
proc sql;
	create table project.Cholestrol_Status_Table as
	select Cholesterol, 
		Chol_Status, Sex 
		from project.cleaned_dataset
		order by Cholesterol desc;
		
		
	create table project.BP_Status_Table as
	select BP_Status, Diastolic , 
		Systolic, Sex
		from project.cleaned_dataset
		order by Systolic desc;
quit;

/* Preparing Controlled terminology : CT Table */
proc contents data=project.cleaned_dataset 
              out=project.controlled_terminology (keep=NAME LABEL TYPE LENGTH) 
              noprint;
run;


/* Analysing and Reporting and Exporting the data */
ods excel file="&outpath/Framingham_Heart_Study.xlsx " 
	options(sheet_name="cleaned_dataset");
ods noproctitle;
title "Cleaned dataset of Framingham Heart Study";

proc print data=project.cleaned_dataset;
run;

title;
ods excel options(sheet_name="DeathCause_by_smoke_category");
title "Distribution of DeathCause across different Smoking category";

proc print data=project.DeathCause_by_smoke_category;
run;

title;
ods excel options(sheet_name="Frequency Table for Adverse Event");
ods graphics on;
title "Distribution of DeathCause across different Smoking category";
title2 "Frequency Table for Adverse Event";

proc freq data=project.DeathCause_by_smoke_category nlevels;
	where DeathCause is not missing and smoke_category is not missing;
	tables DeathCause*smoke_category / crosslist nopercent norow 
		plots=freqplot(twoway=stacked orient=horizontal scale=percent);
run;

title;

/*--HBar Plot--*/
ods excel options(sheet_name="HBar Plot for Adverse Event");
title "Counts of DeathCause by smoke_category";

proc sgplot data=project.DeathCause_by_smoke_category;
	hbar smoke_category / group=DeathCause;
	keylegend / opaque across=1 position=bottomright location=inside;
	xaxis grid;
run;

title;
ods excel options(sheet_name="Demographics Stats " embedded_titles='yes');
title "Demographic of data on height weight and age in CHD diagnosed by sex";

proc means data=project.cleaned_dataset mean maxdec=1;
	var height_in_meter weight_in_kg AgeCHDdiag;
	format AgeCHDdiag comma4.1;
	class Sex;
	ways 1;
run;

title;
ods excel options(sheet_name="HBar Plot of DeathCause by Sex");
title "Counts of DeathCause by Sex";

proc sgplot data=project.cleaned_dataset;
	where DeathCause in("Cerebral Vascular Disease", "Cancer", 
		"Coronary Heart Disease");
	hbar Sex / group=DeathCause stat=percent;
	keylegend / opaque across=1 location=outside position=topright;
	xaxis grid;
run;

title;

/*--Histogram--*/
ods excel options(sheet_name="HBar Plot of DeathCause by Sex");
title 'Count of cigerette consume by each smoker category';

proc sgplot data=project.cleaned_dataset;
	histogram Smoking;
	yaxis grid;
run;

title;
ods excel options(sheet_name="Cholestrol Status Table");
title "Cholestrol Status Table";

proc print data=project.Cholestrol_Status_Table;
run;

title;
ods excel options(sheet_name="BP Status Table");
title "BP Status Table";

proc print data=project.BP_Status_Table;
run;

title;
ods excel options(sheet_name="Controlled Terminology");
title "Controlled Terminology";
proc print data=project.controlled_terminology;
run;
title;
ods proctitle;
ods excel close;

/* -----------------------------------------------end------------------------------------------- */