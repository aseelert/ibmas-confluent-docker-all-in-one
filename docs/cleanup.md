# Stop and clean up

| You want to | Run | What happens |
|---|---|---|
| Pause and continue later | `bin/demo down` | containers are removed, your data stays in Docker volumes. `bin/demo up` brings it back |
| Start from zero | `bin/demo reset` | asks for `yes`, then deletes the containers and the data volumes of this project, Oracle and Flink included |
| Save memory but keep it running | `docker compose stop control-center prometheus alertmanager kafka-ui` | stops the web consoles (about 1 GiB) |

`reset` only touches this project (`confluent-demo`). It never runs a global clean-up and never touches your other containers.

If you also want to free the disk space of the downloaded images, remove them yourself with `docker image rm`; the demo does not do that for you.

You can stop the Docker runtime itself afterwards (quit OrbStack or Docker Desktop) to give all memory back.
