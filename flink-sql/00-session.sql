-- Session settings. The statements in this directory are joined in file order by `bin/demo flink` and run with the Flink SQL client.
SET 'pipeline.name' = 'insurance-pipeline';
SET 'execution.checkpointing.interval' = '10 s';
SET 'table.exec.sink.upsert-materialize' = 'NONE';
