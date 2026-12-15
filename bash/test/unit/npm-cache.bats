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

setup() {
  BASE_PATH="$(cd "$(dirname "$(dirname "$(dirname "$(dirname "${BATS_TEST_FILENAME}")")")")" >/dev/null 2>&1 && pwd)"

  load "${BASE_PATH}/bash/test/test_helper/bats-support/load"
  load "${BASE_PATH}/bash/test/test_helper/bats-assert/load"

  export XDG_DATA_HOME="${BATS_TEST_TMPDIR}/data"
  cron_line="$(grep 'nodenv/shims/npm.*cache verify' "${BASE_PATH}/cron/crontab")"
  read -r minute hour day month weekday cron_command <<<"${cron_line}"
}

@test "npm cache verification runs daily with the nodenv environment" {
  [ "${minute} ${hour} ${day} ${month} ${weekday}" = "45 1 * * *" ]
  mkdir -p "${XDG_DATA_HOME}/nodenv/shims"
  cat >"${XDG_DATA_HOME}/nodenv/shims/npm" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" "${NODENV_ROOT}" "${PATH}"
EOF
  chmod +x "${XDG_DATA_HOME}/nodenv/shims/npm"

  run bash -c "${cron_command}"
  assert_success
  assert_line --index 0 "cache verify"
  assert_line --index 1 "${XDG_DATA_HOME}/nodenv"
  assert_line --index 2 "${XDG_DATA_HOME}/nodenv/bin:${PATH}"
}

@test "npm cache verification skips an unavailable npm" {
  run bash -c "${cron_command}"
  assert_success
  assert_output ""
}

@test "npm cache verification reports npm failures" {
  mkdir -p "${XDG_DATA_HOME}/nodenv/shims"
  printf '#!/usr/bin/env bash\nexit 42\n' >"${XDG_DATA_HOME}/nodenv/shims/npm"
  chmod +x "${XDG_DATA_HOME}/nodenv/shims/npm"

  run bash -c "${cron_command}"
  assert_failure 42
}
