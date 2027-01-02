#!/usr/bin/env bash
# vim: set ft=bash:
#
# Copyright 2025 Ian Lewis
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

set -euo pipefail

# update_authorized_keys.sh downloads public SSH keys from GitHub and adds them
# to authorized_keys, taking care to not overwrite any existing local keys.

function _validate_authorized_keys_file() {
  local authorized_keys_file="${1}"
  local public_key_file="${2}"

  local parsed_authorized_keys=""
  # Only attempt to parse the authorized_keys file if it contains any
  # non-comment lines.
  if grep -qE '^[[:space:]]*[^#[:space:]]' "${authorized_keys_file}"; then
    if ! parsed_authorized_keys=$(ssh-keygen -lf "${authorized_keys_file}" 2>/dev/null); then
      echo "WARNING: Unable to parse ${authorized_keys_file}" >&2
      parsed_authorized_keys=""
    fi
  fi

  awk '{print NR": "$0}' "${public_key_file}" | while IFS= read -r line; do
    # Skip empty lines and comments
    if ! (grep -qE '^[[:space:]]*[^#[:space:]]' <(echo "${line#*: }")); then
      continue
    fi

    if parsed_key=$(ssh-keygen -lf <(echo "${line#*: }") 2>/dev/null); then
      if grep -qF "${parsed_key}" <(echo "${parsed_authorized_keys}"); then
        echo "# DUPLICATE: ${line#*: }"
      else
        echo "${line#*: }"
      fi
    else
      echo "${public_key_file}: Invalid syntax on line ${line%%:*}" >&2
      continue
    fi
  done
}

function _main() {
  # Adds public certs from GitHub to authorized_keys
  mkdir -p "${HOME}/.ssh"
  if [ ! -f "${HOME}/.ssh/authorized_keys" ]; then
    touch "${HOME}/.ssh/authorized_keys"
  fi

  if ! command -v awk >/dev/null 2>&1; then
    echo "ERROR: awk is required."
    exit 1
  fi

  if ! command -v ssh-keygen >/dev/null 2>&1; then
    echo "ERROR: ssh-keygen is required."
    exit 1
  fi

  # Only update authorized_keys if we can contact github. We want
  # to avoid writing an empty authorized_keys file if github.com is
  # inaccessible.
  local tempfile
  tempfile=$(mktemp)

  local new_keys=""
  local github_keys_tempfile
  github_keys_tempfile=$(mktemp)
  if curl --fail --silent https://github.com/ianlewis.keys >"${github_keys_tempfile}"; then
    echo "# GitHub public keys" >"${tempfile}"
    new_keys=$(_validate_authorized_keys_file "${tempfile}" "${github_keys_tempfile}")
    echo "${new_keys}" >>"${tempfile}"
  fi

  # Read authorized keys files from ~/.ssh/authorized_keys.d and add them to the
  # authorized_keys file, avoiding duplicates.
  if [ -d "${HOME}/.ssh/authorized_keys.d/" ]; then
    for f in "${HOME}"/.ssh/authorized_keys.d/*; do
      echo "# ${f}" >>"${tempfile}"
      new_keys=$(_validate_authorized_keys_file "${tempfile}" "${f}")
      echo "${new_keys}" >>"${tempfile}"
    done
  fi

  # Adds local authorized_keys if not already there
  # TODO(#1008): Remove support for authorized_keys.local
  if [ -f "${HOME}/.ssh/authorized_keys.local" ]; then
    echo "# ${HOME}/.ssh/authorized_keys.local" >>"${HOME}/.ssh/authorized_keys"
    new_keys=$(_validate_authorized_keys_file "${tempfile}" "${HOME}/.ssh/authorized_keys.local")
    echo "${new_keys}" >>"${tempfile}"
  fi

  # Final sanity check. Each addition to the file has already been validated,
  # but we want to make sure the final file is valid before overwriting the
  # existing authorized_keys file.
  if ssh-keygen -lf "${tempfile}" >/dev/null 2>&1; then
    cp "${tempfile}" "${HOME}/.ssh/authorized_keys"
  else
    echo "ERROR: Invalid syntax in authorized_keys file. Not updating." >&2
    exit 1
  fi
}

_main "$@"
