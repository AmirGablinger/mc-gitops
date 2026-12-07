#!/usr/bin/env bash
# steady state of the cross-cloud app, measured from outside (my laptop -> staging ALB -> EKS app -> GKE databases)
#   health = the app process answers (/health touches no database)
#   login  = a real request through the mesh: app (EKS) -> Postgres (users) + Redis (session) on GKE
# a probe user in staging: PROBE_USER / PROBE_PASS from the env (never in git); registered on the first run.
# Ctrl-C prints the summary: ok %, and the longest outage.
set -u
B="${BASE:-https://staging.amir-weather-application.click}"
: "${PROBE_USER:?export PROBE_USER=probe_<something>}" "${PROBE_PASS:?export PROBE_PASS=<8+ chars>}"
JAR=$(mktemp); trap 'summary; rm -f "$JAR"; exit' INT
curl -s -o /dev/null -c "$JAR" -b "$JAR" --max-time 10 -d "username=$PROBE_USER&password=$PROBE_PASS" "$B/register"
total=0; ok=0; down_since=""; worst=0
summary() { echo; echo "== $ok/$total ok ($(( total ? ok*100/total : 0 ))%), longest outage: ${worst}s"; }
while true; do
  total=$((total+1)); now=$(date +%s)
  h=$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "$B/health")
  rm -f "$JAR"
  read -r code url ms < <(curl -s -o /dev/null -c "$JAR" -b "$JAR" --max-time 8 \
      -w '%{http_code} %{redirect_url} %{time_total}' -d "username=$PROBE_USER&password=$PROBE_PASS" "$B/login")
  if [ "$h" = 200 ] && [[ "${url:-}" == */home ]]; then
    ok=$((ok+1)); state="OK  "
    [ -n "$down_since" ] && { d=$((now-down_since)); [ $d -gt $worst ] && worst=$d; echo "   ^ recovered after ${d}s"; down_since=""; }
  else
    state="FAIL"; [ -z "$down_since" ] && down_since=$now
  fi
  printf '%s %s health=%s login=%s %sms\n' "$(date +%T)" "$state" "$h" "${url##*/}" "$(awk "BEGIN{printf \"%d\", ${ms:-0}*1000}")"
  sleep 2
done
