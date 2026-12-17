SELECT
    session_id,
    blocking_session_id,
    status,
    wait_type,
    wait_time,
    wait_resource
FROM sys.dm_exec_requests
WHERE database_id = DB_ID('LoyaltyTriggerLab')
    AND blocking_session_id <> 0;