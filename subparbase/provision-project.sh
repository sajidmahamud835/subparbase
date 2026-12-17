#!/bin/sh
set -eu

export LC_ALL=C

valid_slug() {
    case "$1" in
        ''|[!a-z]*|*[!a-z0-9-]*) return 1 ;;
    esac
    [ "${#1}" -le 24 ]
}

if [ "$#" -ne 2 ] || ! valid_slug "$1" || ! valid_slug "$2"; then
    printf '%s\n' 'Usage: sh /opt/subparbase/provision-project.sh ORGANIZATION PROJECT' \
        'Slugs must start with a lowercase letter and contain at most 24 lowercase letters, digits, or hyphens.' >&2
    exit 2
fi

: "${PROJECT_PASSWORD:?Set PROJECT_PASSWORD to a strong project database password}"

exec psql -X --no-password --username postgres --dbname subparbase_meta \
    --set ON_ERROR_STOP=1 \
    --set "organization=$1" --set "project=$2" \
    --file /opt/subparbase/provision-project.sql
