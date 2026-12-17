#!/usr/bin/env bash
# Starts a server image like compose.yaml does and creates an account on it.
# usage: container-test.sh <image>
set -euo pipefail
image=$1
docker volume create grove-test >/dev/null
run() { docker run --detach --name grove-test --publish 127.0.0.1:8090:8080 --volume grove-test:/data "$image" >/dev/null; }
healthy() {
  for _ in $(seq 60); do
    [ "$(docker inspect --format '{{.State.Health.Status}}' grove-test)" = healthy ] && return
    sleep 1
  done
  docker logs grove-test
  return 1
}
call() { curl --silent --show-error --fail --header 'content-type: application/json' "$@"; }
trap 'docker rm --force grove-test >/dev/null; docker volume rm grove-test >/dev/null' EXIT

run && healthy
[ "$(docker exec grove-test id -u)" = 10001 ]
account='{"email":"robin@example.com","password":"correct horse","name":"Robin","seed":"container-test"}'
call --data "$account" --output /dev/null http://127.0.0.1:8090/v1/auth/signup
# The backup from the README contains the database.
docker stop grove-test >/dev/null
backup=$(mktemp -d)
docker cp grove-test:/data "$backup"
[ -s "$backup/data/grove.db" ]
# The account is still there in a new container.
docker rm --force grove-test >/dev/null
run && healthy
call --data "$account" --output /dev/null http://127.0.0.1:8090/v1/auth/login
echo "The image works."
