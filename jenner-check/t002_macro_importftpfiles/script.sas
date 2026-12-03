/* mock p1_t.csv, same layout the Pi writes, so the FTP source can be read locally */
filename p1_t temp;
data _null_;
   file p1_t;
   put "sensor_id,period,temperatuur,power,power_max,electricity_low,electricity_low_usage,electricity_normal,electricity_normal_usage,tariff,gas,gas_usage";
   put "I,N,1,1700000000,19.0,300,900,1000.5,12.25,2000.1,40.75,2,5000.3,0.0";
   put "I,N,2,1700010800,19.3,310,900,1001.5,13.25,2003.1,41.75,1,5001.3,0.1";
   put "I,N,1,1700021600,19.6,320,900,1002.5,14.25,2006.1,42.75,2,5002.3,0.2";
   put "I,N,2,1700032400,19.9,330,900,1003.5,15.25,2009.1,43.75,1,5003.3,0.3";
   put "I,N,1,1700043200,20.2,340,900,1004.5,16.25,2012.1,44.75,2,5004.3,0.4";
   put "I,N,2,1700054000,20.5,350,900,1005.5,17.25,2015.1,45.75,1,5005.3,0.5";
   put "I,N,1,1700064800,20.8,360,900,1006.5,18.25,2018.1,46.75,2,5006.3,0.6";
   put "I,N,2,1700075600,21.1,370,900,1007.5,19.25,2021.1,47.75,1,5007.3,0.7";
   put "I,N,1,1700086400,21.4,380,900,1008.5,20.25,2024.1,48.75,2,5008.3,0.8";
   put "I,N,2,1700097200,21.7,390,900,1009.5,21.25,2027.1,49.75,1,5009.3,0.9";
   put "I,N,1,1700108000,22.0,400,900,1010.5,22.25,2030.1,50.75,2,5010.3,1.0";
   put "I,N,2,1700118800,22.3,410,900,1011.5,23.25,2033.1,51.75,1,5011.3,1.1";
run;

libname autol "%sysfunc(pathname(work))";

/* mock FTP directory listing */
filename dirlist temp;
data _null_;
   file dirlist;
   put "p1_t_20231114.csv";
   put "p1_t_20231115.csv";
   put "other_file.txt";
run;

%MACRO importFTPfiles (currentfile=);

/* p1_t is assigned to the local mock file defined above instead of the FTP host */ 




data work.currentfile (drop= opcode state period weekday time);   

   infile p1_t dsd dlm=',' firstobs=2
/*obs=3     */
MISSOVER
lrecl=32767  
;

   informat electricity_low electricity_low_usage  power power_max
      electricity_normal electricity_normal_usage gas gas_usage 13.6;
   format Period date E8601DZ25.3 time time5.
      electricity_low electricity_low_usage   power power_max
      electricity_normal electricity_normal_usage gas gas_usage 13.6 thermostaat temperatuur 5.1;
   
   input 
   opcode $ state $ sensor_id period temperatuur power power_max
   electricity_low electricity_low_usage electricity_normal electricity_normal_usage tariff gas gas_usage;
   date=TZONEU2S(Period+315619200);
   weekday = Weekday(Datepart(date));
   time= Timepart(date);
   if weekday = 1  then 
   do;
      if '00:00't <= time <  '08:00't then thermostaat=15;   else
/*      if '08:00't <= time <  '08:00't then thermostaat=18.5; else*/
      if '08:00't <= time <  '19:30't then thermostaat=19;   else
      if '19:30't <= time <  '21:10't then thermostaat=20;   else
      if '21:10't <= time <= '23:59't then thermostaat=15; 
   end;
   else if weekday in (2,3,4,5,6) then 
   do;
      if '00:00't <= time <  '07:00't then thermostaat=15;   else
      if '07:00't <= time <  '08:00't then thermostaat=18.5; else
      if '08:00't <= time <  '19:30't then thermostaat=19;   else
      if '19:30't <= time <  '21:10't then thermostaat=20;   else
      if '21:10't <= time <= '23:59't then thermostaat=15; 
   end;
   else if weekday =7 then 
   do;
      if '00:00't <= time <  '07:30't then thermostaat=15;   else
      if '07:30't <= time <  '08:00't then thermostaat=18.5; else
      if '08:00't <= time <  '19:30't then thermostaat=19;   else
      if '19:30't <= time <  '21:10't then thermostaat=20;   else
      if '21:10't <= time <= '23:59:59't then thermostaat=15; 
   end;
run;

PROC APPEND base=autol.p1_t  data=currentfile FORCE;
RUN;
%MEND importFTPfiles;

/* Pull listing of files, filtered and run through macro */
data dirlist;
  infile dirlist length=reclen;
  input fname $varying200. reclen;
  if upcase(fname)=: 'P1_T'; 
/* execute macro while sending each file name sequentially to the macro */
  call execute('%importFTPfiles(currentfile='||fname||')');
run;

proc print data=autol.p1_t(obs=5);
run;
