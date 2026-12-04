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

# Bash completion for age ~1.4.0.
# https://github.com/FiloSottile/age

_age_completion() {
  local cur prev opts
  COMPREPLY=()
  cur="${COMP_WORDS[COMP_CWORD]}"
  prev="${COMP_WORDS[COMP_CWORD - 1]}"
  opts="-e --encrypt -d --decrypt -o --output -a --armor -p --passphrase -r --recipient -R --recipients-file -i --identity -j --plugin --version -h --help"

  case "${prev}" in
  -o | --output | -R | --recipients-file | -i | --identity)
    #
    mapfile -t COMPREPLY < <(compgen -f -- "${cur}")
    return 0
    ;;
  -r | --recipient)
    return 0
    ;;
  esac

  if [[ ${cur} == -* ]]; then
    mapfile -t COMPREPLY < <(compgen -W "${opts}" -- "${cur}")
    return 0
  fi

  mapfile -t COMPREPLY < <(compgen -f -- "${cur}")
}

_age_keygen_completion() {
  local cur prev opts
  COMPREPLY=()
  cur="${COMP_WORDS[COMP_CWORD]}"
  prev="${COMP_WORDS[COMP_CWORD - 1]}"
  opts="-o --output -y --version -h --help"

  case "${prev}" in
  -o | --output)
    mapfile -t COMPREPLY < <(compgen -f -- "${cur}")
    return 0
    ;;
  esac

  if [[ ${cur} == -* ]]; then
    mapfile -t COMPREPLY < <(compgen -W "${opts}" -- "${cur}")
    return 0
  fi

  mapfile -t COMPREPLY < <(compgen -f -- "${cur}")
}

complete -o filenames -F _age_completion age
complete -o filenames -F _age_keygen_completion age-keygen
