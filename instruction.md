# Grade reports collapse ungraded courses into the failing category

`students.generate_grade_report` (the function backing the `grade-report` CLI command) currently fails to distinguish a course in which no assignments have been graded yet from a course in which the student has genuinely scored zero on every assignment.

## What is happening

For an enrollment whose every assignment grade is missing (stored as `null` in `data/courses.json`), the report produces the same numeric average and the same status label as it would for an enrollment with every grade explicitly set to `0`. Anyone reading the report cannot tell the two situations apart.

The course-level summary in `courses.py` exhibits the same conflation. Both call sites lean on the same shared helper in `utils.py`.

## What should happen

When at least one assignment in a course has been graded, the weighted average for that enrollment must be computed over the graded assignments alone, and the entry must be labeled `"passing"` if that average is at least `60` and `"failing"` otherwise. A student who has actually received a `0` on every graded assignment must continue to be reported with a numeric average of `0.0` and the `"failing"` label.

When no assignment in a course has been graded yet for a given enrollment, the report entry for that course must:

- expose a numeric average that is absent rather than the value `0.0`, and
- carry a status label that is distinct from both `"passing"` and `"failing"`.

The course-level summary in `courses.py` must respect the same distinction: a course whose enrollments all have every grade missing must not report a numeric completion value, since `0.0` there would be indistinguishable from a course in which every enrolled student scored zero.

The fix must not regress the normal cases: fully graded and partially graded enrollments must continue to produce correct weighted averages.
