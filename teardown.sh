#!/bin/env bash

echo -ne "\n=== Tear down KIND Cloud Provider...\n"
if docker compose ps 2>/dev/null >&2 ;then
  CMD="docker compose"
elif docker-compose ps 2>/dev/null >&2 ;then
  CMD="docker-compose"
else
  echo "Please install docker compose"
  exit 1
fi
cd $(dirname $(realpath $0))
$CMD down
echo

echo -ne "\n=== Tear down KIND Cluster...\n"
kind delete cluster --name mycluster1
