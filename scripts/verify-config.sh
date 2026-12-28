#!/usr/bin/env bash
# Pakai: verify-config.sh <.config> <fragment|"">
# Melaporkan opsi fragment yang hilang setelah olddefconfig.
set -euo pipefail
source "$(dirname "$0")/lang.sh"
config=$1 fragment=$2

if [ -n "$fragment" ]; then
  dropped=0
  while IFS= read -r line || [ -n "$line" ]; do
    line=${line%$'\r'}
    if [[ $line =~ ^(CONFIG_[A-Za-z0-9_]+)=(.*)$ ]]; then
      sym=${BASH_REMATCH[1]} want=${BASH_REMATCH[2]}
    elif [[ $line =~ ^#\ (CONFIG_[A-Za-z0-9_]+)\ is\ not\ set ]]; then
      sym=${BASH_REMATCH[1]} want=n
    else
      continue
    fi
    got=$(sed -n "s/^$sym=//p" "$config")
    if [ "${got:-n}" != "$want" ]; then
      echo "$sym: fragment=$want final=${got:-n}"
      dropped=$((dropped + 1))
    fi
  done < "$fragment"
  if [ "$dropped" -gt 0 ]; then
    echo "::warning::$(t "$dropped opsi fragment tidak masuk, lihat config-drop.log" "$dropped fragment options were dropped, see config-drop.log")"
  fi
fi
