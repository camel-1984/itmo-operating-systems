#!/bin/bash

(grep '(WW)' textVI | sed 's/(WW)/Warning:/'
grep '(II)' textVI | sed 's/(II)/Information:/') > full.log

cat full.log
