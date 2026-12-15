BEGIN;

CREATE TEMP TABLE write_test_ids (
    object_id integer
) ON COMMIT DROP;

WITH new_objects AS (
    INSERT INTO objects (object_type)
    SELECT 'Drone'
    FROM generate_series(1, 10000)
    RETURNING object_id
)
INSERT INTO write_test_ids (object_id)
SELECT object_id FROM new_objects;