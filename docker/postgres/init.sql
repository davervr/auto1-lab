-- =============================================================================
-- AUTO1 PostgreSQL Database Schema
-- =============================================================================
-- This is the SOURCE OF TRUTH for vehicle data
-- Elasticsearch is populated FROM this database for search
-- =============================================================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- =============================================================================
-- VEHICLES TABLE - Master vehicle inventory
-- =============================================================================
CREATE TABLE vehicles (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    vehicle_id VARCHAR(20) UNIQUE NOT NULL,
    make VARCHAR(50) NOT NULL,
    model VARCHAR(100) NOT NULL,
    year INTEGER NOT NULL,
    price DECIMAL(12, 2) NOT NULL,
    mileage INTEGER NOT NULL,
    fuel_type VARCHAR(20) NOT NULL,
    transmission VARCHAR(20) NOT NULL,
    color VARCHAR(30),
    city VARCHAR(50) NOT NULL,
    latitude DECIMAL(10, 6),
    longitude DECIMAL(10, 6),
    vin VARCHAR(17),
    source VARCHAR(50),
    available BOOLEAN DEFAULT true,
    description TEXT,
    features JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    indexed_at TIMESTAMP WITH TIME ZONE  -- When synced to ES
);

-- Indexes for common queries
CREATE INDEX idx_vehicles_make ON vehicles(make);
CREATE INDEX idx_vehicles_city ON vehicles(city);
CREATE INDEX idx_vehicles_price ON vehicles(price);
CREATE INDEX idx_vehicles_year ON vehicles(year);
CREATE INDEX idx_vehicles_available ON vehicles(available);
CREATE INDEX idx_vehicles_updated ON vehicles(updated_at);
CREATE INDEX idx_vehicles_indexed ON vehicles(indexed_at);

-- =============================================================================
-- DEALERS TABLE - Vehicle sources
-- =============================================================================
CREATE TABLE dealers (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    dealer_id VARCHAR(20) UNIQUE NOT NULL,
    name VARCHAR(200) NOT NULL,
    city VARCHAR(50) NOT NULL,
    country VARCHAR(50) DEFAULT 'Germany',
    contact_email VARCHAR(200),
    contact_phone VARCHAR(50),
    active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- =============================================================================
-- INQUIRIES TABLE - Customer inquiries (leads)
-- =============================================================================
CREATE TABLE inquiries (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    vehicle_id VARCHAR(20) REFERENCES vehicles(vehicle_id),
    customer_email VARCHAR(200) NOT NULL,
    customer_phone VARCHAR(50),
    message TEXT,
    status VARCHAR(20) DEFAULT 'new',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    responded_at TIMESTAMP WITH TIME ZONE
);

CREATE INDEX idx_inquiries_vehicle ON inquiries(vehicle_id);
CREATE INDEX idx_inquiries_status ON inquiries(status);

-- =============================================================================
-- TRANSACTIONS TABLE - Sales records
-- =============================================================================
CREATE TABLE transactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    vehicle_id VARCHAR(20) NOT NULL,
    buyer_email VARCHAR(200),
    sale_price DECIMAL(12, 2) NOT NULL,
    original_price DECIMAL(12, 2),
    payment_method VARCHAR(50),
    status VARCHAR(20) DEFAULT 'pending',
    sold_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- =============================================================================
-- SEED DATA - Sample vehicles
-- =============================================================================
INSERT INTO vehicles (vehicle_id, make, model, year, price, mileage, fuel_type, transmission, color, city, latitude, longitude, source, features, description)
VALUES
    ('V100001', 'BMW', '320i', 2022, 35500.00, 25000, 'Petrol', 'Automatic', 'Black', 'Berlin', 52.520, 13.405, 'mobile.de', '["Navigation", "Leather", "Sunroof"]', 'Well-maintained BMW 320i with full service history'),
    ('V100002', 'BMW', '520d', 2021, 42000.00, 45000, 'Diesel', 'Automatic', 'White', 'Munich', 48.137, 11.576, 'autoscout24', '["Navigation", "Heated Seats", "Parking Sensors"]', 'Executive sedan in excellent condition'),
    ('V100003', 'Audi', 'A4', 2023, 38900.00, 15000, 'Petrol', 'Automatic', 'Silver', 'Hamburg', 53.551, 9.993, 'auto1.com', '["Navigation", "LED Lights", "Bluetooth"]', 'Nearly new Audi A4 with warranty'),
    ('V100004', 'Mercedes-Benz', 'C-Class', 2022, 41500.00, 30000, 'Diesel', 'Automatic', 'Grey', 'Frankfurt', 50.110, 8.682, 'mobile.de', '["Navigation", "Leather", "Cruise Control"]', 'Premium C-Class with AMG styling'),
    ('V100005', 'Volkswagen', 'Golf', 2023, 28500.00, 12000, 'Petrol', 'Manual', 'Blue', 'Berlin', 52.520, 13.405, 'autoscout24', '["Bluetooth", "Parking Sensors"]', 'Popular Golf in sporty blue'),
    ('V100006', 'Porsche', '911', 2021, 125000.00, 18000, 'Petrol', 'Automatic', 'Red', 'Stuttgart', 48.775, 9.182, 'auto1.com', '["Navigation", "Leather", "Sport Chrono"]', 'Iconic 911 in guards red'),
    ('V100007', 'Toyota', 'Camry', 2022, 32000.00, 28000, 'Hybrid', 'Automatic', 'White', 'Cologne', 50.937, 6.960, 'mobile.de', '["Navigation", "Heated Seats"]', 'Reliable hybrid sedan'),
    ('V100008', 'Audi', 'Q5', 2023, 52000.00, 10000, 'Diesel', 'Automatic', 'Black', 'Munich', 48.137, 11.576, 'auto1.com', '["Navigation", "Leather", "Panoramic Roof"]', 'Premium SUV with all options'),
    ('V100009', 'BMW', 'X3', 2022, 48500.00, 22000, 'Diesel', 'Automatic', 'Blue', 'Hamburg', 53.551, 9.993, 'autoscout24', '["Navigation", "Leather", "Heated Seats"]', 'Sporty X3 in Phytonic Blue'),
    ('V100010', 'Mercedes-Benz', 'GLC', 2023, 55000.00, 8000, 'Petrol', 'Automatic', 'Silver', 'Berlin', 52.520, 13.405, 'mobile.de', '["Navigation", "Leather", "360 Camera"]', 'Nearly new GLC with full equipment');

-- Add more sample data using a function
DO $$
DECLARE
    makes TEXT[] := ARRAY['BMW', 'Audi', 'Mercedes-Benz', 'Volkswagen', 'Porsche', 'Toyota', 'Ford'];
    models_bmw TEXT[] := ARRAY['320i', '330i', '520d', 'X3', 'X5', 'M3', '118i'];
    models_audi TEXT[] := ARRAY['A3', 'A4', 'A6', 'Q3', 'Q5', 'Q7', 'TT'];
    models_mercedes TEXT[] := ARRAY['A-Class', 'C-Class', 'E-Class', 'GLC', 'GLE'];
    models_vw TEXT[] := ARRAY['Golf', 'Passat', 'Tiguan', 'Polo', 'ID.4'];
    models_porsche TEXT[] := ARRAY['911', 'Cayenne', 'Macan', 'Taycan'];
    models_toyota TEXT[] := ARRAY['Corolla', 'Camry', 'RAV4', 'Yaris'];
    models_ford TEXT[] := ARRAY['Focus', 'Fiesta', 'Kuga', 'Puma'];
    cities TEXT[] := ARRAY['Berlin', 'Munich', 'Hamburg', 'Frankfurt', 'Cologne', 'Stuttgart', 'Düsseldorf'];
    colors TEXT[] := ARRAY['Black', 'White', 'Silver', 'Grey', 'Blue', 'Red'];
    fuels TEXT[] := ARRAY['Petrol', 'Diesel', 'Hybrid', 'Electric'];
    transmissions TEXT[] := ARRAY['Manual', 'Automatic'];
    sources TEXT[] := ARRAY['mobile.de', 'autoscout24', 'auto1.com'];
    
    v_make TEXT;
    v_model TEXT;
    v_city TEXT;
    v_year INT;
    v_price DECIMAL;
    v_mileage INT;
    i INT;
BEGIN
    FOR i IN 11..500 LOOP
        v_make := makes[1 + floor(random() * array_length(makes, 1))::int];
        
        -- Select model based on make
        CASE v_make
            WHEN 'BMW' THEN v_model := models_bmw[1 + floor(random() * array_length(models_bmw, 1))::int];
            WHEN 'Audi' THEN v_model := models_audi[1 + floor(random() * array_length(models_audi, 1))::int];
            WHEN 'Mercedes-Benz' THEN v_model := models_mercedes[1 + floor(random() * array_length(models_mercedes, 1))::int];
            WHEN 'Volkswagen' THEN v_model := models_vw[1 + floor(random() * array_length(models_vw, 1))::int];
            WHEN 'Porsche' THEN v_model := models_porsche[1 + floor(random() * array_length(models_porsche, 1))::int];
            WHEN 'Toyota' THEN v_model := models_toyota[1 + floor(random() * array_length(models_toyota, 1))::int];
            WHEN 'Ford' THEN v_model := models_ford[1 + floor(random() * array_length(models_ford, 1))::int];
            ELSE v_model := 'Unknown';
        END CASE;
        
        v_city := cities[1 + floor(random() * array_length(cities, 1))::int];
        v_year := 2016 + floor(random() * 9)::int;
        v_mileage := (2024 - v_year) * (8000 + floor(random() * 12000)::int);
        
        -- Price based on make and age
        CASE v_make
            WHEN 'Porsche' THEN v_price := 65000;
            WHEN 'BMW' THEN v_price := 32000;
            WHEN 'Mercedes-Benz' THEN v_price := 35000;
            WHEN 'Audi' THEN v_price := 30000;
            WHEN 'Volkswagen' THEN v_price := 22000;
            WHEN 'Toyota' THEN v_price := 24000;
            WHEN 'Ford' THEN v_price := 20000;
            ELSE v_price := 25000;
        END CASE;
        v_price := v_price * (1 - ((2024 - v_year) * 0.07)) * (0.85 + random() * 0.3);
        
        INSERT INTO vehicles (
            vehicle_id, make, model, year, price, mileage,
            fuel_type, transmission, color, city,
            latitude, longitude, source, features, description
        ) VALUES (
            'V' || (100000 + i),
            v_make,
            v_model,
            v_year,
            round(v_price::numeric, 2),
            v_mileage,
            fuels[1 + floor(random() * array_length(fuels, 1))::int],
            transmissions[1 + floor(random() * array_length(transmissions, 1))::int],
            colors[1 + floor(random() * array_length(colors, 1))::int],
            v_city,
            CASE v_city
                WHEN 'Berlin' THEN 52.520
                WHEN 'Munich' THEN 48.137
                WHEN 'Hamburg' THEN 53.551
                WHEN 'Frankfurt' THEN 50.110
                WHEN 'Cologne' THEN 50.937
                WHEN 'Stuttgart' THEN 48.775
                ELSE 51.227
            END,
            CASE v_city
                WHEN 'Berlin' THEN 13.405
                WHEN 'Munich' THEN 11.576
                WHEN 'Hamburg' THEN 9.993
                WHEN 'Frankfurt' THEN 8.682
                WHEN 'Cologne' THEN 6.960
                WHEN 'Stuttgart' THEN 9.182
                ELSE 6.773
            END,
            sources[1 + floor(random() * array_length(sources, 1))::int],
            '["Navigation", "Bluetooth"]'::jsonb,
            'Well-maintained ' || v_year || ' ' || v_make || ' ' || v_model
        );
    END LOOP;
END $$;

-- =============================================================================
-- TRIGGER - Update timestamp on modification
-- =============================================================================
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER vehicles_updated_at
    BEFORE UPDATE ON vehicles
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at();

-- =============================================================================
-- VIEWS - Common queries
-- =============================================================================
CREATE VIEW v_available_vehicles AS
SELECT * FROM vehicles WHERE available = true;

CREATE VIEW v_vehicles_by_city AS
SELECT city, COUNT(*) as count, AVG(price) as avg_price
FROM vehicles
WHERE available = true
GROUP BY city
ORDER BY count DESC;

CREATE VIEW v_vehicles_by_make AS
SELECT make, COUNT(*) as count, AVG(price) as avg_price, MIN(price) as min_price, MAX(price) as max_price
FROM vehicles
WHERE available = true
GROUP BY make
ORDER BY count DESC;

-- =============================================================================
-- FUNCTIONS - Useful queries for sync
-- =============================================================================
-- Get vehicles that need to be synced to ES
CREATE OR REPLACE FUNCTION get_unsynced_vehicles(batch_size INT DEFAULT 100)
RETURNS SETOF vehicles AS $$
BEGIN
    RETURN QUERY
    SELECT *
    FROM vehicles
    WHERE indexed_at IS NULL
       OR updated_at > indexed_at
    ORDER BY updated_at
    LIMIT batch_size;
END;
$$ LANGUAGE plpgsql;

-- Mark vehicles as synced
CREATE OR REPLACE FUNCTION mark_vehicles_synced(vehicle_ids TEXT[])
RETURNS VOID AS $$
BEGIN
    UPDATE vehicles
    SET indexed_at = NOW()
    WHERE vehicle_id = ANY(vehicle_ids);
END;
$$ LANGUAGE plpgsql;

-- =============================================================================
-- SAMPLE QUERIES (for reference)
-- =============================================================================
-- Search BMW under €30,000 in Berlin:
-- SELECT * FROM vehicles 
-- WHERE make = 'BMW' AND city = 'Berlin' AND price < 30000 AND available = true;

-- Get vehicles needing sync:
-- SELECT * FROM get_unsynced_vehicles(100);

-- Statistics:
-- SELECT * FROM v_vehicles_by_make;
-- SELECT * FROM v_vehicles_by_city;
