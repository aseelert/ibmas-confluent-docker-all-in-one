-- Proof that Oracle is ready for CDC: read the generator's changes back out of the redo logs with LogMiner,
-- the way IBM Data Replication or Debezium for Oracle do it.
--   docker compose exec -T oracle sqlplus -s / as sysdba < oracle/logminer-check.sql
-- Reads the online redo logs and the newest archived ones; changes nothing (one log switch, which only archives the current log).
set heading off feedback off pagesize 0 linesize 220 tab off
alter system switch logfile;
declare
  n number := 0;
begin
  for r in (select f.member from v$logfile f) loop
    dbms_logmnr.add_logfile(r.member, case when n = 0 then dbms_logmnr.new else dbms_logmnr.addfile end);
    n := n + 1;
  end loop;
  for r in (select name from (select name from v$archived_log where name is not null and deleted = 'NO' order by sequence# desc) where rownum <= 3) loop
    begin
      dbms_logmnr.add_logfile(r.name, dbms_logmnr.addfile);
    exception when others then null;          -- already added as an online log
    end;
  end loop;
  dbms_logmnr.start_logmnr(options => dbms_logmnr.dict_from_online_catalog);
end;
/
select 'logminer   ' || rpad(operation, 7) || seg_owner || '.' || table_name || '  ' || count(*)
  from v$logmnr_contents
 where seg_owner = 'CDCDEMO' and table_name is not null and operation in ('INSERT', 'UPDATE', 'DELETE')
 group by operation, seg_owner, table_name
 order by table_name, operation;
select 'example    ' || substr(sql_redo, 1, 200) || ' ...'
  from v$logmnr_contents
 where seg_owner = 'CDCDEMO' and operation = 'INSERT' and rownum = 1;
exec dbms_logmnr.end_logmnr;
exit
