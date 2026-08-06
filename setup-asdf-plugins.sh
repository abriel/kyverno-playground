#!/usr/bin/env bash

PLUGINS="
kubectl
helm
kind
"

for p in $PLUGINS ;do
  asdf plugin add $p
done
