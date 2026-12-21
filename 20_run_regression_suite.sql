:ON ERROR EXIT

PRINT 'Starting regression test suite...';
GO

:r 01_setup.sql

:r 10_delta_based_trigger.sql

:r 16_assert_invariant.sql

:r 17_test_assertion.sql

:r 18_regression_insert.sql

:r 19_regression_update_delete.sql

:r 21_batch_equivalence.sql

PRINT 'All regression tests passed.';
GO