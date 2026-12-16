#!/usr/bin/env bash
# vim: set ft=bash:
#
# Copyright 2026 Ian Lewis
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

export XDG_DATA_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}"
export NODENV_ROOT="${NODENV_ROOT:-${XDG_DATA_HOME}/nodenv}"
if [[ -d "${NODENV_ROOT}/bin" ]]; then
  if [[ ":${PATH}:" != *":${NODENV_ROOT}/bin:"* ]]; then
    export PATH="${NODENV_ROOT}/bin:${PATH}"
  fi
  init_output=$(nodenv init - bash)
  eval "${init_output}"
fi

if output=$(npm cache verify 2>&1); then
  exit 0
else
  status=$?
  if [[ -n "${output}" ]]; then
    printf '%s\n' "${output}" >&2
  fi
  exit "${status}"
fi
