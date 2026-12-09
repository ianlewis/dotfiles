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

# delete_old_files.cron.bash is meant to be run as a cron job to delete
# temporary files from a list of directories. The directories are
# hardcoded for safety. The age of files to delete can be specified as an
# argument (in days). If no argument is provided, files older than 28 days will
# be deleted.

set -euo pipefail

function _main() {
  # These variables are used by the argsparse library.
  local -a cumulated_values_path
  local program_options
  local argsparse_usage_description

  # shellcheck source=/dev/null
  . "${HOME}/.local/share/bash/lib/gnu-getopt/gnu-getopt.sh"

  ARGSPARSE_GNU_GETOPT="${ARGSPARSE_GNU_GETOPT:-$(get_gnu_getopt_or_error)}"

  # shellcheck source=/dev/null
  . "${HOME}/.local/share/bash/lib/bash-argsparse/argsparse.sh"

  argsparse_use_option "days" "Delete files older than X days." "value" "default:28" "short:d" "type:uint"
  argsparse_use_option "path" "Directory path to delete files from." "cumulativeset" "short:p" "type:directory"
  argsparse_use_option "verbose" "Verbose mode." "short:v"

  argsparse_allow_no_argument "true"

  # shellcheck disable=SC2034 # Used by argsparse.
  argsparse_usage_description="Move old files to the trash."

  # Command line parsing is done here.
  argsparse_parse_options "$@"

  local dirs=("${cumulated_values_path[@]}")
  local days="${program_options['days']}"
  local verbose="${program_options['verbose']:-}"

  # Determine the trash command to use based on the operating system.
  local trash_cli_path
  if [ "$(uname -s)" == "Darwin" ]; then
    # On macOS, use the built-in trash command to integrate with the system
    # trash.
    trash_cli_path="/usr/bin/trash"
    if [ ! -x "${trash_cli_path}" ]; then
      echo "ERROR: trash command not found." >&2
      exit 1
    fi
  else
    # On Linux, use the gtrash command to use the FreeDesktop.org trash
    # specification.
    trash_cli_path="${HOME}/.local/share/aquaproj-aqua/bin/gtrash"
    if [ ! -x "${trash_cli_path}" ]; then
      echo "ERROR: gtrash command not found. Please install gtrash." >&2
      exit 1
    fi
  fi

  if [ -n "${verbose}" ]; then
    echo "Moving files older than ${days} days to the trash..."
  fi
  for d in "${dirs[@]}"; do
    if [ -d "${d}" ]; then
      if [ -n "${verbose}" ]; then
        echo "${d}"
      fi

      # Move old files to the trash instead of deleting them immediately.
      # This is safer in case of accidental deletion. However, files should be
      # automatically deleted from the Trash.

      # Delete old files
      find "${d}" -type f -mtime +"${days}" -exec "${trash_cli_path}" {} \;

      # Delete old symbolic links
      find "${d}" -type l -mtime +"${days}" -exec "${trash_cli_path}" {} \;

      # Delete empty directories but do not delete the top level
      # directory.
      find "${d}" -mindepth 1 -type d -empty -exec "${trash_cli_path}" {} \;
    fi
  done
}

_main "$@"
