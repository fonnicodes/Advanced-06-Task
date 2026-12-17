-- Starting from objects excludes orphaned property rows.
-- Load referenced tables before their dependents and retain the original IDs.
BEGIN;

INSERT INTO warehouses (warehouse_id, facility_name, region, capacity_sqft, is_active)
SELECT o.object_id,
       MAX(p.attribute_value) FILTER (WHERE p.attribute_key = 'facility_name'),
       MAX(p.attribute_value) FILTER (WHERE p.attribute_key = 'region'),
       (MAX(p.attribute_value) FILTER (WHERE p.attribute_key = 'capacity_sqft'))::integer,
       (MAX(p.attribute_value) FILTER (WHERE p.attribute_key = 'is_active'))::boolean
FROM objects AS o
JOIN properties AS p ON p.object_id = o.object_id
WHERE o.object_type = 'Warehouse'
GROUP BY o.object_id;

INSERT INTO drones (drone_id, assigned_warehouse_id, battery_level, firmware_version,
                    max_payload, model_number)
SELECT o.object_id,
       (MAX(p.attribute_value) FILTER (WHERE p.attribute_key = 'assigned_warehouse_id'))::integer,
       TRIM(REGEXP_REPLACE(TRIM(MAX(p.attribute_value) FILTER
           (WHERE p.attribute_key = 'battery_level')), '%$', ''))::integer,
       MAX(p.attribute_value) FILTER (WHERE p.attribute_key = 'firmware_version'),
       TRIM(REGEXP_REPLACE(TRIM(MAX(p.attribute_value) FILTER
           (WHERE p.attribute_key = 'max_payload')), 'kg$', ''))::numeric,
       MAX(p.attribute_value) FILTER (WHERE p.attribute_key = 'model_number')
FROM objects AS o
JOIN properties AS p ON p.object_id = o.object_id
WHERE o.object_type = 'Drone'
GROUP BY o.object_id;

INSERT INTO pilots (pilot_id, first_name, last_name, license_level, flight_hours)
SELECT o.object_id,
       MAX(p.attribute_value) FILTER (WHERE p.attribute_key = 'first_name'),
       MAX(p.attribute_value) FILTER (WHERE p.attribute_key = 'last_name'),
       MAX(p.attribute_value) FILTER (WHERE p.attribute_key = 'license_level'),
       (MAX(p.attribute_value) FILTER (WHERE p.attribute_key = 'flight_hours'))::integer
FROM objects AS o
JOIN properties AS p ON p.object_id = o.object_id
WHERE o.object_type = 'Pilot'
GROUP BY o.object_id;

INSERT INTO deliveries (delivery_id, tracking_number, drone_id, status, destination_zip)
SELECT o.object_id,
       MAX(p.attribute_value) FILTER (WHERE p.attribute_key = 'tracking_number'),
       (MAX(p.attribute_value) FILTER (WHERE p.attribute_key = 'drone_id'))::integer,
       MAX(p.attribute_value) FILTER (WHERE p.attribute_key = 'status'),
       MAX(p.attribute_value) FILTER (WHERE p.attribute_key = 'destination_zip')
FROM objects AS o
JOIN properties AS p ON p.object_id = o.object_id
WHERE o.object_type = 'Delivery'
GROUP BY o.object_id;

ANALYZE warehouses;
ANALYZE drones;
ANALYZE pilots;
ANALYZE deliveries;

COMMIT;
