#!/usr/bin/env bash
set -eu
if [[ $5 == */todo.tsv ]];then export CASCADE_STATUS=latest.tsv;fi
exec ./selector "$@"
