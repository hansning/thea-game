#!/bin/bash
set -e
cd "$(dirname "$0")/.."

mkdir -p build
rm -f build/thea.love
zip -q -9 -r build/thea.love main.lua conf.lua src data assets -x '*.DS_Store'
echo "Built build/thea.love"
