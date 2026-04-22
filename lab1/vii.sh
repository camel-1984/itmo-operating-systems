#!/bin/bash

sudo grep -rhoE '[A-Za-z0-9]+@[A-Za-z0-9]+\.[A-Za-z]{2,}' /etc \
| uniq -u \
| paste -sd "," - > emails.lst
