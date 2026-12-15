DROP TABLE IF EXISTS Properties;
DROP TABLE IF EXISTS Objects;

-- 1. The Legacy Object Table
CREATE TABLE Objects (
    Object_ID SERIAL PRIMARY KEY,
    Object_Type VARCHAR(50) NOT NULL,
    Created_At TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. The Legacy EAV Properties Table
CREATE TABLE Properties (
    Property_ID SERIAL PRIMARY KEY,
    Object_ID INTEGER, 
    Attribute_Key VARCHAR(100) NOT NULL,
    Attribute_Value TEXT
);

-- 3. Procedural Generation of 1,000,000 EAV Rows
DO $$
DECLARE
    obj_id INT;
    i INT;
    warehouse_count INT := 500;
    pilot_count INT := 2000;
    drone_count INT := 25000;
    delivery_count INT := 50000;
BEGIN
    -- A. Generate Warehouses (Object_Type = 'Warehouse')
    FOR i IN 1..warehouse_count LOOP
        INSERT INTO Objects (Object_Type) VALUES ('Warehouse') RETURNING Object_ID INTO obj_id;
        INSERT INTO Properties (Object_ID, Attribute_Key, Attribute_Value) VALUES 
            (obj_id, 'facility_name', 'AeroHub-' || (random() * 1000)::INT),
            (obj_id, 'region', (ARRAY['North', 'South', 'East', 'West'])[floor(random() * 4 + 1)]),
            (obj_id, 'capacity_sqft', (random() * 50000 + 10000)::INT::TEXT),
            (obj_id, 'is_active', (ARRAY['true', 'false', '1', '0'])[floor(random() * 4 + 1)]); -- Polluted booleans
    END LOOP;

    -- B. Generate Pilots (Object_Type = 'Pilot')
    FOR i IN 1..pilot_count LOOP
        INSERT INTO Objects (Object_Type) VALUES ('Pilot') RETURNING Object_ID INTO obj_id;
        INSERT INTO Properties (Object_ID, Attribute_Key, Attribute_Value) VALUES 
            (obj_id, 'first_name', 'Pilot_' || i),
            (obj_id, 'last_name', 'Smith_' || (random() * 100)::INT),
            (obj_id, 'license_level', (ARRAY['Class A', 'Class B', 'Class C'])[floor(random() * 3 + 1)]),
            (obj_id, 'flight_hours', (random() * 5000)::INT::TEXT);
    END LOOP;

    -- C. Generate Drones (Object_Type = 'Drone')
    FOR i IN 1..drone_count LOOP
        INSERT INTO Objects (Object_Type) VALUES ('Drone') RETURNING Object_ID INTO obj_id;
        
        -- Generate standard attributes
        INSERT INTO Properties (Object_ID, Attribute_Key, Attribute_Value) VALUES 
            (obj_id, 'model_number', 'Aero-X' || (random() * 9)::INT),
            (obj_id, 'assigned_warehouse_id', (floor(random() * warehouse_count + 1))::TEXT),
            (obj_id, 'firmware_version', 'v' || (random() * 3)::INT || '.' || (random() * 9)::INT);
            
        -- Synthetic Flaws
        IF random() > 0.5 THEN
            INSERT INTO Properties (Object_ID, Attribute_Key, Attribute_Value) VALUES 
                (obj_id, 'battery_level', (random() * 100)::INT::TEXT); -- Just the number
        ELSE
            INSERT INTO Properties (Object_ID, Attribute_Key, Attribute_Value) VALUES 
                (obj_id, 'battery_level', (random() * 100)::INT::TEXT || '%'); -- String pollution
        END IF;

        IF random() > 0.5 THEN
            INSERT INTO Properties (Object_ID, Attribute_Key, Attribute_Value) VALUES 
                (obj_id, 'max_payload', (random() * 25)::INT::TEXT);
        ELSE
            INSERT INTO Properties (Object_ID, Attribute_Key, Attribute_Value) VALUES 
                (obj_id, 'max_payload', (random() * 25)::INT::TEXT || ' kg');
        END IF;
    END LOOP;

    -- D. Generate Deliveries (Object_Type = 'Delivery')
    FOR i IN 1..delivery_count LOOP
        INSERT INTO Objects (Object_Type) VALUES ('Delivery') RETURNING Object_ID INTO obj_id;
        INSERT INTO Properties (Object_ID, Attribute_Key, Attribute_Value) VALUES 
            (obj_id, 'tracking_number', 'TRK-' || upper(substr(md5(random()::TEXT), 1, 8))),
            (obj_id, 'drone_id', (floor(random() * drone_count + warehouse_count + pilot_count + 1))::TEXT),
            (obj_id, 'status', (ARRAY['Pending', 'In-Transit', 'Delivered', 'Failed'])[floor(random() * 4 + 1)]),
            (obj_id, 'destination_zip', (floor(random() * 90000 + 10000))::TEXT);
    END LOOP;

    -- E. Create Deletion Anomalies (Orphaned Attributes)
    -- Insert properties for Object_IDs that do not exist in the Objects table
    FOR i IN 1..50000 LOOP
        INSERT INTO Properties (Object_ID, Attribute_Key, Attribute_Value) VALUES 
            (999000 + i, 'phantom_attribute', 'Ghost Data ' || i),
            (999000 + i, 'battery_level', '0');
    END LOOP;

END $$;

-- 4. Create standard B-Tree indexes that the legacy app uses (which fail to optimize EAV queries)
CREATE INDEX idx_eav_object ON Properties(Object_ID);
CREATE INDEX idx_eav_key ON Properties(Attribute_Key);

ANALYZE Objects;
ANALYZE Properties;