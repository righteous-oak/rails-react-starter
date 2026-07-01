#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

echo "== repo check =="
# Backend checks are appended as the backend is built (later tasks).
if [ -f backend/Gemfile ]; then
  echo "-- backend: standardrb --"; ( cd backend && bundle exec standardrb )
  echo "-- backend: brakeman --";   ( cd backend && bundle exec brakeman -q --no-pager )
  echo "-- backend: rspec --";      ( cd backend && bundle exec rspec )
fi
# OpenAPI contract drift gate — appended with the backend/CI task (plan Task 13).
# Regenerate the committed spec and fail the gate if it changed:
#   ( cd backend && bin/rails rswag:specs:swaggerize && git diff --exit-code swagger/v1/swagger.yaml )
echo "OK"
