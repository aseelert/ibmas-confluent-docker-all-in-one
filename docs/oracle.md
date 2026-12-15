# Oracle (optional)

The stack can include an Oracle database next to PostgreSQL. The generator then writes the same kind of customers and policies into Oracle, in English or in German, and the database is already prepared for change data capture (CDC), so a tool such as IBM Data Replication or Debezium for Oracle can read its changes.

Oracle is **off by default**. Nothing changes for you until you switch it on.

## What you get

| Part | Setting | Why |
|---|---|---|
| Image | `container-registry.oracle.com/database/free:23.26.3.0` (Oracle Database 23ai Free) | free to use, amd64 and arm64, no login needed for the download |
| Databases | `FREE` (container database), `FREEPDB1` (the database you connect to) | the standard layout of the image |
| Character set | `AL32UTF8` | German umlauts are stored correctly |
| Archive log mode | `ARCHIVELOG`, `FORCE LOGGING` | CDC tools need all changes in the archived redo logs |
| Supplemental logging | minimal and `ALL COLUMNS` | the redo log carries the whole row of every change |
| User `CDC` | `LOGMINING`, `SELECT ANY TABLE`, `SELECT ANY DICTIONARY`, `SELECT ANY TRANSACTION` | the account a CDC tool reads the changes with |
| User `CDCDEMO` | the schema of the generator's tables | the generator creates its tables here at the first send |
| Password | `STACK_PASSWORD` (default `confluent`) for `SYS`, `SYSTEM`, `CDC`, `CDCDEMO` | one lab password, as for the rest of the stack |

The settings follow the Oracle database of the IBM Data Replication demo, so data and tables look the same in both.

The script `oracle/init/01-cdc-ready.sh` does the preparation. The image runs it at every start, after the database is open. Every step can run again: on a new volume it sets everything up, later it changes nothing. The container is only *healthy* when the script has finished, and the generator waits for that.

## What you need in addition

| | |
|---|---|
| Memory | about 2 to 3 GB more for Docker (so 10 to 11 GB in total with Flink) |
| Disk | about 10 GB for the image, plus 2 to 5 GB for data and archived logs |
| Time | the first download takes a few minutes; the database itself is ready in under a minute |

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
oracle-1  | Starting Oracle Database instance FREE.
oracle-1  | Oracle Database instance FREE started.
oracle-1  | The Oracle base remains unchanged with value /opt/oracle
oracle-1  | #########################
oracle-1  | DATABASE IS READY TO USE!
oracle-1  | #########################
oracle-1  | /opt/oracle/scripts/base/runUserScripts.sh: running /opt/oracle/scripts/startup/01-cdc-ready.sh
oracle-1  | demo-oracle: log_mode=ARCHIVELOG force_logging=YES supplemental_min=YES supplemental_all=YES
oracle-1  | demo-oracle: ready (CDC and CDCDEMO in FREEPDB1, supplemental logging on)
```

The last line is the one that counts. `docker compose ps oracle` then says `healthy`.

## Check it

```bash
bin/demo oracle
```

```text
database   ARCHIVELOG, force logging YES, supplemental logging min YES all columns YES
archived   4 redo log files, the newest 2026-12-15 11:02:41
user       CDC OPEN
user       CDCDEMO OPEN
table      CDCDEMO.IBMAS_CUSTOMERS_DE 1000 rows
table      CDCDEMO.IBMAS_CUSTOMERS_EN 2000 rows
table      CDCDEMO.IBMAS_POLICIES_DE 1000 rows
table      CDCDEMO.IBMAS_POLICIES_EN 2000 rows
JDBC       jdbc:oracle:thin:@//localhost:1521/FREEPDB1 (user cdcdemo, password confluent); inside the stack jdbc:oracle:thin:@//oracle:1521/FREEPDB1
```

The tables only appear after the generator sent data to Oracle for the first time. *archived* grows while data is written: those are the redo logs a CDC tool reads.

In the generator (<http://localhost:8087>, Connections) the Oracle card is green.

## Write English or German data

The generator keeps the two languages in separate tables:

| Language | Customers | Policies | Example values |
|---|---|---|---|
| English (`en_US`) | `CDCDEMO.IBMAS_CUSTOMERS_EN` | `CDCDEMO.IBMAS_POLICIES_EN` | `Active`, `Married`, New York |
| German (`de`) | `CDCDEMO.IBMAS_CUSTOMERS_DE` | `CDCDEMO.IBMAS_POLICIES_DE` | `Aktiv`, `Verheiratet`, `Geißlergasse 2, Dresden` |

In the generator, open Demo, choose the language, switch Oracle on in the targets and press **Generate and send**. With the API:

```bash
JOB=$(curl -s -X POST localhost:8087/generate -H 'Content-Type: application/json' \
  -d '{"num_customers": 1000, "locale": "de"}' | python3 -c 'import json,sys; print(json.load(sys.stdin)["job_id"])')
until curl -s localhost:8087/status/$JOB | grep -q '"completed"'; do sleep 1; done
curl -s -X POST localhost:8087/send/oracle/$JOB
```

Use `"locale": "en_US"` for English data. The live stream (Live stream page or profile `stream`) also writes every round to Oracle while it is switched on.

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

```sql
select count(*), count(distinct cust_id) from ibmas_customers_de;
select c.name, c.city, p.policy_type, p.policy_status
  from ibmas_customers_de c join ibmas_policies_de p on p.cust_id = c.cust_id
 fetch first 5 rows only;
```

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
| `ORA-01017: invalid username/password` | `STACK_PASSWORD` changed after the first start; the database keeps the old password | use the old password, or `bin/demo reset` |
| `ORA-12514` with `FREEPDB1` | the database is still opening | wait until the container is `healthy` |
| port 1521 is already allocated | another Oracle runs on your computer | `PORT_ORACLE=11521` in `.env` |
