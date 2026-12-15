-- 1. Set up the legacy view and its insert trigger.
BEGIN;

CREATE OR REPLACE VIEW legacy_properties AS
SELECT d.drone_id AS object_id, p.attribute_key, p.attribute_value
FROM drones AS d
CROSS JOIN LATERAL (VALUES
    ('assigned_warehouse_id', d.assigned_warehouse_id::text),
    ('battery_level', d.battery_level::text),
    ('firmware_version', d.firmware_version::text),
    ('max_payload', d.max_payload::text),
    ('model_number', d.model_number::text)
) AS p(attribute_key, attribute_value)
WHERE p.attribute_value IS NOT NULL

UNION ALL

SELECT w.warehouse_id, p.attribute_key, p.attribute_value
FROM warehouses AS w
CROSS JOIN LATERAL (VALUES
    ('facility_name', w.facility_name::text),
    ('region', w.region::text),
    ('capacity_sqft', w.capacity_sqft::text),
    ('is_active', w.is_active::text)
) AS p(attribute_key, attribute_value)
WHERE p.attribute_value IS NOT NULL

UNION ALL

SELECT pi.pilot_id, p.attribute_key, p.attribute_value
FROM pilots AS pi
CROSS JOIN LATERAL (VALUES
    ('first_name', pi.first_name::text),
    ('last_name', pi.last_name::text),
    ('license_level', pi.license_level::text),
    ('flight_hours', pi.flight_hours::text)
) AS p(attribute_key, attribute_value)
WHERE p.attribute_value IS NOT NULL

UNION ALL

SELECT de.delivery_id, p.attribute_key, p.attribute_value
FROM deliveries AS de
CROSS JOIN LATERAL (VALUES
    ('tracking_number', de.tracking_number::text),
    ('drone_id', de.drone_id::text),
    ('status', de.status::text),
    ('destination_zip', de.destination_zip::text)
) AS p(attribute_key, attribute_value)
WHERE p.attribute_value IS NOT NULL;

-- Route legacy inserts for existing drones, warehouses, and pilots.
CREATE OR REPLACE FUNCTION route_legacy_property_insert()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.attribute_value IS NULL THEN
        RAISE EXCEPTION 'Property value cannot be NULL';
    END IF;

    -- Create a drone row when a registered drone gets its first property.
    IF NEW.attribute_key IN (
        'battery_level', 'max_payload', 'assigned_warehouse_id',
        'firmware_version', 'model_number'
    ) AND NOT EXISTS (
        SELECT 1 FROM drones WHERE drone_id = NEW.object_id
    ) THEN
        IF NOT EXISTS (
            SELECT 1
            FROM objects
            WHERE object_id = NEW.object_id AND object_type = 'Drone'
        ) THEN
            RAISE EXCEPTION 'Object ID % is not a registered drone', NEW.object_id;
        END IF;

        INSERT INTO drones (drone_id)
        VALUES (NEW.object_id)
        ON CONFLICT (drone_id) DO NOTHING;
    END IF;

    CASE NEW.attribute_key
        WHEN 'battery_level' THEN
            UPDATE drones
            SET battery_level =
                TRIM(REGEXP_REPLACE(TRIM(NEW.attribute_value), '%$', ''))::integer
            WHERE drone_id = NEW.object_id;

        WHEN 'max_payload' THEN
            UPDATE drones
            SET max_payload =
                TRIM(REGEXP_REPLACE(TRIM(NEW.attribute_value), 'kg$', ''))::numeric
            WHERE drone_id = NEW.object_id;

        WHEN 'assigned_warehouse_id' THEN
            UPDATE drones SET assigned_warehouse_id = NEW.attribute_value::integer
            WHERE drone_id = NEW.object_id;

        WHEN 'firmware_version' THEN
            UPDATE drones SET firmware_version = NEW.attribute_value
            WHERE drone_id = NEW.object_id;

        WHEN 'model_number' THEN
            UPDATE drones SET model_number = NEW.attribute_value
            WHERE drone_id = NEW.object_id;

        WHEN 'facility_name' THEN
            UPDATE warehouses SET facility_name = NEW.attribute_value
            WHERE warehouse_id = NEW.object_id;

        WHEN 'region' THEN
            UPDATE warehouses SET region = NEW.attribute_value
            WHERE warehouse_id = NEW.object_id;

        WHEN 'capacity_sqft' THEN
            UPDATE warehouses SET capacity_sqft = NEW.attribute_value::integer
            WHERE warehouse_id = NEW.object_id;

        WHEN 'is_active' THEN
            UPDATE warehouses SET is_active = NEW.attribute_value::boolean
            WHERE warehouse_id = NEW.object_id;

        WHEN 'first_name' THEN
            UPDATE pilots SET first_name = NEW.attribute_value
            WHERE pilot_id = NEW.object_id;

        WHEN 'last_name' THEN
            UPDATE pilots SET last_name = NEW.attribute_value
            WHERE pilot_id = NEW.object_id;

        WHEN 'license_level' THEN
            UPDATE pilots SET license_level = NEW.attribute_value
            WHERE pilot_id = NEW.object_id;

        WHEN 'flight_hours' THEN
            UPDATE pilots SET flight_hours = NEW.attribute_value::integer
            WHERE pilot_id = NEW.object_id;

		        WHEN 'tracking_number' THEN
            UPDATE deliveries SET tracking_number = NEW.attribute_value
            WHERE delivery_id = NEW.object_id;

        WHEN 'drone_id' THEN
            UPDATE deliveries SET drone_id = NEW.attribute_value::integer
            WHERE delivery_id = NEW.object_id;

        WHEN 'status' THEN
            UPDATE deliveries SET status = NEW.attribute_value
            WHERE delivery_id = NEW.object_id;

        WHEN 'destination_zip' THEN
            UPDATE deliveries SET destination_zip = NEW.attribute_value
            WHERE delivery_id = NEW.object_id;

        ELSE
            RAISE EXCEPTION 'Unsupported property: %', NEW.attribute_key;
    END CASE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'No matching record found for object ID %', NEW.object_id;
    END IF;

    RETURN NEW;
END;

$$;

CREATE OR REPLACE TRIGGER legacy_properties_insert
INSTEAD OF INSERT ON legacy_properties
FOR EACH ROW
EXECUTE FUNCTION route_legacy_property_insert();

COMMIT;

BEGIN;

INSERT INTO legacy_properties (object_id, attribute_key, attribute_value)
VALUES (501, 'flight_hours', '1234');

DO $$
BEGIN
    IF (SELECT flight_hours FROM pilots WHERE pilot_id = 501)
       IS DISTINCT FROM 1234 THEN
        RAISE EXCEPTION 'FAIL: pilot 501 did not store 1234 flight hours';
    END IF;

    RAISE NOTICE 'PASS: pilot 501 stored 1234 flight hours';
END;
$$;

ROLLBACK;

--destination and zip
BEGIN;

INSERT INTO legacy_properties (object_id, attribute_key, attribute_value)
VALUES (27501, 'destination_zip', '00501');

DO $$
BEGIN
    IF (SELECT destination_zip FROM deliveries WHERE delivery_id = 27501)
       IS DISTINCT FROM '00501' THEN
        RAISE EXCEPTION 'FAIL: delivery 27501 did not store ZIP 00501';
    END IF;

    RAISE NOTICE 'PASS: delivery 27501 stored ZIP 00501';
END;
$$;

ROLLBACK;