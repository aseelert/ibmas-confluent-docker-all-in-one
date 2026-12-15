# Oracle (optional)

The stack can include an Oracle database next to PostgreSQL. The generator then writes the same kind of customers and policies into Oracle, in English or in German, and the database is already prepared for change data capture (CDC), so a tool such as IBM Data Replication or Debezium for Oracle can read its changes.

Oracle is **off by default**. Nothing changes for you until you switch it on.

## What you get

| Part | Setting | Why |
|---|---|---|
| Image | `container-registry.oracle.com/database/free:23.26.3.0` (Oracle AI Database 26ai Free, release 23.26.3) | free to use, amd64 and arm64, no login needed for the download |
| Databases | `FREE` (container database), `FREEPDB1` (the database you connect to) | the standard layout of the image |
| Character set | `AL32UTF8` | German umlauts are stored correctly |
| Archive log mode | `ARCHIVELOG`, `FORCE LOGGING` | CDC tools need all changes in the archived redo logs |
| Supplemental logging | minimal and `ALL COLUMNS` | the redo log carries the whole row of every change |
| User `CDC` | `LOGMINING`, `SELECT ANY TABLE`, `SELECT ANY DICTIONARY`, `SELECT ANY TRANSACTION` | the account a CDC tool reads the changes with |
| User `CDCDEMO` | the schema of the generator's tables | the generator creates its tables here at the first send |
| Password | `STACK_PASSWORD` (default `confluent`) for `SYS`, `SYSTEM`, `CDC`, `CDCDEMO`, set again at every start | one lab password, as for the rest of the stack |

The settings follow the Oracle database of the IBM Data Replication demo, so data and tables look the same in both.

The script `oracle/init/01-cdc-ready.sh` does the preparation. The image runs it at every start, after the database is open. Every step can run again: on a new volume it sets everything up, later it changes nothing. The container is only *healthy* when the script has finished (also after a restart), and the generator waits for that.

## What you need in addition

| | |
|---|---|
| Memory | Oracle uses about 2 GiB (measured). With Flink and Oracle all containers together use about 8.2 GiB ([measured on this Mac](requirements.md#the-machine-the-numbers-come-from)), so give Docker 10 GiB |
| Disk | about 10 GB for the image, plus 2 to 5 GB for data and archived logs |
| Time | the first download takes a few minutes; the database itself is ready in under a minute (measured: healthy after about 50 s) |

## Switch it on

```bash
bin/demo up --profile oracle
```

or, with Flink as well:

```bash
bin/demo up --profile flink --profile oracle
```

`--profile oracle` starts the database and switches the generator to it (`ORACLE_ENABLED=true`). If the stack runs already, `bin/demo oracle` does the same and then shows the state of the database.

To have Oracle at every start without the flag, put these two lines in `.env` (they are in `.env.example`, commented out):

```bash
COMPOSE_PROFILES=flink,oracle
ORACLE_ENABLED=true
```

To switch it off again, start without `--profile oracle`, or set `ORACLE_ENABLED=false`. The generator then shows Oracle as *off*, and the data stays in the volume `oracle-data`.

## Watch it start

```bash
docker compose logs -f oracle
```

On a new volume these are the lines to look for (shortened):

```text
oracle-1  | Starting Oracle Net Listener.
oracle-1  | Oracle Net Listener started.
oracle-1  | Starting Oracle AI Database instance FREE.
oracle-1  | Oracle AI Database instance FREE started.
oracle-1  | The Oracle base remains unchanged with value /opt/oracle
oracle-1  | ...                                       (the image sets the passwords: "User altered.")
oracle-1  | #########################
oracle-1  | DATABASE IS READY TO USE!
oracle-1  | #########################
oracle-1  | Executing user defined scripts
oracle-1  | /opt/oracle/scripts/base/runUserScripts.sh: running /opt/oracle/scripts/startup/01-cdc-ready.sh
oracle-1  | demo-oracle: log_mode=ARCHIVELOG force_logging=YES supplemental_min=YES supplemental_all=YES
oracle-1  | demo-oracle: ready (CDC and CDCDEMO in FREEPDB1, supplemental logging on)
oracle-1  | DONE: Executing user defined scripts
oracle-1  | The following output is now a tail of the alert.log:
oracle-1  | SUPLOG: New supplemental logging attributes at scn = 2955438: 0x38 (MSL, ASL)
oracle-1  | Completed: alter database add supplemental log data (all) columns
```

The `demo-oracle: ready` line is the one that counts. `docker compose ps oracle` then says `healthy`. On a later start the
database is already set up, and the script finds nothing to change.

## Check it

```bash
bin/demo oracle
```

This is the output of a test run from an empty volume, after 2,100 English and 1,100 German customers:

```text
database   ARCHIVELOG, force logging YES, supplemental logging min YES all columns YES
archived   3 redo log files, the newest 2026-12-15 10:54:08
redo       5 MB written since the start, current log sequence 4
user       CDC OPEN
user       CDCDEMO OPEN
table      CDCDEMO.IBMAS_CUSTOMERS_DE 1100 rows
table      CDCDEMO.IBMAS_CUSTOMERS_EN 2100 rows
table      CDCDEMO.IBMAS_POLICIES_DE 1100 rows
table      CDCDEMO.IBMAS_POLICIES_EN 2100 rows
JDBC       jdbc:oracle:thin:@//localhost:1521/FREEPDB1 (user cdcdemo, password confluent); inside the stack jdbc:oracle:thin:@//oracle:1521/FREEPDB1
```

The tables only appear after the generator sent data to Oracle for the first time. *redo* grows with every write, and when a
redo log is full Oracle archives it (*archived*): those are the files a CDC tool reads.

In the generator (<http://localhost:8087>, Connections) the Oracle card is green and the status says **6 ready**:

![Connections page with 6 ready: PostgreSQL, Kafka, Oracle, Debezium, Schema Registry and Flink SQL; the Oracle card says Schema CDCDEMO with all 4 tables](assets/screenshots/generator-connections-oracle.png)

### See the changes in the redo log

To be sure that a CDC tool will see the changes, read them back with LogMiner, the way IBM Data Replication and Debezium do:

```bash
docker compose exec -T oracle sqlplus -s / as sysdba < oracle/logminer-check.sql
```

```text
logminer   INSERT CDCDEMO.IBMAS_CUSTOMERS_DE  1100
logminer   INSERT CDCDEMO.IBMAS_CUSTOMERS_EN  2100
logminer   INSERT CDCDEMO.IBMAS_POLICIES_DE  1100
logminer   INSERT CDCDEMO.IBMAS_POLICIES_EN  2100
example    insert into "CDCDEMO"."IBMAS_CUSTOMERS_EN"("CUST_ID","FIRST_NAME","LAST_NAME","GENDER","DATE_OF_BIRTH", ...
```

Every row the generator wrote is in the redo log, with all its columns. The script switches the log once (so the current one is
archived) and changes nothing else.

## Write English or German data

The generator keeps the two languages in separate tables:

| Language | Customers | Policies | Example values |
|---|---|---|---|
| English (`en_US`) | `CDCDEMO.IBMAS_CUSTOMERS_EN` | `CDCDEMO.IBMAS_POLICIES_EN` | `Active`, `Married`, New York |
| German (`de`) | `CDCDEMO.IBMAS_CUSTOMERS_DE` | `CDCDEMO.IBMAS_POLICIES_DE` | `Aktiv`, `Verheiratet`, `Geißlergasse 2, Dresden` |

In the generator, open Demo, choose the language, switch Oracle on in the targets and press **Generate and send**. With the API:

```bash
JOB=$(curl -s -X POST localhost:8087/generate -H 'Content-Type: application/json' \
  -d '{"record_count": 1000, "locale": "de"}' | python3 -c 'import json,sys; print(json.load(sys.stdin)["job_id"])')
until curl -s localhost:8087/status/$JOB | grep -q '"completed"'; do sleep 1; done
curl -s -X POST localhost:8087/send/oracle/$JOB
```

Use `"locale": "en_US"` for English data. The live stream (Live stream page or profile `stream`) writes every round to Oracle as well: `bin/demo` sets `STREAM_SINKS=postgres,kafka,oracle` when Oracle is in use, unless `.env` sets `STREAM_SINKS` itself.

## Connect with your own tools

| From | JDBC URL | Easy Connect (sqlplus, python-oracledb) |
|---|---|---|
| your computer | `jdbc:oracle:thin:@//localhost:1521/FREEPDB1` | `localhost:1521/FREEPDB1` |
| another container of the stack | `jdbc:oracle:thin:@//oracle:1521/FREEPDB1` | `oracle:1521/FREEPDB1` |
| the container database (CDB), as `SYS` or `SYSTEM` | `jdbc:oracle:thin:@//localhost:1521/FREE` | `localhost:1521/FREE` |

| User | Password | Use it for |
|---|---|---|
| `cdcdemo` | `STACK_PASSWORD` | reading the generator's tables |
| `cdc` | `STACK_PASSWORD` | a CDC tool (LogMiner) |
| `system` | `STACK_PASSWORD` | administration; the generator logs in with it |

If 1521 is taken on your computer, set `PORT_ORACLE` in `.env`; only the first row of the table changes.

SQL\*Plus inside the container, no client needed on your computer:

```bash
docker compose exec oracle sqlplus cdcdemo/confluent@//localhost:1521/FREEPDB1
```

The German tables have German column names, the English ones English names:

| Table | Columns (the first ones) |
|---|---|
| `IBMAS_CUSTOMERS_EN` | `CUST_ID`, `FIRST_NAME`, `LAST_NAME`, `GENDER`, `DATE_OF_BIRTH`, `STREET_ADDRESS`, `CITY`, `EMAIL_ADDRESS`, `MARITAL_STATUS`, `ANNUAL_INCOME`, ... |
| `IBMAS_POLICIES_EN` | `CONTRACT_ID`, `CUST_ID`, `POLICY_TYPE`, `POLICY_START_DATE`, `PREMIUM_AMOUNT`, `COVERAGE_AMOUNT`, `POLICY_STATUS`, ... |
| `IBMAS_CUSTOMERS_DE` | `KUNDEN_ID`, `VORNAME`, `NACHNAME`, `GESCHLECHT`, `GEBURTSDATUM`, `STRASSE`, `STADT`, `E_MAIL`, `FAMILIENSTAND`, `JAHRESEINKOMMEN`, ... |
| `IBMAS_POLICIES_DE` | `VERTRAGS_ID`, `KUNDEN_ID`, `VERSICHERUNGSART`, `VERTRAGSBEGINN`, `PRAEMIENBETRAG`, `VERSICHERUNGSSUMME`, `VERTRAGSSTATUS`, ... |

```sql
select k.vorname || ' ' || k.nachname as name, k.stadt, v.versicherungsart, v.vertragsstatus, v.praemienbetrag
  from ibmas_customers_de k join ibmas_policies_de v on v.kunden_id = k.kunden_id
 fetch first 5 rows only;

select policy_status, count(*), round(sum(premium_amount)) as premium
  from ibmas_policies_en group by policy_status order by 2 desc;
```

```text
NAME                     STADT            VERSICHERUNGSART          VERTRAGSSTATUS  PRAEMIENBETRAG
Notburga Stadelmann      Altötting        Senioren Gesundheit       Ausstehend             3966.81
Ilja Schleich            Feuchtwangen     Krankenversicherung       Aktiv                  6692.23

POLICY_STATUS    COUNT(*)    PREMIUM
Active               1419    9129211
Expired               271    1867369
```

Umlauts need a UTF-8 client: with SQL\*Plus in the container, start it as
`docker compose exec -e NLS_LANG=AMERICAN_AMERICA.AL32UTF8 oracle sqlplus ...`.

## The generator's settings

They are already in `docker-compose.yml`. Only `ORACLE_ENABLED` is meant to be changed, and `bin/demo` sets it for you.

| Setting | Value in this stack |
|---|---|
| `ORACLE_ENABLED` | `false`; `true` with `--profile oracle` |
| `ORACLE_CONNECTION_STRING` | `oracle:1521/FREEPDB1` |
| `ORACLE_USERNAME` / `ORACLE_PASSWORD` | `SYSTEM` / `STACK_PASSWORD` |
| `ORACLE_SCHEMA` / `ORACLE_SCHEMA_PASSWORD` | `cdcdemo` / `STACK_PASSWORD` |
| `ORACLE_CUSTOMERS_TABLE` / `ORACLE_POLICIES_TABLE` | `ibmas_customers` / `ibmas_policies` (plus `_EN` or `_DE`) |

For a generator that runs on its own against another Oracle, see [Configuration](https://aseelert.github.io/ibmas-datagen-insurance/configuration/) in the generator documentation.

## Start from zero

`bin/demo reset` also deletes the volume `oracle-data`. The next `bin/demo up --profile oracle` creates a new database and runs the preparation again.

## When something goes wrong

| What you see | Cause | What to do |
|---|---|---|
| `oracle` stays `starting` for more than 5 minutes | too little memory for Docker | give Docker at least 10 GB, see [What you need](requirements.md) |
| `demo-oracle: setup FAILED` in the log | the preparation stopped, the lines above say why | fix the cause, then `docker compose restart oracle` (the script runs again) |
| Oracle card is grey, *off* | the generator started without `ORACLE_ENABLED=true` | `bin/demo oracle` |
| `ORA-01017: invalid username/password` | `STACK_PASSWORD` was changed, but the `oracle` container still runs with the old one | `docker compose up -d oracle` (with the profile): at its start the passwords of `SYS`, `SYSTEM`, `CDC` and `CDCDEMO` are set to `STACK_PASSWORD` again; restart the generator as well |
| `ORA-12514` with `FREEPDB1` | the database is still opening | wait until the container is `healthy` |
| port 1521 is already allocated | another Oracle runs on your computer | `PORT_ORACLE=11521` in `.env` |
