#!/usr/bin/env bash
# shellcheck shell=bash
# small key = value reader for the model-link toml file

config_trim() {
  local value=$1
  value=${value#"${value%%[![:space:]]*}"}
  value=${value%"${value##*[![:space:]]}"}
  printf '%s' "$value"
}

config_strip_quotes() {
  local value=$1 dq='"' sq="'"
  case $value in
    "$dq"*"$dq") value=${value#"$dq"}; value=${value%"$dq"} ;;
    "$sq"*"$sq") value=${value#"$sq"}; value=${value%"$sq"} ;;
  esac
  printf '%s' "$value"
}

config_expand_home() {
  local path=$1
  case $path in
    "~") printf '%s' "$HOME" ;;
    "~/"*) printf '%s/%s' "$HOME" "${path#"~/"}" ;;
    *) printf '%s' "$path" ;;
  esac
}

config_load() {
  local file=$1 line key value lineno=0
  if [ ! -f "$file" ]; then
    printf 'config: no such file: %s\n' "$file" >&2
    return 1
  fi
  CONFIG_KEYS=""
  while IFS= read -r line || [ -n "$line" ]; do
    lineno=$((lineno + 1))
    line=$(config_trim "$line")
    case $line in
      ''|'#'*) continue ;;
    esac
    case $line in
      *=*) ;;
      *)
        printf 'config: line %d is not key = value\n' "$lineno" >&2
        return 1
        ;;
    esac
    key=$(config_trim "${line%%=*}")
    value=$(config_trim "${line#*=}")
    case $key in
      ''|*[!A-Za-z0-9_]*)
        printf 'config: bad key on line %d\n' "$lineno" >&2
        return 1
        ;;
    esac
    printf -v "CONFIG_$key" '%s' "$value"
    CONFIG_KEYS="$CONFIG_KEYS $key"
  done < "$file"
  return 0
}

config_get() {
  local key=$1 fallback=${2-} name value
  name="CONFIG_$key"
  value=${!name-}
  if [ -z "$value" ]; then
    printf '%s' "$fallback"
    return 0
  fi
  config_strip_quotes "$value"
}

config_list() {
  local key=$1 raw item old_ifs
  raw=$(config_get "$key" "")
  raw=${raw#\[}
  raw=${raw%\]}
  old_ifs=$IFS
  IFS=,
  for item in $raw; do
    item=$(config_trim "$item")
    [ -n "$item" ] || continue
    config_strip_quotes "$item"
    printf '\n'
  done
  IFS=$old_ifs
}

config_keys() {
  local key
  for key in $CONFIG_KEYS; do
    printf '%s\n' "$key"
  done
}
