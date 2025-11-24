#!/bin/bash
# Kazam launcher script for virtual environment
cd "$(dirname "$0")/bin"
../.venv/bin/python kazam "$@"
