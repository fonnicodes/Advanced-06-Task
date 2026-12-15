-- Create a table with one row per warehouse
CREATE TABLE warehouses (
    warehouse_id INTEGER PRIMARY KEY,
    facility_name TEXT,
    region TEXT,
    capacity_sqft INTEGER,
    is_active BOOLEAN
);

-- Create a table with one row per drone
CREATE TABLE drones (
    drone_id INTEGER PRIMARY KEY,
    assigned_warehouse_id INTEGER REFERENCES warehouses(warehouse_id),
    battery_level INTEGER CHECK (battery_level BETWEEN 0 AND 100),
    firmware_version TEXT,
    max_payload NUMERIC,
    model_number TEXT
);