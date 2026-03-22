#!/usr/bin/env bash
set -euo pipefail

# Runpod 1xH100 baseline reproduction bootstrap.
# Update these defaults to point at your fork + instrumentation branch.
REPO_URL="${REPO_URL:-https://github.com/christianortel/parameter-golf.git}"
REPO_DIR="${REPO_DIR:-parameter-golf}"
BRANCH_NAME="${BRANCH_NAME:-baseline-instrumentation}"
WORKSPACE_DIR="${WORKSPACE_DIR:-/workspace}"

if [[ "$REPO_URL" == *"CHANGE_ME"* ]] || [[ "$BRANCH_NAME" == CHANGE_ME_BRANCH ]]; then
  echo "Configure REPO_URL and BRANCH_NAME at the top of this script or via environment variables before running."
  exit 1
fi

mkdir -p "$WORKSPACE_DIR"
cd "$WORKSPACE_DIR"
REPO_PATH="$WORKSPACE_DIR/$REPO_DIR"

echo "REPO_URL=$REPO_URL"
echo "REPO_DIR=$REPO_DIR"
echo "BRANCH_NAME=$BRANCH_NAME"
echo "WORKSPACE_DIR=$WORKSPACE_DIR"

if [[ ! -d "$REPO_PATH/.git" ]]; then
  git clone "$REPO_URL" "$REPO_PATH"
else
  EXISTING_ORIGIN_URL="$(git -C "$REPO_PATH" remote get-url origin)"
  if [[ "$EXISTING_ORIGIN_URL" != "$REPO_URL" ]]; then
    echo "Existing repo origin does not match REPO_URL."
    echo "expected: $REPO_URL"
    echo "actual:   $EXISTING_ORIGIN_URL"
    exit 1
  fi
fi

cd "$REPO_PATH"
REPO_PATH="$(pwd)"
echo "REPO_PATH=$REPO_PATH"

if ! git diff --quiet || ! git diff --cached --quiet; then
  echo "Refusing to switch branches because the repo has local changes:"
  git status --short
  exit 1
fi

git fetch origin
git checkout -B "$BRANCH_NAME" "origin/$BRANCH_NAME"
git status
BOOTSTRAP_GIT_COMMIT="$(git rev-parse HEAD)"
echo "$BOOTSTRAP_GIT_COMMIT"

if [[ ! -d "$REPO_PATH/.venv" ]]; then
  python3 -m venv "$REPO_PATH/.venv"
fi
source "$REPO_PATH/.venv/bin/activate"

python3 -m pip install --upgrade pip
pip install -r "$REPO_PATH/requirements.txt"

nvidia-smi
python3 -c "import torch; print(f'torch={torch.__version__} cuda_available={torch.cuda.is_available()} device_count={torch.cuda.device_count()}')"

python3 "$REPO_PATH/data/cached_challenge_fineweb.py" --variant sp1024

RUN_ID="baseline_sp1024_$(date +%Y%m%d_%H%M%S)"
export RUN_ID
export DATA_PATH="$REPO_PATH/data/datasets/fineweb10B_sp1024"
export TOKENIZER_PATH="$REPO_PATH/data/tokenizers/fineweb_1024_bpe.model"
export VOCAB_SIZE=1024
echo "RUN_ID=$RUN_ID"

if command -v torchrun >/dev/null 2>&1; then
  torchrun --standalone --nproc_per_node=1 "$REPO_PATH/train_gpt.py"
else
  python3 -m torch.distributed.run --standalone --nproc_per_node=1 "$REPO_PATH/train_gpt.py"
fi

RUN_OUTPUT_DIR="$REPO_PATH/runs/$RUN_ID"
mkdir -p "$RUN_OUTPUT_DIR"

cp "$REPO_PATH/logs/$RUN_ID.txt" "$RUN_OUTPUT_DIR/"
if [[ -f "$REPO_PATH/final_model.pt" ]]; then
  cp "$REPO_PATH/final_model.pt" "$RUN_OUTPUT_DIR/"
fi
if [[ -f "$REPO_PATH/final_model.int8.ptz" ]]; then
  cp "$REPO_PATH/final_model.int8.ptz" "$RUN_OUTPUT_DIR/"
fi
printf '%s\n' "$BOOTSTRAP_GIT_COMMIT" > "$RUN_OUTPUT_DIR/git_commit.txt"

grep -E "^(PROVENANCE|VAL_SUMMARY|ARTIFACT_SUMMARY|RESULT|final_int8_zlib_roundtrip_exact)" "$REPO_PATH/logs/$RUN_ID.txt" || true
echo "Output saved to: $RUN_OUTPUT_DIR"
