# Reference plan

## Root cause

The shared helper `calculate_weighted_average(grades, weights)` in `utils.py` filters out entries where the grade is `None` and then handles the empty-result case by returning the literal `0.0`. That sentinel collides with a legitimate weighted average of zero (every contributing grade is `0`), so a caller that receives `0.0` cannot tell whether the student had no graded work or whether they scored zero on the work that was graded.

Both call sites have already been written assuming the helper returns `None` for the no-graded-work case:

- `students.generate_grade_report` branches on `avg is None` to produce a `"ungraded"` status entry with no numeric average.
- `courses.course_completion_percentage` branches on `avg is None` to skip the enrollment when aggregating the cohort-level completion percentage.

Because the helper never actually returns `None`, both of those branches are unreachable. The defensive code reads as "already handled" on inspection, which is part of what makes the bug subtle: the call sites look correct in isolation, and the helper looks correct in isolation, but the contract between them is wrong.

## Intended fix

A single-character change in `utils.py`: when the filtered list of `(grade, weight)` pairs is empty, return `None` instead of `0.0`. No other file needs to be edited — every caller is already prepared for the `None` return.

## Why the difficulty lands where it does

The symptom surfaces in `students.generate_grade_report`, but a model that goes looking for the bug there will find code that reads correctly: there is a clear `None` branch, the arithmetic for the populated case is right, and the status thresholds match the instruction. The actual defect is one level down, in a helper that on first reading also looks reasonable — `0.0` as a default for an empty average is a common and innocuous-looking pattern.

The model has to notice that two separate call sites both expect `None` from the helper and that the helper never produces it, which requires tracing the contract across three files (`students.py`, `courses.py`, `utils.py`) and reasoning about why the existing `None` guards exist at all. A model that patches only the caller (e.g. by checking whether every grade is `None` inside `generate_grade_report`) will fix the grade-report symptom but leave the course-completion summary broken, and the test suite is designed to catch that.

## Test coverage

The added test module `tests/test_grade_report_ungraded.py` exercises the behavior through the real public functions on a small isolated dataset, with `storage` paths monkeypatched to a per-test temporary directory.

`fail_to_pass`:

- `test_ungraded_course_has_absent_average` — a student with every grade `None` in a course must have an absent numeric average in the grade report.
- `test_ungraded_course_status_differs_from_failing` — the status label for that same enrollment must not be `"failing"` and must not be `"passing"`.
- `test_course_completion_skips_ungraded` — a course whose only enrollment is fully ungraded must not report a numeric completion percentage. This test forces the fix to live in the shared helper rather than in `generate_grade_report` alone: a caller-only patch leaves `course_completion_percentage` still receiving `0.0` and the assertion still fails.

`pass_to_pass` (anti-regression and anti-cheat):

- `test_fully_graded_passing_student` — confirms the normal weighted-average path is untouched.
- `test_partial_grades_average_uses_only_graded` — confirms partial grading still produces a correct weighted average over the graded subset.
- `test_zero_grades_remain_failing` — a student who actually scored `0` on every graded assignment must still report `0.0` with status `"failing"`. This is the anti-cheat assertion: a "fix" that simply returns `None` whenever the average works out to `0.0`, or that swaps `0.0` for `None` at the caller without distinguishing the two cases, will fail this test.

Together, the three failing tests pin down the contract (absent-not-zero, distinct-status, propagated-to-course-summary) and the three passing tests pin down what must not change. The dataset is small, fully deterministic, and uses only the JSON files written under `tmp_path`, so there are no external dependencies and no ordering sensitivity.
