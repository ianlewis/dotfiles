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

  TEST_HOME="${BATS_TEST_TMPDIR}/home"
  MOCK_BIN="${BATS_TEST_TMPDIR}/bin"
  mkdir -p "${TEST_HOME}/.local/share/bash/lib" "${MOCK_BIN}"
  ln -s "${BASE_PATH}/bash/lib/gnu-getopt" "${TEST_HOME}/.local/share/bash/lib/gnu-getopt"
  ln -s "${BASE_PATH}/bash/lib/bash-argsparse" "${TEST_HOME}/.local/share/bash/lib/bash-argsparse"

  cat >"${MOCK_BIN}/docker" <<'EOF'
#!/usr/bin/env bash
printf 'docker %s\n' "$*"
EOF
  chmod +x "${MOCK_BIN}/docker"
}

@test "docker prune removes build cache older than 160 hours" {
  HOME="${TEST_HOME}" PATH="${MOCK_BIN}:${PATH}" run "${BASE_PATH}/bin/all/docker_prune.cron.bash"
  assert_success
  assert_output --partial "docker container prune --force --filter until=160h"
  assert_output --partial "docker image prune --all --force --filter until=720h"
  assert_output --partial "docker builder prune --all --force --filter until=160h"
}

@test "docker prune accepts custom durations" {
  HOME="${TEST_HOME}" PATH="${MOCK_BIN}:${PATH}" run "${BASE_PATH}/bin/all/docker_prune.cron.bash" \
    --container-until 24h --image-until 72h --builder-until 48h
  assert_success
  assert_output --partial "docker container prune --force --filter until=24h"
  assert_output --partial "docker image prune --all --force --filter until=72h"
  assert_output --partial "docker builder prune --all --force --filter until=48h"
}

@test "docker prune preserves positional durations with options" {
  HOME="${TEST_HOME}" PATH="${MOCK_BIN}:${PATH}" run "${BASE_PATH}/bin/all/docker_prune.cron.bash" \
    --builder-until 48h 24h 72h
  assert_success
  assert_output --partial "docker container prune --force --filter until=24h"
  assert_output --partial "docker image prune --all --force --filter until=72h"
  assert_output --partial "docker builder prune --all --force --filter until=48h"
}
