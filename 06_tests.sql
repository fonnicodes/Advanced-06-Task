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

-- Old path: insert directly into the EAV table.
EXPLAIN (ANALYZE, BUFFERS)
INSERT INTO properties (object_id, attribute_key, attribute_value)
SELECT object_id, 'battery_level', '85%'
FROM write_test_ids;

-- New path: insert through the view and its trigger.
EXPLAIN (ANALYZE, BUFFERS)
INSERT INTO legacy_properties (object_id, attribute_key, attribute_value)
SELECT object_id, 'battery_level', '85%'
FROM write_test_ids;

-- Undo the test data.
ROLLBACK;
