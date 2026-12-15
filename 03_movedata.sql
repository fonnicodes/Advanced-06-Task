-- Preview one warehouse in the new format
SELECT
    object_id AS warehouse_id,
    MAX(attribute_value) FILTER (WHERE attribute_key = 'facility_name') AS facility_name,
    MAX(attribute_value) FILTER (WHERE attribute_key = 'region') AS region,
    MAX(attribute_value) FILTER (WHERE attribute_key = 'capacity_sqft')::INTEGER AS capacity_sqft,
    MAX(attribute_value) FILTER (WHERE attribute_key = 'is_active')::BOOLEAN AS is_active
FROM properties
WHERE object_id = 1
GROUP BY object_id;