-- New design: count drones above 80% battery at each warehouse.
EXPLAIN (ANALYZE, BUFFERS)
SELECT w.warehouse_id,
       COUNT(d.drone_id) AS drones_above_80
FROM warehouses AS w
LEFT JOIN drones AS d
    ON d.assigned_warehouse_id = w.warehouse_id
   AND d.battery_level > 80
GROUP BY w.warehouse_id
ORDER BY w.warehouse_id;

-- Old design: pull the warehouse ID and battery level out of the property rows.
EXPLAIN (ANALYZE, BUFFERS)
WITH legacy_drones AS (
    SELECT
        o.object_id AS drone_id,
        (MAX(p.attribute_value) FILTER (
            WHERE p.attribute_key = 'assigned_warehouse_id'
        ))::INTEGER AS warehouse_id,
        TRIM(REPLACE(MAX(p.attribute_value) FILTER (
            WHERE p.attribute_key = 'battery_level'
        ), '%', ''))::INTEGER AS battery_level
    FROM objects AS o
    JOIN properties AS p ON p.object_id = o.object_id
    WHERE o.object_type = 'Drone'
    GROUP BY o.object_id
)
SELECT w.object_id AS warehouse_id,
       COUNT(d.drone_id) AS drones_above_80
FROM objects AS w
LEFT JOIN legacy_drones AS d
    ON d.warehouse_id = w.object_id
   AND d.battery_level > 80
WHERE w.object_type = 'Warehouse'
GROUP BY w.object_id
ORDER BY w.object_id;

WITH legacy_drones AS (
    SELECT
        o.object_id AS drone_id,
        (MAX(p.attribute_value) FILTER (
            WHERE p.attribute_key = 'assigned_warehouse_id'
        ))::INTEGER AS warehouse_id,
        TRIM(REPLACE(MAX(p.attribute_value) FILTER (
            WHERE p.attribute_key = 'battery_level'
        ), '%', ''))::INTEGER AS battery_level
    FROM objects AS o
    JOIN properties AS p ON p.object_id = o.object_id
    WHERE o.object_type = 'Drone'
    GROUP BY o.object_id
),
old_counts AS (
    SELECT w.object_id AS warehouse_id, COUNT(d.drone_id) AS drone_count
    FROM objects AS w
    LEFT JOIN legacy_drones AS d
        ON d.warehouse_id = w.object_id AND d.battery_level > 80
    WHERE w.object_type = 'Warehouse'
    GROUP BY w.object_id
),
new_counts AS (
    SELECT w.warehouse_id, COUNT(d.drone_id) AS drone_count
    FROM warehouses AS w
    LEFT JOIN drones AS d
        ON d.assigned_warehouse_id = w.warehouse_id AND d.battery_level > 80
    GROUP BY w.warehouse_id
)
SELECT COUNT(*) AS warehouses_with_differences
FROM old_counts AS old
FULL JOIN new_counts AS new ON old.warehouse_id = new.warehouse_id
WHERE old.drone_count IS DISTINCT FROM new.drone_count;

--new
CREATE INDEX IF NOT EXISTS idx_drones_warehouse_battery
ON drones (assigned_warehouse_id, battery_level);

--
-- New design: Warehouse 4 drones with battery above 80%.
EXPLAIN (ANALYZE, BUFFERS)
SELECT drone_id
FROM drones
WHERE assigned_warehouse_id = 4
  AND battery_level > 80;

-- Old design: find Warehouse 4 drones with battery above 80%.
EXPLAIN (ANALYZE, BUFFERS)
SELECT o.object_id AS drone_id
FROM objects AS o
JOIN properties AS w
    ON w.object_id = o.object_id
   AND w.attribute_key = 'assigned_warehouse_id'
JOIN properties AS b
    ON b.object_id = o.object_id
   AND b.attribute_key = 'battery_level'
WHERE o.object_type = 'Drone'
  AND w.attribute_value = '4'
  AND CASE
          WHEN b.attribute_key = 'battery_level'
          THEN TRIM(REPLACE(b.attribute_value, '%', ''))::integer
      END > 80;  

--
WITH old_ids AS (
    SELECT o.object_id AS drone_id
    FROM objects AS o
    JOIN properties AS w
        ON w.object_id = o.object_id
       AND w.attribute_key = 'assigned_warehouse_id'
    JOIN properties AS b
        ON b.object_id = o.object_id
       AND b.attribute_key = 'battery_level'
    WHERE o.object_type = 'Drone'
      AND w.attribute_value = '4'
      AND CASE
              WHEN b.attribute_key = 'battery_level'
              THEN TRIM(REPLACE(b.attribute_value, '%', ''))::integer
          END > 80
),
new_ids AS (
    SELECT drone_id
    FROM drones
    WHERE assigned_warehouse_id = 4
      AND battery_level > 80
),
differences AS (
    (SELECT drone_id FROM old_ids EXCEPT ALL SELECT drone_id FROM new_ids)
    UNION ALL
    (SELECT drone_id FROM new_ids EXCEPT ALL SELECT drone_id FROM old_ids)
)
SELECT COUNT(*) AS drone_id_differences
FROM differences;