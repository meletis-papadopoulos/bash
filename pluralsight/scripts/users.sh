#!/usr/bin/env bash
for user in user{1..5}; do
  echo ${user}
done

for user in $*; do
  echo ${user}
  echo ${user}
done

exit 0