#!/bin/bash
cd /app
exec python -m pytest tests/test_grade_report_ungraded.py -v --tb=short --no-header 2>&1
