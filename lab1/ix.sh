#!/bin/bash

sudo find /var/log -type f -name "*.log" | wc -l
