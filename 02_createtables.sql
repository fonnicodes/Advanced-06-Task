BEGIN;

CREATE TABLE warehouses (
    warehouse_id INTEGER PRIMARY KEY,
    facility_name TEXT,
    region TEXT,
    capacity_sqft INTEGER,
    is_active BOOLEAN
);

CREATE TABLE drones (
    drone_id INTEGER PRIMARY KEY,
    assigned_warehouse_id INTEGER REFERENCES warehouses (warehouse_id),
    battery_level INTEGER CHECK (battery_level BETWEEN 0 AND 100),
    firmware_version TEXT,
    max_payload NUMERIC,
    model_number TEXT
);

CREATE TABLE pilots (
    pilot_id INTEGER PRIMARY KEY,
    first_name TEXT,
    last_name TEXT,
    license_level TEXT,
    flight_hours INTEGER
);

CREATE TABLE deliveries (
    delivery_id INTEGER PRIMARY KEY,
    tracking_number TEXT,
    drone_id INTEGER REFERENCES drones (drone_id),
    status TEXT,
    destination_zip TEXT
);

COMMIT;
