#!/usr/bin/env bash

set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
installer="$root/script/install.sh"
manager="$root/script/znode.sh"
scanner_shield="$root/script/scanner-shield.sh"
readme="$root/README.md"
release_workflow="$root/.github/workflows/publish-release-assets.yml"

fail() {
    echo "security_scripts_test: $*" >&2
    exit 1
}

contains() {
    local file="$1"
    local text="$2"
    grep -Fq -- "$text" "$file" || fail "expected $(basename "$file") to contain: $text"
}

not_contains() {
    local file="$1"
    local text="$2"
    if grep -Fq -- "$text" "$file"; then
        fail "expected $(basename "$file") not to contain: $text"
    fi
}

extract_function_before() {
    local file="$1"
    local function_name="$2"
    local next_function="$3"
    sed -n "/^${function_name}() {$/,/^${next_function}() {$/p" "$file" | sed '$d'
}

bash -n "$installer"
bash -n "$manager"
bash -n "$scanner_shield"

for privileged_script in "$installer" "$manager"; do
    contains "$privileged_script" 'PATH=/usr/sbin:/usr/bin:/sbin:/bin'
    contains "$privileged_script" 'unset BASH_ENV ENV CDPATH GLOBIGNORE LD_PRELOAD LD_LIBRARY_PATH OPENSSL_CONF'
    contains "$privileged_script" 'umask 077'
    if grep -Eq '^PATH=.*(/usr/local/bin|/usr/local/sbin)' "$privileged_script"; then
        fail "privileged PATH contains /usr/local in $(basename "$privileged_script")"
    fi
done

contains "$installer" '--agent-token-stdin'
contains "$installer" '--agent-token is disabled because command-line secrets leak'
contains "$installer" 'Legacy --node-id/--api-key enrollment is disabled'
contains "$installer" 'validate_https_api_host "$existing_api_host"'
contains "$installer" 'Existing Agent.ApiHost is missing or does not use HTTPS'
contains "$installer" 'refusing to rotate its token or retarget the panel automatically'
contains "$installer" 'normalized_existing_host=$(https_api_origin "$existing_api_host")'
contains "$installer" 'normalized_supplied_host=$(https_api_origin "$API_HOST_ARG")'
contains "$installer" 'rewrite_agent_token /etc/znode/config.json "$updated_config" "$AGENT_TOKEN_ARG"'
contains "$installer" '"${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}" "${BASH_REMATCH[4]}"'
contains "$installer" 'temporary_config=$(mktemp /etc/znode/config.json.XXXXXX)'
contains "$installer" 'mv -f "$temporary_config" "$config_file"'
contains "$installer" 'checksum_url="${asset_url}.dgst"'
contains "$installer" '/releases/tags/${version}'
contains "$installer" '/"digest": "sha256:/'
contains "$installer" '[[ "$expected" != "$actual" ]]'
contains "$installer" 'archive_size > 268435456'
contains "$installer" 'uncompressed_size > 536870912'
contains "$installer" 'find "$staging_directory" -type l'
contains "$installer" '(\.[0-9]+)?'
contains "$installer" 'explicit_version=true'
contains "$installer" 'validate_release_transition "$last_version" "$current_version" "$explicit_version"'
contains "$installer" 'staging_directory=$(mktemp -d'
contains "$installer" 'validate_geodata "$staging_directory"'
contains "$installer" 'install_geodata "$current_directory"'
contains "$installer" 'mv "$current_directory" "$previous_directory"'
contains "$installer" 'restore_previous_runtime'
contains "$installer" 'verify_runtime_checksum "$previous_directory"'
contains "$installer" 'if ! ensure_zboard_config_type; then'
contains "$installer" 'secure_znode_config_permissions'
contains "$installer" 'chown root:root "$config_file" && chmod 600 "$config_file"'
contains "$installer" 'LimitNOFILE=262144'
contains "$installer" 'for sysctl_file in /etc/sysctl.d/99-znode-udp.conf /etc/sysctl.d/zz-znode-tuning.conf; do'
contains "$installer" "grep -q '^# Managed by the ZNode installer'"
contains "$installer" '    remove_kernel_tuning'
not_contains "$installer" 'tune_udp_socket_buffers'
not_contains "$installer" 'net.core.rmem_max=33554432'
not_contains "$installer" 'remove_tcp_tuning'
not_contains "$installer" 'tune_tcp_stack'
not_contains "$installer" 'net.ipv4.tcp_adv_win_scale'
not_contains "$manager" 'tune-os'
contains "$installer" 'TasksMax=8192'
contains "$installer" 'MemoryMax=90%'
contains "$installer" 'rollback_activated_runtime "$had_previous"'
contains "$installer" 'systemctl is-active --quiet znode'
not_contains "$installer" 'systemctl status znode | grep Active'
contains "$manager" 'systemctl is-active --quiet znode'
not_contains "$manager" 'systemctl status znode | grep Active'
contains "$installer" 'acquire_znode_operation_lock || exit 1'
contains "$installer" 'trap release_znode_operation_lock EXIT'
not_contains "$installer" 'if restore_previous_runtime; then'
contains "$installer" 'update được đánh dấu thất bại'
contains "$installer" 'manager_ref=$(latest_release_version "$RELEASE_REPO_ARG")'
contains "$installer" 'download_verified_script_asset "$RELEASE_REPO_ARG" "$manager_ref" znode.sh "$temporary"'
contains "$installer" 'temporary=$(mktemp /usr/bin/.znode.XXXXXX)'
contains "$installer" 'mv -f "$temporary" "$destination"'
contains "$installer" 'mv -f "$manager" /usr/bin/znode'
contains "$manager" '/usr/local/znode.previous/.znode.sha256'
contains "$manager" "--proto '=https' --tlsv1.2"
contains "$manager" 'target_version="$1"'
contains "$manager" 'download_verified_script_asset "$release_repo" "$trusted_installer_ref" install.sh "$temporary"'
contains "$manager" 'bash "$temporary" "$target_version" "$@"'
contains "$manager" 'download_verified_script_asset "$release_repo" "$manager_ref" znode.sh "$temporary"'
contains "$manager" 'temporary=$(mktemp /usr/bin/.znode.XXXXXX)'
contains "$manager" 'mv -f "$temporary" /usr/bin/znode'
contains "$manager" 'return "$update_status"'
contains "$manager" 'validate_runtime_geodata /usr/local/znode.previous'
contains "$manager" 'install_runtime_geodata /usr/local/znode'
contains "$manager" 'restore_runtime_after_failed_rollback'
contains "$manager" 'rollback() ('
contains "$manager" 'acquire_znode_operation_lock || return 1'
contains "$manager" 'rm /usr/local/znode.previous/ /usr/local/znode.older/ -rf'
contains "$release_workflow" 'actions/checkout@d23441a48e516b6c34aea4fa41551a30e30af803'
contains "$release_workflow" 'persist-credentials: false'
contains "$release_workflow" 'openssl dgst -sha256 "$archive"'
contains "$release_workflow" '"${archive}.dgst"'
contains "$release_workflow" 'script/install.sh'
# A failed start exits non-zero; the service managers must keep retrying it.
contains "$installer" 'StartLimitIntervalSec=0'
contains "$installer" 'Restart=on-failure'
not_contains "$installer" 'StartLimitBurst=5'
contains "$installer" 'supervisor="supervise-daemon"'
contains "$installer" 'respawn_max=0'
contains "$release_workflow" 'script/znode.sh'
contains "$release_workflow" '--verify-tag'
contains "$scanner_shield" 'table inet zboard_scanner_shield'
contains "$scanner_shield" 'policy accept'
not_contains "$scanner_shield" 'policy drop'

not_contains "$manager" 'bash <(curl'
not_contains "$manager" '--no-check-certificate'
not_contains "$manager" 'systemctl stop firewalld.service'
not_contains "$manager" 'ufw disable'
not_contains "$manager" 'iptables -P INPUT ACCEPT'
not_contains "$manager" '${release_repo}/${target_version}/script/install.sh'
not_contains "$manager" 'raw.githubusercontent.com'
not_contains "$installer" 'raw.githubusercontent.com'
not_contains "$installer" 'curl -sL "$url"'
not_contains "$installer" 'sed "s|^\([[:space:]]*\"AgentToken\"'
not_contains "$readme" "--agent-token 'AGENT_TOKEN'"

eval "$(extract_function_before "$installer" https_api_origin validate_https_api_host)"
[[ "$(https_api_origin 'https://Panel.Example:443/agent')" == 'https://panel.example' ]] \
    || fail 'HTTPS origin normalization did not normalize host/default port'
[[ "$(https_api_origin 'https://panel.example:8443/agent')" == 'https://panel.example:8443' ]] \
    || fail 'HTTPS origin normalization dropped a non-default port'
if https_api_origin 'http://panel.example' >/dev/null; then
    fail 'external HTTP ApiHost was accepted'
fi
if https_api_origin 'https://panel.example:70000' >/dev/null; then
    fail 'out-of-range HTTPS port was accepted'
fi

green=
plain=
eval "$(extract_function_before "$installer" migrate_legacy_connection_profile secure_znode_config_permissions)"
migration_directory=$(mktemp -d)
trap 'rm -rf "$migration_directory"' EXIT
printf '%s\n' '{"ConnectionConfig":{"MaxConnectionsPerUser":128,"MaxConnections":32768}}' > "$migration_directory/legacy.json"
migrate_legacy_connection_profile "$migration_directory/legacy.json" >/dev/null
grep -Fq '"MaxConnectionsPerUser":128,' "$migration_directory/legacy.json" \
    || fail 'explicit 128 per-user session limit was unexpectedly changed'
printf '%s\n' '{"ConnectionConfig":{"Handshake":4,"ConnIdle":30,"BufferSize":16,"DisableUDPContentSniffing":false,"MaxConnectionsPerUser":128,"MaxConnections":32768}}' > "$migration_directory/legacy-profile.json"
migrate_legacy_connection_profile "$migration_directory/legacy-profile.json" >/dev/null
grep -Fq '"BufferSize": 128,' "$migration_directory/legacy-profile.json" \
    || fail 'legacy buffer profile was not migrated to 128 KiB'
grep -Fq '"ConnIdle": 300,' "$migration_directory/legacy-profile.json" \
    || fail 'legacy idle timeout was not migrated to 300 seconds'
printf '%s\n' '{"ConnectionConfig":{"Handshake":15,"ConnIdle":120,"BufferSize":64,"DisableUDPContentSniffing":false,"MaxConnectionsPerUser":128,"MaxConnections":32768}}' > "$migration_directory/current-regression-profile.json"
migrate_legacy_connection_profile "$migration_directory/current-regression-profile.json" >/dev/null
grep -Fq '"BufferSize": 128,' "$migration_directory/current-regression-profile.json" \
    || fail 'current regression buffer profile was not migrated to 128 KiB'
grep -Fq '"ConnIdle": 300,' "$migration_directory/current-regression-profile.json" \
    || fail 'current idle timeout was not migrated to 300 seconds'
grep -Fq '"MaxConnectionsPerUser":128,' "$migration_directory/legacy-profile.json" \
    || fail 'profile migration changed the explicit per-user session limit'
printf '%s\n' '{"ConnectionConfig":{"MaxConnectionsPerUser":256,"MaxConnections":32768}}' > "$migration_directory/custom.json"
migrate_legacy_connection_profile "$migration_directory/custom.json" >/dev/null
grep -Fq '"MaxConnectionsPerUser":256,' "$migration_directory/custom.json" \
    || fail 'custom per-user session limit was unexpectedly changed'

eval "$(extract_function_before "$installer" migrate_legacy_agent_redis_placeholder secure_znode_config_permissions)"
cat > "$migration_directory/legacy-redis.json" <<'EOF'
{
  "Agent": {
    "PollInterval": 15,
    "GlobalDeviceLimitConfig": {
      "Enable": false,
      "SyncEnabled": false,
      "SyncChannel": "v2board:device-sync",
      "RedisNetwork": "tcp",
      "RedisAddr": "127.0.0.1:6379",
      "RedisDB": 0,
      "Timeout": 2,
      "Expiry": 120,
      "RefreshInterval": 40,
      "MaxIPsPerUser": 256,
      "KeyPrefix": "znode:device",
      "FailClosed": false
    }
  }
}
EOF
migrate_legacy_agent_redis_placeholder "$migration_directory/legacy-redis.json" >/dev/null
not_contains "$migration_directory/legacy-redis.json" 'GlobalDeviceLimitConfig'
not_contains "$migration_directory/legacy-redis.json" '127.0.0.1:6379'
grep -Fq '"PollInterval": 15' "$migration_directory/legacy-redis.json" \
    || fail 'Redis placeholder migration damaged the preceding Agent setting'

cat > "$migration_directory/custom-redis.json" <<'EOF'
{
  "Agent": {
    "PollInterval": 15,
    "GlobalDeviceLimitConfig": {
      "Enable": true,
      "RedisAddr": "redis.custom:6380",
      "Timeout": 3
    }
  }
}
EOF
cp "$migration_directory/custom-redis.json" "$migration_directory/custom-redis.before"
migrate_legacy_agent_redis_placeholder "$migration_directory/custom-redis.json" >/dev/null
cmp -s "$migration_directory/custom-redis.before" "$migration_directory/custom-redis.json" \
    || fail 'custom Redis fallback was unexpectedly changed'

cat > "$migration_directory/enabled-local-redis.json" <<'EOF'
{
  "Agent": {
    "PollInterval": 15,
    "GlobalDeviceLimitConfig": {
      "Enable": true,
      "SyncEnabled": true,
      "RedisAddr": "127.0.0.1:6379",
      "Timeout": 2
    }
  }
}
EOF
migrate_legacy_agent_redis_placeholder "$migration_directory/enabled-local-redis.json" >/dev/null
not_contains "$migration_directory/enabled-local-redis.json" '127.0.0.1:6379'

eval "$(extract_function_before "$installer" rewrite_agent_token validate_existing_agent_binding)"
test_directory=$(mktemp -d)
trap 'rm -rf "$test_directory"' EXIT
printf '{\n  "Agent": {\n    "AgentToken": "old",   \r\n    "PollInterval": 15\n  }\n}\n' > "$test_directory/config.json"
rewrite_agent_token "$test_directory/config.json" "$test_directory/updated.json" 'new-token' \
    || fail 'safe AgentToken line with trailing whitespace was rejected'
grep -Fq '"AgentToken": "new-token",' "$test_directory/updated.json" \
    || fail 'AgentToken rewrite dropped the JSON comma'
grep -Fq '"PollInterval": 15' "$test_directory/updated.json" \
    || fail 'AgentToken rewrite removed neighboring settings'
printf '{"AgentToken": "old", "PollInterval": 15}\n' > "$test_directory/inline.json"
if rewrite_agent_token "$test_directory/inline.json" "$test_directory/inline-updated.json" 'new-token'; then
    fail 'unsafe inline AgentToken rewrite was accepted'
fi

lock_functions="$(extract_function_before "$installer" acquire_znode_operation_lock release_znode_operation_lock)"
lock_functions+=$'\n'
lock_functions+="$(extract_function_before "$installer" release_znode_operation_lock validate_geodata)"
eval "$lock_functions"
red=''
plain=''
ZNODE_OPERATION_LOCK_FILE="$test_directory/operation.lock"
ZNODE_OPERATION_LOCK_DIRECTORY="${ZNODE_OPERATION_LOCK_FILE}.d"
ZNODE_OPERATION_LOCK_BACKEND=''
acquire_znode_operation_lock || fail 'could not acquire the first operation lock'
printf '%s\n' \
    '#!/usr/bin/env bash' \
    "$lock_functions" \
    'red=""' \
    'plain=""' \
    'ZNODE_OPERATION_LOCK_FILE="$1"' \
    'ZNODE_OPERATION_LOCK_DIRECTORY="${ZNODE_OPERATION_LOCK_FILE}.d"' \
    'ZNODE_OPERATION_LOCK_BACKEND=""' \
    'if acquire_znode_operation_lock; then release_znode_operation_lock; exit 0; fi' \
    'exit 1' > "$test_directory/lock-probe.sh"
if bash "$test_directory/lock-probe.sh" "$ZNODE_OPERATION_LOCK_FILE" >/dev/null 2>&1; then
    fail 'a concurrent operation acquired the active ZNode lock'
fi
release_znode_operation_lock
bash "$test_directory/lock-probe.sh" "$ZNODE_OPERATION_LOCK_FILE" >/dev/null 2>&1 \
    || fail 'operation lock was not reusable after release'

eval "$(extract_function_before "$manager" validate_release_version sha256_file)"
release_transition_functions=$(sed -n '/^validate_release_version() {$/,/^latest_release_version() {$/p' "$installer" | sed '$d')
eval "$release_transition_functions"
type -t validate_release_transition >/dev/null \
    || fail 'installer has no explicit, verified downgrade policy'
validate_release_transition v1.37.53 v1.37.55 true \
    || fail 'an explicitly requested older release should be eligible for checksum verification'
if validate_release_transition v1.37.53 v1.37.55 false; then
    fail 'the latest-release path must not downgrade implicitly'
fi
validate_release_transition v1.37.56 v1.37.55 false \
    || fail 'a newer release should remain eligible without an explicit version'
eval "$(extract_function_before "$manager" sha256_file latest_release_version)"
eval "$(extract_function_before "$manager" latest_release_version download_verified_script_asset)"
eval "$(extract_function_before "$manager" download_verified_script_asset run_installer)"
eval "$(extract_function_before "$manager" run_installer install)"
mkdir -p "$test_directory/mock-bin"
cat > "$test_directory/mock-bin/curl" <<'MOCK_CURL'
#!/usr/bin/env bash
set -e
output=""
url=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    -o) output="$2"; shift 2 ;;
    https://*) url="$1"; shift ;;
    *) shift ;;
  esac
done
write_payload() {
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'printf '\''%s\n'\'' "$@" > "$RUN_INSTALLER_CAPTURE"'
    printf '# verified release fixture %.0s' {1..48}
    printf '\n'
  } > "$1"
}
if [[ "$url" == *"/releases/latest" ]]; then
  printf '{"tag_name":"v9.9"}\n'
elif [[ "$url" == *"/releases/tags/v9.9" ]]; then
  fixture=$(mktemp)
  write_payload "$fixture"
  digest=$(openssl dgst -sha256 "$fixture" | awk '{print tolower($NF)}')
  rm -f "$fixture"
  printf '  "name": "install.sh",\n  "digest": "sha256:%s"\n' "$digest"
else
  printf '%s\n' "$url" > "$RUN_INSTALLER_URL_CAPTURE"
  write_payload "$output"
fi
MOCK_CURL
chmod 0755 "$test_directory/mock-bin/curl"
release_repo='example/znode'
red=''
plain=''
export RUN_INSTALLER_URL_CAPTURE="$test_directory/installer-url"
export RUN_INSTALLER_CAPTURE="$test_directory/installer-args"
PATH="$test_directory/mock-bin:$PATH" run_installer v1.2 --release-repo example/znode \
    || fail 'trusted installer loader fixture failed'
grep -Fq '/releases/download/v9.9/install.sh' "$RUN_INSTALLER_URL_CAPTURE" \
    || fail 'explicit target selected its own historical installer'
[[ "$(sed -n '1p' "$RUN_INSTALLER_CAPTURE")" == 'v1.2' ]] \
    || fail 'explicit binary target was not passed as loader data'

manager_geodata_functions=$(sed -n '/^validate_runtime_geodata() {$/,/^swap_runtime_trees() {$/p' "$manager" | sed '$d')
eval "$manager_geodata_functions"
eval "$(extract_function_before "$manager" swap_runtime_trees start_znode_service)"
mkdir -p "$test_directory/runtime-geodata" "$test_directory/live-geodata"
dd if=/dev/zero of="$test_directory/runtime-geodata/geoip.dat" bs=1024 count=1 >/dev/null 2>&1
dd if=/dev/zero of="$test_directory/runtime-geodata/geosite.dat" bs=1024 count=1 >/dev/null 2>&1
printf 'old-ip\n' > "$test_directory/live-geodata/geoip.dat"
printf 'old-site\n' > "$test_directory/live-geodata/geosite.dat"
# znode.sh has a function of this name; the copy must not end up in it.
install() { fail "install_runtime_geodata called the installer instead of install(1)"; }
install_runtime_geodata "$test_directory/runtime-geodata" "$test_directory/live-geodata" \
    || fail 'rollback geodata transaction rejected valid release files'
cmp -s "$test_directory/runtime-geodata/geoip.dat" "$test_directory/live-geodata/geoip.dat" \
    || fail 'rollback did not activate geoip.dat from the selected runtime'
cmp -s "$test_directory/runtime-geodata/geosite.dat" "$test_directory/live-geodata/geosite.dat" \
    || fail 'rollback did not activate geosite.dat from the selected runtime'

mkdir -p "$test_directory/runtime-current" "$test_directory/runtime-previous"
printf 'current\n' > "$test_directory/runtime-current/marker"
printf 'previous\n' > "$test_directory/runtime-previous/marker"
swap_runtime_trees "$test_directory/runtime-current" "$test_directory/runtime-previous" \
    || fail 'runtime tree swap failed in an isolated transaction'
[[ "$(sed -n '1p' "$test_directory/runtime-current/marker")" == 'previous' ]] \
    || fail 'rollback did not activate the previous runtime tree'
[[ "$(sed -n '1p' "$test_directory/runtime-previous/marker")" == 'current' ]] \
    || fail 'rollback did not preserve the replaced runtime tree'

fixture_digest=$(printf '%064d' 0)
parsed_digest=$(printf 'SHA2-256= %s\n' "$fixture_digest" \
    | awk 'toupper($1) ~ /^SHA(2-)?256=$/ {print tolower($2); exit}')
[[ "$parsed_digest" == "$fixture_digest" ]] || fail 'workflow .dgst SHA-256 format was not parsed'

metadata=$(printf '  "name": "znode-linux-64.zip",\n  "digest": "sha256:%s"\n' "$fixture_digest")
metadata_digest=$(printf '%s\n' "$metadata" | awk -v asset='znode-linux-64.zip' '
    /"name":/ { selected = index($0, "\"" asset "\"") > 0 }
    selected && /"digest": "sha256:/ {
        value=$0
        sub(/^.*"digest": "sha256:/, "", value)
        sub(/".*$/, "", value)
        print tolower(value)
        exit
    }
')
[[ "$metadata_digest" == "$fixture_digest" ]] || fail 'GitHub asset SHA-256 metadata was not parsed'

validate_line=$(grep -nF 'validate_geodata "$staging_directory"' "$installer" | head -n 1 | cut -d: -f1)
activate_line=$(grep -nF 'if ! mv "$staging_directory" "$current_directory"' "$installer" | head -n 1 | cut -d: -f1)
install_geodata_line=$(grep -nF 'if ! install_geodata "$current_directory"' "$installer" | tail -n 1 | cut -d: -f1)
[[ "$validate_line" -lt "$activate_line" ]] || fail 'geodata must be validated before runtime activation'
[[ "$install_geodata_line" -gt "$activate_line" ]] || fail 'geodata must not mutate /etc before runtime activation'

migration_line=$(grep -nF '        if ! migrate_legacy_connection_profile; then' "$installer" | tail -n 1 | cut -d: -f1)
openrc_restart_line=$(grep -nF '            service znode restart' "$installer" | tail -n 1 | cut -d: -f1)
[[ "$openrc_restart_line" -gt "$migration_line" ]] || fail 'Alpine update must restart, not merely start, the service'

transition_line=$(grep -nF 'validate_release_transition "$last_version" "$current_version" "$explicit_version"' "$installer" | head -n 1 | cut -d: -f1)
verified_release_line=$(grep -nF 'if ! download_verified_release "$last_version" "$archive"; then' "$installer" | head -n 1 | cut -d: -f1)
activate_release_line=$(grep -nF 'if ! mv "$staging_directory" "$current_directory"; then' "$installer" | head -n 1 | cut -d: -f1)
[[ "$transition_line" -lt "$verified_release_line" && "$verified_release_line" -lt "$activate_release_line" ]] \
    || fail 'an explicit downgrade must pass checksum verification before runtime activation'

# UDP content sniffing is always on; the retired key is no longer written.
not_contains "$installer" '"DisableUDPContentSniffing": true'
contains "$installer" '"BufferSize": 128'
# New installs carry no session caps; ZNode ignores the keys like v2node.
not_contains "$installer" '"MaxConnectionsPerUser"'
not_contains "$installer" 's/"MaxConnectionsPerUser"[[:space:]]*:[[:space:]]*128[[:space:]]*,/"MaxConnectionsPerUser": 512,/'
not_contains "$installer" 's/"DisableUDPContentSniffing"[[:space:]]*:[[:space:]]*false/"DisableUDPContentSniffing": true/'
not_contains "$installer" '"RedisAddr": "127.0.0.1:6379"'
contains "$installer" 'migrate_legacy_agent_redis_placeholder'

rollback_geodata_line=$(grep -nF 'if ! install_runtime_geodata /usr/local/znode; then' "$manager" | head -n 1 | cut -d: -f1)
rollback_start_line=$(grep -nF '    start_znode_service || true' "$manager" | head -n 1 | cut -d: -f1)
[[ "$rollback_geodata_line" -lt "$rollback_start_line" ]] || fail 'rollback geodata must be activated before service start'

# GitHub 5xx: release files fall back to a mirror after GitHub retries; the
# checksum file never does. Both scripts carry the same helper.
for script in "$installer" "$manager"; do
    eval "$(extract_function_before "$script" fetch_release_file download_verified_script_asset)"
    mkdir -p "$test_directory/mirror-bin"
    cat > "$test_directory/mirror-bin/curl" <<'MIRROR_CURL'
#!/usr/bin/env bash
output=""
url=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    -o) output="$2"; shift 2 ;;
    https://*) url="$1"; shift ;;
    *) shift ;;
  esac
done
printf '%s\n' "$url" >> "$MIRROR_CURL_LOG"
case "$url" in
  https://github.com/*) echo 'curl: (22) The requested URL returned error: 500' >&2; exit 22 ;;
  https://api.github.com/repos/example/znode/releases/tags/*)
    printf '%s\n' '{' '  "url": "https://api.github.com/repos/example/znode/releases/1",' '  "assets": [' \
      '    {' '      "url": "https://api.github.com/repos/example/znode/releases/assets/41",' '      "name": "znode-linux-64.zip.dgst",' '    },' \
      '    {' '      "url": "https://api.github.com/repos/example/znode/releases/assets/42",' '      "name": "znode-linux-64.zip",' '    }' '  ]' '}'
    exit 0 ;;
  https://api.github.com/repos/example/znode/releases/assets/*)
    if [[ "${MIRROR_API_OK:-0}" != 1 ]]; then echo 'curl: (22) The requested URL returned error: 504' >&2; exit 22; fi ;;
esac
if [[ -n "$output" ]]; then printf 'payload\n' > "$output"; else printf 'payload\n'; fi
MIRROR_CURL
    chmod 0755 "$test_directory/mirror-bin/curl"
    export MIRROR_CURL_LOG="$test_directory/mirror-urls"
    asset='https://github.com/example/znode/releases/download/v9.9/znode-linux-64.zip'

    : > "$MIRROR_CURL_LOG"
    ZNODE_RELEASE_MIRRORS='https://mirror-a.example/ https://mirror-b.example/' \
        PATH="$test_directory/mirror-bin:$PATH" \
        fetch_release_file "$asset" "$test_directory/fetched" 2>/dev/null \
        || fail "$(basename "$script") did not fall back to a mirror after GitHub 5xx"
    [[ "$(sed -n '1p' "$MIRROR_CURL_LOG")" == "$asset" ]] \
        || fail "$(basename "$script") did not try GitHub first"
    [[ "$(sed -n '2p' "$MIRROR_CURL_LOG")" == 'https://api.github.com/repos/example/znode/releases/tags/v9.9' ]] \
        || fail "$(basename "$script") did not look the asset up in GitHub's API next"
    [[ "$(sed -n '3p' "$MIRROR_CURL_LOG")" == 'https://api.github.com/repos/example/znode/releases/assets/42' ]] \
        || fail "$(basename "$script") did not download the matching asset through GitHub's API"
    [[ "$(sed -n '4p' "$MIRROR_CURL_LOG")" == "https://mirror-a.example/$asset" ]] \
        || fail "$(basename "$script") did not use the first mirror after GitHub's API"
    [[ "$(wc -l < "$MIRROR_CURL_LOG" | tr -d '[:space:]')" == 4 ]] \
        || fail "$(basename "$script") kept downloading after a mirror succeeded"

    # GitHub's API serves the file while its release links fail: no mirror.
    : > "$MIRROR_CURL_LOG"
    MIRROR_API_OK=1 ZNODE_RELEASE_MIRRORS='https://mirror-a.example/' \
        PATH="$test_directory/mirror-bin:$PATH" \
        fetch_release_file "$asset" "$test_directory/fetched-api" 2>/dev/null \
        || fail "$(basename "$script") did not fall back to GitHub's API"
    grep -q 'mirror-a' "$MIRROR_CURL_LOG" && fail "$(basename "$script") used a mirror although GitHub's API answered"
    MIRROR_API_OK=1 PATH="$test_directory/mirror-bin:$PATH" \
        fetch_release_file "$asset.dgst" "$test_directory/fetched-api.dgst" direct 2>/dev/null \
        || fail "$(basename "$script") did not fetch a checksum through GitHub's API"
    grep -q 'releases/assets/41' "$MIRROR_CURL_LOG" || fail "$(basename "$script") fetched the wrong asset for the checksum"

    : > "$MIRROR_CURL_LOG"
    if ZNODE_RELEASE_MIRRORS='https://mirror-a.example/' \
        PATH="$test_directory/mirror-bin:$PATH" \
        fetch_release_file "$asset.dgst" "$test_directory/fetched.dgst" direct 2>/dev/null; then
        fail "$(basename "$script") fetched a checksum through a mirror"
    fi
    grep -q 'mirror-a' "$MIRROR_CURL_LOG" && fail "$(basename "$script") sent a checksum request to a mirror"
    [[ ! -e "$test_directory/fetched.dgst" ]] || fail "$(basename "$script") left a failed download behind"
done
contains "$installer" 'fetch_release_file "$checksum_url" "${archive}.dgst" direct'
contains "$installer" 'fetch_release_file "$asset_url" "$archive" mirrors'

# Two cores: the package's own Rust core, checked before it is used, and the Go
# core as the way back.
contains "$installer" '[[ "$(tr -d '"'[:space:]'"' < "$directory/rust/version")" == "v${last_version#v}" ]]'
contains "$installer" 'if ! upgrade_rust_core "$current_directory"; then'
contains "$installer" 'bash "$staging/rust/engine.sh" try'
contains "$installer" 'V2Z_TRIED=1 bash "$current_directory/rust/engine.sh" "$step"'
contains "$manager" '[[ -f "$script" && ! -L "$script" ]]'
contains "$release_workflow" 'rust/engine.sh'
for script in "$installer" "$manager"; do
    contains "$script" 'builtin echo "$@" 2>/dev/null || :'
done
rust_dir=$(mktemp -d)
eval "$(extract_function_before "$installer" rust_only_package refuse_rust_only_package | sed '/^# Why the package/,$d')"
eval "$(extract_function_before "$installer" package_has_rust_core upgrade_rust_core | sed '/^# The Rust core takes over/,$d')"
last_version=v1.38.0
package_has_rust_core "$rust_dir" && fail "a package without a Rust core was taken for one"
mkdir "$rust_dir/rust"
for file in engine.sh v2node v2node-core-rs v2node-zboard client; do echo x > "$rust_dir/rust/$file"; done
echo v1.37.9 > "$rust_dir/rust/version"
package_has_rust_core "$rust_dir" && fail "a Rust core of another release was accepted"
echo v1.38.0 > "$rust_dir/rust/version"
package_has_rust_core "$rust_dir" || fail "the package's own Rust core was refused"
: > "$rust_dir/rust/v2node"
package_has_rust_core "$rust_dir" && fail "an empty Rust program was accepted"
echo x > "$rust_dir/rust/v2node"
rm "$rust_dir/rust/client"
package_has_rust_core "$rust_dir" && fail "a two-core package without its client was accepted"
rm "$rust_dir/rust/v2node-zboard"
rust_only_package "$rust_dir" || fail "a package with only the Rust core was not recognised"
package_has_rust_core "$rust_dir" || fail "a package with only the Rust core was refused"
rm -rf "$rust_dir"

echo 'security_scripts_test: ok'
