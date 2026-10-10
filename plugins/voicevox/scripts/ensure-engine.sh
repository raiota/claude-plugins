#!/usr/bin/env bash
# SessionStart フック: VOICEVOX ENGINE が応答しなければ Docker で起動する。
#
# - すでに応答していれば何もしない（手動で docker run したエンジンでもよい）
# - docker が無い、またはデーモンが止まっているときは静かに終了する
# - 停止中の voicevox-engine コンテナがあれば start し、無ければバックグラウンドで作成する
#   （初回は pull に時間がかかるので、セッションの開始を待たせない）
#
# SessionStart フックの標準出力は Claude のコンテキストに入るので、何も出力しない。
# VOICEVOX_ENSURE_DRY_RUN=1 にすると、docker を変更する操作は実行せず stderr に表示する。
# VOICEVOX_ENGINE_ENDPOINT と VOICEVOX_ENGINE_CONTAINER は主にテスト用の上書き。
set -u

endpoint="${VOICEVOX_ENGINE_ENDPOINT:-http://127.0.0.1:50021}"
container="${VOICEVOX_ENGINE_CONTAINER:-voicevox-engine}"
# cpu-latest と同じマルチアーキテクチャのイメージ（arm64 / amd64）。タグと digest の両方で固定する。
image="voicevox/voicevox_engine:cpu-0.25.2@sha256:eb8c7f46a7d01217d1ff2b6f018261faedeceded3cc756b4fbbf371791ad6c90"
dry_run="${VOICEVOX_ENSURE_DRY_RUN:-0}"

engine_up() {
  curl -fsS --max-time 1 "${endpoint}/version" >/dev/null 2>&1
}

mutate() {
  if [ "${dry_run}" = "1" ]; then
    printf '[dry-run] %s\n' "$*" >&2
  else
    "$@" >/dev/null 2>&1
  fi
}

engine_up && exit 0
command -v docker >/dev/null 2>&1 || exit 0
docker info >/dev/null 2>&1 || exit 0

state="$(docker container inspect --format '{{.State.Status}}' "${container}" 2>/dev/null || true)"
case "${state}" in
  running | restarting)
    # 起動処理中。応答するまで待たない
    ;;
  "")
    log="${CLAUDE_PLUGIN_DATA:-${TMPDIR:-/tmp}}/voicevox-engine.log"
    if [ "${dry_run}" = "1" ]; then
      mutate docker run --detach --name "${container}" --restart unless-stopped \
        --publish 127.0.0.1:50021:50021 "${image}"
    else
      mkdir -p "$(dirname "${log}")" 2>/dev/null
      nohup docker run --detach --name "${container}" --restart unless-stopped \
        --publish 127.0.0.1:50021:50021 "${image}" >>"${log}" 2>&1 </dev/null &
    fi
    ;;
  *)
    mutate docker start "${container}"
    ;;
esac
exit 0
