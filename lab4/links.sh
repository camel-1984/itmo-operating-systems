#!/usr/bin/env bash

set -eu

mkdir -p some_project/versions/v1 some_project/versions/v2 some_project/versions/v3

touch some_project/versions/v1/README.md
touch some_project/versions/v2/README.md
touch some_project/versions/v3/README.md


echo 1 > some_project/versions/v1/README.md
echo 2 > some_project/versions/v2/README.md
echo 3 > some_project/versions/v3/README.md

ln -sfn versions/v1 some_project/current_version

mkdir -p some_project/hardlinks

find -L some_project/current_version -maxdepth 1 -type f -exec ln -t some_project/hardlinks {} +

ln -sfn versions/v2 some_project/current_version'

