#!/bin/bash

man bash | tr '[:upper:]' '[:lower:]' \
| grep -Eo '[[:alpha:]]{4,}' \
| sort | uniq -c | sort -nr | head -3
