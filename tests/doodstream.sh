#!/bin/bash
# Usage: bash tests/doodstream.sh /path/to/plowshare/core.sh
# Uses the real plowshare parser; all HTTP calls are replaced with fixtures.

if [ "$#" -ne 1 ] || [ ! -f "$1" ]; then
    printf 'Usage: bash %s /path/to/plowshare/core.sh\n' "$0" >&2
    exit 1
fi

source "$1" || exit
TEST_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd) || exit
source "$TEST_DIR/../doodstream.sh" || exit

VERBOSE=1
AUTH=fixture-api-key

curl() {
    printf '%s\n' '{"status":200,"result":"https://upload.example/upload/01"}'
}

curl_with_log() {
    printf '%s\n' "$UPLOAD_RESPONSE"
}

check_upload_url() {
    local NAME=$1 EXPECTED=$2 ACTUAL STATUS
    ACTUAL=$(doodstream_upload unused /tmp/fixture.mp4)
    STATUS=$?
    if [ "$STATUS" -ne 0 ] || [ "$ACTUAL" != "$EXPECTED" ]; then
        printf 'FAIL: %s (exit %s)\nExpected: %s\nActual: %s\n' \
            "$NAME" "$STATUS" "$EXPECTED" "$ACTUAL" >&2
        return 1
    fi
    printf 'PASS: %s\n' "$NAME"
}

# Replays the response shape observed from the upload server, including its
# obsolete playback domain. Identifiers and metadata are fixture values.
UPLOAD_RESPONSE='{"status":200,"msg":"OK","server_time":"2026-09-28 09:31:31","result":[{"download_url":"https://dsvplay.com/d/example12345","splash_img":"https://img.doodcdn.io/splash/example.jpg","filecode":"example12345","uploaded":"2026-09-28 09:31:31","status":200,"single_img":"https://img.doodcdn.io/snaps/example.jpg","title":"test video","canplay":1,"size":"32008512","length":"130","protected_dl":"https://dsvplay.com/d/example12345","protected_embed":"https://dsvplay.com/e/example12345"}]}'
check_upload_url 'obsolete domain uses the canonical redirect' \
    'https://doodstream.com/e/example12345' || exit 1

UPLOAD_RESPONSE='{"status":200,"result":[{"status":200,"filecode":"example12345","protected_embed":"https://dsvplay.com/e/protected678?token=fixture"}]}'
check_upload_url 'protected path and query are preserved' \
    'https://doodstream.com/e/protected678?token=fixture' || exit 1

UPLOAD_RESPONSE='{"status":200,"result":[{"status":200,"protected_embed":"https://playmogo.com/e/example12345"}]}'
check_upload_url 'other API domains are preserved' \
    'https://playmogo.com/e/example12345' || exit 1
