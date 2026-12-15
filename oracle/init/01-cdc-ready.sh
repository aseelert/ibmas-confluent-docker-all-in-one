# Oracle Database Free: make the database ready for the generator and for change data capture.
# Mounted to /opt/oracle/scripts/startup. The image runs it (sourced, as user oracle) after "DATABASE IS READY TO USE!"
# on every start, so every step can run again: on a fresh volume it sets everything up, later it changes nothing.
#
#   database (CDB)  ARCHIVELOG and FORCE LOGGING come from ENABLE_ARCHIVELOG / ENABLE_FORCE_LOGGING in docker-compose.yml;
#                   this script adds minimal and ALL COLUMNS supplemental logging (redo carries the whole row of every change,
#                   which LogMiner-based CDC such as IBM Data Replication or Debezium needs).
#   FREEPDB1        user CDC (LogMiner reader, as in the IBM Data Replication demo) and schema CDCDEMO (the generator's tables
#                   IBMAS_CUSTOMERS_EN/_DE and IBMAS_POLICIES_EN/_DE, created by the generator on its first send).
# The password of both users is ORACLE_PWD (STACK_PASSWORD in .env), set again at every start like the image does for SYS and
# SYSTEM. At the end the file /dev/shm/.demo-ready is written; the health check of the container waits for it, so the generator
# only starts when all of this is done. /dev/shm is empty after every (re)start, so the check also waits after a restart.
# Sourced, not executed: no `exit` here, it would stop the container's start script.

demo_oracle_ready() {
  local out
  out=$("$ORACLE_HOME"/bin/sqlplus -s / as sysdba <<SQL
whenever sqlerror exit failure
set heading off feedback off pagesize 0 verify off
declare
  v_min varchar2(8); v_all varchar2(3);
begin
  select supplemental_log_data_min, supplemental_log_data_all into v_min, v_all from v\$database;
  if v_min = 'NO' then execute immediate 'alter database add supplemental log data'; end if;
  if v_all = 'NO' then execute immediate 'alter database add supplemental log data (all) columns'; end if;
end;
/
alter session set container = FREEPDB1;
declare
  procedure ensure_user(p_name varchar2) is
    n number;
  begin
    select count(*) into n from dba_users where username = p_name;
    if n = 0 then
      execute immediate 'create user ' || p_name || ' identified by "${ORACLE_PWD}" default tablespace users quota unlimited on users';
    else
      execute immediate 'alter user ' || p_name || ' identified by "${ORACLE_PWD}" account unlock';
    end if;
  end;
begin
  ensure_user('CDC');
  ensure_user('CDCDEMO');
end;
/
grant create session, create table, create sequence, create view, unlimited tablespace to CDCDEMO;
grant connect, resource, create session, create table, create sequence, unlimited tablespace to CDC;
grant select any table, select any dictionary, select any transaction, logmining, execute_catalog_role to CDC;
alter session set container = CDB\$ROOT;
alter system switch logfile;
select 'log_mode=' || log_mode || ' force_logging=' || force_logging || ' supplemental_min=' || supplemental_log_data_min
       || ' supplemental_all=' || supplemental_log_data_all from v\$database;
exit
SQL
)
  local rc=$?
  printf '%s\n' "$out" | sed 's/^/demo-oracle: /'
  if [ $rc -eq 0 ]; then
    date -Iseconds > /dev/shm/.demo-ready
    echo "demo-oracle: ready (CDC and CDCDEMO in FREEPDB1, supplemental logging on)"
  else
    echo "demo-oracle: setup FAILED (exit $rc), see the lines above" >&2
  fi
}
demo_oracle_ready
